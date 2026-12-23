#!/usr/bin/env python3
"""Fast repository preflight for the Unreal prototype (not a substitute for UBT)."""
import json
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
errors = []
required = [
    "OskolkiMira.uproject",
    "Config/DefaultEngine.ini",
    "Source/OskolkiMira/OskolkiMira.Build.cs",
    "Source/OskolkiMira.Target.cs",
    "Source/OskolkiMiraEditor.Target.cs",
    "Scripts/CreatePrototypeMap.py",
]
for item in required:
    if not (ROOT / item).is_file():
        errors.append(f"Missing required file: {item}")

try:
    project = json.loads((ROOT / "OskolkiMira.uproject").read_text(encoding="utf-8"))
    modules = {m.get("Name") for m in project.get("Modules", [])}
    if "OskolkiMira" not in modules:
        errors.append("uproject does not declare OskolkiMira module")
except Exception as exc:
    errors.append(f"Invalid .uproject JSON: {exc}")

source_root = ROOT / "Source/OskolkiMira"
for header in source_root.rglob("*.h"):
    text = header.read_text(encoding="utf-8")
    generated_lines = [line for line in text.splitlines() if line.startswith("#include ") and line.endswith(".generated.h\"")]
    match = generated_lines[0] if generated_lines else None
    if not match:
        errors.append(f"Missing generated header include: {header.relative_to(ROOT)}")
    elif text.find(match) < text.rfind("#include"):
        errors.append(f"Generated header include is not the final include: {header.relative_to(ROOT)}")

for cpp in source_root.rglob("*.cpp"):
    text = cpp.read_text(encoding="utf-8")
    # Catch common accidental truncation and gross delimiter imbalance.
    if text.count("{") != text.count("}"):
        errors.append(f"Unbalanced braces: {cpp.relative_to(ROOT)}")
    if text.count("(") != text.count(")"):
        errors.append(f"Unbalanced parentheses: {cpp.relative_to(ROOT)}")

map_script = ROOT / "Scripts/CreatePrototypeMap.py"
if map_script.exists():
    try:
        compile(map_script.read_text(encoding="utf-8"), str(map_script), "exec")
    except SyntaxError as exc:
        errors.append(f"Invalid editor Python script: {exc}")

engine_ini = (ROOT / "Config/DefaultEngine.ini").read_text(encoding="utf-8")
for setting in ("GlobalDefaultGameMode", "GameDefaultMap", "PackageName"):
    if setting not in engine_ini:
        errors.append(f"Missing engine setting: {setting}")

if errors:
    print("UNREAL PREFLIGHT: FAILED")
    for error in errors:
        print(f" - {error}")
    sys.exit(1)

print("UNREAL PREFLIGHT: PASSED")
print("Project JSON, required files, generated-header placement, source delimiters,")
print("editor Python syntax and key engine settings look structurally valid.")
print("NOTE: UnrealBuildTool/UHT compilation and Android packaging are not run here.")
