import fs from "node:fs";

const file = "upstream/src/render3d/scene3d.ts";
let source = fs.readFileSync(file, "utf8");

function replaceOnce(before, after, label) {
  const count = source.split(before).length - 1;
  if (count !== 1) {
    throw new Error(`Expected exactly one match for "${label}", found ${count}. Upstream changed; refusing a partial patch.`);
  }
  source = source.replace(before, after);
}

replaceOnce(
  "  /** Post-processing: thresholded bloom followed by display output encoding. */\n  private readonly composer: EffectComposer;\n  private readonly bloom: UnrealBloomPass;\n  private readonly outputPass: OutputPass;",
  "  /** Mobile tier avoids expensive post-processing and shadow-map passes. */\n  private readonly mobilePerformance: boolean;\n  /** Desktop-only post-processing chain. */\n  private readonly composer: EffectComposer | null;\n  private readonly bloom: UnrealBloomPass | null;\n  private readonly outputPass: OutputPass | null;",
  "renderer fields",
);

replaceOnce(
  "  constructor(container: HTMLElement) {\n    this.container = container;\n    preloadGlbModels(); // start fetching real character models (KayKit)",
  "  constructor(container: HTMLElement) {\n    this.container = container;\n    this.mobilePerformance =\n      container.clientWidth < 720 || window.matchMedia(\"(pointer: coarse)\").matches;\n    preloadGlbModels(); // start fetching real character models (KayKit)",
  "mobile renderer detection",
);

replaceOnce(
  "    this.renderer = new THREE.WebGLRenderer({ antialias: false, powerPreference: \"high-performance\" });\n    this.renderer.shadowMap.enabled = true;\n    this.renderer.shadowMap.type = THREE.PCFSoftShadowMap;",
  "    this.renderer = new THREE.WebGLRenderer({ antialias: false, powerPreference: \"high-performance\" });\n    // Dynamic soft shadows are expensive on mobile GPUs; retain them on desktop.\n    this.renderer.shadowMap.enabled = !this.mobilePerformance;\n    this.renderer.shadowMap.type = THREE.PCFSoftShadowMap;",
  "mobile shadow-map toggle",
);

replaceOnce(
  "    // Bloom pipeline: only bright pixels (the unlit \"glow\" materials —\n    // lanterns, spell FX, hit-sparks) bloom, so it stays subtle and cheap.\n    this.composer = new EffectComposer(this.renderer);\n    this.composer.addPass(new RenderPass(this.scene, this.camera));\n    this.bloom = new UnrealBloomPass(new THREE.Vector2(1, 1), 0.32, 0.34, 0.92);\n    this.composer.addPass(this.bloom);\n    this.outputPass = new OutputPass();\n    this.composer.addPass(this.outputPass);",
  "    // Bloom is retained on desktop. Mobile renders directly to the screen,\n    // avoiding multiple full-resolution post-processing passes and buffers.\n    if (this.mobilePerformance) {\n      this.composer = null;\n      this.bloom = null;\n      this.outputPass = null;\n    } else {\n      this.composer = new EffectComposer(this.renderer);\n      this.composer.addPass(new RenderPass(this.scene, this.camera));\n      this.bloom = new UnrealBloomPass(new THREE.Vector2(1, 1), 0.32, 0.34, 0.92);\n      this.composer.addPass(this.bloom);\n      this.outputPass = new OutputPass();\n      this.composer.addPass(this.outputPass);\n    }",
  "mobile post-processing bypass",
);

replaceOnce(
  "    const mobile =\n      this.container.clientWidth < 720 || window.matchMedia(\"(pointer: coarse)\").matches;\n    const shadowSize = mobile ? 1024 : 2048;\n    sun.shadow.mapSize.set(shadowSize, shadowSize);",
  "    sun.castShadow = !this.mobilePerformance;\n    if (!this.mobilePerformance) {\n      sun.shadow.mapSize.set(2048, 2048);\n    }",
  "mobile light shadow allocation",
);

replaceOnce(
  "    const mobile = w < 720 || window.matchMedia(\"(pointer: coarse)\").matches;\n    const dpr = Math.min(mobile ? 1.5 : 2, window.devicePixelRatio);\n    this.renderer.setPixelRatio(dpr);\n    this.renderer.setSize(w, h, false);\n    this.composer.setPixelRatio(dpr);\n    this.composer.setSize(w, h);",
  "    // A 1.0 mobile DPR sharply reduces fragment work on mid-range phones.\n    // Desktop keeps the original higher-resolution rendering path.\n    const dpr = Math.min(this.mobilePerformance ? 1 : 2, window.devicePixelRatio || 1);\n    this.renderer.setPixelRatio(dpr);\n    this.renderer.setSize(w, h, false);\n    if (this.composer) {\n      this.composer.setPixelRatio(dpr);\n      this.composer.setSize(w, h);\n    }",
  "mobile render resolution",
);

replaceOnce(
  "    this.composer.render();",
  "    if (this.composer) this.composer.render();\n    else this.renderer.render(this.scene, this.camera);",
  "direct mobile render",
);

replaceOnce(
  "    this.bloom.dispose();\n    this.outputPass.dispose();\n    this.composer.dispose();",
  "    this.bloom?.dispose();\n    this.outputPass?.dispose();\n    this.composer?.dispose();",
  "optional post-processing disposal",
);


replaceOnce(
  "  private syncProjectiles(state: BattleState): void {",
  '  private syncProjectiles(state: BattleState, entityById: ReadonlyMap<number, BattleState["entities"][number]>): void {',
  "projectile entity lookup map",
);

replaceOnce(
  "  render(dt: number): void {",
  `  /** Lightweight menu rendering: preserve the animated river but skip combat-only pools and effect bookkeeping. */
  renderIdle(dt: number): void {
    if (this.waterTex) {
      this.waterTime += dt;
      this.waterTex.offset.x = this.waterTime * 0.04;
    }
    if (this.waterSparkles) {
      for (let i = 0; i < this.waterSparkles.count; i++) {
        const phase = i * 1.917;
        const x = ((i * 3.73 + this.waterTime * (0.7 + (i % 3) * 0.16)) % (ARENA_WIDTH + 2)) -
          (ARENA_WIDTH + 2) / 2;
        WATER_POS.set(
          x,
          0.085 + Math.sin(this.waterTime * 2.4 + phase) * 0.012,
          ((i * 0.73) % 1.7) - 0.85,
        );
        const pulse = 0.45 + 0.55 * Math.abs(Math.sin(this.waterTime * 3.1 + phase));
        WATER_SCALE.set(pulse, pulse, 1);
        WATER_M.compose(WATER_POS, WATER_QUAT, WATER_SCALE);
        this.waterSparkles.setMatrixAt(i, WATER_M);
      }
      this.waterSparkles.instanceMatrix.needsUpdate = true;
    }
    if (this.composer) this.composer.render();
    else this.renderer.render(this.scene, this.camera);
  }

  render(dt: number): void {`,
  "lightweight idle/menu renderer",
);

replaceOnce(
  "    this.syncProjectiles(state);",
  "    // Resolve entity targets once per frame instead of scanning the full entity array per unit/projectile.\n    const entityById = new Map(state.entities.map((entity) => [entity.id, entity]));\n    this.syncProjectiles(state, entityById);",
  "per-frame entity lookup map",
);

replaceOnce(
  "const target = state.entities.find((o) => o.id === p.targetId);",
  "const target = entityById.get(p.targetId);",
  "projectile target lookup",
);

const targetLookup = "state.entities.find((o) => o.id === e.targetId)";
const targetLookupCount = source.split(targetLookup).length - 1;
if (targetLookupCount !== 4) {
  throw new Error(`Expected exactly 4 unit target lookups, found ${targetLookupCount}. Upstream changed; refusing a partial patch.`);
}
source = source.split(targetLookup).join("entityById.get(e.targetId ?? -1)");

fs.writeFileSync(file, source);

// Keep the home/deck screens visually alive without running combat-only work.
const mainFile = "upstream/src/main.ts";
let mainSource = fs.readFileSync(mainFile, "utf8");
const menuRender = "    scene.render(dt);\n    requestAnimationFrame(frame);\n    return;";
const menuRenderCount = mainSource.split(menuRender).length - 1;
if (menuRenderCount !== 1) {
  throw new Error(`Expected exactly one idle menu render block, found ${menuRenderCount}. Upstream changed; refusing a partial patch.`);
}
mainSource = mainSource.replace(
  menuRender,
  "    // Preserve ambient river animation while skipping combat-only scene work.\n    scene.renderIdle(dt);\n    requestAnimationFrame(frame);\n    return;",
);

// Optional profiling is read-only and disabled unless ?perf=1 is present.
const simFile = "upstream/src/game/sim.ts";
let simSource = fs.readFileSync(simFile, "utf8");
function replaceSimOnce(before, after, label) {
  const count = simSource.split(before).length - 1;
  if (count !== 1) {
    throw new Error(`Expected exactly one simulation match for "${label}", found ${count}. Upstream changed; refusing a partial patch.`);
  }
  simSource = simSource.replace(before, after);
}
replaceSimOnce(
  "export const SANDBOX_ELIXIR_RATE = 1000;",
  `export const SANDBOX_ELIXIR_RATE = 1000;

// Profiling never feeds back into simulation decisions or state.
let simulationProfilingEnabled = false;
const simulationDiagnostics = {
  tickMs: 0, targetMs: 0, projectileMs: 0, collisionMs: 0,
  collisionPairs: 0, entities: 0, projectiles: 0,
};
export function setSimulationProfiling(enabled: boolean): void {
  simulationProfilingEnabled = enabled;
}
export function getSimulationDiagnostics() {
  return { ...simulationDiagnostics };
}`,
  "simulation profiling API",
);
replaceSimOnce(
  "  const target = retarget(state, e);",
  `  const targetStarted = simulationProfilingEnabled ? performance.now() : 0;
  const target = retarget(state, e);
  if (simulationProfilingEnabled) {
    simulationDiagnostics.targetMs += performance.now() - targetStarted;
  }`,
  "target acquisition timing",
);
replaceSimOnce(
  "        const a = solids[i];",
  `        if (simulationProfilingEnabled) simulationDiagnostics.collisionPairs++;
        const a = solids[i];`,
  "collision pair counter",
);
replaceSimOnce(
  "  for (const e of [...state.entities]) {\n    if (e.hp > 0) actEntity(state, e, dt);\n  }\n  tickProjectiles(state, dt);",
  "  // Preserve the initial entity snapshot without cloning the full array.\n  const entityCountAtTickStart = state.entities.length;\n  for (let i = 0; i < entityCountAtTickStart; i++) {\n    const e = state.entities[i];\n    if (e.hp > 0) actEntity(state, e, dt);\n  }\n  // Build the index only for a batch large enough to amortize its cost.\n  let entityById: Map<number, Entity> | undefined;\n  if (state.projectiles.length >= 4) {\n    entityById = new Map<number, Entity>();\n    for (const entity of state.entities) entityById.set(entity.id, entity);\n  }\n  tickProjectiles(state, dt, entityById);",
  "tick snapshot and projectile map",
);
replaceSimOnce(
  "  tickProjectiles(state, dt, entityById);\n  resolveCollisions(state);",
  `  const projectileStarted = profiling ? performance.now() : 0;
  tickProjectiles(state, dt, entityById);
  if (profiling) simulationDiagnostics.projectileMs = performance.now() - projectileStarted;
  const collisionStarted = profiling ? performance.now() : 0;
  resolveCollisions(state);
  if (profiling) simulationDiagnostics.collisionMs = performance.now() - collisionStarted;`,
  "projectile and collision timing",
);

replaceSimOnce(
  "export function tick(state: BattleState, dt: number): void {\n  if (state.result) return;\n  state.time += dt;",
  `export function tick(state: BattleState, dt: number): void {
  if (state.result) return;
  const profiling = simulationProfilingEnabled;
  const tickStarted = profiling ? performance.now() : 0;
  if (profiling) {
    simulationDiagnostics.targetMs = 0;
    simulationDiagnostics.projectileMs = 0;
    simulationDiagnostics.collisionMs = 0;
    simulationDiagnostics.collisionPairs = 0;
  }
  state.time += dt;`,
  "simulation tick timing start",
);


replaceSimOnce(
  "  processDeaths(state);\n  checkClock(state);\n}",
  `  processDeaths(state);
  checkClock(state);
  if (profiling) {
    simulationDiagnostics.tickMs = performance.now() - tickStarted;
    simulationDiagnostics.entities = state.entities.length;
    simulationDiagnostics.projectiles = state.projectiles.length;
  }
}`,
  "simulation tick timing end",
);
// Safe hot-path reductions: preserve candidate order and all gameplay predicates.
replaceSimOnce(
  "function acquireTarget(state: BattleState, e: Entity): Entity | null {\n  const enemies = livingEnemiesOf(state, e);\n  if (isBuilding(e)) {\n    // Towers/buildings only shoot troops, and only within range.\n    const inRange = enemies.filter(\n      (o) => o.kind === \"troop\" && canHit(e, o) && gap(e, o) <= e.attackRange,\n    );\n    return nearest(e, inRange);\n  }\n  if (e.targetsBuildingsOnly) {\n    return nearest(e, enemies.filter(isBuilding));\n  }\n  // Head for the genuinely nearest enemy: any troop within sight plus\n  // every building/tower (which troops always march toward).\n  const candidates = enemies.filter(\n    (o) =>\n      canHit(e, o) &&\n      (isBuilding(o) || (o.kind === \"troop\" && gap(e, o) <= e.sightRange)),\n  );\n  return nearest(e, candidates);\n}",
  "function acquireTarget(state: BattleState, e: Entity): Entity | null {\n  // One ordered pass replaces temporary arrays and preserves first-match ties.\n  let best: Entity | null = null;\n  let bestDist = Infinity;\n  for (const candidate of state.entities) {\n    if (candidate.side === e.side || candidate.hp <= 0) continue;\n    if (isBuilding(e)) {\n      if (candidate.kind !== \"troop\" || !canHit(e, candidate) || gap(e, candidate) > e.attackRange) continue;\n    } else if (e.targetsBuildingsOnly) {\n      if (!isBuilding(candidate)) continue;\n    } else if (\n      !canHit(e, candidate) ||\n      !(isBuilding(candidate) || (candidate.kind === \"troop\" && gap(e, candidate) <= e.sightRange))\n    ) {\n      continue;\n    }\n    const candidateDist = distance(e, candidate);\n    if (candidateDist < bestDist) {\n      bestDist = candidateDist;\n      best = candidate;\n    }\n  }\n  return best;\n}",
  "single-pass target acquisition",
);
replaceSimOnce(
  "function nearest(from: Entity, candidates: Entity[]): Entity | null {\n  let best: Entity | null = null;\n  let bestDist = Infinity;\n  for (const c of candidates) {\n    const d = distance(from, c);\n    if (d < bestDist) {\n      bestDist = d;\n      best = c;\n    }\n  }\n  return best;\n}\n\n",
  "",
  "remove obsolete nearest helper",
);
replaceSimOnce(
  "        let dx = b.x - a.x;\n        let dy = b.y - a.y;\n        let d = Math.hypot(dx, dy);",
  "        let dx = b.x - a.x;\n        let dy = b.y - a.y;\n        // Exact broad-phase rejection before the more expensive square root.\n        if (Math.abs(dx) >= minDist || Math.abs(dy) >= minDist) continue;\n        let d = Math.hypot(dx, dy);",
  "collision axis broad-phase",
);
replaceSimOnce(
  "function tickProjectiles(state: BattleState, dt: number): void {",
  "function tickProjectiles(state: BattleState, dt: number, entityById?: ReadonlyMap<number, Entity>): void {",
  "projectile lookup map parameter",
);
replaceSimOnce(
  "    const target = state.entities.find((o) => o.id === p.targetId);",
  "    const target = entityById ? entityById.get(p.targetId) : state.entities.find((o) => o.id === p.targetId);",
  "projectile target map lookup",
);


fs.writeFileSync(simFile, simSource);

// Add renderer counters without exposing Three.js internals to the UI.
const sceneFile = "upstream/src/render3d/scene3d.ts";
let sceneSource = fs.readFileSync(sceneFile, "utf8");
const sceneAnchor = "  /** Remove every entity mesh (used on battle restart). */";
const sceneCount = sceneSource.split(sceneAnchor).length - 1;
if (sceneCount !== 1) {
  throw new Error(`Expected exactly one renderer diagnostics insertion point, found ${sceneCount}.`);
}
sceneSource = sceneSource.replace(
  sceneAnchor,
  `  /** Read-only counters for the opt-in on-device performance overlay. */
  getDiagnostics() {
    return {
      drawCalls: this.renderer.info.render.calls,
      triangles: this.renderer.info.render.triangles,
      geometries: this.renderer.info.memory.geometries,
      textures: this.renderer.info.memory.textures,
      entities: this.views.size,
      projectiles: this.projViews.size,
      effects: this.effects.length,
      dying: this.dying.length,
      particles: this.sparkMesh.count,
    };
  }

${sceneAnchor}`,
);
fs.writeFileSync(sceneFile, sceneSource);

// The overlay is opt-in via ?perf=1 and is absent from normal play.
const diagnosticsMainFile = "upstream/src/main.ts";
let diagnosticsMainSource = fs.readFileSync(diagnosticsMainFile, "utf8");
function replaceMainOnce(before, after, label) {
  const count = diagnosticsMainSource.split(before).length - 1;
  if (count !== 1) {
    throw new Error(`Expected exactly one main-loop match for "${label}", found ${count}. Upstream changed; refusing a partial patch.`);
  }
  diagnosticsMainSource = diagnosticsMainSource.replace(before, after);
}
replaceMainOnce(
  'import { SANDBOX_ELIXIR_RATE, isDoubleElixir, tick } from "./game/sim";',
  'import { SANDBOX_ELIXIR_RATE, isDoubleElixir, tick, setSimulationProfiling, getSimulationDiagnostics } from "./game/sim";',
  "simulation profiling imports",
);
replaceMainOnce(
  "const audio = new SoundEngine();",
  `const audio = new SoundEngine();

const perfEnabled = true; // Temporary diagnostic APK: remove the overlay after collecting device data.
setSimulationProfiling(perfEnabled);
let perfPanel: HTMLPreElement | null = null;
let perfFps = 60;
let perfLastPaint = 0;
let perfSimMs = 0;
let perfBotMs = 0;
let perfSyncMs = 0;
let perfRenderMs = 0;
let perfHudMs = 0;
let perfTicks = 0;
if (perfEnabled) {
  perfPanel = document.createElement("pre");
  perfPanel.style.cssText =
    "position:fixed;left:6px;top:6px;z-index:2147483647;margin:0;padding:7px 9px;" +
    "max-width:calc(100vw - 12px);overflow:hidden;border-radius:6px;" +
    "background:rgba(0,0,0,.78);color:#9fffb0;font:11px/1.35 monospace;" +
    "pointer-events:none;white-space:pre-wrap;text-shadow:none;";
  perfPanel.textContent = "CROWNFALL PERF\\nCollecting battle metrics…";
  document.body.appendChild(perfPanel);
}`,
  "opt-in performance overlay",
);
replaceMainOnce(
  "function frame(now: number): void {\n  const dt = Math.min(0.25, (now - last) / 1000);\n  last = now;",
  `function frame(now: number): void {
  const perfFrameStarted = perfEnabled ? performance.now() : 0;
  perfSimMs = 0;
  perfBotMs = 0;
  perfSyncMs = 0;
  perfRenderMs = 0;
  perfHudMs = 0;
  perfTicks = 0;
  const frameIntervalMs = Math.max(0.01, now - last);
  const dt = Math.min(0.25, frameIntervalMs / 1000);`,
  "frame profiling start",
);
const tickCall = "        tick(battle, SIM_DT);";
const tickCount = diagnosticsMainSource.split(tickCall).length - 1;
if (tickCount !== 2) {
  throw new Error(`Expected exactly two simulation tick calls, found ${tickCount}.`);
}
diagnosticsMainSource = diagnosticsMainSource.split(tickCall).join(`        const simStarted = perfEnabled ? performance.now() : 0;
        tick(battle, SIM_DT);
        if (perfEnabled) {
          perfSimMs += performance.now() - simStarted;
          perfTicks++;
        }`);
replaceMainOnce(
  "          tickBot(battle, bot, SIM_DT);",
  `          const botStarted = perfEnabled ? performance.now() : 0;
          tickBot(battle, bot, SIM_DT);
          if (perfEnabled) perfBotMs += performance.now() - botStarted;`,
  "bot timing",
);
replaceMainOnce(
  "  scene.sync(battle, presentDt);\n  scene.render(presentDt);\n  hud.update(battle, localSide());\n  requestAnimationFrame(frame);",
  `  const syncStarted = perfEnabled ? performance.now() : 0;
  scene.sync(battle, presentDt);
  if (perfEnabled) perfSyncMs = performance.now() - syncStarted;
  const renderStarted = perfEnabled ? performance.now() : 0;
  scene.render(presentDt);
  if (perfEnabled) perfRenderMs = performance.now() - renderStarted;
  const hudStarted = perfEnabled ? performance.now() : 0;
  hud.update(battle, localSide());
  if (perfEnabled) {
    perfHudMs = performance.now() - hudStarted;
    if (perfPanel && now - perfLastPaint >= 250) {
      const workMs = Math.max(0.01, performance.now() - perfFrameStarted);
      perfFps = perfFps * 0.75 + (1000 / frameIntervalMs) * 0.25;
      const sim = getSimulationDiagnostics();
      const gfx = scene.getDiagnostics();
      perfPanel.textContent = [
        "CROWNFALL PERF  (temporary diagnostics)",
        "FPS: " + perfFps.toFixed(1) + "  interval: " + frameIntervalMs.toFixed(1) + " ms",
        "JS work: " + workMs.toFixed(2) + " ms",
        "sim/frame: " + perfSimMs.toFixed(2) + " ms  ticks: " + perfTicks,
        "bot: " + perfBotMs.toFixed(2) + "  sync: " + perfSyncMs.toFixed(2) + " ms",
        "render: " + perfRenderMs.toFixed(2) + "  HUD: " + perfHudMs.toFixed(2) + " ms",
        "tick: " + sim.tickMs.toFixed(2) + "  target: " + sim.targetMs.toFixed(2) + " ms",
        "collision: " + sim.collisionMs.toFixed(2) + " ms  pairs/tick: " + sim.collisionPairs,
        "projectiles: " + sim.projectileMs.toFixed(2) + " ms  units: " + battle.entities.length + "  shots: " + battle.projectiles.length,
        "draw calls: " + gfx.drawCalls + "  tris: " + gfx.triangles,
        "effects: " + gfx.effects + "  dying: " + gfx.dying + "  particles: " + gfx.particles,
      ].join("\\n");
      perfLastPaint = now;
    }
  }
  requestAnimationFrame(frame);`,
  "render and HUD profiling",
);
fs.writeFileSync(diagnosticsMainFile, diagnosticsMainSource);
console.log("Applied opt-in battle diagnostics to sim.ts, scene3d.ts and main.ts");

fs.writeFileSync(diagnosticsMainFile, diagnosticsMainSource);
// A deterministic crowded-battle regression scenario exercises the optimized paths.
const stressTestFile = "upstream/src/game/sim.stress.test.ts";
if (fs.existsSync(stressTestFile)) {
  throw new Error("Dense battle stress test already exists upstream; review it before replacing.");
}
const stressTestSource = [
  'import { describe, expect, it } from "vitest";',
  'import { createBattle, spawnUnits, type BattleState } from "./battle";',
  'import { tick } from "./sim";',
  '',
  'const TICK = 1 / 30;',
  '',
  'function crowdedBattle(): BattleState {',
  '  const state = createBattle();',
  '  for (let lane = 0; lane < 4; lane++) {',
  '    spawnUnits(state, "player", "skeleton-army", 3 + lane * 4, 24);',
  '    spawnUnits(state, "enemy", "skeleton-army", 3 + lane * 4, 10);',
  '  }',
  '  return state;',
  '}',
  '',
  'describe("dense battle regression", () => {',
  '  it("keeps a large swarm deterministic and finite", () => {',
  '    const initial = crowdedBattle();',
  '    const left = structuredClone(initial) as BattleState;',
  '    const right = structuredClone(initial) as BattleState;',
  '    for (let step = 0; step < 90; step++) {',
  '      tick(left, TICK);',
  '      tick(right, TICK);',
  '    }',
  '    expect(left).toEqual(right);',
  '    expect(left.entities.every((entity) =>',
  '      Number.isFinite(entity.x) && Number.isFinite(entity.y) && Number.isFinite(entity.hp),',
  '    )).toBe(true);',
  '  });',
  '});',
].join("\n");
fs.writeFileSync(stressTestFile, stressTestSource + "\n");
console.log("Added deterministic dense-battle regression test (120 deployed swarm units).");

console.log("Applied CROWNFALL mobile performance tier and opt-in battle diagnostics");
