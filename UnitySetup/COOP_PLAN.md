# Local co-op target

This is the implementation target, not a claim that multiplayer already works.

## Agreed game mode

- Two Android devices.
- Both human players cooperate on the same side against the existing AI opponent.
- Connection is direct over the same Wi-Fi network or one phone's hotspot.
- No account, relay, dedicated server, Firebase, Photon Cloud, or other hosted service is required.

## Network design

1. One device starts as the host and owns the authoritative match simulation.
2. The second device joins the host over the local network.
3. The joining device sends card-placement requests; the host validates team, card, elixir, and placement before accepting them.
4. The host runs the AI and authoritative combat logic. Clients receive replicated units, towers, health, elixir, and match state.
5. The first implementation supports one host plus one client. Reconnects and more than two human players are out of scope until the two-device flow is stable.

The pinned source already declares Unity Netcode for GameObjects 2.4.3 in its package manifest, but the inspected gameplay scripts do not currently use NetworkManager, NetworkObject, RPCs, or replicated state. A package dependency alone is not a working co-op implementation.

## Required implementation and verification

- Add a dedicated network bootstrap and explicit Host / Join / Leave UI.
- Use Unity Transport over the local network; add LAN discovery or a simple local-IP join fallback.
- Convert spawned units, towers, and projectiles into network-spawnable prefabs.
- Make card placement and elixir spending server-authoritative.
- Prevent the bot from running independently on clients.
- Test host/client on two physical Android devices, including hotspot mode, disconnects, invalid card placement, and match end.

The Android build keeps the network permission available because Android requires it for local socket traffic. Permission does not mean the game contacts an internet server.
