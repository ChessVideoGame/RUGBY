class_name RosterData
extends RefCounted

## Original fictional roster. Female and male athletes only — no real-world names.

const POSITIONS := [
	"Loosehead Prop", "Hooker", "Tighthead Prop", "Lock", "Lock",
	"Blindside Flanker", "Openside Flanker", "Number 8",
	"Scrum-Half", "Fly-Half", "Left Wing", "Inside Centre",
	"Outside Centre", "Right Wing", "Fullback",
]

const ROLE_BY_JERSEY := {
	1: "Forwards", 2: "Forwards", 3: "Forwards", 4: "Forwards", 5: "Forwards",
	6: "Forwards", 7: "Forwards", 8: "Forwards",
	9: "Scrum-Half", 10: "Fly-Half", 11: "Wingers", 12: "Centers",
	13: "Centers", 14: "Wingers", 15: "Fullback",
}

const FORBIDDEN_TERMS := [
	"Olympic", "NFL", "UFC", "Octagon", "Six Nations", "Rugby World Cup",
	"All Blacks", "Springboks", "World Rugby", "Premiership Rugby",
	"Super Rugby", "Heineken", "Champions Cup",
	"AiBlockchain", "Silver Curve Games", "VideoGamesLoveYou",
	"Rugby Rivals", "RUGBY RIVALS",
]

const TOURNAMENTS := ["Continental Cup", "Southern Championship", "Harbor Shield"]

const OPPONENT_CLUBS := [
	"Harbor Hawks", "Ironwood United", "Coastal Comets", "Red Mesa RFC", "Northbridge Athletic",
]


static func female_pool() -> Array:
	return [
		_p("Nia Calder", "female", 1, 62, 90, 68, 42, "Iron Bind", 0),
		_p("Priya Sen", "female", 2, 70, 84, 78, 48, "Iron Bind", 1),
		_p("Amara Holt", "female", 3, 60, 92, 66, 40, "Iron Bind", 2),
		_p("Keira Voss", "female", 4, 68, 86, 70, 44, "High Ball", 3),
		_p("Sable Quinn", "female", 5, 67, 85, 71, 43, "High Ball", 0),
		_p("Liora Penn", "female", 6, 76, 82, 74, 50, "Low Tackle", 1),
		_p("Tamsin Reed", "female", 7, 80, 78, 76, 52, "Low Tackle", 2),
		_p("Mara Okoye", "female", 8, 78, 88, 75, 55, "Iron Bind", 3),
		_p("Sera Lind", "female", 9, 84, 64, 90, 62, "Quick Hands", 0),
		_p("Elin Varga", "female", 10, 82, 66, 88, 86, "Booming Boot", 1),
		_p("Juno Hale", "female", 11, 94, 60, 80, 58, "Finishing", 2),
		_p("Rhea Solis", "female", 12, 83, 74, 84, 64, "Finishing", 3),
		_p("Cassia Brook", "female", 13, 86, 72, 85, 60, "Finishing", 0),
		_p("Imani Cole", "female", 14, 95, 58, 81, 56, "Finishing", 1),
		_p("Vera Dunne", "female", 15, 88, 68, 86, 80, "Booming Boot", 2),
		_p("Hana Briggs", "female", 8, 77, 83, 73, 50, "Iron Bind", 3),
		_p("Noor Ellison", "female", 10, 81, 65, 87, 84, "Booming Boot", 0),
		_p("Pia Morel", "female", 9, 85, 62, 91, 60, "Quick Hands", 1),
	]


static func male_pool() -> Array:
	return [
		_p("Joren Hale", "male", 1, 60, 93, 66, 40, "Iron Bind", 0),
		_p("Tomas Ried", "male", 2, 69, 86, 77, 46, "Iron Bind", 1),
		_p("Bram Okada", "male", 3, 58, 94, 64, 38, "Iron Bind", 2),
		_p("Lucan Pryce", "male", 4, 66, 88, 69, 42, "High Ball", 3),
		_p("Dario Finch", "male", 5, 65, 87, 70, 41, "High Ball", 0),
		_p("Sten Marlow", "male", 6, 75, 84, 73, 48, "Low Tackle", 1),
		_p("Kian Drost", "male", 7, 79, 80, 75, 50, "Low Tackle", 2),
		_p("Otto Venn", "male", 8, 76, 90, 74, 54, "Iron Bind", 3),
		_p("Piers Lang", "male", 9, 83, 66, 89, 60, "Quick Hands", 0),
		_p("Callum Wynn", "male", 10, 81, 68, 87, 88, "Booming Boot", 1),
		_p("Rafe Solano", "male", 11, 93, 62, 79, 57, "Finishing", 2),
		_p("Evren Cho", "male", 12, 82, 76, 83, 63, "Finishing", 3),
		_p("Miles Calder", "male", 13, 85, 74, 84, 59, "Finishing", 0),
		_p("Nico Hart", "male", 14, 94, 60, 80, 55, "Finishing", 1),
		_p("Aren Voss", "male", 15, 87, 70, 85, 82, "Booming Boot", 2),
		_p("Gideon Shaw", "male", 8, 75, 86, 72, 49, "Iron Bind", 3),
		_p("Leif Navarro", "male", 10, 80, 67, 86, 85, "Booming Boot", 0),
		_p("Omar Feld", "male", 9, 84, 64, 90, 61, "Quick Hands", 1),
	]


static func _p(player_name: String, gender: String, jersey: int, speed: int, strength: int, handling: int, kicking: int, ability: String, variant: int) -> Dictionary:
	return {
		"name": player_name,
		"gender": gender,
		"jersey": jersey,
		"position": POSITIONS[jersey - 1] if jersey <= 15 else POSITIONS[0],
		"role": ROLE_BY_JERSEY.get(jersey, "Forwards"),
		"speed": speed,
		"strength": strength,
		"handling": handling,
		"kicking": kicking,
		"ability": ability,
		"variant": variant,
	}


static func build_squad(mode: String) -> Array:
	var squad: Array = []
	var women := female_pool()
	var men := male_pool()
	var normalized := mode.to_lower()
	if normalized.begins_with("women"):
		for i in 15:
			squad.append(_with_jersey(women[i], i + 1))
	elif normalized.begins_with("men"):
		for i in 15:
			squad.append(_with_jersey(men[i], i + 1))
	else:
		# Mixed: alternate so both genders appear in pack and backline.
		for i in 15:
			var src: Dictionary = women[i] if i % 2 == 0 else men[i]
			squad.append(_with_jersey(src, i + 1))
	return squad


static func _with_jersey(src: Dictionary, jersey: int) -> Dictionary:
	var copy := src.duplicate(true)
	copy["jersey"] = jersey
	copy["position"] = POSITIONS[jersey - 1]
	copy["role"] = ROLE_BY_JERSEY[jersey]
	return copy


static func opponent_squad(mode: String, club_name: String) -> Array:
	var squad := build_squad(mode)
	# Keep fictional names; tag club for HUD only.
	for p in squad:
		p["club"] = club_name
	return squad


static func squad_has_gender(squad: Array, gender: String) -> bool:
	for p in squad:
		if str(p.get("gender", "")) == gender:
			return true
	return false


static func all_game_strings() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	out.append_array(TOURNAMENTS)
	out.append_array(OPPONENT_CLUBS)
	out.append(Branding.DEFAULT_CLUB)
	out.append(Branding.APP_NAME)
	out.append("Continental Cup")
	out.append("Southern Championship")
	out.append("Women's")
	out.append("Men's")
	out.append("Mixed")
	out.append("Pod Attack")
	out.append("Wide Spread")
	out.append("Kick for Territory")
	out.append("Forward Drive")
	out.append("Clean Strike")
	out.append("Offline")
	out.append("No ads")
	for pool in [female_pool(), male_pool()]:
		for p in pool:
			out.append(str(p["name"]))
			out.append(str(p["position"]))
			out.append(str(p["ability"]))
			out.append(str(p["role"]))
	return out


static func find_forbidden_term(text: String) -> String:
	var lower := text.to_lower()
	for term in FORBIDDEN_TERMS:
		if lower.find(term.to_lower()) != -1:
			return term
	return ""


static func scan_strings_for_forbidden(strings: PackedStringArray) -> String:
	for s in strings:
		var hit := find_forbidden_term(s)
		if hit != "":
			return hit
	return ""
