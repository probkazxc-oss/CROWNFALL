#!/usr/bin/env python3
"""Prepare the pinned Unity project for offline-first CROWNFALL builds."""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path

if len(sys.argv) != 2:
    raise SystemExit("Usage: prepare_unity_project.py <UnityProject>")

root = Path(sys.argv[1]).resolve()
manifest_path = root / "Packages" / "manifest.json"
settings_path = root / "ProjectSettings" / "UnityConnectSettings.asset"
assets_path = root / "Assets"

for required in (manifest_path, settings_path, assets_path):
    if not required.exists():
        raise SystemExit(f"Required Unity project path is missing: {required}")

# These editor/service SDKs are not used by the inspected gameplay code.
# Removing them prevents accidental ad, analytics, purchasing or cloud-service
# dependencies from being carried into the offline-first Android player.
unused_service_packages = {
    "com.unity.ads",
    "com.unity.analytics",
    "com.unity.purchasing",
    "com.unity.collab-proxy",
    "com.unity.multiplayer.center",
}

service_api_pattern = re.compile(
    r"UnityEngine\.(Purchasing|Advertisements|Analytics)"
    r"|Unity\.Services\.(Analytics|Core|Authentication)"
    r"|Advertisement\.Initialize"
    r"|AnalyticsService\.Instance"
    r"|UnityServices\.InitializeAsync"
)

references = []
for source_file in assets_path.rglob("*.cs"):
    try:
        source = source_file.read_text(encoding="utf-8-sig")
    except UnicodeDecodeError as error:
        raise SystemExit(f"Could not read C# source {source_file}: {error}")
    for line_number, line in enumerate(source.splitlines(), start=1):
        if service_api_pattern.search(line):
            references.append(f"{source_file.relative_to(root)}:{line_number}: {line.strip()}")

if references:
    raise SystemExit(
        "An unused service SDK appears to be referenced by gameplay code. "
        "Review before removing packages:\n" + "\n".join(references)
    )

try:
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
except (OSError, json.JSONDecodeError) as error:
    raise SystemExit(f"Could not parse Unity package manifest: {error}")

dependencies = manifest.get("dependencies")
if not isinstance(dependencies, dict):
    raise SystemExit("Unity package manifest has no valid dependencies object.")

ngo_version = dependencies.get("com.unity.netcode.gameobjects")
if ngo_version != "2.4.3":
    raise SystemExit(
        "Unexpected Netcode for GameObjects version. "
        f"Expected 2.4.3, found {ngo_version!r}."
    )

removed = []
for package_name in sorted(unused_service_packages):
    if package_name in dependencies:
        del dependencies[package_name]
        removed.append(package_name)

manifest_path.write_text(
    json.dumps(manifest, indent=2, ensure_ascii=False) + "\n",
    encoding="utf-8",
)

settings = settings_path.read_text(encoding="utf-8-sig")
# Disable the top-level Unity Connect switch and every enabled service flag.
settings = re.sub(
    r"^(\s*m_Enabled:\s*)1\s*$",
    r"\g<1>0",
    settings,
    flags=re.MULTILINE,
)
settings = re.sub(
    r"^(\s*m_InitializeOnStartup:\s*)1\s*$",
    r"\g<1>0",
    settings,
    flags=re.MULTILINE,
)

if re.search(r"^\s*m_Enabled:\s*1\s*$", settings, flags=re.MULTILINE):
    raise SystemExit("Unity Connect still contains an enabled service flag.")
if re.search(r"^\s*m_InitializeOnStartup:\s*1\s*$", settings, flags=re.MULTILINE):
    raise SystemExit("A Unity service is still configured to initialize on startup.")

settings_path.write_text(settings, encoding="utf-8")

# Verify the local networking packages remain available after pruning.
final_manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
if final_manifest["dependencies"].get("com.unity.netcode.gameobjects") != "2.4.3":
    raise SystemExit("Netcode for GameObjects was unexpectedly removed.")
if any(name in final_manifest["dependencies"] for name in unused_service_packages):
    raise SystemExit("One or more unwanted service packages remain in the manifest.")

print("Offline-first Unity preparation passed.")
print("Removed unused service/editor packages: " + (", ".join(removed) if removed else "none"))
print("Netcode for GameObjects 2.4.3 remains installed.")
print("Unity Connect, Ads, Analytics, Purchasing and service auto-initialization are disabled.")
