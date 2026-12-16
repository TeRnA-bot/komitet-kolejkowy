class_name MinigameBase
extends Control
## Wspólna baza techniczna wszystkich minigier v0.7 („Głębia Rozgrywki”).
## Wspólne są WYŁĄCZNIE: uruchomienie, kontekst misji/trudności, opcja pomijania krótkiego tutoriala,
## 4-stopniowy ustrukturyzowany wynik (PERFECT, SUCCESS, PARTIAL, FAIL), zapis konsekwencji w GameState
## oraz powrót na mapę osiedla. Każda minigra posiada własną scenę, mechanikę, oprawę i sterowanie.

enum OutcomeTier { PERFECT, SUCCESS, PARTIAL, FAIL }

signal minigame_finished(result: Dictionary)

var minigame_id: StringName = &"generic"
var minigame_title: String = "Minigra"
var mission: MissionData = null
var assigned_members: Array[StringName] = []
var difficulty: int = 1 # 0=Łatwy, 1=Normalny, 2=Trudny
var elapsed_time: float = 0.0
var finished: bool = false
var final_result: Dictionary = {}
var _attempt_registered: bool = false

var _tutorial_box: PanelContainer = null
var _result_box: PanelContainer = null


func init_minigame(mg_id: StringName, title: String) -> void:
	minigame_id = mg_id
	minigame_title = title
	mission = GameState.active_mission
	if mission != null:
		assigned_members = GameState.missions.get_assigned(mission.id)
	else:
		assigned_members = []
	difficulty = GameState.get_minigame_difficulty() if GameState.has_method("get_minigame_difficulty") else 1
	if GameState.campaign_mode and GameState.campaign.day_number >= 5:
		difficulty = mini(2, difficulty + 1)
	elapsed_time = 0.0
	finished = false
	final_result = {}
	if GameState != null and GameState.campaign_mode and GameState.has_method("register_minigame_attempt_start"):
		GameState.register_minigame_attempt_start(mg_id)
		_attempt_registered = true


func _exit_tree() -> void:
	# Wyjście lub przerwanie minigry bez wyniku również zużywa dzienną próbę (Etap 3 / 4.2)!
	if _attempt_registered and not finished and GameState != null and GameState.has_method("mark_minigame_abandoned"):
		GameState.mark_minigame_abandoned(minigame_id)


func has_member(member_id: StringName) -> bool:
	return assigned_members.has(member_id)


func should_show_tutorial() -> bool:
	if GameState != null and GameState.has_method("is_tutorial_seen"):
		return not GameState.is_tutorial_seen(minigame_id)
	return true


func mark_tutorial_seen() -> void:
	if GameState != null and GameState.has_method("mark_tutorial_seen"):
		GameState.mark_tutorial_seen(minigame_id)


static func tier_label(tier: OutcomeTier) -> String:
	match tier:
		OutcomeTier.PERFECT: return "SUKCES PERFEKCYJNY"
		OutcomeTier.SUCCESS: return "SUKCES"
		OutcomeTier.PARTIAL: return "SUKCES CZĘŚCIOWY"
		_: return "PORAŻKA"


static func tier_color(tier: OutcomeTier) -> Color:
	match tier:
		OutcomeTier.PERFECT: return Color("8fe885")
		OutcomeTier.SUCCESS: return Palette.PATIENCE_HIGH
		OutcomeTier.PARTIAL: return Palette.AMBER_LAMP
		_: return Color("eb8078")


func build_tutorial_banner(parent: Control, instructions: String, y_pos: float = 34.0) -> PanelContainer:
	if not should_show_tutorial():
		return null
	var p := PanelContainer.new()
	p.position = Vector2(22, y_pos)
	p.size = Vector2(596, 32)
	p.z_index = 20
	p.add_theme_stylebox_override("panel", ThemeBuilder.make_paper_card())
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	p.add_child(hb)
	var lbl := Label.new()
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 7)
	lbl.add_theme_color_override("font_color", Palette.INK_TEXT)
	lbl.text = "INSTRUKCJA: " + instructions
	hb.add_child(lbl)
	var btn := Button.new()
	btn.add_theme_font_size_override("font_size", 7)
	btn.text = "Rozumiem (pomiń)"
	btn.pressed.connect(func() -> void:
		mark_tutorial_seen()
		p.visible = false
	)
	hb.add_child(btn)
	parent.add_child(p)
	_tutorial_box = p
	return p


## Finalizuje minigrę, aplikuje konsekwencje do GameState i wyświetla zunifikowany raport końcowy.
func complete_minigame(
	tier: OutcomeTier,
	score: int,
	summary_text: String,
	extra_effects: Dictionary = {},
	resources_spent: Dictionary = {},
	skills_used: Array[String] = []
) -> Dictionary:
	if finished:
		return final_result
	finished = true
	mark_tutorial_seen()

	var is_victory := (tier != OutcomeTier.FAIL)
	var effects := extra_effects.duplicate(true)
	effects["outcome_tier"] = int(tier)
	effects["outcome_label"] = tier_label(tier)
	effects["score"] = score
	effects["elapsed_time"] = snappedf(elapsed_time, 0.1)
	effects["resources_spent"] = resources_spent
	effects["skills_used"] = skills_used

	var members_str: Array[String] = []
	for m in assigned_members:
		members_str.append(String(m))

	final_result = {
		"minigame_id": String(minigame_id),
		"title": minigame_title,
		"tier": int(tier),
		"tier_label": tier_label(tier),
		"success": is_victory,
		"score": score,
		"elapsed_time": snappedf(elapsed_time, 0.1),
		"resources_spent": resources_spent,
		"assigned_members": members_str,
		"skills_used": skills_used,
		"goals_achieved": [tier_label(tier)],
		"summary": summary_text,
		"effects": effects,
	}

	if GameState.active_mission != null:
		GameState.complete_active_mission(is_victory, summary_text, effects)
		if GameState.has_method("record_minigame_result"):
			GameState.record_minigame_result(final_result)
	else:
		# Tryb wolnej minigry wywołanej bezpośrednio z lokacji na mapie!
		GameState.apply_standalone_minigame_result(final_result)

	# Wspólny system tematycznych nagród i wpisów Kroniki Komitetu (Etap 2 + Kronika, zero dublowania!)
	var claimed_reward: Dictionary = {}
	if GameState != null and GameState.has_method("process_minigame_reward_and_chronicle"):
		claimed_reward = GameState.process_minigame_reward_and_chronicle(final_result)
	final_result["reward"] = claimed_reward

	if AudioManager != null:
		AudioManager.play_stamp()
	minigame_finished.emit(final_result)
	_show_unified_result_overlay(tier, score, summary_text, skills_used, claimed_reward)
	return final_result


func _show_unified_result_overlay(tier: OutcomeTier, score: int, summary_text: String, skills_used: Array[String], reward: Dictionary = {}) -> void:
	if is_instance_valid(_tutorial_box):
		_tutorial_box.visible = false
	if is_instance_valid(_result_box):
		_result_box.queue_free()
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.05, 0.06, 0.07, 0.76)
	bg.z_index = 40
	add_child(bg)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.add_child(cc)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(492, 224)
	panel.add_theme_stylebox_override("panel", ThemeBuilder.make_metal_panel(Palette.UI_PANEL))
	cc.add_child(panel)
	_result_box = panel

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)

	var hdr := Label.new()
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 10)
	hdr.add_theme_color_override("font_color", tier_color(tier))
	hdr.text = "%s — %s" % [minigame_title.to_upper(), tier_label(tier)]
	vb.add_child(hdr)

	var meta := Label.new()
	meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meta.add_theme_font_size_override("font_size", 7)
	meta.add_theme_color_override("font_color", Palette.AMBER_LAMP)
	var sk := ", ".join(skills_used) if not skills_used.is_empty() else "standardowe"
	meta.text = "Wynik: %d pkt  ·  Czas: %.1f s  ·  Umiejętności: %s" % [score, elapsed_time, sk]
	vb.add_child(meta)

	var body := Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 8)
	body.text = summary_text
	vb.add_child(body)

	# Sekcja DODATKOWA NAGRODA z ikoną i krótką animacją (Etap 2 / 3.4!)
	if bool(reward.get("claimed", false)):
		var rcard := PanelContainer.new()
		rcard.add_theme_stylebox_override("panel", ThemeBuilder.make_stamp_button(Color("273c26"), Palette.AMBER_LAMP))
		vb.add_child(rcard)
		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 8)
		rcard.add_child(rh)
		var ipath := String(reward.get("icon", ""))
		if ipath != "" and ResourceLoader.exists(ipath):
			var icon := TextureRect.new()
			icon.custom_minimum_size = Vector2(30, 30)
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			icon.texture = load(ipath) as Texture2D
			rh.add_child(icon)
		var rv := VBoxContainer.new()
		rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rv.add_theme_constant_override("separation", 2)
		rh.add_child(rv)
		var rtitle := Label.new()
		rtitle.add_theme_font_size_override("font_size", 8)
		rtitle.add_theme_color_override("font_color", Palette.AMBER_LAMP)
		rtitle.text = "★ DODATKOWA NAGRODA: %s" % String(reward.get("name", ""))
		rv.add_child(rtitle)
		var rdesc := Label.new()
		rdesc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rdesc.add_theme_font_size_override("font_size", 7)
		rdesc.add_theme_color_override("font_color", Palette.CREAM)
		var extra_p := String(reward.get("perfect_extra", ""))
		rdesc.text = String(reward.get("description", "")) + (("\n" + extra_p) if extra_p != "" else "")
		rv.add_child(rdesc)
		# Krótka animacja pojawienia się nagrody
		rcard.modulate.a = 0.25
		var tw := create_tween()
		tw.tween_property(rcard, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	elif String(reward.get("partial_note", "")) != "":
		var pnote := Label.new()
		pnote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pnote.add_theme_font_size_override("font_size", 7)
		pnote.add_theme_color_override("font_color", Color("d4c48a"))
		pnote.text = String(reward["partial_note"])
		vb.add_child(pnote)

	var btn := Button.new()
	btn.add_theme_font_size_override("font_size", 8)
	btn.text = "WRÓĆ NA MAPĘ OSIEDLA →"
	btn.add_theme_stylebox_override("normal", ThemeBuilder.make_stamp_button(Palette.OLIVE_DARK, Palette.PATIENCE_HIGH))
	btn.pressed.connect(func() -> void:
		if GameManager != null:
			GameManager.go_to_neighborhood_hub()
	)
	vb.add_child(btn)
