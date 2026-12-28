import fs from "node:fs";
import path from "node:path";

const androidRoot = fs.existsSync(path.join("android", "app", "build.gradle")) ? "android" : path.join("upstream", "android");
const androidAppRoot = path.join(androidRoot, "app");
const javaRoot = path.join(androidAppRoot, "src/main/java");

function findMainActivity(directory) {
  if (!fs.existsSync(directory)) throw new Error("Android Java source directory is missing: " + directory);
  for (const entry of fs.readdirSync(directory, { withFileTypes: true })) {
    const fullPath = path.join(directory, entry.name);
    if (entry.isDirectory()) {
      const match = findMainActivity(fullPath);
      if (match) return match;
    } else if (entry.isFile() && entry.name === "MainActivity.java") {
      return fullPath;
    }
  }
  return null;
}

const mainActivityPath = findMainActivity(javaRoot);
const manifestPath = path.join(androidAppRoot, "src/main/AndroidManifest.xml");
const gradlePath = path.join(androidAppRoot, "build.gradle");

for (const file of [mainActivityPath, manifestPath, gradlePath]) {
  if (!file || !fs.existsSync(file)) throw new Error("Missing generated Capacitor Android file: " + file);
}

const mainActivity = fs.readFileSync(mainActivityPath, "utf8");
const packageMatch = mainActivity.match(/^package\s+([A-Za-z0-9_.]+);/m);
if (!packageMatch) throw new Error("Could not detect Android app package from MainActivity.java");
const packageName = packageMatch[1];
const packageDir = path.dirname(mainActivityPath);
fs.mkdirSync(packageDir, { recursive: true });

const pluginSource = [
'package ' + packageName + ';',
'',
'import android.os.Handler;',
'import android.os.Looper;',
'import android.util.Log;',
'import com.getcapacitor.JSObject;',
'import com.getcapacitor.Plugin;',
'import com.getcapacitor.PluginCall;',
'import com.getcapacitor.PluginMethod;',
'import com.getcapacitor.annotation.CapacitorPlugin;',
'import org.java_websocket.WebSocket;',
'import org.java_websocket.handshake.ClientHandshake;',
'import org.java_websocket.server.WebSocketServer;',
'import org.json.JSONArray;',
'import org.json.JSONException;',
'import org.json.JSONObject;',
'import java.io.IOException;',
'import java.net.Inet4Address;',
'import java.net.InetAddress;',
'import java.net.NetworkInterface;',
'import java.net.InetSocketAddress;',
'import java.util.ArrayList;',
'import java.util.Enumeration;',
'import java.util.HashMap;',
'import java.util.List;',
'import java.util.Locale;',
'import java.util.Map;',
'import java.util.concurrent.CountDownLatch;',
'import java.util.concurrent.ThreadLocalRandom;',
'import java.util.concurrent.TimeUnit;',
'',
'@CapacitorPlugin(name = "LocalRelay")',
'public class LocalRelayPlugin extends Plugin {',
'    private static final String TAG = "CROWNFALL-LAN";',
'    private volatile LanRelayServer relayServer;',
'',
'    @PluginMethod',
'    public void startServer(PluginCall call) {',
'        int port = call.getInt("port", 3110);',
'        if (port < 1024 || port > 65535) { call.reject("Invalid local relay port."); return; }',
'        LanRelayServer active = relayServer;',
'        if (active == null) {',
'            synchronized (this) {',
'                active = relayServer;',
'                if (active == null) { active = new LanRelayServer(port); relayServer = active; }',
'            }',
'        }',
'        final LanRelayServer server = active;',
'        if (server.getPort() != port) { call.reject("Local relay is already running on another port."); return; }',
'        call.setKeepAlive(true);',
'        new Thread(() -> {',
'            try {',
'                server.startIfNeeded();',
'                if (!server.awaitStartup(8, TimeUnit.SECONDS)) throw new IOException("Timed out while starting the local Wi-Fi server.");',
'                if (server.getStartupError() != null) throw server.getStartupError();',
'                JSObject result = new JSObject();',
'                List<String> addresses = getLocalIpv4Addresses();',
'                Log.i(TAG, "LAN relay ready at " + addresses + ":" + port);',
'                result.put("port", port);',
'                result.put("addresses", new JSONArray(addresses));',
'                finishCall(call, result, null);',
'            } catch (Exception error) {',
'                if (!server.isStarted()) {',
'                    stopQuietly(server);',
'                    synchronized (LocalRelayPlugin.this) { if (relayServer == server) relayServer = null; }',
'                }',
'                finishCall(call, null, error);',
'            }',
'        }, "crownfall-lan-start").start();',
'    }',
'',
'    @PluginMethod',
'    public void stopServer(PluginCall call) {',
'        LanRelayServer active = relayServer;',
'        relayServer = null;',
'        if (active != null) new Thread(() -> stopQuietly(active), "crownfall-lan-stop").start();',
'        JSObject result = new JSObject();',
'        result.put("stopped", true);',
'        call.resolve(result);',
'    }',
'',
'    private void finishCall(PluginCall call, JSObject result, Exception error) {',
'        new Handler(Looper.getMainLooper()).post(() -> {',
'            call.setKeepAlive(false);',
'            if (error != null) call.reject(error.getMessage() == null ? "Could not start local relay." : error.getMessage());',
'            else call.resolve(result);',
'        });',
'    }',
'',
'    @Override protected void handleOnDestroy() {',
'        LanRelayServer active = relayServer;',
'        relayServer = null;',
'        if (active != null) new Thread(() -> stopQuietly(active), "crownfall-lan-destroy").start();',
'        super.handleOnDestroy();',
'    }',
'',
'    private static void stopQuietly(LanRelayServer active) {',
'        try { active.stop(1000); }',
'        catch (Exception error) { Log.w(TAG, "Error stopping local relay", error); }',
'    }',
'',
'    private static List<String> getLocalIpv4Addresses() throws Exception {',
'        List<String> wifi = new ArrayList<>();',
'        List<String> other = new ArrayList<>();',
'        Enumeration<NetworkInterface> interfaces = NetworkInterface.getNetworkInterfaces();',
'        if (interfaces == null) return other;',
'        while (interfaces.hasMoreElements()) {',
'            NetworkInterface network = interfaces.nextElement();',
'            if (!network.isUp() || network.isLoopback()) continue;',
'            String name = network.getName().toLowerCase(Locale.US);',
'            boolean preferred = name.contains("wlan") || name.contains("wifi") || name.contains("softap") || name.startsWith("ap");',
'            Enumeration<InetAddress> addresses = network.getInetAddresses();',
'            while (addresses.hasMoreElements()) {',
'                InetAddress address = addresses.nextElement();',
'                if (!(address instanceof Inet4Address) || address.isLoopbackAddress() || address.isLinkLocalAddress() || !address.isSiteLocalAddress()) continue;',
'                String value = address.getHostAddress();',
'                List<String> target = preferred ? wifi : other;',
'                if (!target.contains(value)) target.add(value);',
'            }',
'        }',
'        wifi.addAll(other);',
'        return wifi;',
'    }',
'',
'    private static final class Room {',
'        final WebSocket host;',
'        final JSONArray hostDeck;',
'        final JSONObject mode;',
'        WebSocket guest;',
'        JSONArray guestDeck;',
'        Room(WebSocket host, JSONArray hostDeck, JSONObject mode) { this.host = host; this.hostDeck = hostDeck; this.mode = mode; }',
'    }',
'',
'    private static final class LanRelayServer extends WebSocketServer {',
'        private static final String[] WORDS = {',
'            "LION", "BEAR", "WOLF", "FROG", "DEER", "GOAT", "HAWK", "SEAL", "CRAB", "LYNX",',
'            "MOLE", "TOAD", "DUCK", "FOX", "OWL", "PUMA", "MULE", "SWAN", "CARP", "WASP"',
'        };',
'        private final Object lock = new Object();',
'        private final Map<String, Room> rooms = new HashMap<>();',
'        private final Map<WebSocket, String> connectionRooms = new HashMap<>();',
'        private final CountDownLatch startupLatch = new CountDownLatch(1);',
'        private volatile boolean started = false;',
'        private boolean startRequested = false;',
'        private volatile Exception startupError;',
'',
'        LanRelayServer(int port) { super(new InetSocketAddress("0.0.0.0", port)); }',
'',
'        synchronized void startIfNeeded() {',
'            if (startRequested) return;',
'            startRequested = true;',
'            start();',
'        }',
'',
'        boolean isStarted() { return started; }',
'        Exception getStartupError() { return startupError; }',
'        boolean awaitStartup(long timeout, TimeUnit unit) throws InterruptedException { return startupLatch.await(timeout, unit); }',
'',
'        @Override public void onStart() {',
'            started = true;',
'            startupLatch.countDown();',
'            Log.i(TAG, "LAN relay listening on port " + getPort());',
'        }',
'',
'        @Override public void onOpen(WebSocket connection, ClientHandshake handshake) { Log.i(TAG, "LAN client connected from " + connection.getRemoteSocketAddress()); }',
'',
'        @Override public void onMessage(WebSocket connection, String raw) {',
'            try {',
'                JSONObject message = new JSONObject(raw);',
'                switch (message.optString("t", "")) {',
'                    case "create": createRoom(connection, message); break;',
'                    case "join": joinRoom(connection, message); break;',
'                    case "frame":',
'                    case "sync": relayToPeer(connection, raw); break;',
'                    default: sendError(connection, "invalid-message"); break;',
'                }',
'            } catch (JSONException error) { sendError(connection, "invalid-message"); }',
'        }',
'',
'        private void createRoom(WebSocket connection, JSONObject message) throws JSONException {',
'            JSONArray deck = copyArray(message.optJSONArray("deck"));',
'            JSONObject mode = message.optJSONObject("mode");',
'            if (mode == null) mode = new JSONObject().put("elixirRate", 1).put("mirror", false);',
'            String code;',
'            synchronized (lock) {',
'                removeConnectionLocked(connection);',
'                do { code = WORDS[ThreadLocalRandom.current().nextInt(WORDS.length)]; } while (rooms.containsKey(code));',
'                rooms.put(code, new Room(connection, deck, new JSONObject(mode.toString())));',
'                connectionRooms.put(connection, code);',
'            }',
'            sendJson(connection, new JSONObject().put("t", "created").put("code", code));',
'        }',
'',
'        private void joinRoom(WebSocket connection, JSONObject message) throws JSONException {',
'            String code = message.optString("code", "").trim().toUpperCase(Locale.US);',
'            JSONArray guestDeck = copyArray(message.optJSONArray("deck"));',
'            Room room;',
'            synchronized (lock) {',
'                room = rooms.get(code);',
'                if (room == null) { sendError(connection, "no-such-room"); return; }',
'                if (room.guest != null) { sendError(connection, "room-full"); return; }',
'                removeConnectionLocked(connection);',
'                room.guest = connection;',
'                room.guestDeck = guestDeck;',
'                connectionRooms.put(connection, code);',
'            }',
'            sendJson(room.host, startMessage("host", room));',
'            sendJson(connection, startMessage("guest", room));',
'        }',
'',
'        private JSONObject startMessage(String role, Room room) throws JSONException {',
'            return new JSONObject().put("t", "start").put("role", role)',
'                .put("hostDeck", copyArray(room.hostDeck)).put("guestDeck", copyArray(room.guestDeck))',
'                .put("mode", new JSONObject(room.mode.toString()));',
'        }',
'',
'        private void relayToPeer(WebSocket sender, String raw) {',
'            WebSocket peer = null;',
'            synchronized (lock) {',
'                String code = connectionRooms.get(sender);',
'                Room room = code == null ? null : rooms.get(code);',
'                if (room != null) peer = room.host == sender ? room.guest : room.host;',
'            }',
'            if (peer != null && peer.isOpen()) {',
'                try { peer.send(raw); } catch (RuntimeException error) { Log.w(TAG, "Could not forward LAN frame", error); }',
'            }',
'        }',
'',
'        private void sendError(WebSocket connection, String reason) {',
'            try { sendJson(connection, new JSONObject().put("t", "error").put("reason", reason)); }',
'            catch (JSONException ignored) { }',
'        }',
'',
'        private void sendJson(WebSocket connection, JSONObject message) {',
'            if (connection == null || !connection.isOpen()) return;',
'            try { connection.send(message.toString()); }',
'            catch (RuntimeException error) { Log.w(TAG, "Could not send LAN message", error); }',
'        }',
'',
'        private static JSONArray copyArray(JSONArray value) {',
'            try { return value == null ? new JSONArray() : new JSONArray(value.toString()); }',
'            catch (JSONException ignored) { return new JSONArray(); }',
'        }',
'',
'        private WebSocket removeConnectionLocked(WebSocket connection) {',
'            String code = connectionRooms.remove(connection);',
'            if (code == null) return null;',
'            Room room = rooms.get(code);',
'            if (room == null) return null;',
'            WebSocket peer = room.host == connection ? room.guest : room.host;',
'            rooms.remove(code);',
'            if (peer != null) connectionRooms.remove(peer);',
'            return peer;',
'        }',
'',
'        @Override public void onClose(WebSocket connection, int code, String reason, boolean remote) {',
'            Log.i(TAG, "LAN client disconnected (" + code + "): " + reason);',
'            WebSocket peer;',
'            synchronized (lock) { peer = removeConnectionLocked(connection); }',
'            if (peer != null) {',
'                try { peer.send(new JSONObject().put("t", "peer-left").toString()); }',
'                catch (Exception error) { Log.w(TAG, "Could not notify peer disconnect", error); }',
'            }',
'        }',
'',
'        @Override public void onError(WebSocket connection, Exception error) {',
'            if (!started) { startupError = error; startupLatch.countDown(); }',
'            Log.e(TAG, "Local relay socket error", error);',
'        }',
'    }',
'}'
].join("\n");

fs.writeFileSync(path.join(packageDir, "LocalRelayPlugin.java"), pluginSource);

let activity = fs.readFileSync(mainActivityPath, "utf8");
if (!activity.includes("import android.os.Bundle;")) {
  activity = activity.replace(packageMatch[0], packageMatch[0] + "\n\nimport android.os.Bundle;");
}
if (!activity.includes("registerPlugin(LocalRelayPlugin.class)")) {
  const emptyClass = /public class MainActivity extends BridgeActivity\s*\{\s*\}/;
  if (!emptyClass.test(activity)) throw new Error("Unexpected MainActivity.java structure; could not find the empty BridgeActivity subclass.");
  activity = activity.replace(
    emptyClass,
    "public class MainActivity extends BridgeActivity {\n" +
      "    @Override\n" +
      "    public void onCreate(Bundle savedInstanceState) {\n" +
      "        registerPlugin(LocalRelayPlugin.class);\n" +
      "        super.onCreate(savedInstanceState);\n" +
      "    }\n" +
      "}",
  );
}
fs.writeFileSync(mainActivityPath, activity);

let manifest = fs.readFileSync(manifestPath, "utf8");
if (!manifest.includes("android.permission.INTERNET")) {
  manifest = manifest.replace(/<application\b/, '    <uses-permission android:name="android.permission.INTERNET" />\n    <application');
}
const appStart = manifest.indexOf("<application");
const appEnd = manifest.indexOf(">", appStart);
if (appStart < 0 || appEnd < 0) throw new Error("Could not find Android application element.");
const appTag = manifest.slice(appStart, appEnd + 1);
if (!appTag.includes("android:usesCleartextTraffic")) {
  manifest = manifest.slice(0, appEnd) + ' android:usesCleartextTraffic="true"' + manifest.slice(appEnd);
}
fs.writeFileSync(manifestPath, manifest);

let gradle = fs.readFileSync(gradlePath, "utf8");
if (!gradle.includes("org.java-websocket:Java-WebSocket")) {
  const dependenciesStart = gradle.search(/\bdependencies\s*\{/);
  if (dependenciesStart < 0) throw new Error("Could not find dependencies block in app/build.gradle.");
  const openBrace = gradle.indexOf("{", dependenciesStart);
  let depth = 1;
  let closeBrace = openBrace + 1;
  for (; closeBrace < gradle.length && depth > 0; closeBrace++) {
    if (gradle[closeBrace] === "{") depth++;
    else if (gradle[closeBrace] === "}") depth--;
  }
  if (depth !== 0) throw new Error("Could not parse app/build.gradle dependencies block.");
  const dependency = "    implementation 'org.java-websocket:Java-WebSocket:1.6.0'";
  gradle = gradle.slice(0, closeBrace - 1) + "\n" + dependency + "\n" + gradle.slice(closeBrace - 1);
}
fs.writeFileSync(gradlePath, gradle);

console.log("Installed LocalRelayPlugin in " + packageName);
console.log("Added embedded Android WebSocket relay and local-network cleartext transport.");
