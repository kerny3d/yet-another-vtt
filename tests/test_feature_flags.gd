extends VttTestCase
## Feature flags: work that ships in the code but is not ready to be used.

func test_map_forge_ships_switched_off() -> void:
	# Guards against merging with the flag left on after trying the tool out.
	check(not FeatureFlags.map_forge(), "il Map Forge deve essere spento nel progetto distribuito")

func test_the_diagonal_rule_choice_ships_switched_off() -> void:
	check(not FeatureFlags.diagonal_rule_choice(), "la scelta della regola delle diagonali deve essere nascosta")

func test_a_flag_follows_its_project_setting() -> void:
	var before: Variant = ProjectSettings.get_setting(FeatureFlags.MAP_FORGE, false)
	ProjectSettings.set_setting(FeatureFlags.MAP_FORGE, true)
	check(FeatureFlags.map_forge(), "accendendo l'impostazione il Map Forge deve risultare attivo")
	ProjectSettings.set_setting(FeatureFlags.MAP_FORGE, before)
	check_eq(FeatureFlags.map_forge(), bool(before), "ripristinata l'impostazione, il flag deve tornare com'era")

func test_an_unknown_flag_is_off() -> void:
	check(not FeatureFlags.is_enabled("vtt/features/non_esiste"), "un flag mai definito deve valere spento")
