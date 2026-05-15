class_name LoreSystem
extends Node

class LoreEntry:
	var entry_id: String
	var title: String
	var text: String
	var category: String  # region, faction, bestiary, item, history, religion
	var tags: Array = []
	var prerequisites: Array = []  # Other entry IDs required
	var discovered: bool = false
	var discovery_time: float = 0.0
	var discovery_location: String = ""
	var quest_related: String = ""
	var npc_source: String = ""

signal lore_discovered(entry_id: String, title: String, category: String)
signal lore_updated(entry_id: String)

var lore_entries: Dictionary = {}  # entry_id -> LoreEntry
var discovered_count: int = 0
var total_count: int = 0

func _ready() -> void:
	_register_lore()

func _register_lore() -> void:
	# Region lore
	_register_entry("region_everbright", "The Everbright Fields", 
		"The Everbright Fields are the heart of civilization in Aetherbound. Named for the eternal golden glow of the sun across its rolling hills, this region is home to Ironhart Town and serves as the starting point for many adventurers. Ancient stone circles dot the landscape, remnants of a civilization long past.",
		"region", ["everbright", "fields", "civilization"])
	
	_register_entry("region_verdant", "The Verdant Forest",
		"The Verdant Forest is an ancient, living woodland where the trees are said to whisper secrets to those who listen. Deep within its heart lies the Corrupted Grove, where a dark blight has begun to spread. The Forest Titan, a massive creature of bark and stone, protects the forest's deepest secrets.",
		"region", ["forest", "verdant", "titan", "corrupted"])
	
	_register_entry("region_desert", "The Scorched Desert",
		"The Scorched Desert was once a lush kingdom, until a great cataclysm turned it to sand and ash. Now, only ruins remain beneath the relentless sun. The Sand Wyrms that burrow through the dunes are said to be the guardians of ancient treasures buried beneath the sands.",
		"region", ["desert", "sand", "ruins", "scorched", "wyrm"])
	
	_register_entry("region_frostpeak", "The Frostpeak Mountains",
		"The Frostpeak Mountains pierce the sky with their jagged, ice-covered peaks. Few dare to cross the treacherous Frostpeak Pass, where blizzards can appear without warning and Frost Giants roam the high peaks. At the summit lies the Frozen Throne of the Ice Queen.",
		"region", ["frostpeak", "mountains", "frost", "giant", "ice"])
	
	_register_entry("region_swamp", "The Murkmire Swamp",
		"The Murkmire Swamp is a fetid, corrupted wetland where even the plants seem to hunger for flesh. A dark miasma hangs over the waters, and strange lights dance in the mist. The Swamp King rules these lands, a bloated monstrosity of rot and decay.",
		"region", ["swamp", "murkmire", "corrupted", "king"])
	
	_register_entry("region_ashlands", "The Ashlands",
		"The Ashlands are a volcanic wasteland where the ground itself breathes fire. Rivers of molten rock carve through blackened stone, and the air is thick with suffocating smoke. Fire Elementals dance among the flames, and ancient dwarven forges lie buried beneath the ash.",
		"region", ["ashlands", "volcanic", "fire", "elemental"])
	
	# Faction lore
	_register_entry("faction_lightbringers", "The Lightbringers",
		"The Lightbringers are an ancient order dedicated to protecting Aetherbound from darkness. They wield holy magic and are sworn to destroy undead and corrupted creatures. Their headquarters is the Great Cathedral in Ironhart Town.",
		"faction", ["lightbringers", "holy", "order", "protection"])
	
	_register_entry("faction_shadowborn", "The Shadowborn",
		"The Shadowborn are secretive assassins and mages who draw power from the void between worlds. While feared and mistrusted, they serve a vital purpose: hunting down threats that lurk in the darkness that even the Lightbringers cannot face.",
		"faction", ["shadowborn", "shadow", "assassin", "void"])
	
	_register_entry("faction_arcane", "The Arcane Order",
		"The Arcane Order is a conclave of the most powerful mages in Aetherbound. They study the fundamental forces of magic and safeguard dangerous knowledge. Their floating citadel, the Spire of Wonders, can be seen from any region on a clear night.",
		"faction", ["arcane", "order", "magic", "mages"])
	
	_register_entry("faction_wildhunters", "The Wildhunters",
		"The Wildhunters are rangers and druids who live in harmony with nature. They protect the wild places of Aetherbound and are said to be able to communicate with any creature. Their tree-city, Sylvan Refuge, is hidden deep in the Verdant Forest.",
		"faction", ["wildhunters", "nature", "rangers", "druids"])
	
	_register_entry("faction_ironclad", "The Ironclad",
		"The Ironclad are master工匠 and warriors who believe in strength through craft. They build the finest weapons, armor, and fortifications in all of Aetherbound. Their fortress-city, Ironforge, is carved into the mountainside of the Frostpeak range.",
		"faction", ["ironclad", "craft", "forge", "weapons"])
	
	# Bestiary
	_register_entry("bestiary_slime", "Slimes",
		"Slimes are amorphous creatures that inhabit damp areas. While generally harmless in small numbers, they can become dangerous when they gather in groups. They are known to drop slime gel, a useful alchemical ingredient.",
		"bestiary", ["slime", "slimes", "gel"])
	
	_register_entry("bestiary_goblin", "Goblins",
		"Goblins are small, cunning humanoids that travel in packs. They are opportunistic raiders who will attack travelers they perceive as weak. Goblins are known to collect shiny objects and can sometimes be found carrying small treasures.",
		"bestiary", ["goblin", "goblins", "raiders"])
	
	_register_entry("bestiary_wyrm", "Sand Wyrms",
		"Sand Wyrms are massive serpentine creatures that burrow through the desert. They are blind but sense vibrations through the sand. A Sand Wyrm's hide is highly valued for armor crafting, and its fangs are prized by alchemists.",
		"bestiary", ["wyrm", "sand", "serpent", "worm"])
	
	_register_entry("bestiary_titan", "Forest Titans",
		"Forest Titans are ancient beings of bark and stone that slumber within the oldest forests. When awakened, they are devastating forces of nature. Defeating a Forest Titan requires strategy, patience, and considerable firepower.",
		"bestiary", ["titan", "forest", "ancient", "bark"])
	
	_register_entry("bestiary_dragon", "Dragons",
		"Dragons are the most powerful creatures in Aetherbound. Each dragon is unique, with its own elemental affinity and personality. Dragons are intelligent and may be parleyed with, though few are brave enough to try. Dragon scales are the ultimate crafting material.",
		"bestiary", ["dragon", "dragons", "scales", "elemental"])
	
	# Item lore
	_register_entry("item_ancient_tablet", "Ancient Tablets",
		"Ancient Tablets are relics from the civilization that preceded the current age. The writing on them has not been fully deciphered, but they are known to contain knowledge about the Great Cataclysm that reshaped the world.",
		"item", ["tablet", "ancient", "relic", "knowledge"])
	
	_register_entry("item_legendary_weapons", "Legendary Weapons",
		"Legendary weapons are artifacts of immense power, each with its own history and will. They choose their wielders and cannot be used by the unworthy. Only a handful of legendary weapons are known to exist, and their locations are closely guarded secrets.",
		"item", ["legendary", "weapons", "artifact", "power"])
	
	# History lore
	_register_entry("history_cataclysm", "The Great Cataclysm",
		"A thousand years ago, a catastrophic event known as the Great Cataclysm reshaped the world. The sky burned, the earth split, and entire kingdoms were swallowed by the sea. The cause remains unknown, but some believe it was the result of a failed magical experiment by the ancient civilization.",
		"history", ["cataclysm", "ancient", "civilization", "disaster"])

func _register_entry(entry_id: String, title: String, text: String, category: String, tags: Array = []) -> void:
	var entry = LoreEntry.new()
	entry.entry_id = entry_id
	entry.title = title
	entry.text = text
	entry.category = category
	entry.tags = tags
	lore_entries[entry_id] = entry
	total_count += 1

func discover_entry(entry_id: String, location: String = "", npc_source: String = "") -> bool:
	var entry = lore_entries.get(entry_id)
	if not entry or entry.discovered:
		return false
	
	# Check prerequisites
	for prereq in entry.prerequisites:
		var prereq_entry = lore_entries.get(prereq)
		if not prereq_entry or not prereq_entry.discovered:
			return false
	
	entry.discovered = true
	entry.discovery_time = Time.get_ticks_msec() / 1000.0
	entry.discovery_location = location
	entry.npc_source = npc_source
	discovered_count += 1
	
	lore_discovered.emit(entry_id, entry.title, entry.category)
	return true

func discover_entry_by_tag(tag: String, location: String = "") -> bool:
	for eid in lore_entries:
		if not lore_entries[eid].discovered and tag in lore_entries[eid].tags:
			return discover_entry(eid, location)
	return false

func discover_entry_by_category(category: String, location: String = "") -> bool:
	for eid in lore_entries:
		if not lore_entries[eid].discovered and lore_entries[eid].category == category:
			return discover_entry(eid, location)
	return false

func get_entry(entry_id: String) -> LoreEntry:
	return lore_entries.get(entry_id)

func get_discovered_entries() -> Array:
	var entries = []
	for eid in lore_entries:
		if lore_entries[eid].discovered:
			entries.append(lore_entries[eid])
	return entries

func get_undiscovered_entries() -> Array:
	var entries = []
	for eid in lore_entries:
		if not lore_entries[eid].discovered:
			entries.append(lore_entries[eid])
	return entries

func get_entries_by_category(category: String) -> Array:
	var entries = []
	for eid in lore_entries:
		if lore_entries[eid].category == category:
			entries.append(lore_entries[eid])
	return entries

func get_entries_by_tag(tag: String) -> Array:
	var entries = []
	for eid in lore_entries:
		if tag in lore_entries[eid].tags:
			entries.append(lore_entries[eid])
	return entries

func is_discovered(entry_id: String) -> bool:
	var entry = lore_entries.get(entry_id)
	return entry.discovered if entry else false

func get_discovery_percentage() -> float:
	if total_count == 0:
		return 0.0
	return float(discovered_count) / float(total_count) * 100.0

func get_progress() -> Dictionary:
	return {
		discovered = discovered_count,
		total = total_count,
		percentage = get_discovery_percentage()
	}

func save() -> Dictionary:
	var data = {
		entries = {}
	}
	for eid in lore_entries:
		var entry = lore_entries[eid]
		data.entries[eid] = {
			discovered = entry.discovered,
			time = entry.discovery_time,
			location = entry.discovery_location,
			source = entry.npc_source
		}
	return data

func load_data(data: Dictionary) -> void:
	discovered_count = 0
	for eid in data.get("entries", {}):
		var entry = lore_entries.get(eid)
		if entry:
			var entry_data = data.entries[eid]
			entry.discovered = entry_data.get("discovered", false)
			entry.discovery_time = entry_data.get("time", 0.0)
			entry.discovery_location = entry_data.get("location", "")
			entry.npc_source = entry_data.get("source", "")
			if entry.discovered:
				discovered_count += 1
