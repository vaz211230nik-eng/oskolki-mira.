import unreal

MAP_PACKAGE = "/Game/Maps/IslandPrototype"

# Create the folder if this is a fresh checkout.
if not unreal.EditorAssetLibrary.does_directory_exist("/Game/Maps"):
    unreal.EditorAssetLibrary.make_directory("/Game/Maps")

# Create a clean level. The C++ GameMode generates the archipelago at runtime.
unreal.EditorLevelLibrary.new_level(MAP_PACKAGE)
world = unreal.EditorLevelLibrary.get_editor_world()
if not world:
    raise RuntimeError("Could not create IslandPrototype world")

game_mode_class = unreal.load_class(None, "/Script/OskolkiMira.OMGameMode")
if not game_mode_class:
    raise RuntimeError("OMGameMode class was not found. Compile the OskolkiMira Editor target first.")

world.get_world_settings().set_editor_property("default_game_mode", game_mode_class)

player_start = unreal.EditorLevelLibrary.spawn_actor_from_class(
    unreal.PlayerStart,
    unreal.Vector(0.0, 0.0, 360.0),
    unreal.Rotator(0.0, 0.0, 0.0)
)
if not player_start:
    raise RuntimeError("Could not add PlayerStart")

if not unreal.EditorLevelLibrary.save_current_level():
    raise RuntimeError("Could not save IslandPrototype")

unreal.log("Осколки мира: карта /Game/Maps/IslandPrototype создана и сохранена.")
