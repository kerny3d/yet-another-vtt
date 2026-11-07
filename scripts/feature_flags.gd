class_name FeatureFlags
## Switches for work that ships in the code but is not ready to be used yet.
##
## A flag is a project setting under "vtt/features/", off unless set to true -
## including when it is missing altogether. Turn one on:
##   - in the editor: Project > Project Settings, "Advanced Settings", vtt;
##   - in an exported build, without rebuilding: put a file named override.cfg
##     next to the executable containing
##         [vtt]
##         features/map_forge=true
##
## tests/test_feature_flags.gd checks that the shipped project keeps them off.

## Map Forge (feature 018): drawing top-down maps procedurally. Work in
## progress - the tool works, but its documents cannot be saved yet.
const MAP_FORGE := "vtt/features/map_forge"

static func is_enabled(flag: String) -> bool:
	return bool(ProjectSettings.get_setting(flag, false))

static func map_forge() -> bool:
	return is_enabled(MAP_FORGE)
