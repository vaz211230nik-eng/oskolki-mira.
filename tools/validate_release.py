from pathlib import Path
import re
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
required = [
    "icon.svg",
    "assets/textures/grass_mottled.svg",
    "assets/textures/wood_planks.svg",
    "assets/textures/stone_blocks.svg",
    "assets/textures/roof_tiles.svg",
    "assets/textures/plaster_stucco.svg",
    "assets/textures/iron_forged.svg",
    "assets/textures/market_canvas.svg",
    "assets/textures/sand_silt.svg",
    "assets/textures/cliff_layers.svg",
]
for relative in required:
    path = ROOT / relative
    if not path.is_file() or path.stat().st_size < 200:
        raise SystemExit(f"Missing or incomplete visual asset: {relative}")
    try:
        ET.parse(path)
    except ET.ParseError as exc:
        raise SystemExit(f"Invalid SVG {relative}: {exc}")

project = (ROOT / "project.godot").read_text(encoding="utf-8")
preset = (ROOT / "export_presets.cfg").read_text(encoding="utf-8")
main = (ROOT / "Main.gd").read_text(encoding="utf-8")
systems = (ROOT / "UnrealSystems.gd").read_text(encoding="utf-8")
workflow = (ROOT / ".github/workflows/build-android.yml").read_text(encoding="utf-8")

checks = {
    "project version": 'config/version="1.2.0"' in project,
    "project icon": 'config/icon="res://icon.svg"' in project,
    "Android version name": 'version/name="1.2.0"' in preset,
    "Android version code": 'version/code=7' in preset,
    "Main version": 'GAME_VERSION := "1.2.0"' in main,
    "purchasable territories": all(x in systems for x in ('"east":', '"quiet":', '"north":', "func _buy_territory")),
    "new buildings": all(x in systems for x in ('"herbal_garden":', '"observatory":', '"shipyard":')),
    "touch scrolling": "catalog_scroll.scroll_vertical" in systems and "func is_catalog_open()" in systems,
    "extended expedition": '"far_isles"' in main,
    "territory save migration": all(x in main for x in ("territory_east_owned", "territory_quiet_owned", "territory_north_owned")),
    "APK artifact name": "OskolkiMira-1.2.0-Android" in workflow,
    "three-tier building upgrades": all(x in systems for x in ("func _populate_upgrades_catalog", "func _upgrade_building", "func _apply_building_production_stats")),
    "upgrade persistence": '"upgrade_level": clampi' in systems and 'entry.get("upgrade_level", 1)' in systems,
    "upgrade catalog tab": '"УЛУЧШЕНИЯ", "key": "Улучшения"' in systems,
    "legacy saves default to level one": 'entry.get("upgrade_level", 1)' in systems,
    "non-producing lighthouse excluded": 'kind == "lighthouse"' in systems and "or kind == \"lighthouse\"" in systems,


}
checks.update({
    "graphics profiles and texture controls": all(x in main for x in ("func _apply_graphics_settings", "graphics_quality", "texture_quality", "scaling_3d_scale")),
    "video settings persistence": all(x in main for x in ('cfg.set_value("video","graphics_quality",graphics_quality)', 'cfg.set_value("video","texture_quality",texture_quality)')),
    "water mesh quality scaling": "water_mesh.subdivide_width = subdivisions" in main,
    "terrain tile draw-call reduction": 'for x in range(-19, 20, 4)' not in main,
    "throttled visual and production ticks": "production_tick_accumulator >= 0.10" in systems and "visual_tick_accumulator >= 0.05" in systems,
    "low-poly resource models preserve gameplay nodes": all(x in main for x in ('graphics_quality != "low"', 'if graphics_quality == "low" or not _add_nature_asset_to_parent')),
    "texture filter applies to tracked materials": "func _new_graphics_material()" in main and "for material in graphics_materials" in main,
    "no unsafe mesh surface queries": "get_surface_count()" not in main,
    "global shadow profiles avoid per-mesh overrides": ".cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF" not in main and ".cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF" not in systems,
})
failed = [name for name, ok in checks.items() if not ok]
for name, ok in checks.items():
    print(("PASS" if ok else "FAIL") + "  " + name)
if failed:
    raise SystemExit("Release validation failed: " + ", ".join(failed))
print(f"Validated {len(required)} SVG assets and {len(checks)} release checks.")
