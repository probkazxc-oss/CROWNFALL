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
  "  private syncProjectiles(state: BattleState, entityById: ReadonlyMap<number, BattleState[\\"entities\\"][number]>): void {",
  "projectile entity lookup map",
);

replaceOnce(
  "    this.syncProjectiles(state);",
  "    // Resolve entity targets once per frame instead of scanning the full entity array per unit/projectile.\\n    const entityById = new Map(state.entities.map((entity) => [entity.id, entity]));\\n    this.syncProjectiles(state, entityById);",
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
console.log("Applied CROWNFALL mobile performance tier to src/render3d/scene3d.ts");
