#!/usr/bin/env python3
"""Dependency-free static validation for the HAMO RACING Godot project."""
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
errors: list[str] = []
checks = 0


def check(condition: bool, message: str) -> None:
    global checks
    checks += 1
    if not condition:
        errors.append(message)


# Required project structure from the master specification.
required = [
    "project.godot", "export_presets.cfg", "scenes/main_menu/main.tscn",
    "scenes/racing/race.tscn", "scenes/world/world.tscn", "scenes/garage/garage.tscn",
    "scenes/vehicles/car.tscn", "scripts/vehicle/car_controller.gd",
    "scripts/ai/ai_driver.gd", "scripts/racing/race_session.gd",
    "scripts/core/game_state.gd", "scripts/systems/save_system.gd",
    "scripts/systems/replay_system.gd", "scripts/world/world_manager.gd",
    "scripts/ui/hud.gd", "scripts/ui/garage.gd", "tests/test_runner.gd",
]
for name in required:
    check((ROOT / name).is_file(), f"Missing required file: {name}")

cars = sorted((ROOT / "resources/cars").glob("*.tres"))
tracks = sorted((ROOT / "resources/tracks").glob("*.tres"))
upgrades = sorted((ROOT / "resources/upgrades").glob("*.tres"))
check(len(cars) == 10, f"Expected 10 cars, found {len(cars)}")
check(len(tracks) == 4, f"Expected 4 tracks, found {len(tracks)}")
check(len(upgrades) == 7, f"Expected 7 upgrades, found {len(upgrades)}")

# Verify all literal res:// references in source/resource/scene files.
ref_pattern = re.compile(r"""res://([^\s\"'\]\)]+)""")
for path in ROOT.rglob("*"):
    if path.suffix not in {".gd", ".tscn", ".tres", ".godot", ".cfg"}:
        continue
    text = path.read_text(encoding="utf-8", errors="replace")
    for ref in ref_pattern.findall(text):
        clean = ref.split(":")[0]
        if not (ROOT / clean).exists():
            errors.append(f"{path.relative_to(ROOT)} references missing res://{clean}")
        checks += 1
    if path.suffix == ".gd":
        check("TODO" not in text and "FIXME" not in text, f"Unfinished marker in {path.relative_to(ROOT)}")
        check("http://" not in text and "https://" not in text, f"Network dependency in {path.relative_to(ROOT)}")

# Offline requirement: no HTTPRequest nodes or remote resources.
for path in ROOT.rglob("*.tscn"):
    text = path.read_text(encoding="utf-8", errors="replace")
    check("HTTPRequest" not in text, f"HTTPRequest found in {path.relative_to(ROOT)}")

project = (ROOT / "project.godot").read_text(encoding="utf-8")
check('run/main_scene="res://scenes/main_menu/main.tscn"' in project, "Main scene configured")
check("GameState=" in project and "SaveSystem=" in project, "Persistence autoloads configured")

print(f"HAMO RACING static validation: {checks} checks, {len(errors)} errors")
for error in errors:
    print("ERROR:", error)
sys.exit(1 if errors else 0)