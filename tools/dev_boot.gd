# Purpose: developer check helper. game/main.gd adds it when the game is started with the user argument --autostart
# (done by tools/game_boot_check.tscn). It lets the real game session run, switches the player to third person, saves a
# picture and the frame cost per stage into res://tools/userdata/boot_<renderer>*, then quits. User argument
# --cmd=<chat line>;<chat line> types those lines into the chat first (commands included). Not part of exports.
# Dependencies: the running game (finds the player by its set_third_person method).
extends Node

const QuietTestScript = preload("res://game/quiet_test.gd")
const MaskModelDev = preload("res://game/mask_model.gd")
const Threat = preload("res://core/sea/threat_rules.gd")
const DeckWalkDev = preload("res://core/sea/deck_walk.gd")

const ShortcutSpots = preload("res://core/shortcut_spots.gd")
const GunGen = preload("res://core/gun_gen.gd")
const InventoryState = preload("res://core/inventory_state.gd")
const IsleWalker = preload("res://tools/isle_walker.gd")
const IsleRoutes = preload("res://core/sea/isle_routes.gd")

const OUT := "res://tools/userdata/"

var _ship_i := 0  # !ship use: which ship of the fleet the !ship steps act on
var _boss_id := "abbot_shellback"  # !boss pick: which super boss the !boss steps act on
var _lines := PackedStringArray()
var _counting := false  # !fight has hooked the ward's signal
var _listening := false  # !moves has hooked the special attacks' signal
var _used := PackedStringArray()  # "creature:move" for every special attack started since the last !moves
var _wards := [0, 0]  # blows the ward stopped: [held, just in time]
var _msaa := -1  # the 3D anti-aliasing the game had set before "!fx msaa off"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Engine.max_physics_steps_per_frame = 60  # a slow machine still walks at full speed during a scripted run
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var renderer := "forward_plus" if RenderingServer.get_rendering_device() != null else "compatibility"
	_lines.append("renderer=%s adapter=%s" % [renderer, RenderingServer.get_video_adapter_name()])
	for arg in OS.get_cmdline_user_args():  # tools/net_pair_check.tscn runs two copies: each names its own files
		if arg.begins_with("--boot-tag="):
			renderer = arg.get_slice("=", 1)
	_lines.append("the game was ready to play %d ms after the program started" % Time.get_ticks_msec())
	var screen: Variant = _find_with(get_tree().root, "run_chat").get("loading")
	while screen is Control and (screen as Control).visible:  # the first frames are drawn under the loading picture
		await get_tree().process_frame
	_lines.append("the loading picture was gone %d ms after the program started" % Time.get_ticks_msec())
	await _stage(renderer, "first_person", 3.0)
	for arg in OS.get_cmdline_user_args():  # --cmd=/tp club;/give unique all  runs chat lines, then one more picture
		if arg.begins_with("--cmd="):
			var session := _find_with(get_tree().root, "run_chat")
			session.set("no_save", true)  # a scripted run must never change the player's real save
			(session.get("settings") as RefCounted).set("dev_commands", true)  # the steps are chat commands
			_lines.append("his settings: graphics %s, lighting %s, window %s" % [str((session.get("settings") as RefCounted).get("graphics")), str((session.get("settings") as RefCounted).get("shaders")), str(DisplayServer.window_get_size())])
			for text in arg.substr(6).split(";", false):
				if text.begins_with("!"):
					await _dev(renderer, session, text.substr(1).split(" ", false))
				else:
					var began := Time.get_ticks_msec()
					session.call("run_chat", text)
					if Time.get_ticks_msec() - began > 50:
						_lines.append("  (that took %d ms)" % (Time.get_ticks_msec() - began))
				_lines.append("ran %s" % text)
			await _stage(renderer, "after_commands", 2.0)
	var player := _find_player(get_tree().root)
	_lines.append("player found = %s" % str(player != null))
	if player != null:
		player.call("set_third_person", true)
	await _stage(renderer, "third_person", 3.0)
	_lines.append("LOAD TIMES (where the waiting went):")
	_lines.append_array(load("res://game/load_clock.gd").get("marks"))
	_lines.append("BOOT_DONE")
	var f := FileAccess.open(OUT + "boot_%s.txt" % renderer, FileAccess.WRITE)
	f.store_string("\n".join(_lines))
	f.close()
	get_tree().quit()


# Developer-only steps between chat lines: !wait <s>, !shot <name>, !look <yaw> <pitch> (degrees), !third,
# !key <action> (a short press), !hold <action> / !release <action>, !snap <name> (picture at once), !cast <elements> (a staff spell in the fantasy world, free of mana), !goto <x> <z>, !nearnode, !accept <quest>, !use <item>, !make <recipe>,
# !state (fantasy bag, levels and quests into the log), !neartrack [id start] (stand at the nearest animal tracks, or node whose id starts so), !nearclimb (stand at the foot of the nearest cliff shortcut), !sea time|weather|go|status (sea world), !isle routes [island] | walk [place|all] [island] (the island's generated paths: joined up? walked by the real player), !ship status|board|helm|letgo|anchor up|down|stage n|rudder r|off|wind deg|head deg (sea ships), !swim status|drop x z|spot n|take|ladder|climb|rope|stamina n|log (swimming, salvage), !animals [note|go|kill] (wild animals near and what they do; go = stand 6 m from the nearest, kill = it falls to you), !fight [note] (health, mana, ward and nearby creatures into the log), !face (turn to the nearest creature), !marks [note] (spikes, fire and water lying on the ground into the log), !squad [note] (every creature's squad order and where it stands into the log), !moves [note] (the special attacks creatures have used since the last !moves into the log), !usemove (the nearest creature starts its own attack now), !above name [height] [yaw] (a picture from the air), !heard [seconds] (the sounds audible in the last seconds into the log), !tier <id> (graphics tier potato / low / medium / high / ultimate for the rest of the run), !buildings full|plain (which building models places built from now on use), !where [note] (the player's map position into the log), !photo <name> (a HUD-less picture for the loading screens).
func _dev(renderer: String, session: Node, words: PackedStringArray) -> void:
	var player := _find_player(get_tree().root) as Node3D
	match words[0]:
		"wait":
			await get_tree().create_timer(float(words[1]), true, false, true).timeout
		"shot":
			await _stage(renderer, words[1], 0.2)
		"probe":  # "!probe <note>": (sea step 13g) what holds the player: on floor / wall, speed, what a ray straight down hits and what touches a 0.8 m ball round him
			var space_p := (player as Node3D).get_world_3d().direct_space_state
			var ray_p := PhysicsRayQueryParameters3D.create(player.global_position + Vector3(0, 0.5, 0), player.global_position + Vector3(0, -300.0, 0))
			ray_p.exclude = [player.get_rid()]
			var hit_p := space_p.intersect_ray(ray_p)
			var ball_p := PhysicsShapeQueryParameters3D.new()
			var sphere_p := SphereShape3D.new()
			sphere_p.radius = 0.8
			ball_p.shape = sphere_p
			ball_p.transform = Transform3D(Basis(), player.global_position + Vector3(0, 0.9, 0))
			ball_p.exclude = [player.get_rid()]
			var touching := PackedStringArray()
			for t_p: Dictionary in space_p.intersect_shape(ball_p, 8):
				touching.append("%s (layer %d)" % [(t_p["collider"] as Node).get_path(), int((t_p["collider"] as CollisionObject3D).collision_layer) if t_p["collider"] is CollisionObject3D else -1])
			_lines.append("PROBE %s: frame %d at %.1f s, carried %s at_helm %s, at %s, floor %s wall %s ceiling %s, velocity %s, physics %s, below %s, touching [%s]" % [" ".join(words.slice(1)), Engine.get_frames_drawn(), Time.get_ticks_msec() / 1000.0, str(player.get("carried")), str(player.get("at_helm")), str(player.global_position.snapped(Vector3(0.1, 0.1, 0.1))), str(player.is_on_floor()), str(player.is_on_wall()), str(player.is_on_ceiling()),
				str(player.velocity.snapped(Vector3(0.01, 0.01, 0.01))), str(player.is_physics_processing()), "nothing" if hit_p.is_empty() else "%s at y %.1f" % [(hit_p["collider"] as Node).get_path(), (hit_p["position"] as Vector3).y], ", ".join(touching)])
		"timescale":  # "!timescale 4": (sea step 13g sail-round) the game runs n times as fast, physics in steps of the same size; "!timescale 1" back
			var scale_t := maxf(float(words[1]) if words.size() > 1 else 1.0, 0.1)
			Engine.time_scale = scale_t
			Engine.physics_ticks_per_second = roundi(60.0 * scale_t)
			Engine.max_physics_steps_per_frame = roundi(8.0 * scale_t)
		"look":
			var yaw := deg_to_rad(float(words[1]))
			var pitch := deg_to_rad(float(words[2]))
			var dir := Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
			player.call("look_at_point", player.global_position + Vector3(0, 1.6, 0) + dir * 20.0)
		"third":
			player.call("set_third_person", true)
		"key":
			var press := InputEventAction.new()
			press.action = words[1]
			press.pressed = true
			Input.parse_input_event(press)
			await get_tree().create_timer(0.15, true, false, true).timeout
			var release := InputEventAction.new()
			release.action = words[1]
			Input.parse_input_event(release)
		"mixnet":  # "!mixnet <note>": the Mixtape online: songs held, what plays where, and each other player's body (gimmick shown, song heard)
			var link: Node = session.get("net").get("mixtape")
			var bodies := PackedStringArray()
			for body: Node in session.get("net").call("target_nodes"):
				var held: Node3D = body.get("_held_model")
				var speaker: AudioStreamPlayer3D = body.get("_speaker")
				bodies.append("%s held=%s mp3=%s playing=%s at=%.1f" % [body.name, String(body.get("_held_id")), str(held != null and held.find_child("Screen", true, false) != null),
					str(speaker != null and speaker.playing), speaker.get_playback_position() if speaker != null and speaker.playing else -1.0])
			_lines.append("MIXNET %s @%.1f: cache %d, playing %s, sending %d, uploading %s | %s" % [" ".join(words.slice(1)), fmod(Time.get_unix_time_from_system(), 1000.0), (link.get("cache") as Dictionary).size(), str((link.get("_playing") as Dictionary).keys()),
				(link.get("_sending") as Dictionary).size(), str(not (link.get("_uploading") as Dictionary).is_empty()), " ; ".join(bodies)])
		"readyunique":  # "!readyunique <id> [slot 1-4]": that unique goes straight into a ready slot (what was there is lost; dev runs never save)
			var slot := (int(words[2]) - 1) if words.size() > 2 else 1
			var made: Dictionary = GunGen.unique(player.get("gun_db"), words[1], 5)
			if made.is_empty():
				_lines.append("READYUNIQUE: unknown %s" % words[1])
			else:
				player.get("inventory").call("set_holster_gun", slot, made)
				player.call("refresh_held")
				_lines.append("READYUNIQUE %s in slot %d" % [words[1], slot + 1])
		"bagclear":  # "!bagclear [n]": empties up to n backpack slots that hold guns (room for a test; dev runs never save)
			var cleared := 0
			for i in InventoryState.SIZE:
				if cleared < (int(words[1]) if words.size() > 1 else 36) and not (player.get("inventory").call("gun_at", i) as Dictionary).is_empty():
					player.get("inventory").call("take_slot", i)
					cleared += 1
			player.call("refresh_held")
			_lines.append("BAGCLEAR %d" % cleared)
		"readygun":  # "!readygun <body> [tier] [slot 1-4]": a rolled gun of that body straight into a ready slot
			var gun_slot := (int(words[3]) - 1) if words.size() > 3 else 1
			var rolled: Dictionary = GunGen.generate(player.get("gun_db"), RandomNumberGenerator.new(), 0.0, words[1], words[2] if words.size() > 2 else "purple", "", 10)
			player.get("inventory").call("set_holster_gun", gun_slot, rolled)
			player.call("refresh_held")
			_lines.append("READYGUN %s in slot %d" % [words[1], gun_slot + 1])
		"fire":  # "!fire": one shot of the gun in hand through its own shot code (a held shoot key is ignored by a window without focus)
			var w: Variant = player.get("weapon")
			if w != null and int(w.get("ammo")) <= 0:  # an empty magazine reloads first (as holding shoot would)
				player.call("_reload")
				for _r in 80:
					await get_tree().create_timer(0.1, true, false, true).timeout
					if not bool(w.call("is_reloading")):
						break
			var fired := false
			for _f in 20:  # the gun may still be between shots (a reload's end, its fire rate): try for up to a second
				if w != null and bool(w.call("try_fire", Time.get_ticks_msec() / 1000.0)):
					fired = true
					break
				await get_tree().create_timer(0.05, true, false, true).timeout
			if fired:
				player.call("_shoot")
				var sig_f: Node = player.get("_sig_node")
				if sig_f != null and sig_f.has_method("on_fired"):
					sig_f.call("on_fired")  # as the real trigger does (Hot Potato heat)
				_lines.append("FIRE shot (%d left), head %s" % [int(w.get("ammo")), str(player.get("_last_head"))])
			else:
				_lines.append("FIRE could not shoot: hand %d held %s ammo %s reloading %s paused %s" % [int(player.get("_hand")), String(player.call("held_id")), str(w.get("ammo")) if w != null else "-", str(w.call("is_reloading")) if w != null else "-", str(get_tree().paused)])
		"balls":  # "!balls <note>": beach balls on this machine (own / copies) and the net counts; "!balls wait" waits up to 40 s for a copy of somebody else's
			var pool: Node = get_tree().get_first_node_in_group("beach_balls")
			if words.size() > 1 and words[1] == "wait":
				for _w in 400:
					pool = get_tree().get_first_node_in_group("beach_balls")
					if pool != null and _copy_ball(pool) >= 0:
						break
					await get_tree().create_timer(0.1, true, false, true).timeout
			var live := PackedStringArray()
			if pool != null:
				for k in (pool.get("_life") as PackedFloat32Array).size():
					if (pool.get("_life") as PackedFloat32Array)[k] > 0.0:
						live.append("[%d] owner=%d their=%d volleys=%d at %s" % [k, (pool.get("_owner") as PackedInt32Array)[k], (pool.get("_their_slot") as PackedInt32Array)[k], (pool.get("_volleys") as PackedInt32Array)[k], str(((pool.get("_balls") as Array)[k] as Node3D).position.snapped(Vector3.ONE * 0.1))])
			var link: Node = session.get("net").get("beach_balls")
			_lines.append("BALLS %s @%.1f: %s | sent %d heard %d" % [" ".join(words.slice(1)), fmod(Time.get_unix_time_from_system(), 1000.0), ", ".join(live) if not live.is_empty() else "none", int(link.get("sent")), int(link.get("heard"))])
		"ballkick":  # "!ballkick": step into the first copy of somebody else's ball (the real kick path)
			var pool_k: Node = get_tree().get_first_node_in_group("beach_balls")
			var ck := _copy_ball(pool_k) if pool_k != null else -1
			if ck >= 0:
				var at: Vector3 = ((pool_k.get("_balls") as Array)[ck] as Node3D).position
				player.call("teleport", at + Vector3(-0.6, -1.0, 0.0), 0.0)
				_lines.append("BALLKICK stepped into copy [%d] at %s" % [ck, str(at.snapped(Vector3.ONE * 0.1))])
			else:
				_lines.append("BALLKICK no copy to kick")
		"ballshoot":  # "!ballshoot": a shot straight through the first copy of somebody else's ball
			var pool_s: Node = get_tree().get_first_node_in_group("beach_balls")
			var cs := _copy_ball(pool_s) if pool_s != null else -1
			if cs >= 0:
				var at_s: Vector3 = ((pool_s.get("_balls") as Array)[cs] as Node3D).position
				_lines.append("BALLSHOOT copy [%d] hit %s" % [cs, str(pool_s.call("shot_through", at_s - Vector3(3, 0, 0), Vector3(1, 0, 0), 10.0))])
			else:
				_lines.append("BALLSHOOT no copy to shoot")
		"chase":  # "!chase <note>": other players' chase-gun effects shown here (Croak's frog copies, Swamp Gas cloud copies) and our own clouds
			if words.size() > 1 and (words[1] == "wait_cloud" or words[1] == "wait_frog"):  # up to 60 s for a copy to show
				for _w in 600:
					var gas_w: Node = get_tree().get_first_node_in_group("swamp_gas")
					var seen := false
					if words[1] == "wait_cloud" and gas_w != null:
						for k in (gas_w.get("_life") as PackedFloat32Array).size():
							seen = seen or ((gas_w.get("_life") as PackedFloat32Array)[k] > 0.0 and (gas_w.get("_owner") as PackedInt32Array)[k] != 0)
					if words[1] == "wait_frog":
						for f: Variant in (session.get("net").get("chase").get("_frogs") as Dictionary).values():
							seen = seen or (is_instance_valid(f) and (f as Node3D).visible)
					if seen:
						break
					await get_tree().create_timer(0.1, true, false, true).timeout
			var link_c: Node = session.get("net").get("chase")
			var frogs := PackedStringArray()
			var frog_map: Dictionary = link_c.get("_frogs")
			for peer: int in frog_map:
				var f: Node3D = frog_map[peer]
				frogs.append("frog of %d %s at %s" % [peer, "shown" if is_instance_valid(f) and f.visible else "hidden", str(f.global_position.snapped(Vector3.ONE * 0.1)) if is_instance_valid(f) else "-"])
			var clouds := PackedStringArray()
			var gas: Node = get_tree().get_first_node_in_group("swamp_gas")
			if gas != null:
				for k in (gas.get("_life") as PackedFloat32Array).size():
					if (gas.get("_life") as PackedFloat32Array)[k] > 0.0:
						clouds.append("[%d] owner=%d" % [k, (gas.get("_owner") as PackedInt32Array)[k]])
			var bombs := 0
			for n: Node in get_tree().get_nodes_in_group("fire_sources"):
				if n.get_script() != null and String(n.get_script().resource_path).ends_with("firebomb.gd"):
					bombs += 1
				if n.get_script() != null and String(n.get_script().resource_path).ends_with("fire_geyser.gd"):
					bombs += 100  # (a geyser counts as 100 in "bombs")
			var penguins := 0
			for n: Node in get_tree().get_root().find_children("*", "Node3D", true, false):
				if n.get_script() != null and String(n.get_script().resource_path).ends_with("potato_bomb.gd"):
					bombs += 10000  # (a flying Hot Potato counts as 10000)
				if n.get_script() != null and String(n.get_script().resource_path).ends_with("penguin_slider.gd"):
					penguins += 1
			var snowballs := get_tree().get_nodes_in_group("snowballs").size()
			var kites := PackedStringArray()
			for k: Node in get_tree().get_nodes_in_group("kites"):
				kites.append("kite of %d%s%s" % [int(k.call("peer")), " diving" if bool(k.call("diving")) else "", " shown" if (k as Node3D).is_visible_in_tree() else " hidden"])
			for bm: Node in get_tree().get_nodes_in_group("lighthouse_beams"):
				kites.append("beam %s healed %d burned %d" % ["mine" if bool(bm.get("owned")) else "copy", int(bm.get("healed")), int(bm.get("burned"))])
			if not get_tree().get_nodes_in_group("treasure_xs").is_empty():
				kites.append("treasure Xs %d" % get_tree().get_nodes_in_group("treasure_xs").size())
			if not get_tree().get_nodes_in_group("golden_eggs").is_empty():
				kites.append("golden eggs %d" % get_tree().get_nodes_in_group("golden_eggs").size())
			kites.append("credited %d" % int(player.get("kills_credited")))
			var rounds_net: Variant = session.get("net").get("rounds") if session.get("net") != null else null
			if rounds_net != null and "taunts" in rounds_net:
				kites.append("taunts %d" % int(rounds_net.get("taunts")))
			var paper: Node = get_tree().get_first_node_in_group("paper_copies")
			if paper != null:
				kites.append("paper copies %d" % int(paper.call("count")))
			var marks := 0
			for n2: Node in get_tree().get_root().find_children("wanted_mark", "Label3D", true, false):
				marks += 1 if n2.is_inside_tree() else 0
			if marks > 0:
				kites.append("wanted marks %d" % marks)
			if not get_tree().get_nodes_in_group("whirlpools").is_empty():
				kites.append("whirlpools %d" % get_tree().get_nodes_in_group("whirlpools").size())
			for fl: Node in get_tree().get_nodes_in_group("gull_flocks"):
				kites.append("gulls of %d idle %d" % [int(fl.call("peer")), int(fl.call("idle_count"))])
			var lanterns := 0
			for n: Node in get_tree().get_nodes_in_group("lanterns"):
				var sw := (n as Node3D).find_child("Swing", true, false) as Node3D
				if n.has_meta("lantern_held") and sw != null and sw.visible and (n as Node3D).is_visible_in_tree():
					lanterns += 1
			_lines.append("CHASE %s @%.1f: %s | clouds %s | bombs %d, lit lanterns %d, penguins %d, snowballs %d | %s | sent %d heard %d" % [" ".join(words.slice(1)), fmod(Time.get_unix_time_from_system(), 1000.0), ", ".join(frogs) if not frogs.is_empty() else "no frogs", ", ".join(clouds) if not clouds.is_empty() else "none", bombs, lanterns, penguins, snowballs, ", ".join(kites) if not kites.is_empty() else "no kites / gulls", int(link_c.get("sent")), int(link_c.get("heard"))])
		"gasfire":  # "!gasfire": a fire for one second at the first copy of somebody else's gas cloud (the copy tells its owner)
			var gas_f: Node = get_tree().get_first_node_in_group("swamp_gas")
			var spot := Vector3.INF
			if gas_f != null:
				for k in (gas_f.get("_life") as PackedFloat32Array).size():
					if (gas_f.get("_life") as PackedFloat32Array)[k] > 0.0 and (gas_f.get("_owner") as PackedInt32Array)[k] != 0:
						spot = ((gas_f.get("_puffs") as Array)[k * 2] as Node3D).position
						break
			if spot == Vector3.INF:
				_lines.append("GASFIRE no copy")
			else:
				var fire := _DevFire.new()
				fire.at = spot
				add_child(fire)
				fire.add_to_group("fire_sources")
				_lines.append("GASFIRE lit at %s" % str(spot.snapped(Vector3.ONE * 0.1)))
				await get_tree().create_timer(1.0, true, false, true).timeout
				fire.queue_free()
		"kitecatch":  # "!kitecatch": the Kite Flyer in hand catches a lightning flash now (storms are rare in a test)
			var sig_c: Node = player.get("_sig_node")
			if sig_c != null and sig_c.has_method("catch_lightning"):
				sig_c.call("catch_lightning")
				_lines.append("KITECATCH caught %d" % int(sig_c.get("caught")))
			else:
				_lines.append("KITECATCH no kite gun in hand")
		"aimnear":  # "!aimnear": look at the nearest living enemy's chest (then !fire hits it)
			var src_a: Variant = player.get("explosives").get("source")
			var near_a: Node3D = null
			for e: Node3D in src_a.call("enemy_list"):
				if is_instance_valid(e) and not e.health.is_dead() and (near_a == null or e.global_position.distance_to(player.global_position) < near_a.global_position.distance_to(player.global_position)):
					near_a = e
			if near_a != null:
				player.call("look_at_point", near_a.global_position + Vector3(0, float(near_a.call("head_height")) * 0.6 if near_a.has_method("head_height") else 1.1, 0))  # a low crab too
			_lines.append("AIMNEAR %s" % (str(near_a.global_position.snapped(Vector3.ONE * 0.1)) if near_a != null else "nothing"))
			if words.size() > 1:  # "!aimnear <enemy id>": only that kind (two-copy tests: a new creature among the locals); lists how many there are
				var kind_a: Array = []
				near_a = null
				for e: Node3D in src_a.call("enemy_list"):
					if is_instance_valid(e) and not e.health.is_dead() and String(e.get("enemy_id")) == words[1]:
						kind_a.append(e)
						if near_a == null or e.global_position.distance_to(player.global_position) < near_a.global_position.distance_to(player.global_position):
							near_a = e
				if near_a != null:
					player.call("look_at_point", near_a.global_position + Vector3(0, 1.1, 0))
				_lines.append("AIMNEAR %s: %d here, nearest %s" % [words[1], kind_a.size(), "%.1f m" % near_a.global_position.distance_to(player.global_position) if near_a != null else "none"])
		"tofriend":  # "!tofriend": stand 3 m from the first other player (two-copy tests)
			var spots: Dictionary = session.get("net").call("positions")
			var my: int = int(session.get("net").call("my_id"))
			for peer: int in spots:
				if peer != my:
					player.global_position = (spots[peer] as Vector3) + Vector3(3, 0.5, 0)
					_lines.append("TOFRIEND %d at %s" % [peer, str(player.global_position.snapped(Vector3.ONE * 0.1))])
					break
		"treasure":  # "!treasure": the Treasure Map in hand marks an X now and the player stands on it
			var sig_t: Node = player.get("_sig_node")
			var x_t: Node3D = sig_t.call("mark_new") if sig_t != null and sig_t.has_method("mark_new") else null
			if x_t != null:
				player.global_position = x_t.global_position + Vector3(0.5, 0.3, 0)
			_lines.append("TREASURE %s" % (str(x_t.global_position.snapped(Vector3.ONE * 0.1)) if x_t != null else "none"))
		"coin":  # "!coin f|i": the Split Decision's next shot is fire / ice
			var sig_c2: Node = player.get("_sig_node")
			if sig_c2 != null and "fire" in sig_c2:
				sig_c2.set("fire", words.size() > 1 and words[1] == "f")
			_lines.append("COIN %s" % (words[1] if words.size() > 1 else "?"))
		"pearl":  # "!pearl": the Clam Shell in hand fires a full pearl now (a held trigger cannot be held in a test window)
			var sig_p: Node = player.get("_sig_node")
			if sig_p != null and sig_p.has_method("release_pearl"):
				sig_p.call("release_pearl", 1.0)
			_lines.append("PEARL %s" % (str(sig_p.get("pearls")) if sig_p != null and "pearls" in sig_p else "no clam"))
		"charge":  # "!charge": the Spaghetti in hand is charged now (as if the scope had been held up)
			var sig_s2: Node = player.get("_sig_node")
			if sig_s2 != null and sig_s2.has_method("charge_now"):
				sig_s2.call("charge_now")
			_lines.append("CHARGE %s" % str(sig_s2 != null and sig_s2.has_method("charge_now")))
		"vanestorm":  # "!vanestorm": the Weathervane in hand acts as if it storms
			var sig_v: Node = player.get("_sig_node")
			if sig_v != null and "force_storm" in sig_v:
				sig_v.set("force_storm", true)
			_lines.append("VANESTORM %s" % str(sig_v != null and "force_storm" in sig_v))
		"signear":  # "!signear": the chase gun in hand's on_target_hit on the nearest living enemy (a hit, not a kill)
			var src_n: Variant = player.get("explosives").get("source")
			var near_n: Node3D = null
			for e: Node3D in src_n.call("enemy_list"):
				if is_instance_valid(e) and not e.health.is_dead() and (near_n == null or e.global_position.distance_to(player.global_position) < near_n.global_position.distance_to(player.global_position)):
					near_n = e
			var sig_n: Node = player.get("_sig_node")
			if near_n != null and sig_n != null and sig_n.has_method("on_target_hit"):
				sig_n.call("on_target_hit", near_n, near_n.global_position + Vector3(0, 1, 0), 10.0, false)
				_lines.append("SIGNEAR %s bolts %s" % [near_n.name, str(sig_n.get("bolts"))])
			else:
				_lines.append("SIGNEAR nothing")
		"sigkill":  # "!sigkill": kill the nearest enemy and tell the chase gun in hand it was its kill (Penguin Rescue: a penguin)
			var src_k: Variant = player.get("explosives").get("source")
			var near_k: Node3D = null
			for e: Node3D in src_k.call("enemy_list"):
				if is_instance_valid(e) and not e.health.is_dead() and (near_k == null or e.global_position.distance_to(player.global_position) < near_k.global_position.distance_to(player.global_position)):
					near_k = e
			var sig_k: Node = player.get("_sig_node")
			if near_k == null or sig_k == null or not sig_k.has_method("on_target_hit"):
				_lines.append("SIGKILL nothing")
			else:
				near_k.call("on_hit", 1000000.0, near_k.global_position + Vector3(0, 1, 0), Vector3.UP)
				sig_k.call("on_target_hit", near_k, near_k.global_position, 1000000.0, true)
				_lines.append("SIGKILL %s at %s" % [near_k.name, str(near_k.global_position.snapped(Vector3.ONE * 0.1))])
		"sauce":  # "!sauce": the chase gun in hand's on_target_hit 5 times on the nearest enemy (Volcano Sauce: an eruption)
			var src: Variant = player.get("explosives").get("source")
			var best: Node3D = null
			for e: Node3D in src.call("enemy_list"):
				if is_instance_valid(e) and (best == null or e.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position)):
					best = e
			var sig_s: Node = player.get("_sig_node")
			if best == null or sig_s == null or not sig_s.has_method("on_target_hit"):
				_lines.append("SAUCE nothing to sauce")
			else:
				for _n in 5:
					sig_s.call("on_target_hit", best, best.global_position + Vector3(0, 1, 0), 10.0, false)
				_lines.append("SAUCE five hits on %s at %s" % [best.name, str(best.global_position.snapped(Vector3.ONE * 0.1))])
		"grilldrop":  # "!grilldrop": our Grillmaster food dropped 3 m in front of us (as a burning kill would)
			var food_d: Node = (load("res://game/signatures/grillmaster.gd") as GDScript).call("pool", player)
			food_d.call("drop", player.global_position + Vector3(0, 0, -3), 0.25, 20.0)
			_lines.append("GRILLDROP at %s" % str((player.global_position + Vector3(0, 0, -3)).snapped(Vector3.ONE * 0.1)))
		"grill":  # "!grill <note>|wait": food lying here (owner, slot) and our health; "wait" waits up to 40 s for food
			var food_g: Node = get_tree().get_first_node_in_group("grill_food")
			if words.size() > 1 and words[1] == "wait":
				for _w in 400:
					food_g = get_tree().get_first_node_in_group("grill_food")
					if food_g != null and int(food_g.call("active_count")) > 0:
						break
					await get_tree().create_timer(0.1, true, false, true).timeout
			var foods := PackedStringArray()
			if food_g != null:
				for k in (food_g.get("_life") as PackedFloat32Array).size():
					if (food_g.get("_life") as PackedFloat32Array)[k] > 0.0:
						foods.append("[%d] owner=%d their=%d at %s" % [k, (food_g.get("_owner") as PackedInt32Array)[k], (food_g.get("_their_slot") as PackedInt32Array)[k], str((food_g.get("_base") as PackedVector3Array)[k].snapped(Vector3.ONE * 0.1))])
			var hp: Variant = player.get("health")
			_lines.append("GRILL %s @%.1f: %s | hp %.0f/%.0f, eaten %d" % [" ".join(words.slice(1)), fmod(Time.get_unix_time_from_system(), 1000.0), ", ".join(foods) if not foods.is_empty() else "no food", float(hp.get("hp")), float(hp.get("max_hp")), int(food_g.get("eaten")) if food_g != null else 0])
		"grilleat":  # "!grilleat": walk onto the first food lying here (teleport onto it)
			var food_e: Node = get_tree().get_first_node_in_group("grill_food")
			var spot_e := Vector3.INF
			if food_e != null:
				for k in (food_e.get("_life") as PackedFloat32Array).size():
					if (food_e.get("_life") as PackedFloat32Array)[k] > 0.0:
						spot_e = (food_e.get("_base") as PackedVector3Array)[k]
						break
			if spot_e == Vector3.INF:
				_lines.append("GRILLEAT no food")
			else:
				player.call("teleport", spot_e, 0.0)
				_lines.append("GRILLEAT stepped onto %s" % str(spot_e.snapped(Vector3.ONE * 0.1)))
		"ghosttag":  # "!ghosttag <note>": what each other player holds and what his Fish Story tag reads on this copy
			var tags := PackedStringArray()
			for body: Node in session.get("net").call("target_nodes"):
				var label: Node = body.find_child("Record", true, false)
				var tool_n: Node = null
				for c: Node in body.find_children("Tool_*", "Node3D", true, false):
					tool_n = c
				tags.append("%s held=%s tag=%s tool=%s" % [body.name, String(body.get("_held_shown")), (label as Label3D).text.replace("\n", " ") if label is Label3D else "-",
					("%s on %s visible %s" % [tool_n.name, tool_n.get_parent().name, str((tool_n as Node3D).is_visible_in_tree())]) if tool_n != null else "-"])
			_lines.append("GHOSTTAG %s @%.1f: %s" % [" ".join(words.slice(1)), fmod(Time.get_unix_time_from_system(), 1000.0), " | ".join(tags)])
		"sighit":  # "!sighit <damage> [kill]": the chase gun in hand's behaviour hears one shot's damage (Fish Story: record, tag, told number)
			var sig_now: Node = player.get("_sig_node")
			if sig_now != null and sig_now.has_method("on_hit_total"):
				var told := float(sig_now.call("on_hit_total", player.global_position + Vector3(0, 1.6, -3), float(words[1]), words.size() > 2))
				_lines.append("SIGHIT %s -> shown %d, record %s" % [words[1], roundi(told), str(player.call("held_gun").get("record", "-"))])
		"sig":  # "!sig <note>": the chase gun in hand's red-text behaviour and (the Mixtape) what it plays
			var node: Node = player.get("_sig_node")
			_lines.append("SIG %s @%.1f: %s | %s" % [" ".join(words.slice(1)), fmod(Time.get_unix_time_from_system(), 1000.0), String(player.get("_sig_id")), String(node.call("playing_text")) if node != null and node.has_method("playing_text") else "-"])
			var inv_now: RefCounted = player.get("inventory")
			_lines.append("    hand %d, ready %s, held %s" % [int(player.get("_hand")), str([inv_now.call("holster_body", 0), inv_now.call("holster_body", 1)]), String(player.call("held_id"))])
		"skills":  # "!skills <q skill> [e skill]": the gun in hand gets these Q / E skills at best quality (a dev-only edit of a rolled gun)
			var hand := int(player.get("_hand"))
			var inv: RefCounted = player.get("inventory")
			if hand >= 0 and not (inv.call("holster_gun", hand) as Dictionary).is_empty():
				var picked: Array = []
				for w in words.slice(1):
					picked.append({"id": w, "q": 1.0})
				(inv.get("holsters")[hand]["gun"] as Dictionary)["skills"] = picked
				player.call("refresh_held")
			else:
				_lines.append("SKILLS: no rolled gun in hand")
		"hold":  # keeps an action down until !release (what holding the mouse button or a key does)
			Input.action_press(words[1])
		"release":
			Input.action_release(words[1])
		"where":  # "!where <note>": which world we are in and our place in its own coordinates (what /tp uses); "!where wait_jump <note>" first waits (up to 90 s) until we are moved 20 m+ at once (somebody's /tp)
			if words.size() > 1 and words[1] == "wait_jump":
				var from_j := player.global_position
				var until_j := Time.get_ticks_msec() + 90000
				while Time.get_ticks_msec() < until_j and player.global_position.distance_to(from_j) < 20.0:
					await get_tree().create_timer(0.2, true, false, true).timeout
			_lines.append("WHERE %s: %s at %s" % [" ".join(words.slice(1)), String(session.call("my_world")), str((session.call("world_coords", player.global_position) as Vector3).snapped(Vector3(0.1, 0.1, 0.1)))])
		"beast":  # sea step 8c: !beast open | swim [m] | shark [n] | serpent [m] | aim | finish | hitwyrm <n> | killwyrm | pause on|off | wait_bite | wait_surface | wait_hull | wait_lunge | wait_harvest | status <note>
			var sea_b2: Node = session.call("sea")
			var fleet_b2: Node = sea_b2.get("ships") if sea_b2 != null else null
			if fleet_b2 == null:
				_lines.append("beast: no sea")
			else:
				var enc_b: Node = fleet_b2.get("foes")
				var sharks_b: Node = enc_b.get("sharks")
				var wyrm_b: Node = enc_b.get("serpent")
				var ship_b: Node3D = (fleet_b2.get("ships") as Array)[clampi(_ship_i, 0, (fleet_b2.get("ships") as Array).size() - 1)]
				var nearest_b := func() -> Node3D:
					if sharks_b.has_meta("dev_held") and is_instance_valid(sharks_b.get_meta("dev_held")):
						return sharks_b.get_meta("dev_held")  # the one !beast hold put by the ship
					var best: Node3D = null
					for id_s: int in sharks_b.get("sharks"):
						var e_s: Node3D = sharks_b.get("sharks")[id_s]["enemy"]
						if is_instance_valid(e_s) and (best == null or e_s.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position)):
							best = e_s
					return best
				match words[1] if words.size() > 1 else "status":
					"open":  # the ship in use out into open water (well clear of the home island), still, anchored
						var st_b: Dictionary = ship_b.get("state")
						st_b["x"] = 500.0
						st_b["z"] = 7800.0
						st_b["speed"] = 0.0
						st_b["anchored"] = true
					"swim":  # into the sea that far off the ship's starboard side
						var off_b := float(words[2]) if words.size() > 2 else 6.0
						player.call("teleport", ship_b.global_transform * Vector3(float(ship_b.get("spec")["outline"][3][1]) + off_b, -1.0, 0.0), 0.0)
					"shark":
						for _k in (int(words[2]) if words.size() > 2 else 1):
							sharks_b.call("_spawn_near", player)
					"serpent":
						var at_b: Vector3 = sea_b2.call("local_of", player.global_position)
						wyrm_b.call("spawn", at_b.x + (float(words[2]) if words.size() > 2 else 60.0), at_b.z)
					"pause":
						sharks_b.set("paused", words.size() < 3 or words[2] != "off")
					"aim":  # look at the nearest shark's middle
						var t_b: Node3D = nearest_b.call()
						if t_b != null:
							player.call("look_at_point", t_b.global_position + Vector3(0, 0.6, 0) - t_b.global_transform.basis.z * 0.3)
					"hold":  # the nearest shark held still 14 m off the starboard side, its back awash, and us at that rail (to harpoon it)
						var t_h: Node3D = nearest_b.call()
						if t_h != null:
							sharks_b.set_meta("dev_held", t_h)
							var beam_h := float(ship_b.get("spec")["outline"][3][1])
							var spot_h := ship_b.global_transform * Vector3(beam_h + 14.0, 0.0, 0.0)  # off her starboard side
							t_h.global_position = Vector3(spot_h.x, float(sea_b2.call("water_height", spot_h)) - 0.3, spot_h.z)
							var mine_h := ship_b.global_transform.affine_inverse() * player.global_position
							player.call("teleport", ship_b.global_transform * Vector3(beam_h - 0.8, mine_h.y + 0.2, 0.0), 0.0)
							for id_h: int in sharks_b.get("sharks"):
								if sharks_b.get("sharks")[id_h]["enemy"] == t_h:
									sharks_b.get("sharks")[id_h]["mode"] = "off"
					"bolts":  # where our last harpoons are (in flight or stuck in something), from the nearest shark
						var t_o: Node3D = nearest_b.call()
						var bolts_o: Node = session.get("_bolts")
						for shot_o: Dictionary in bolts_o.get("_shots"):
							if float(shot_o["life"]) > 0.0:
								_lines.append("  in flight at %s" % str((shot_o["node"] as Node3D).global_position.snapped(Vector3(0.1, 0.1, 0.1))))
						for lie_o: Dictionary in bolts_o.get("_lying"):
							var at_o := (lie_o["node"] as Node3D).global_position
							_lines.append("  stuck at %s, %.1f m from the shark" % [str(at_o.snapped(Vector3(0.1, 0.1, 0.1))), at_o.distance_to(t_o.global_position) if t_o != null else -1.0])
						if t_o != null:
							_lines.append("  shark at %s, we at %s, water %.2f" % [str(t_o.global_position.snapped(Vector3(0.1, 0.1, 0.1))), str(player.global_position.snapped(Vector3(0.1, 0.1, 0.1))), float(sea_b2.call("water_height", t_o.global_position))])
					"aimwyrm":  # look at the wyrm's head
						if wyrm_b.get("wyrm") != null:
							player.call("look_at_point", (wyrm_b.get("wyrm") as Node3D).global_position)
					"finish":  # our blows finish the nearest shark (a harpoon in it = harvest)
						var t_f: Node3D = nearest_b.call()
						if t_f != null:
							if words.size() > 2 and words[2] == "harpoon":  # as if our harpoon had just gone in
								t_f.set_meta("harpooned_at", Time.get_ticks_msec() / 1000.0)
							_lines.append("  finishing a shark harpooned %s" % str(t_f.has_meta("harpooned_at")))
							session.get("_score").set("blow", "gun")
							t_f.call("on_hit", 99999.0, t_f.global_position + Vector3(0, 0.6, 0))
					"hitwyrm", "killwyrm":
						if wyrm_b.get("wyrm") != null:
							session.get("_score").set("blow", "gun")
							(wyrm_b.get("wyrm") as Node).call("on_hit", 999999.0 if words[1] == "killwyrm" else float(words[2]), (wyrm_b.get("wyrm") as Node3D).global_position)
					"wait_bite", "wait_dry", "wait_surface", "wait_hull", "wait_lunge", "wait_harvest", "wait_shark":  # (wait_bite online: a bite on us = our health drops)
						var until_b := Time.get_ticks_msec() + 90000
						var hp0_b := float(player.get("health").hp)
						while Time.get_ticks_msec() < until_b:
							if (words[1] == "wait_bite" and (int(sharks_b.get("bites")) > 0 or float(player.get("health").hp) < hp0_b - 0.5)) \
								or (words[1] == "wait_dry" and (sharks_b.call("swimmers") as Dictionary).is_empty()) or (words[1] == "wait_surface" and String(wyrm_b.get("mode")) == "surface") \
								or (words[1] == "wait_hull" and int(wyrm_b.get("hull_bites")) > 0) or (words[1] == "wait_lunge" and int(wyrm_b.get("lunges")) > 0) \
								or (words[1] == "wait_harvest" and int(sharks_b.get("harvested")) > 0) or (words[1] == "wait_shark" and not (sharks_b.get("sharks") as Dictionary).is_empty()):
								break
							await get_tree().create_timer(0.3).timeout
				_lines.append("BEAST %s: %s; %s; player hp %.0f, swimming %s; our ship hull %.0f" % [" ".join(words.slice(1)), String(sharks_b.call("status")), String(wyrm_b.call("status")), float(player.get("health").hp), str(player.get("swimming")), float(ship_b.get("state")["hull"])])
		"cargo":  # sea step 8b-2 holds, on ship n of "!ship use n": !cargo go | climb | down | put <item> <n> | take <item> <n> | look | status <note>
			var sea_c: Node = session.call("sea")
			var fleet_c: Node = sea_c.get("ships") if sea_c != null else null
			if fleet_c == null:
				_lines.append("cargo: no sea")
			else:
				var holds_c: Node = fleet_c.get("holds")
				if words.size() > 1 and words[1] == "wait":  # up to 90 s until a ship with a hold is in the fleet (online: the host's); the !ship / !cargo steps then use her
					var until_h := Time.get_ticks_msec() + 90000
					while Time.get_ticks_msec() < until_h and not (fleet_c.get("ships") as Array).any(func(sh: Node3D) -> bool: return not (sh.get("spec") as Dictionary).get("hold", {}).is_empty()):
						await get_tree().create_timer(0.5).timeout
					for i_h in (fleet_c.get("ships") as Array).size():
						if not ((fleet_c.get("ships") as Array)[i_h].get("spec") as Dictionary).get("hold", {}).is_empty():
							_ship_i = i_h
				var ship_c: Node3D = (fleet_c.get("ships") as Array)[clampi(_ship_i, 0, (fleet_c.get("ships") as Array).size() - 1)]
				var spec_c: Dictionary = ship_c.get("spec")
				var hold_c: Dictionary = spec_c.get("hold", {})
				var sub_c := words[1] if words.size() > 1 else "status"
				if hold_c.is_empty() and sub_c != "status":
					_lines.append("cargo: ship %d (%s) has no hold" % [_ship_i, String(ship_c.get("state")["ship"])])
				else:
					var st_c: Dictionary = hold_c.get("stair", {})
					var way_c := signf(float(st_c.get("high", 1.0)) - float(st_c.get("low", 0.0)))
					match sub_c:
						"go":  # stand in the hold by its chest
							var chest_c: Array = hold_c["chest"]
							player.call("teleport", ship_c.global_transform * Vector3(float(chest_c[0]) * 0.4, float(hold_c["floor"]) + 0.3, float(chest_c[1]) + 0.8), 0.0)
						"climb", "down":  # walk the companion stair up from its foot / down from the deck behind its head (the real move key)
							var foot_c := Vector3(float(st_c["x"]), float(hold_c["floor"]) + 0.3, float(st_c["low"]) - way_c * 0.9)
							var head_c := Vector3(float(st_c["x"]), float(spec_c["deck"]) + 0.3, float(st_c["high"]) + way_c * 1.4)
							var from_c := foot_c if sub_c == "climb" else head_c
							var to_c := head_c + Vector3(0, 0, way_c * 1.5) if sub_c == "climb" else foot_c - Vector3(0, 0, way_c * 1.5)
							player.call("teleport", ship_c.global_transform * from_c, 0.0)
							await get_tree().create_timer(0.4, true, false, true).timeout
							Input.action_press("move_forward")
							var began_c := Time.get_ticks_msec()
							while Time.get_ticks_msec() - began_c < 4000:
								player.call("look_at_point", ship_c.global_transform * (to_c + Vector3(0, 1.4, 0)))
								await get_tree().process_frame
							Input.action_release("move_forward")
							await get_tree().create_timer(0.4, true, false, true).timeout
							var local_c := ship_c.global_transform.affine_inverse() * player.global_position
							_lines.append("CARGO %s: now at ship-space (%.2f, %.2f, %.2f), in hold %s, aboard %s, swimming %s" % [sub_c, local_c.x, local_c.y, local_c.z, str(holds_c.call("in_hold_of", ship_c)), str(fleet_c.call("ship_aboard") == ship_c), str(player.get("swimming"))])
						"put", "take":
							holds_c.set("open_ship", ship_c)
							_lines.append("CARGO %s: %s" % [sub_c, String(holds_c.call(sub_c, words[2], int(words[3]) if words.size() > 3 else 1))])
							holds_c.set("open_ship", null)
						"look":  # face the cargo chest from where you stand
							var chest_l: Array = hold_c["chest"]
							player.call("look_at_point", ship_c.global_transform * Vector3(float(chest_l[0]), float(hold_c["floor"]) + 0.4, float(chest_l[1])))
				_lines.append("CARGO %s: %s; prompt '%s'" % [" ".join(words.slice(1)), String(holds_c.call("status")), String(fleet_c.call("prompt", "F"))])
		"snap":  # a picture right now (after one drawn frame), for things that are over quickly
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(OUT + "boot_%s_%s.jpg" % [renderer, words[1]], 0.9)
		"cast":
			var world: Node = session.call("fantasy")
			if world != null:
				world.get("caster").call("_cast", words[1])
		"hp":  # (polish pass) "!hp <note>": the player's health and where it stands
			_lines.append("HP %s: %.0f / %.0f at %s" % [" ".join(words.slice(1)), float(player.get("health").hp), float(player.get("health").max_hp), str(player.global_position)])
		"goto":  # fantasy world: stand at map metres x z
			var land: Node = session.call("fantasy")
			player.call("teleport", land.call("ground_world", float(words[1]), float(words[2])), 0.0)
		"nearnode":  # fantasy world: stand next to the nearest thing to gather
			var land: Node = session.call("fantasy")
			var node: Dictionary = land.get("gather").call("nearest", land.call("player_local"), 300.0)
			if not node.is_empty():
				player.call("teleport", land.call("ground_world", node["at"].x + 1.5, node["at"].z + 1.5), 0.0)
				player.call("look_at_point", land.call("world_of", node["at"]) + Vector3(0, 1.0, 0))
			_lines.append("nearest node: %s" % str(node.get("id", "none")))
		"neartrack":  # fantasy world: stand next to the nearest animal tracks (Hunting)
			var land: Node = session.call("fantasy")
			var here: Vector3 = land.call("player_local")
			var best := {}
			for key: Vector2i in land.get("gather").get("_nodes"):
				for node: Dictionary in land.get("gather").get("_nodes")[key]:
					var wanted := String(node["id"]).begins_with(words[1]) if words.size() > 1 else String(node["id"]).ends_with("_tracks")  # "!neartrack dig_" = the nearest dig
					if wanted and (best.is_empty() or here.distance_to(node["at"]) < here.distance_to(best["at"])):
						best = node
			if not best.is_empty():
				player.call("teleport", land.call("ground_world", best["at"].x + 1.0, best["at"].z + 1.0), 0.0)
				player.call("look_at_point", land.call("world_of", best["at"]))
			_lines.append("nearest tracks: %s" % str(best.get("id", "none")))
		"sea":  # sea world (step 4): !sea time <0..1> | weather <calm|rain|fog|storm|own> | go <x> <z> [y] | status
			var sea_world: Node = session.call("sea")
			if sea_world == null:
				_lines.append("sea: not built (use /tp sea first)")
			elif words.size() > 2 and words[1] == "time":
				sea_world.call("set_day_part", float(words[2]))
			elif words.size() > 2 and words[1] == "weather":
				sea_world.call("force_weather", "" if words[2] == "own" else words[2])
			elif words.size() > 3 and words[1] == "go":
				player.call("teleport", sea_world.call("world_of", Vector3(float(words[2]), float(words[4]) if words.size() > 4 else 25.0, float(words[3]))), 0.0)  # optional height: drop onto high ground
			else:
				_lines.append(String(sea_world.call("status")))
		"rbeast":  # sea step 8e: !rbeast spawn <kind> [m off] | kill [kind] | rail [port|starboard] | mid | onfire | hit <kind> <n> | wait <event> [n] | waitmode <mode> | status <note>
			var sea_r: Node = session.call("sea")
			var fleet_r: Node = sea_r.get("ships") if sea_r != null else null
			if fleet_r == null:
				_lines.append("rbeast: no sea")
			else:
				var mgr: Node = fleet_r.get("foes").get("beasts")
				var mine_r: Node3D = (fleet_r.get("ships") as Array)[clampi(_ship_i, 0, (fleet_r.get("ships") as Array).size() - 1)]
				var ms_r: Dictionary = mine_r.get("state")
				var spec_r: Dictionary = mine_r.get("spec")
				match words[1] if words.size() > 1 else "status":
					"spawn":
						mgr.call("spawn", words[2], float(ms_r["x"]) + (float(words[3]) if words.size() > 3 else 40.0), float(ms_r["z"]), int(words[4]) if words.size() > 4 else 1)
					"kill", "hit":
						for id_r: int in (mgr.get("beasts") as Dictionary).keys():
							var b_r: Dictionary = mgr.get("beasts").get(id_r, {})
							if b_r.is_empty() or (words.size() > 2 and String(b_r["kind"]) != words[2]):
								continue
							session.get("_score").set("blow", "gun")
							(b_r["enemy"] as Node).call("on_hit", 99999.0 if words[1] == "kill" else float(words[3]), (b_r["enemy"] as Node3D).global_position + Vector3(0.0, 0.5, 0.0))
					"rail", "mid":  # stand at her rail (starboard unless told port), amidships; or in her middle
						var side_r := -1.0 if words.size() > 2 and words[2] == "port" else 1.0
						var x_r := 0.0 if words[1] == "mid" else side_r * (float(DeckWalkDev.half_width(spec_r, 0.0)) - 0.7)
						player.call("teleport", mine_r.global_transform * Vector3(x_r, float(spec_r["deck"]) + 0.2, 0.0), 0.0)
					"byarm":  # stand on her deck where the first kraken arm smashes
						for b_a: Dictionary in (mgr.get("beasts") as Dictionary).values():
							if String(b_a["kind"]) == "kraken_arm":
								var x_a := float(b_a.get("side_i", 1)) * maxf(float(DeckWalkDev.half_width(spec_r, float(b_a.get("lz", 0.0)))) - 1.6, 0.3)
								player.call("teleport", mine_r.global_transform * Vector3(x_a, float(spec_r["deck"]) + 0.2, float(b_a.get("lz", 0.0))), 0.0)
								break
					"onfire":  # stand in the first fire on her deck
						for f_r: Array in mgr.get("fires"):
							if f_r[0] == mine_r:
								player.call("teleport", mine_r.global_transform * Vector3(float(f_r[1]), float(spec_r["deck"]) + 0.2, float(f_r[2])), 0.0)
								break
					"wait", "waitmode":
						var until_r := Time.get_ticks_msec() + 90000
						var hp_r := float(player.get("health").hp)
						while Time.get_ticks_msec() < until_r:
							if words[1] == "wait" and (int((mgr.get("counts") as Dictionary).get(words[2], 0)) >= (int(words[3]) if words.size() > 3 else 1) or (words[2] == "hurt" and float(player.get("health").hp) < hp_r - 0.5) or (words[2] == "swim" and bool(player.get("swimming")))):
								break
							if words[1] == "waitmode":
								var hit_m := false
								for id_m: int in mgr.get("beasts"):
									if String(mgr.get("beasts")[id_m]["mode"]) == words[2]:
										hit_m = true
								if hit_m:
									break
							await get_tree().create_timer(0.2, true, false, true).timeout
				_lines.append("RBEAST %s: %s; player hp %.0f swimming %s; our hull %.0f yaw %.1f tip %.1f at (%.1f, %.1f) speed %.1f" % [" ".join(words.slice(1)), String(mgr.call("status")), float(player.get("health").hp), str(player.get("swimming")), float(ms_r["hull"]), rad_to_deg(float(ms_r["yaw"])), float(mine_r.get("tip_deg")), float(ms_r["x"]), float(ms_r["z"]), float(ms_r["speed"])])
		"tool":  # sea step 9b: !tool give <id|all> | choose <id> | use | aim <cx> <cz> <y> (in the dungeon this player is in) | hold <action> on|off | status <note>
			var sea_t2: Node = session.call("sea")
			if sea_t2 == null:
				_lines.append("tool: no sea")
			else:
				var tm: Node = sea_t2.get("tools")
				var dmt: Node = sea_t2.get("dungeons")
				match words[1] if words.size() > 1 else "status":
					"give":
						for id_t: String in (tm.get("cfg")["order"] as Array) if words[2] == "all" else [words[2]]:
							tm.call("give", id_t)
					"choose":
						tm.set("chosen", words[2])
					"use":
						tm.call("use")
						await get_tree().create_timer(0.3, true, false, true).timeout
					"aim":
						var wt := String(dmt.get("where"))
						if wt != "":
							var sp_t: Vector3 = dmt.call("space_of", wt)
							player.call("look_at_point", sea_t2.call("world_of", sp_t + Vector3(float(words[2]), 0.0, float(words[3])) * float(dmt.get("cfg")["tile"]) + Vector3(0.0, float(words[4]) if words.size() > 4 else 1.0, 0.0)))
					"gun":  # a gun key: the tool goes away, the gun in hand comes back
						player.call("select_hand", int(player.get("_hand")))
					"third":  # third person on / off
						player.set("third_person", words.size() > 2 and words[2] == "on")
						player.call("_apply_view")
					"up":  # lifted that far into the air where he stands
						player.call("teleport", player.global_position + Vector3(0.0, float(words[2]), 0.0), float(player.call("look_yaw")))
					"hold":
						if words.size() > 3 and words[3] == "on":
							Input.action_press(words[2])
						else:
							Input.action_release(words[2])
				_lines.append("TOOL %s: held '%s', gun shown %s; %s; at %s; %s" % [" ".join(words.slice(1)), String(player.call("held_id")), str(bool(player.get("_holding"))), String(tm.call("status")), str((sea_t2.call("local_of", player.global_position) as Vector3).snapped(Vector3(0.1, 0.1, 0.1))), String(dmt.call("status"))])
		"dun":  # sea step 9: !dun gate [id] (stand before its island gate) | enter [id] | leave | stand <cx> <cz> [face cx cz] | use | prompt | reset | wait (state changes) | status <note>
			var sea_d: Node = session.call("sea")
			if sea_d == null:
				_lines.append("dun: no sea")
			else:
				var dm: Node = sea_d.get("dungeons")
				var did := words[2] if words.size() > 2 and words[1] in ["gate", "enter"] else (String(dm.get("where")) if String(dm.get("where")) != "" else "proving_vault")
				match words[1] if words.size() > 1 else "status":
					"gate":
						player.call("teleport", sea_d.call("world_of", dm.call("gate_front", did) + Vector3(0.0, 1.0, 0.0)), 0.0)
						await get_tree().create_timer(1.5, true, false, true).timeout
						player.call("look_at_point", (dm.get("gates")[did]["node"] as Node3D).global_position + Vector3(0.0, 2.5, 0.0))
					"enter":
						dm.call("enter", did)
					"leave":
						dm.call("leave")
					"stand":  # on that cell (its middle), looking at another cell (or the next one north)
						var sp: Vector3 = dm.call("space_of", did)
						var at_c := Vector3(float(words[2]), 0.0, float(words[3])) * float(dm.get("cfg")["tile"])
						at_c.y = float(dm.get("spaces")[did].get("rules").call("height_of", Vector2i(roundi(float(words[2])), roundi(float(words[3])))))  # (on a ledge: its top)
						player.call("teleport", sea_d.call("world_of", sp + at_c + Vector3(0.0, 0.4, 0.0)), 0.0)
						await get_tree().create_timer(0.3, true, false, true).timeout
						var fc := Vector3(float(words[4]), 0.0, float(words[5])) * float(dm.get("cfg")["tile"]) if words.size() > 5 else at_c + Vector3(0.0, 0.0, -3.0)
						player.call("look_at_point", sea_d.call("world_of", sp + fc + Vector3(0.0, 1.0, 0.0)))
					"go":  # !dun go <id> <cx> <cz>: stand on that cell of that dungeon / outdoor court (sea step 9d)
						var sp_g: Vector3 = dm.call("space_of", words[2])
						var cg := Vector2i(roundi(float(words[3])), roundi(float(words[4])))
						var h_g := float(dm.get("spaces")[words[2]].get("rules").call("height_of", cg))
						player.call("teleport", sea_d.call("world_of", sp_g + Vector3(float(words[3]) * float(dm.get("cfg")["tile"]), h_g + 0.4, float(words[4]) * float(dm.get("cfg")["tile"]))), 0.0)
						await get_tree().create_timer(0.6, true, false, true).timeout
					"slay":  # (host / alone) every fight foe in it struck down
						_lines.append("  slain %d" % int(dm.call("slay", did)))
						await get_tree().create_timer(0.6, true, false, true).timeout
					"fightwait":  # until the number of fight foes here changes (a wave comes, one falls), up to 60 s
						var until_f := Time.get_ticks_msec() + 60000
						var before_f := String(dm.call("status"))
						while Time.get_ticks_msec() < until_f and String(dm.call("status")).get_slice("foes [", 1).get_slice("]", 0).count("@") == before_f.get_slice("foes [", 1).get_slice("]", 0).count("@"):
							await get_tree().create_timer(0.25, true, false, true).timeout
					"reset":  # (host / alone) the dungeon as new
						var sp_r: Node3D = dm.get("spaces")[did]
						for f_ch: String in sp_r.get("rules").call("of_kind", "fight"):
							dm.call("drop_fight", did, f_ch)
						sp_r.get("rules").set("state", sp_r.get("rules").call("fresh"))
						sp_r.call("refresh", true)
						dm.set("_dirty", true)
					"wait":  # until this letter's thing has changed (door open, key / chest taken, lever pulled, block moved), up to 60 s (or `!dun wait <s>`)
						var until_d := Time.get_ticks_msec() + (int(float(words[2]) * 1000.0) if words.size() > 2 and words[2].is_valid_float() else 60000)
						var sp_w: Node3D = dm.get("spaces")[did]
						var before_w := JSON.stringify(sp_w.get("rules").get("state"))
						while Time.get_ticks_msec() < until_d and JSON.stringify(sp_w.get("rules").get("state")) == before_w:
							await get_tree().create_timer(0.25, true, false, true).timeout
					"use":
						_lines.append("  use: %s" % str(dm.call("interact")))
						await get_tree().create_timer(0.6, true, false, true).timeout
					"prompt":
						_lines.append("  prompt: '%s'" % String(dm.call("prompt", "F")))
				_lines.append("DUN %s: %s; prompt '%s'; indoor %s; at %s" % [" ".join(words.slice(1)), String(dm.call("status")), String(dm.call("prompt", "F")), str(sea_d.get("indoor")), str(sea_d.call("local_of", player.global_position).snapped(Vector3(0.1, 0.1, 0.1)))])
		"boss":  # sea step 10: !boss pick <boss id> | give (the offering) | door (stand at the temple's sealed door) | in (go through, once open) | hp <share> (host) | part <id> <damage> | face | lure (look at the Lantern Queen's lure) | do <attack> [other] (host: start it now, on a player not the host) | cage (host: break the first root cage) | enrage (host: the clock jumps to it) | present <n> [s] (host: wait for n players in the arena) | hook (Grapple Hook at the shed bell) | kill (host) | wait <state|phase|mode|tide> <value> [s] | status <note>
			var sea_x: Node = session.call("sea")
			if sea_x == null:
				_lines.append("boss: no sea")
			else:
				var dmx: Node = sea_x.get("dungeons")
				var bx: Node = dmx.get("boss")
				if words.size() > 2 and words[1] == "pick":
					_boss_id = words[2]
				var bid := _boss_id
				var bcfg: Dictionary = bx.call("boss_cfg", bid)
				match words[1] if words.size() > 1 else "status":
					"give":
						(sea_x.get("skills") as Node).call("give", String(bcfg["offering"]), int(words[2]) if words.size() > 2 else 1)
					"door":  # on the floor cell before the sealed door, half a cell from it, facing it
						var temple := String(bcfg["temple"])
						var rt: RefCounted = dmx.get("spaces")[temple].get("rules")
						var dc: Vector2i = rt.call("cell_of_thing", String(bcfg["door"]))
						for step_x: Vector2i in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
							var fc_x: Vector2i = dc + step_x
							if bool(rt.call("passable", fc_x)) and String(rt.call("char_at", fc_x)) != "#":
								var tile_x := float(dmx.get("cfg")["tile"])
								var spot_x := (Vector3(fc_x.x, 0.0, fc_x.y) - Vector3(step_x.x, 0.0, step_x.y) * 0.45) * tile_x  # (cells are centred on whole numbers)
								player.call("teleport", sea_x.call("world_of", (dmx.call("space_of", temple) as Vector3) + spot_x + Vector3(0.0, 0.4, 0.0)), 0.0)
								await get_tree().create_timer(0.4, true, false, true).timeout
								player.call("look_at_point", sea_x.call("world_of", (dmx.call("space_of", temple) as Vector3) + Vector3(dc.x, 0.0, dc.y) * tile_x + Vector3(0.0, 1.2, 0.0)))
								break
					"in":
						bx.call("use_door", bid)
						await get_tree().create_timer(1.0, true, false, true).timeout
					"hp":
						var ex: Node3D = bx.get("enemy")
						if ex != null:
							var hx: RefCounted = ex.get("health")
							hx.set("hp", float(hx.get("max_hp")) * float(words[2]))
					"part":
						bx.call("part_hit", words[2], float(words[3]))
					"do":  # (sea step 13 R2d, host) she starts this attack now on her quarry
						bx.call("dev_attack", words[2], words.size() > 3 and words[3] == "other")
					"present":  # "!boss present <n> [s]" (host): wait until n players stand in the arena
						var until_p := Time.get_ticks_msec() + (int(float(words[3]) * 1000.0) if words.size() > 3 else 60000)
						while Time.get_ticks_msec() < until_p and (bx.call("_present", bid) as Array).size() < int(words[2]):
							await get_tree().create_timer(0.2, true, false, true).timeout
					"enrage":  # (host) the fight clock jumps to the enrage
						(bx.get("rules") as RefCounted).set("fight_t", float(bcfg["enrage_s"]))
					"cage":  # (host) hit the first root cage hard (as the others shooting it)
						var cg: Dictionary = (bx.get("lantern") as Node).get("cages").get("cages")
						if not cg.is_empty():
							bx.call("part_hit", "cage_%d" % int(cg.keys()[0]), 5000.0)
					"falselure":  # "!boss falselure <i>" (polish1 A7): stand 3 m from false lure i (toward the pool's middle) and look at it
						var fl: Array = (bx.get("lantern") as Node).get("lures").get("lures")
						var fi := int(words[2]) if words.size() > 2 else 0
						if fi < fl.size() and fl[fi].has("bulb") and is_instance_valid(fl[fi]["bulb"]):
							var fb: Node3D = fl[fi]["bulb"]
							var to_mid: Vector3 = (bx.get("enemy") as Node3D).global_position - fb.global_position if bx.get("enemy") != null else Vector3(1, 0, 0)
							to_mid.y = 0.0
							player.call("teleport", fb.global_position + to_mid.normalized() * 3.0 + Vector3(0.0, -0.5, 0.0), 0.0)
							await get_tree().create_timer(0.6, true, false, true).timeout
							player.call("look_at_point", fb.global_position)
						_lines.append("BOSS falselure %d of %d" % [fi, fl.size()])
					"lure":  # (sea step 13 R2d) look straight at the Lantern Queen's lure bulb
						var el: Node3D = bx.get("enemy")
						var bulb_l: Node3D = (el.get("_model") as Node3D).find_child("LureBulb", true, false) as Node3D if el != null and el.get("_model") != null else null
						if bulb_l != null:
							player.call("look_at_point", bulb_l.global_position)
						else:
							_lines.append("  no lure")
					"face":
						var ef: Node3D = bx.get("enemy")
						if ef != null:
							player.call("look_at_point", ef.global_position + Vector3(0.0, 2.5, 0.0))
					"hook":  # look at the shed bell's clapper ring and use the Grapple Hook
						var ring_x: Node3D = bx.get("_bell_ring")
						if ring_x != null and is_instance_valid(ring_x):
							player.call("look_at_point", ring_x.global_position)
							await get_tree().create_timer(0.3, true, false, true).timeout
							var tmx: Node = sea_x.get("tools")
							tmx.set("chosen", "grapple")
							tmx.call("use")
							await get_tree().create_timer(0.5, true, false, true).timeout
						else:
							_lines.append("  no bell ring")
					"kill":
						var ek: Node3D = bx.get("enemy")
						if ek != null:
							ek.call("on_hit", 1.0e7)
					"wait":
						var until_x := Time.get_ticks_msec() + (int(float(words[4]) * 1000.0) if words.size() > 4 else 60000)
						while Time.get_ticks_msec() < until_x:
							var got_x := String(bx.get(words[2])) if words[2] in ["state", "mode", "attack"] else (str((bx.call("down_peers") as Array).size()) if words[2] == "down" else str(int(bx.get(words[2])) + (1 if words[2] == "phase" else 0)))
							if got_x == words[3]:
								break
							await get_tree().create_timer(0.2, true, false, true).timeout
				var hpp: RefCounted = player.get("health")
				var ex2: Node3D = bx.get("enemy")
				var gap_x := Vector2(ex2.global_position.x - player.global_position.x, ex2.global_position.z - player.global_position.z).length() if ex2 != null and is_instance_valid(ex2) else -1.0
				_lines.append("BOSS %s: %s; me hp %.0f/%.0f downed %s dread %d xp %d boss kills %d; boss %.1f m off; prompt '%s'; at %s" % [" ".join(words.slice(1)), String(bx.call("status")), float(hpp.get("hp")), float(hpp.get("max_hp")), str(player.get("downed")), int(player.get("dread")), int(session.get("_progress").get("xp")), int((session.get("_progress").get("counters") as Dictionary).get("boss_kills", 0)), gap_x, String(dmx.call("prompt", "F")), str(sea_x.call("local_of", player.global_position).snapped(Vector3(0.1, 0.1, 0.1)))])
		"pitch":  # sea step 13 R2g: !pitch go <pot id> (stand 1.5 m from it) | tap | status <note>
			var sea_p: Node = session.call("sea")
			var pp: Node = sea_p.get("pitch") if sea_p != null else null
			if pp == null:
				_lines.append("pitch: no sea")
			else:
				match words[1] if words.size() > 1 else "status":
					"go":
						for pot_p: Dictionary in pp.get("cfg")["pots"]:
							if String(pot_p["id"]) == words[2]:
								player.call("teleport", sea_p.call("world_of", Vector3(float(pot_p["at"][0]) + 1.5, 40.0, float(pot_p["at"][1]))), 0.0)
								await get_tree().create_timer(5.0, true, false, true).timeout
								player.call("look_at_point", sea_p.call("world_of", Vector3(float(pot_p["at"][0]), (sea_p.call("local_of", player.global_position) as Vector3).y, float(pot_p["at"][1]))))
					"tap":
						_lines.append("  prompt '%s' -> %s" % [String(sea_p.call("prompt", "F")), str(sea_p.call("interact"))])
				_lines.append("PITCH %s: %s; pitch in bag %d; me at %s; prompt '%s'" % [" ".join(words.slice(1)), String(pp.call("status")), int((sea_p.get("skills").get("bag") as RefCounted).call("count", "mangrove_pitch")), str((sea_p.call("local_of", player.global_position) as Vector3).snapped(Vector3.ONE * 0.1)), String(sea_p.call("prompt", "F"))])
		"squest":  # sea step 13e: !squest go <quest> (stand 2 m from its person) | talk <quest> | close | dive <quest> (swim at its dive spot) | diveat <x> <z> [depth] | take (salvage there) | clear <dungeon> <fight> (host: mark that fight cleared) | log | wait <quest> <step> [s] | status <note>
			var sea_q: Node = session.call("sea")
			if sea_q == null:
				_lines.append("squest: no sea")
			else:
				var qs: Node = sea_q.get("quests")
				var qr: RefCounted = qs.get("rules")
				match words[1] if words.size() > 1 else "status":
					"go":
						var q_g: Dictionary = qr.call("quest", words[2])
						var at_g: Array = q_g["runs"]["at"] if bool(qr.call("done", words[2])) and q_g.has("runs") else q_g["at"]  # (sea step 13 R2f) done: at the outpost
						player.call("teleport", sea_q.call("world_of", Vector3(float(at_g[0]) + 2.0, 40.0, float(at_g[1]))), 0.0)
						await get_tree().create_timer(5.0, true, false, true).timeout  # (falls to the island's ground; the person's ground ray runs)
						var pq: Dictionary = (qs.get("_people") as Dictionary).get(words[2], {})
						if not pq.is_empty():
							player.call("teleport", (pq["node"] as Node3D).global_position + Vector3(1.8, 0.4, 0.0), 0.0)
							await get_tree().create_timer(1.0, true, false, true).timeout
							player.call("look_at_point", (pq["node"] as Node3D).global_position + Vector3(0.0, 1.5, 0.0))
					"talk":
						_lines.append("  prompt '%s'" % String(sea_q.call("prompt", "F")))
						qs.call("talk", words[2])
						await get_tree().process_frame
						_lines.append("  note: %s | %s" % [String(qs.get("note").get("text")).replace("\n", " "), String(qs.get("note").get("footer"))])
					"close":
						qs.call("close_window")
					"dive":
						var st_d: Dictionary = (qr.call("quest", words[2])["steps"] as Array).filter(func(s: Dictionary) -> bool: return String(s["kind"]) == "dive")[0]
						player.call("teleport", sea_q.call("world_of", Vector3(float(st_d["at"][0]), -1.0, float(st_d["at"][1]))), 0.0)
						await get_tree().create_timer(1.0, true, false, true).timeout
					"diveat":  # "!squest diveat <x> <z> [depth]" (sea step 13 R2g): under water there (a logbook find, a hoard)
						player.call("teleport", sea_q.call("world_of", Vector3(float(words[2]), -(float(words[4]) if words.size() > 4 else 1.0), float(words[3]))), 0.0)
						await get_tree().create_timer(1.0, true, false, true).timeout
					"take":
						_lines.append("  prompt '%s' -> %s" % [String(sea_q.call("prompt", "F")), str(sea_q.get("salvage").call("interact"))])
						_lines.append("  %s" % String(sea_q.get("salvage").call("status")))
					"clear":
						var sp_c: Node = sea_q.get("dungeons").get("spaces")[words[2]]
						(sp_c.get("rules").get("state")["cleared"] as Dictionary)[words[3]] = true
					"log":
						qs.call("toggle_log")
						await get_tree().process_frame
					"wait":
						var until_q := Time.get_ticks_msec() + int((float(words[4]) if words.size() > 4 else 30.0) * 1000.0)
						while Time.get_ticks_msec() < until_q and int(qr.call("step_of", words[2])) < int(words[3]):
							await get_tree().create_timer(0.25, true, false, true).timeout
				var bag_q: RefCounted = sea_q.get("skills").get("bag")
				_lines.append("SQUEST %s: %s; strongbox %d, shark teeth %d; tavern runner '%s', dock '%s', storage '%s', gallery '%s'; prompt '%s'; swimming %s" % [" ".join(words.slice(1)), String(qs.call("status")), int(bag_q.call("count", "joss_strongbox")), int(bag_q.call("count", "shark_tooth")),
					String(qs.call("resident_info", "tavern").get("name", "")), String(qs.call("resident_info", "dock").get("name", "")), String(qs.call("resident_info", "storage").get("name", "")), String(qs.call("resident_info", "gallery").get("name", "")), String(sea_q.call("prompt", "F")), str(player.get("swimming"))])
		"sevent":  # sea step 13d: !sevent roll <merchant|castaway|bottle|whales|marsh_lights> | follow <s> [m] | cache on|off | ways <n> | near [m] (the newest event close to our ship) | trade | buy <stock index> | close | haul | takebottle | dive <m> | totown <castaway> | pause on|off | wait <aboard|home|read|wake|gone> [s] | status <note>
			var sea_e: Node = session.call("sea")
			if sea_e == null:
				_lines.append("sevent: no sea")
			else:
				var ev: Node = sea_e.get("events")
				var fleet_e: Node = sea_e.get("ships")
				var mine_e: Node3D = (fleet_e.get("ships") as Array)[clampi(_ship_i, 0, (fleet_e.get("ships") as Array).size() - 1)]
				var ms_e: Dictionary = mine_e.get("state")
				var ids_e: Array = (ev.get("events") as Dictionary).keys()
				var newest_e: int = ids_e.max() if not ids_e.is_empty() else -1
				match words[1] if words.size() > 1 else "status":
					"roll":
						_lines.append("  rolled: '%s'" % String(ev.call("roll", words[2] if words.size() > 2 else "")))
					"pause":
						ev.set("paused", words.size() < 3 or words[2] == "on")
					"follow":  # "!sevent follow <s> [m]" (sea step 13 R2e): keep swimming m (30) behind the newest event (the marsh lights) for s seconds
						var until_f := Time.get_ticks_msec() + int(float(words[2]) * 1000.0)
						while Time.get_ticks_msec() < until_f and newest_e >= 0 and (ev.get("events") as Dictionary).has(newest_e):
							var e_f: Dictionary = ev.get("events")[newest_e]
							var to_f := Vector2(float(e_f["x"]), float(e_f["z"]))
							var back_f := Vector2(-sin(float(e_f["yaw"])), -cos(float(e_f["yaw"]))) * -(float(words[3]) if words.size() > 3 else 30.0)
							var at_f := Vector3(to_f.x + back_f.x, 0.0, to_f.y + back_f.y)
							player.call("teleport", sea_e.call("world_of", Vector3(at_f.x, float(sea_e.call("water_height", sea_e.call("world_of", at_f))) - 0.6, at_f.z)), 0.0)
							await get_tree().create_timer(0.5, true, false, true).timeout
					"ways":  # "!sevent ways <n>" (sea step 13 R2e): lay n marsh lights ways from random points of region 2 and count legs that cross an island
						var ml: Node = ev.get("lights")
						var rng_w := RandomNumberGenerator.new()
						rng_w.seed = 7
						var circles_w: Array = ml.call("_islands")
						var bad_w := 0
						var legs_w := 0
						var len_w := 0.0
						for i_w in int(words[2]):
							var from_w := Vector2(rng_w.randf_range(-8800.0, -3200.0), rng_w.randf_range(3200.0, 8800.0))
							var e_w: Dictionary = ml.call("make", from_w, Vector2.from_angle(rng_w.randf() * TAU), "region_2", rng_w)
							var prev_w := Vector2(float(e_w["x"]), float(e_w["z"]))
							for pt_w: Array in e_w["path"]:
								var p_w := Vector2(float(pt_w[0]), float(pt_w[1]))
								legs_w += 1
								len_w += prev_w.distance_to(p_w)
								if not bool(ev.get("rules").call("segment_clear", prev_w, p_w, circles_w, 0.0)):
									bad_w += 1
								prev_w = p_w
						_lines.append("  ways %d: legs %d (%.0f m in all), legs crossing an island %d" % [int(words[2]), legs_w, len_w, bad_w])
					"cache":  # "!sevent cache on|off" (host): the newest marsh lights end in a cache (on) or a beast (off)
						if newest_e >= 0:
							ev.get("events")[newest_e]["cache"] = words.size() < 3 or words[2] == "on"
					"near":
						if newest_e >= 0:
							var e_n: Dictionary = ev.get("events")[newest_e]
							var m_n := float(words[2]) if words.size() > 2 else 18.0
							var yaw_s := float(ms_e["yaw"])
							var fwd := Vector2(-sin(yaw_s), -cos(yaw_s))
							var side := Vector2(cos(yaw_s), -sin(yaw_s))
							var at_s := Vector2(float(ms_e["x"]), float(ms_e["z"]))
							if String(e_n["kind"]) == "whales":  # the pod 140 m back along our side, m off, swimming forward past us
								var p_w := at_s - fwd * 140.0 + side * m_n
								e_n["x"] = p_w.x
								e_n["z"] = p_w.y
								e_n["yaw"] = yaw_s
								e_n["t"] = 0.0
							else:
								var p_n := at_s + side * m_n
								e_n["x"] = p_n.x
								e_n["z"] = p_n.y
					"trade":
						var id_t := -1
						for id_k: int in ev.get("events"):
							if String(ev.get("events")[id_k]["kind"]) == "merchant":
								id_t = id_k
						if id_t >= 0:
							_lines.append("  prompt '%s'" % String(sea_e.call("prompt", "F")))
							ev.call("open_window", id_t)
							await get_tree().process_frame
							await get_tree().process_frame
							_lines.append("  goods: %s" % str((ev.call("goods", id_t) as Array).map(func(g: Array) -> String: return "%d %s %d db %d left" % [int(g[0]), String(g[2]), int(g[3]), int(g[4])])))
					"buy":
						var win_b: Control = ev.get("window")
						var ok_b: bool = win_b.call("press", ("Buy %s" % words[2]) if words.size() > 2 else "Buy")
						await get_tree().process_frame
						_lines.append("  buy %s: %s -> '%s'" % [words[2] if words.size() > 2 else "first", str(ok_b), String(win_b.get("said"))])
					"close":
						ev.call("close_window")
					"view":  # "!sevent view <name> [height] [back m]": a picture (no HUD) of the newest event from above our side
						if newest_e >= 0:
							var e_v: Dictionary = ev.get("events")[newest_e]
							var was_v := get_viewport().get_camera_3d()
							var cam_v := Camera3D.new()
							get_tree().root.add_child(cam_v)
							var target_v: Vector3 = sea_e.call("world_of", Vector3(float(e_v["x"]), 0.0, float(e_v["z"])))
							var flat_v := Vector3(target_v.x - player.global_position.x, 0.0, target_v.z - player.global_position.z)
							cam_v.global_position = player.global_position - flat_v.normalized() * (float(words[4]) if words.size() > 4 else 6.0) + Vector3(0.0, float(words[3]) if words.size() > 3 else 8.0, 0.0)
							cam_v.look_at(target_v, Vector3.UP)
							cam_v.fov = 55.0
							cam_v.far = was_v.far
							cam_v.current = true
							var layers_v: Array = []
							for found_v in get_tree().root.find_children("*", "CanvasLayer", true, false):
								if (found_v as CanvasLayer).visible:
									(found_v as CanvasLayer).visible = false
									layers_v.append(found_v)
							for i_v in 4:
								await RenderingServer.frame_post_draw
							get_viewport().get_texture().get_image().save_jpg(OUT + "boot_compatibility_%s.jpg" % words[2], 0.9)
							for layer_v: CanvasLayer in layers_v:
								layer_v.visible = true
							was_v.current = true
							cam_v.queue_free()
					"ahead":  # "!sevent ahead <m>": the newest event that far ahead of our ship's bow (whales: the pod's leader, crossing)
						if newest_e >= 0:
							var e_a: Dictionary = ev.get("events")[newest_e]
							var yaw_a := float(ms_e["yaw"])
							var p_a := Vector2(float(ms_e["x"]), float(ms_e["z"])) + Vector2(-sin(yaw_a), -cos(yaw_a)) * float(words[2])
							e_a["x"] = p_a.x
							e_a["z"] = p_a.y
							if String(e_a["kind"]) == "whales":
								e_a["yaw"] = yaw_a + PI * 0.5
					"standon":  # drop onto the newest event's solid body (the raft / the first whale) from 2.5 m above it
						if newest_e >= 0:
							var n_o: Dictionary = (ev.get("_nodes") as Dictionary).get(newest_e, {})
							var top_o: Vector3 = (n_o["root"] as Node3D).global_position
							if n_o.has("whales"):
								top_o = ((n_o["whales"] as Array)[0][0] as Node3D).global_position + Vector3(0.0, 2.2, 0.0)
							player.call("teleport", top_o + Vector3(0.0, 1.2, 0.0), 0.0)
							await get_tree().create_timer(0.7, true, false, true).timeout
							_lines.append("  after 0.7 s: y %.2f, on floor %s, swimming %s" % [player.global_position.y, str((player as CharacterBody3D).is_on_floor()), str(player.get("swimming"))])
							await get_tree().create_timer(1.3, true, false, true).timeout
							_lines.append("  stood on it: y %.2f over its root %.2f, swimming %s, on floor %s" % [player.global_position.y, top_o.y, str(player.get("swimming")), str((player as CharacterBody3D).is_on_floor())])
					"lookbody":  # face the newest event's person (the merchant / the castaway), wherever he is
						var n_b: Dictionary = (ev.get("_nodes") as Dictionary).get(newest_e, {})
						if n_b.has("body"):
							player.call("look_at_point", (n_b["body"] as Node3D).global_position + Vector3(0.0, 0.9, 0.0))
							_lines.append("  his pose '%s', %.1f m off" % [String(n_b.get("pose", "")), (n_b["body"] as Node3D).global_position.distance_to(player.global_position)])
					"surface":  # the newest whale pod's whales come up now (for a picture)
						var n_s: Dictionary = (ev.get("_nodes") as Dictionary).get(newest_e, {})
						var wc: Dictionary = ev.get("rules").get("cfg")["whales"]
						for pair_s: Array in n_s.get("whales", []):
							pair_s[2] = -fposmod(float(ev.get("_clock")) / float(wc["surface_every_s"]), 1.0) + float(wc["surface_share"]) * 0.15
					"look":  # face the newest event (a whale pod: its leader)
						if newest_e >= 0:
							var e_l: Dictionary = ev.get("events")[newest_e]
							player.call("look_at_point", sea_e.call("world_of", Vector3(float(e_l["x"]), 0.5, float(e_l["z"]))))
					"haul":
						_lines.append("  prompt '%s' -> %s" % [String(sea_e.call("prompt", "F")), str(sea_e.call("interact"))])
					"takebottle":  # swim onto the first floating bottle
						var flot_b: Node = fleet_e.get("foes").get("flotsam")
						for id_p: int in flot_b.get("pieces"):
							var p_b: Dictionary = flot_b.get("pieces")[id_p]
							if String(p_b["loot"]) == "bottle":
								player.call("teleport", sea_e.call("world_of", Vector3(float(p_b["x"]) + 0.5, -1.0, float(p_b["z"]))), 0.0)
								break
					"dive":  # under water this deep, 8 m off our ship's side
						var off_d: Vector3 = mine_e.global_transform * Vector3(float(mine_e.get("spec")["outline"][3][1]) + 8.0, 0.0, 0.0)
						player.call("teleport", Vector3(off_d.x, float(sea_e.call("water_height", off_d)) - float(words[2]), off_d.z), 0.0)
					"totown":  # stand 2.2 m before that castaway in the town, facing him
						var at_c: Vector2 = ev.get("rules").call("stand_of", words[2])
						player.call("teleport", sea_e.call("world_of", Vector3(at_c.x + 2.2, 40.0, at_c.y)), 0.0)
						await get_tree().create_timer(4.0, true, false, true).timeout  # (he falls to the ground; the castaway's ground ray runs)
						var cw_t: Dictionary = (sea_e.get("town").get("people").get("_castaways") as Dictionary).get(words[2], {})
						if not cw_t.is_empty():
							player.call("look_at_point", (cw_t["node"] as Node3D).global_position + Vector3(0.0, 1.5, 0.0))
					"wait":
						var until_e := Time.get_ticks_msec() + int((float(words[3]) if words.size() > 3 else 60.0) * 1000.0)
						var c0: Dictionary = (ev.get("counts") as Dictionary).duplicate()
						while Time.get_ticks_msec() < until_e:
							var cnt: Dictionary = ev.get("counts")
							var aboard_e := false
							for e_w: Dictionary in (ev.get("events") as Dictionary).values():
								aboard_e = aboard_e or (String(e_w["kind"]) == "castaway" and int(e_w["ship"]) >= 0)
							var kinds_e: Array = (ev.get("events") as Dictionary).values().map(func(x: Dictionary) -> String: return String(x["kind"]))
							if (words[2] == "aboard" and aboard_e) or (words[2] == "gone" and (ev.get("events") as Dictionary).is_empty()) or (words[2] in ["merchant", "castaway", "whales"] and kinds_e.has(words[2])) \
								or (words[2] == "town" and not (sea_e.get("town").get("castaways") as Array).is_empty()) \
								or (words[2] in ["home", "read", "wake"] and int(cnt.get(words[2], 0)) > int(c0.get(words[2], 0))):
								break
							await get_tree().create_timer(0.25, true, false, true).timeout
				var book_e: RefCounted = sea_e.get("salvage").get("book")
				var tr_e := 0
				for k_e: String in book_e.get("trinkets"):
					tr_e += int(book_e.get("trinkets")[k_e])
				_lines.append("  our ship: speed %.2f hull %.0f, last ground '%s'" % [float(ms_e["speed"]), float(ms_e["hull"]), String(fleet_e.get("last_ground")).left(80)])
				_lines.append("SEVENT %s: %s; town castaways %s; doubloons %d; trinkets %d; swell %.2f; wake %s; pins %d; riddles read %s; prompt '%s'; me swimming %s depth %.1f" % [" ".join(words.slice(1)), String(ev.call("status")), str(sea_e.get("town").get("castaways")),
					int(session.call("doubloons").get("balance")), tr_e, float(sea_e.get("ocean").get("swell")), str(Time.get_ticks_msec() / 1000.0 < float(sea_e.get("salvage").get("wake_until"))), (sea_e.get("chart").get("pins") as Array).size(),
					str((book_e.get("found") as Dictionary).keys().filter(func(k: String) -> bool: return k.begins_with("riddle:"))), String(sea_e.call("prompt", "F")), str(player.get("swimming")), float(sea_e.get("swim").get("depth"))])
		"uboat":  # sea step 8e-4: !uboat sight <surface|periscope> <none|torpedo_foe|torpedo_us|crate|chart> | near [m] (host: bring it close, broadside on) | cfg <key> <n> | look [torp] | pause on|off | wait <seen|gone|hit|deed> [n] | status <note>
			var sea_u: Node = session.call("sea")
			var fleet_u: Node = sea_u.get("ships") if sea_u != null else null
			if fleet_u == null:
				_lines.append("uboat: no sea")
			else:
				var ub: Node = fleet_u.get("foes").get("uboat")
				var ms_u: Dictionary = (fleet_u.get("ships") as Array)[clampi(_ship_i, 0, (fleet_u.get("ships") as Array).size() - 1)].get("state")
				match words[1] if words.size() > 1 else "status":
					"sight":
						ub.call("sight", words[2] if words.size() > 2 else "surface", words[3] if words.size() > 3 else "none")
					"near":
						var s_u: Dictionary = ub.get("sub")
						if not s_u.is_empty():
							var a_u := atan2(float(s_u["z"]) - float(ms_u["z"]), float(s_u["x"]) - float(ms_u["x"]))
							var m_u := float(words[2]) if words.size() > 2 else 90.0
							s_u["x"] = float(ms_u["x"]) + cos(a_u) * m_u
							s_u["z"] = float(ms_u["z"]) + sin(a_u) * m_u
							s_u["yaw"] = -a_u  # (broadside on, for a look)
					"cfg":  # a number of its data for this run
						(ub.get("cfg") as Dictionary)[words[2]] = float(words[3])
					"pause":
						ub.set("paused", words.size() < 3 or words[2] == "on")
					"look":  # face it (its conning tower) or its first torpedo
						var s_l: Dictionary = ub.get("sub")
						var t_l: Array = ub.get("torps")
						var at_l := Vector3(float(t_l[0]["x"]), 0.0, float(t_l[0]["z"])) if not t_l.is_empty() and words.size() > 2 else (Vector3(float(s_l["x"]), 3.0, float(s_l["z"])) if not s_l.is_empty() else Vector3.INF)
						if at_l.is_finite():
							player.call("look_at_point", sea_u.call("world_of", at_l))
					"wait":
						var until_u := Time.get_ticks_msec() + 90000
						var want_u := int(words[3]) if words.size() > 3 else 1
						while Time.get_ticks_msec() < until_u:
							var deeds_u := 0
							for k_u: String in ub.get("deeds"):
								deeds_u += int(ub.get("deeds")[k_u])
							if (words[2] == "seen" and not (ub.get("sub") as Dictionary).is_empty() and String(ub.get("sub").get("mode", "")) != "dive") or (words[2] == "gone" and (ub.get("sub") as Dictionary).is_empty()) \
								or (words[2] == "hit" and int(ub.get("torpedo_hits")) >= want_u) or (words[2] == "deed" and deeds_u >= want_u) or (words[2] == "torp" and not (ub.get("torps") as Array).is_empty()):
								break
							await get_tree().create_timer(0.2, true, false, true).timeout
				_lines.append("UBOAT %s: %s; our hull %.0f of %.0f; flotsam %s; chart pins %d" % [" ".join(words.slice(1)), String(ub.call("status")), float(ms_u["hull"]), float(ms_u.get("hull_max", 0.0)), String(fleet_u.get("foes").get("flotsam").call("status")), (sea_u.get("chart").get("pins") as Array).size()])
		"spook":  # sea step 8d: !spook fire (our nearest loaded gun at the newest ghost) | wait_solid | wait_faded | wait_gone | rise | wait_grab | wait_aboard | wait_risen <n> | killall | status <note>
			var sea_g: Node = session.call("sea")
			var fleet_g: Node = sea_g.get("ships") if sea_g != null else null
			if fleet_g == null:
				_lines.append("spook: no sea")
			else:
				var enc_g: Node = fleet_g.get("foes")
				var mine_g: Node3D = (fleet_g.get("ships") as Array)[clampi(_ship_i, 0, (fleet_g.get("ships") as Array).size() - 1)]
				var ghost_g: Node3D = null
				for ship_g: Node3D in enc_g.call("foes"):
					if bool(enc_g.get("rules").get("cfg")["kinds"].get(String(ship_g.get("state")["foe"]), {}).get("ghost", false)):
						ghost_g = ship_g
				var crews_g: Node = enc_g.get("crews")
				match words[1] if words.size() > 1 else "status":
					"fire":
						if ghost_g != null:
							var cannons_g: Node = fleet_g.get("cannons")
							var point_g: Vector3 = ghost_g.call("deck_spot", [0.0, 0.0], -0.8)
							for gun_g: Dictionary in cannons_g.call("guns_of", mine_g):
								if not bool(cannons_g.call("loaded", mine_g, int(gun_g["index"]))):
									continue
								var aim_g: Vector2 = cannons_g.call("aim_at", mine_g, int(gun_g["index"]), point_g)
								if not is_nan(aim_g.x) and bool(cannons_g.call("fire", mine_g, int(gun_g["index"]), aim_g.x, aim_g.y, true)):
									_lines.append("  fired gun %d at the ghost (phase %.2f)" % [int(gun_g["index"]), float(ghost_g.get("state").get("phase", 1.0))])
									break
					"rise":
						var ms_g: Dictionary = mine_g.get("state")
						enc_g.get("drowned").call("begin", mine_g, Vector2(float(ms_g["x"]), float(ms_g["z"])), int(words[2]) if words.size() > 2 else 1)
					"killall":
						for id_g: int in (crews_g.get("men") as Dictionary).keys():
							if (crews_g.get("men") as Dictionary).has(id_g) and String(crews_g.get("men")[id_g]["kind"]).begins_with(words[2] if words.size() > 2 else "sea_drowned"):
								session.get("_score").set("blow", "gun")
								var e_g: Node3D = crews_g.get("men")[id_g]["enemy"]
								e_g.call("on_hit", 99999.0, e_g.global_position + Vector3(0.0, 1.0, 0.0))
								await get_tree().create_timer(0.2).timeout
					"wait_solid", "wait_faded", "wait_gone", "wait_grab", "wait_aboard", "wait_risen":
						var until_g := Time.get_ticks_msec() + 90000
						while Time.get_ticks_msec() < until_g:
							var g_now: Node3D = null
							for ship_w: Node3D in enc_g.call("foes"):
								if bool(enc_g.get("rules").get("cfg")["kinds"].get(String(ship_w.get("state")["foe"]), {}).get("ghost", false)):
									g_now = ship_w
							var phase_w := float(g_now.get("state").get("phase", 0.0)) if g_now != null else -1.0
							var aboard_w := 0
							var undead_w := 0
							for id_w: int in crews_g.get("men"):
								var m_w: Dictionary = crews_g.get("men")[id_w]
								if String(m_w["kind"]).begins_with("sea_drowned"):
									undead_w += 1
									if is_instance_valid(m_w["enemy"]) and (m_w["enemy"] as Node).get_parent() == mine_g:
										aboard_w += 1
							if (words[1] == "wait_solid" and phase_w >= 0.95) or (words[1] == "wait_faded" and phase_w >= 0.0 and phase_w <= 0.05) or (words[1] == "wait_gone" and g_now == null) \
								or (words[1] == "wait_grab" and (int(enc_g.get("drowned").get("holds")) > 0 or bool(enc_g.get("drowned").call("held_here")))) or (words[1] == "wait_aboard" and aboard_w > 0) \
								or (words[1] == "wait_risen" and undead_w >= (int(words[2]) if words.size() > 2 else 1)):
								break
							await get_tree().create_timer(0.25, true, false, true).timeout
				var undead_s := 0
				var aboard_s := 0
				for id_s: int in crews_g.get("men"):
					var m_s: Dictionary = crews_g.get("men")[id_s]
					if String(m_s["kind"]).begins_with("sea_drowned"):
						undead_s += 1
						if is_instance_valid(m_s["enemy"]) and (m_s["enemy"] as Node).get_parent() == mine_g:
							aboard_s += 1
				_lines.append("SPOOK %s: %s; %s; drowned now %d (on our deck %d); %s; cannons fired %d hits %d through %d; player hp %.0f swimming %s, night %s; our hull %.0f" % [" ".join(words.slice(1)), String(enc_g.get("ghosts").call("status")), String(enc_g.get("drowned").call("status")), undead_s, aboard_s, String(crews_g.call("status")), int(fleet_g.get("cannons").get("fired")), int(fleet_g.get("cannons").get("hits")), int(fleet_g.get("cannons").get("passed")), float(player.get("health").hp), str(player.get("swimming")), str(enc_g.call("_night")), float(mine_g.get("state")["hull"])])
		"foe":  # sea step 8: !foe spawn <kind> [metres ahead] [degrees off the bow] | roll (a check with chance 1, out of the safe waters) | pause on|off | hit <n> | sink | spill | collect | wait_volley | status <note>
			# 8b crews: alongside [m] | board | aboard | crew | kill boarders|deck|all [n] | wait_crew | wait_board | wait_fallen <n> | wait_deck | takedeck
			var sea_f: Node = session.call("sea")
			var fleet_f: Node = sea_f.get("ships") if sea_f != null else null
			if fleet_f == null:
				_lines.append("foe: no sea")
			else:
				var enc: Node = fleet_f.get("foes")
				var mine: Node = (fleet_f.get("ships") as Array)[clampi(_ship_i, 0, (fleet_f.get("ships") as Array).size() - 1)]
				var ms: Dictionary = mine.get("state")
				var list_f: Array = enc.call("foes")
				match words[1] if words.size() > 1 else "status":
					"spawn":
						var far_f := float(words[3]) if words.size() > 3 else 160.0
						var off_f := deg_to_rad(float(words[4]) if words.size() > 4 else 0.0)
						var a_f := float(ms["yaw"]) + off_f
						var fx := float(ms["x"]) - sin(a_f) * far_f
						var fz := float(ms["z"]) - cos(a_f) * far_f
						enc.call("spawn_foe", words[2], fx, fz, rad_to_deg(atan2(-(float(ms["x"]) - fx), -(float(ms["z"]) - fz))))
					"roll":
						var keep_c := float(enc.get("rules").get("cfg")["base_chance"])
						enc.get("rules").get("cfg")["base_chance"] = 1.0
						enc.call("_roll")
						enc.get("rules").get("cfg")["base_chance"] = keep_c
					"pause":
						enc.set("paused", words.size() < 3 or words[2] != "off")
					"hit":  # a blow to the first foe's waist
						if not list_f.is_empty():
							fleet_f.get("hull_part").call("damage", list_f[0], Vector3(0.0, 0.0, 0.0), float(words[2]))
					"sink":
						if not list_f.is_empty():
							fleet_f.get("hull_part").call("damage", list_f[0], Vector3(0.0, 0.0, 0.0), 99999.0)
					"spill":  # cargo afloat 25 m ahead of the ship in use
						enc.get("flotsam").call("spill", float(ms["x"]) - sin(float(ms["yaw"])) * 25.0, float(ms["z"]) - cos(float(ms["yaw"])) * 25.0, "pirate_big", "region_2")
					"collect":  # the ship in use put on each floating piece in turn (as if sailed through it)
						for id_c: int in (enc.get("flotsam").get("pieces") as Dictionary).keys():
							if not (enc.get("flotsam").get("pieces") as Dictionary).has(id_c):
								continue
							var pc: Dictionary = enc.get("flotsam").get("pieces")[id_c]
							ms["x"] = float(pc["x"])
							ms["z"] = float(pc["z"])
							await get_tree().create_timer(0.6).timeout
					"wait_seen", "wait_flotsam":  # up to 90 s until a foe ship / floating cargo is here (online: the host's word)
						var until_s := Time.get_ticks_msec() + 90000
						while Time.get_ticks_msec() < until_s:
							if words[1] == "wait_seen" and not (enc.call("foes") as Array).is_empty():
								break
							if words[1] == "wait_flotsam" and not (enc.get("flotsam").get("pieces") as Dictionary).is_empty():
								break
							await get_tree().create_timer(0.5).timeout
					"swimto":  # swim to each floating piece in turn
						for id_w: int in (enc.get("flotsam").get("pieces") as Dictionary).keys():
							if not (enc.get("flotsam").get("pieces") as Dictionary).has(id_w):
								continue
							var node_w: Node3D = enc.get("flotsam").get("pieces")[id_w]["node"]
							player.call("teleport", node_w.global_position + Vector3(0.8, -0.6, 0.0), 0.0)
							await get_tree().create_timer(1.6).timeout
					"alongside":  # the newest foe laid abeam of our ship to starboard, same heading, that far (default 13 m)
						if not list_f.is_empty():
							var fs_a: Dictionary = list_f.back().get("state")
							var gap_a := float(words[2]) if words.size() > 2 else 13.0
							fs_a["yaw"] = float(ms["yaw"])
							fs_a["x"] = float(ms["x"]) + cos(float(ms["yaw"])) * gap_a
							fs_a["z"] = float(ms["z"]) - sin(float(ms["yaw"])) * gap_a
							fs_a["speed"] = float(ms["speed"])
					"board":  # the newest foe's boarders swing across to our ship now
						if not list_f.is_empty():
							enc.get("crews").call("board", list_f.back(), mine)
					"aboard":  # stand on the newest foe's deck, by her stern
						if not list_f.is_empty():
							var outline_a: Array = list_f.back().get("spec")["outline"]
							player.call("teleport", list_f.back().call("deck_spot", [0.0, float(outline_a[0][0]) - 2.0], 0.4), 0.0)
					"crew":  # every crewman: kind, ship index, ship-space spot, health, target
						var crews_c: Node = enc.get("crews")
						for id_m: int in crews_c.get("men"):
							var e_m: Node3D = crews_c.get("men")[id_m]["enemy"]
							if is_instance_valid(e_m):
								var t_m: Variant = e_m.get("_target")
								_lines.append("  crew %d %s on ship %d (swim %s) at %s hp %.0f/%.0f target %s puppet %s" % [id_m, String(crews_c.get("men")[id_m]["kind"]), (fleet_f.get("ships") as Array).find(e_m.get_parent()), str((crews_c.get("men")[id_m] as Dictionary).has("swim")), str(e_m.position.snapped(Vector3(0.1, 0.1, 0.1))), float(e_m.get("health").hp), float(e_m.get("health").max_hp), String((t_m as Node).name) if is_instance_valid(t_m) else "-", str(e_m.get("puppet"))])
					"kill":  # "!foe kill boarders|deck|all [n]": our blows on crewmen (online a client's go to the host)
						var crews_k: Node = enc.get("crews")
						var left_k := int(words[3]) if words.size() > 3 else 99
						for id_k: int in (crews_k.get("men") as Dictionary).keys():
							if left_k <= 0 or not (crews_k.get("men") as Dictionary).has(id_k):
								continue
							var e_k: Node3D = crews_k.get("men")[id_k]["enemy"]
							var on_k: Node = e_k.get_parent() if is_instance_valid(e_k) else null
							var which := words[2] if words.size() > 2 else "all"
							if on_k == null or (which == "boarders" and on_k != mine) or (which == "deck" and (list_f.is_empty() or on_k != list_f.back())):
								continue
							session.get("_score").set("blow", "gun")
							e_k.call("on_hit", 99999.0, e_k.global_position + Vector3(0.0, 1.2, 0.0))
							left_k -= 1
							await get_tree().create_timer(0.3).timeout
					"wait_crew", "wait_board", "wait_deck":  # up to 90 s until crewmen are here / one stands on our ship / a deck chest is here
						var until_c := Time.get_ticks_msec() + 90000
						var crews_w: Node = enc.get("crews")
						while Time.get_ticks_msec() < until_c:
							if words[1] == "wait_crew" and not (crews_w.get("men") as Dictionary).is_empty():
								break
							if words[1] == "wait_board" and (crews_w.get("men") as Dictionary).values().any(func(m: Dictionary) -> bool: return is_instance_valid(m["enemy"]) and (m["enemy"] as Node).get_parent() == mine):
								break
							if words[1] == "wait_deck" and (enc.get("flotsam").get("pieces") as Dictionary).values().any(func(p: Dictionary) -> bool: return p.has("ship")):
								break
							await get_tree().create_timer(0.5).timeout
					"look":  # face the newest foe (her masthead: "!foe look low" = her deck)
						if not list_f.is_empty():
							player.call("look_at_point", list_f.back().call("deck_spot", [0.0, 0.0], 1.0 if words.size() > 2 and words[2] == "low" else 9.0))
					"overboard":  # "!foe overboard [n]": n of the newest foe's deck crew thrown into the sea (host)
						var crews_o: Node = enc.get("crews")
						var left_o := int(words[2]) if words.size() > 2 else 1
						for id_o: int in (crews_o.get("men") as Dictionary).keys():
							var e_o: Node3D = crews_o.get("men")[id_o]["enemy"]
							if left_o > 0 and is_instance_valid(e_o) and not list_f.is_empty() and e_o.get_parent() == list_f.back():
								e_o.position.x = signf(e_o.position.x + 0.01) * 12.0  # well off her side
								crews_o.call("_overboard", e_o, "dev")
								left_o -= 1
					"wait_swim":  # up to 60 s until a crewman is in the water here (online: the host's word)
						var until_sw := Time.get_ticks_msec() + 60000
						var crews_sw: Node = enc.get("crews")
						while Time.get_ticks_msec() < until_sw and not (crews_sw.get("men") as Dictionary).values().any(func(m: Dictionary) -> bool: return m.has("swim")):
							await get_tree().create_timer(0.2).timeout
					"wait_climb", "wait_shots":  # up to 90 s until a swimmer climbed aboard / a musket has fired
						var until_o := Time.get_ticks_msec() + 90000
						var crews_wc: Node = enc.get("crews")
						while Time.get_ticks_msec() < until_o and int(crews_wc.get("climbed" if words[1] == "wait_climb" else "shots")) == 0:
							await get_tree().create_timer(0.5).timeout
					"wait_fallen":  # up to 60 s until n crewmen have fallen here
						var until_f := Time.get_ticks_msec() + 60000
						while Time.get_ticks_msec() < until_f and int(enc.get("crews").get("fallen")) < int(words[2]):
							await get_tree().create_timer(0.5).timeout
					"takedeck":  # walk up to each deck chest in turn
						for id_d: int in (enc.get("flotsam").get("pieces") as Dictionary).keys():
							var pd: Dictionary = enc.get("flotsam").get("pieces").get(id_d, {})
							if pd.has("ship"):
								player.call("teleport", (pd["node"] as Node3D).global_position + Vector3(0.0, 0.4, 0.0), 0.0)
								await get_tree().create_timer(1.6).timeout
					"wait_volley":  # up to 60 s until a foe has fired
						var until_v := Time.get_ticks_msec() + 60000
						while Time.get_ticks_msec() < until_v and int(enc.get("volleys")) == 0:
							await get_tree().create_timer(0.5).timeout
				_lines.append("FOE %s: %s; our ship %s hull %.0f/%.0f, doubloons %d" % [" ".join(words.slice(1)), String(enc.call("status")), String(ms["ship"]), float(ms["hull"]), float(ms["hull_max"]), int(session.call("doubloons").get("balance"))])
		"ship":  # sea ships (step 5a): !ship status | hit <n> <zone> | hull | patch <zone|off> | wait_hole | board | helm | letgo | anchor up|down | stage <n> | rudder <-1..1|off> | wind <degrees off> | head <compass degrees>
			var sea_now: Node = session.call("sea")
			var fleet: Node = sea_now.get("ships") if sea_now != null else null
			if fleet == null or (fleet.get("ships") as Array).is_empty():
				_lines.append("ship: no sea / no ships (use /tp sea first)")
			else:
				var first: Node = (fleet.get("ships") as Array)[clampi(_ship_i, 0, (fleet.get("ships") as Array).size() - 1)]
				var arg := words[2] if words.size() > 2 else ""
				match words[1] if words.size() > 1 else "status":
					"tospot":  # "!ship tospot 0": the ship anchored beside salvage spot n (her crane side towards it)
						var spot_node: Node3D = (sea_now.get("salvage").get("_spots") as Array)[clampi(int(arg), 0, (sea_now.get("salvage").get("_spots") as Array).size() - 1)]["node"]
						var at_sea: Vector3 = sea_now.call("local_of", spot_node.global_position)
						var st_t: Dictionary = first.get("state")
						st_t["x"] = at_sea.x - cos(float(st_t["yaw"])) * 6.0
						st_t["z"] = at_sea.z + sin(float(st_t["yaw"])) * 6.0
						st_t["speed"] = 0.0
						st_t["anchored"] = true
					"fresh":  # "!ship fresh <x> <z>": (sea step 8f tests) the ship anchored there, sound: full hull, no holes, dry
						var st_f: Dictionary = first.get("state")
						st_f["x"] = float(arg) if arg != "" else float(st_f["x"])
						st_f["z"] = float(words[3]) if words.size() > 3 else float(st_f["z"])
						st_f["speed"] = 0.0
						st_f["anchored"] = true
						st_f["hull"] = float(st_f["hull_max"])
						st_f["leaks"] = [0.0, 0.0, 0.0]
						st_f["water"] = 0.0
						st_f["sinking"] = false
					"sinktime":  # "!ship sinktime <cap s> <note>": how long until she goes down (no repairs), up to cap
						var began_s := Time.get_ticks_msec()
						var cap_s := float(arg) if arg != "" else 150.0
						var st_s: Dictionary = first.get("state")
						while Time.get_ticks_msec() - began_s < int(cap_s * 1000.0) and not bool(st_s.get("sinking", false)):
							await get_tree().create_timer(0.25, true, false, true).timeout
						_lines.append("SINKTIME %s: %s after %.1f s; hull %.0f / %.0f, leaks %s, water %.2f" % [" ".join(words.slice(3)), "SANK" if bool(st_s.get("sinking", false)) else "afloat", (Time.get_ticks_msec() - began_s) / 1000.0, float(st_s["hull"]), float(st_s["hull_max"]), str(st_s["leaks"]), float(st_s["water"])])
					"hit":  # "!ship hit 120 bow|waist|stern": a blow to the hull at that leak zone (host / alone)
						var zone_i := maxi(0, ["bow", "waist", "stern"].find(words[3] if words.size() > 3 else "waist"))
						var spot: Array = load("res://core/sea/hull_rules.gd").zones(first.get("spec"))[zone_i]
						fleet.get("hull_part").call("damage", first, Vector3(float(spot[0]), 0.0, float(spot[1])), float(arg))
					"hull":  # "!ship hull <note>": the hull, holes, water, sinking of the ship
						var st: Dictionary = first.get("state")
						_lines.append("HULL %s: %s hull %.0f / %.0f, leaks %s, water %.2f, sinking %s, anchored %s, at (%.0f, %.0f), prompt '%s'" % [" ".join(words.slice(2)), String(st["ship"]), float(st["hull"]), float(st["hull_max"]), str(st["leaks"]), float(st["water"]), str(st.get("sinking", false)), str(st["anchored"]), float(st["x"]), float(st["z"]), String(fleet.call("prompt", "F"))])
					"patch":  # "!ship patch bow|waist|stern": stand at that leak zone and hold interact (off: "!ship patch off")
						if arg == "off" or arg == "":
							fleet.set("dev_patch", false)
						else:
							var zone_p := maxi(0, ["bow", "waist", "stern"].find(arg))
							var spot_p: Array = load("res://core/sea/hull_rules.gd").zones(first.get("spec"))[zone_p]
							player.call("teleport", first.call("deck_spot", [float(spot_p[0]) * 0.8, float(spot_p[1])], 0.3), 0.0)
							fleet.set("dev_patch", true)
					"wait_hole", "wait_sink":  # "!ship wait_hole" / "wait_sink": wait (up to 60 s) for a hole / for her to go down (online: the host's word)
						var began_h := Time.get_ticks_msec()
						while Time.get_ticks_msec() - began_h < 60000:
							var st_w: Dictionary = first.get("state")
							if (words[1] == "wait_hole" and float(load("res://core/sea/hull_rules.gd").new({}).holes(st_w)) > 0.0) or (words[1] == "wait_sink" and bool(st_w.get("sinking", false))):
								break
							await get_tree().create_timer(0.5, true, false, true).timeout
					"lookzone":  # "!ship lookzone bow": face that leak zone of the ship
						var spot_l: Array = load("res://core/sea/hull_rules.gd").zones(first.get("spec"))[maxi(0, ["bow", "waist", "stern"].find(arg))]
						player.call("look_at_point", first.call("deck_spot", [float(spot_l[0]) * 0.8, float(spot_l[1])], 0.6))
					"board":
						player.call("teleport", first.call("deck_spot", [0.0, 1.5], 0.3), 0.0)
					"helm":  # stand at the wheel and take it (online: wait for the host's yes, up to 10 s)
						player.call("teleport", first.call("deck_spot", [float(first.get("spec")["helm"][0]), float(first.get("spec")["helm"][1]) + 1.0], 0.3), 0.0)
						await get_tree().create_timer(1.5, true, false, true).timeout
						fleet.call("take_helm", first)
						var asked := Time.get_ticks_msec()
						while fleet.get("helm_ship") == null and Time.get_ticks_msec() - asked < 10000:
							await get_tree().create_timer(0.25, true, false, true).timeout
						_lines.append("helm: %s" % str(fleet.get("helm_ship") != null))
					"wait_helmsman", "wait_free":  # waits (up to 60 s) until somebody steers the first ship / nobody does
						var began := Time.get_ticks_msec()
						while (int(fleet.call("helmsman_of", first)) != 0) != (words[1] == "wait_helmsman") and Time.get_ticks_msec() - began < 60000:
							await get_tree().create_timer(0.25, true, false, true).timeout
						_lines.append("%s: helmsman %d after %.1f s" % [words[1], int(fleet.call("helmsman_of", first)), (Time.get_ticks_msec() - began) / 1000.0])
					"letgo":
						fleet.call("let_go")
					"anchor":
						if bool(first.get("state")["anchored"]) != (arg == "down"):
							fleet.call("toggle_anchor", first)
					"stage":
						first.get("state")["stage"] = int(arg)
						fleet.set("wanted_stage", int(arg))
					"spawn":  # "!ship spawn brig 0 40": a new ship of that kind that far from the first ship (sea metres x z)
						var fs: Dictionary = first.get("state")
						fleet.call("spawn", arg, float(fs["x"]) + (float(words[3]) if words.size() > 3 else 0.0), float(fs["z"]) + (float(words[4]) if words.size() > 4 else 30.0), rad_to_deg(float(fs["yaw"])))
					"rig":  # "!ship rig 0": stand at rigging spot n of the ship
						var rig_at: Array = first.get("spec")["rigging"][int(arg) if arg != "" else 0]
						player.call("teleport", first.call("deck_spot", [float(rig_at[0]) * 0.92, float(rig_at[1])], 0.3), 0.0)
					"crew":  # what the ship's speed gets from the crew at the rigging now
						_lines.append("crew at rigging %d, working %s, speed share %.3f" % [int(fleet.call("_crew_at_rigging", first)), str(fleet.get("working")), float(fleet.call("_speed_pct", first))])
					"use":  # "!ship use 2": the !ship steps after this act on ship n of the fleet (0 = the first; "last" = the newest)
						_ship_i = (fleet.get("ships") as Array).size() - 1 if arg == "last" else int(arg)
					"rail":  # stand at the starboard rail, midships
						player.call("teleport", first.call("deck_spot", [float(first.get("spec")["outline"][3][1]) - 0.6, 0.0], 0.3), 0.0)
					"ghosts":  # online: where the other players stand on this machine (deck, swimming) and the fleet's packets
						_lines.append(String(session.get("net").call("ghost_note")) + " | net_sea sent %d heard %d" % [int(session.get("net").get("sea").get("sent")), int(session.get("net").get("sea").get("heard"))])
					"rudder":
						fleet.set("dev_rudder", NAN if arg == "off" else float(arg))
					"wind":
						fleet.call("dev_face_wind", first, float(arg))
					"head":  # compass heading: 0 north, 90 east
						first.get("state")["yaw"] = -deg_to_rad(float(arg))
					"course":  # "!ship course <x> <z> [cap s]": (sea step 13g sail-round) she sails to that sea spot (anchor up, turned toward it 10 deg a game second), until 60 m off it or stuck 5 game s; logs the leg
						var goal_c := Vector2(float(arg), float(words[3]) if words.size() > 3 else 0.0)
						var st_c: Dictionary = first.get("state")
						if bool(st_c["anchored"]):
							fleet.call("toggle_anchor", first)
						var began_c := Time.get_ticks_msec()
						var from_c := Vector2(float(st_c["x"]), float(st_c["z"]))
						var hull_c := float(st_c["hull"])
						var game_c := 0.0
						var still_c := 0.0
						var worst_c := 0.0
						var last_c := Time.get_ticks_usec()
						var sailed_c := 0.0
						var prev_c := from_c
						var why_c := "cap"
						var spikes_c := PackedStringArray()
						while Time.get_ticks_msec() - began_c < int((float(words[4]) if words.size() > 4 else 240.0) * 1000.0):
							await get_tree().process_frame
							var now_c := Time.get_ticks_usec()
							worst_c = maxf(worst_c, float(now_c - last_c) / 1000.0)
							if float(now_c - last_c) / 1000.0 > 40.0 and spikes_c.size() < 12:  # where the long frames fell
								spikes_c.append("%.0f ms at (%.0f, %.0f) t %d" % [float(now_c - last_c) / 1000.0, float(st_c["x"]), float(st_c["z"]), Time.get_ticks_msec()])
							last_c = now_c
							var dt_c := get_process_delta_time()
							game_c += dt_c
							var at_c := Vector2(float(st_c["x"]), float(st_c["z"]))
							sailed_c += at_c.distance_to(prev_c)
							still_c = still_c + dt_c if at_c.distance_to(prev_c) < 0.001 and game_c > 5.0 else 0.0
							prev_c = at_c
							if at_c.distance_to(goal_c) < 60.0:
								why_c = "arrived"
								break
							if still_c > 5.0:
								why_c = "STUCK (last ground %s)" % String(fleet.get("last_ground"))
								break
							var to_c := goal_c - at_c
							st_c["yaw"] = rotate_toward(float(st_c["yaw"]), atan2(-to_c.x, -to_c.y), deg_to_rad(10.0) * dt_c)
						_lines.append("COURSE to (%.0f, %.0f): %s after %.1f s (%.0f game s), %.0f m sailed from (%.0f, %.0f) to (%.0f, %.0f), hull %.0f -> %.0f, worst frame %.1f ms, frames over 40 ms [%s]" % [goal_c.x, goal_c.y, why_c,
							(Time.get_ticks_msec() - began_c) / 1000.0, game_c, sailed_c, from_c.x, from_c.y, float(st_c["x"]), float(st_c["z"]), hull_c, float(st_c["hull"]), worst_c, ", ".join(spikes_c)])
					_:
						_lines.append(String(fleet.call("status")))
		"port":  # sea step 6: !port go [id] | stall <id> | rest <id> [dread] | open | close | tab <n> | press <button text> | money <chips> <doubloons> | status <note>
			var sea_p: Node = session.call("sea")
			var port_p: Node = sea_p.get("port") if sea_p != null else null
			var sub_p := words[1] if words.size() > 1 else "status"
			if port_p == null:
				_lines.append("port: no sea")
			elif sub_p == "go":  # "!port go [id]": at that port's dock (default home)
				var home: Dictionary = port_p.get("rules").call("port", words[2] if words.size() > 2 else "home")
				player.call("teleport", sea_p.call("world_of", Vector3(float(home["dock"][0]), 30.0, float(home["dock"][1]))), 0.0)
			elif sub_p == "stall":  # "!port stall <id>": (sea step 13 R2a) beside that port's stall, facing it, and what F says there
				var stall_p: Node3D = (port_p.get("_stalls") as Dictionary).get(words[2] if words.size() > 2 else "", null)
				if stall_p != null:
					player.call("teleport", stall_p.global_position + stall_p.global_transform.basis.z * 1.8 + Vector3(0.0, 0.5, 0.0), 0.0)
					await get_tree().create_timer(0.8, true, false, true).timeout
					player.call("look_at_point", stall_p.global_position + Vector3(0.0, 1.0, 0.0))
				_lines.append("PORT stall %s: found %s, here '%s', prompt '%s', stall at %s yaw %.0f, me at %s" % [" ".join(words.slice(2)), str(stall_p != null), String(port_p.call("port_here")), String(port_p.call("prompt", "F")), str(stall_p.global_position) if stall_p != null else "-", rad_to_deg(stall_p.rotation.y) if stall_p != null else 0.0, str((player as Node3D).global_position)])
			elif sub_p == "rest":  # "!port rest <id> [dread]": (sea step 13 R2a) inside that port's rest house with that much Dread, hurt, then F
				var rp: Dictionary = port_p.get("rules").call("port", words[2])
				player.set("dread", int(words[3]) if words.size() > 3 else 3)
				(player.get("health") as Object).call("take_damage", 40.0)
				player.call("teleport", sea_p.call("world_of", Vector3(float(rp["rest"]["at"][0]), float(rp["rest"]["at"][2]) + 0.6, float(rp["rest"]["at"][1]))), 0.0)
				await get_tree().create_timer(1.2, true, false, true).timeout
				var before_r := "dread %d hp %.0f" % [int(player.get("dread")), float(player.get("health").get("hp"))]
				var said_r := String(port_p.call("prompt", "F"))
				var did_r: bool = port_p.call("interact")
				_lines.append("PORT rest %s: before %s, prompt '%s', interact %s -> dread %d hp %.0f, doubloons %d" % [words[2], before_r, said_r, str(did_r), int(player.get("dread")), float(player.get("health").get("hp")), int(session.call("doubloons").get("balance"))])
			elif sub_p == "open":
				_lines.append("PORT open: here '%s', prompt '%s'" % [String(port_p.call("port_here")), String(port_p.call("prompt", "F"))])
				port_p.call("open", "home")
			elif sub_p == "close":
				port_p.call("close")
			elif sub_p == "tab":
				port_p.get("window").set("tab", int(words[2]))
				port_p.get("window").queue_redraw()
				await get_tree().process_frame
				await get_tree().process_frame
			elif sub_p == "press":
				var label := " ".join(words.slice(2))
				var ok_p: bool = port_p.get("window").call("press", label)
				_lines.append("PORT press '%s': %s -> '%s'" % [label, str(ok_p), String(port_p.get("window").get("said"))])
				await get_tree().process_frame
			elif sub_p == "money":
				session.call("wallet").set("balance", int(words[2]))
				session.call("doubloons").set("balance", int(words[3]))
			else:
				var inv_p: RefCounted = player.get("inventory")
				var guns_p := 0
				for slot_p in int(inv_p.get("slot_count")):
					if not (inv_p.call("gun_at", slot_p) as Dictionary).is_empty():
						guns_p += 1
				_lines.append("PORT %s: chips %d, doubloons %d, guns in the backpack %d, sellable %d, oak planks %d, crane on %d ships" % [" ".join(words.slice(2)), int(session.call("wallet").get("balance")), int(session.call("doubloons").get("balance")), guns_p, (port_p.call("sellable") as Array).size(), int(sea_p.get("skills").get("bag").call("count", "oak_plank")), (sea_p.get("ships").get("crane").get("_cranes") as Dictionary).size()])
		"town":  # sea step 7: !town use <plot> <kind> | store put|take <item> [all] | door <plot> | effects | view | grow <0..1> | go <plot> | ledger | look <plot> [mark] | open <plot> [ledger] | close | choose <plot> | press <key> | set <plot> <level> | stock (materials + doubloons) | wait_level <plot> <level> | status <note>
			var sea_t: Node = session.call("sea")
			var town_t: Node = sea_t.get("town") if sea_t != null else null
			var sub_t := words[1] if words.size() > 1 else "status"
			if town_t == null:
				_lines.append("town: no sea")
			elif sub_t in ["go", "ledger", "look"]:
				var id_t := words[2] if words.size() > 2 and sub_t != "ledger" else "harbour_master"
				var at_t: Node3D = town_t.call("marker", id_t, "Ledger") if sub_t == "ledger" else (town_t.get("_plots")[id_t]["sign"] if (town_t.get("_plots") as Dictionary).has(id_t) else null)
				if sub_t == "look":
					var holder_t: Node3D = town_t.get("_plots")[id_t]["holder"]
					var front_t: Vector3 = holder_t.global_basis * Vector3(0, 0, -1)
					var far_t := float(words[3]) if words.size() > 3 else 26.0
					player.call("teleport", holder_t.global_position + front_t * far_t + holder_t.global_basis * Vector3(far_t * 0.35, 0, 0) + Vector3(0, 3.0, 0), 0.0)
					await get_tree().create_timer(0.3).timeout
					player.call("look_at_point", holder_t.global_position + Vector3(0, 4.0, 0))
				elif at_t != null:
					var out_t: Vector3 = at_t.global_position + (at_t.global_basis * Vector3(0, 0, -1.6) if sub_t == "go" else Vector3.ZERO)
					player.call("teleport", out_t + Vector3(0, 1.0, 0), 0.0)
					await get_tree().create_timer(0.4).timeout
					_lines.append("TOWN at %s: prompt '%s', port '%s'" % [id_t if sub_t != "ledger" else "ledger", String(sea_t.call("prompt", "F")), String(sea_t.get("port").call("prompt", "F"))])
				else:
					_lines.append("TOWN %s: no such place yet (built %s)" % [id_t, str(town_t.get("built"))])
			elif sub_t == "counter":
				var c_t: Node3D = town_t.call("marker", "harbour_master", "Counter")
				if c_t != null:
					player.call("teleport", c_t.global_position + Vector3(0, 1.0, 0), 0.0)
					await get_tree().create_timer(0.4).timeout
				_lines.append("TOWN counter: port prompt '%s'" % String(sea_t.get("port").call("prompt", "F")))
			elif sub_t == "open":
				town_t.call("open", words[2] if words.size() > 2 else "harbour_master", words.size() > 3)
			elif sub_t in ["close", "close_store"]:
				town_t.call("close")
				town_t.call("close_store")
			elif sub_t == "choose":
				town_t.get("window").set("chosen", words[2])
				town_t.get("window").queue_redraw()
				await get_tree().process_frame
			elif sub_t == "press":
				town_t.get("window").queue_redraw()
				await get_tree().process_frame
				await get_tree().process_frame
				var ok_t: bool = town_t.get("window").call("press", " ".join(words.slice(2)))
				await get_tree().process_frame
				_lines.append("TOWN press '%s': %s -> '%s'" % [" ".join(words.slice(2)), str(ok_t), String(town_t.get("said"))])
			elif sub_t == "set":
				town_t.get("rules").get("levels")[words[2]] = int(words[3])
			elif sub_t == "use":  # !town use <plot> <service kind>
				_lines.append("TOWN use %s %s: %s" % [words[2], words[3], String(town_t.call("use", words[2], words[3]))])
				await get_tree().process_frame
			elif sub_t == "store":  # !town store put|take <item> [all]
				_lines.append("TOWN store %s: %s; chest %s, bag %s %d" % [" ".join(words.slice(2)), str(town_t.get("store_window").call("press", " ".join(words.slice(2)))) + " " + String(town_t.get("store_window").get("said")), str((town_t.call("chest") as RefCounted).call("to_list")), words[3], int(sea_t.get("skills").get("bag").call("count", words[3]))])
			elif sub_t == "door":  # stand at a building's door
				var door_t: Node3D = town_t.call("marker", words[2], "Door")
				if door_t != null:
					player.call("teleport", door_t.global_position + Vector3(0, 1.0, 0), 0.0)
					await get_tree().create_timer(0.4).timeout
				_lines.append("TOWN door %s: prompt '%s'" % [words[2], String(sea_t.call("prompt", "F"))])
			elif sub_t == "panel":  # what the fantasy window shows (a station opened in town), then shut it
				var sk_t: Node = sea_t.get("skills")
				var pn_t: Node = sk_t.get("panel")
				var gal: Dictionary = {}
				for rc: Dictionary in sk_t.get("skilling")["recipes"]:
					if String(rc["id"]) == "build_galleon":
						gal = rc
				_lines.append("TOWN panel: open %s station %s, recipes there %d, galleon '%s' cost %s, finer %.2f" % [str(pn_t.visible), String(pn_t.get("station")), (sk_t.get("work").call("recipes", String(pn_t.get("station"))) as Array).size(), String(sk_t.get("work").call("cannot_make", gal)), str(sk_t.get("work").call("cost_of", gal)), float(sk_t.get("town_finer"))])
				if words.size() > 2:
					sk_t.call("close_panel")
			elif sub_t == "people":
				var pc: Vector2i = town_t.get("people").call("counts")
				_lines.append("TOWN people: residents %d, townsfolk %d, moored %d, boons speed %.0f damage %.0f regen %.3f, card place %s, tcg near %s, beacon %s" % [pc.x, pc.y, (town_t.call("moored") as Array).size(), float(player.call("boon", "speed_pct")), float(player.call("boon", "damage_pct")), float(player.call("boon", "regen_pct")), str(not (town_t.get("_cards") as Dictionary).is_empty()), str(session.get("_tcg").call("spot_near", player.global_position)), str(town_t.get("_beacon") != null and (town_t.get("_beacon") as Node3D).visible)])
			elif sub_t == "talk":  # stand by a building's resident
				var rn: Variant = (town_t.get("people").get("_residents") as Dictionary).get(words[2])
				if rn != null:
					var body_r: Node3D = rn["node"]
					player.call("teleport", body_r.global_position + body_r.global_basis * Vector3(0, 1.0, -1.6), 0.0)
					await get_tree().create_timer(0.4).timeout
				_lines.append("TOWN talk %s: prompt '%s'" % [words[2], String(sea_t.call("prompt", "F"))])
			elif sub_t == "cards":  # stand at the tavern's card table
				var ct: Dictionary = town_t.get("_cards")
				if not ct.is_empty():
					player.call("teleport", (ct["card_table"] as Node3D).global_position + Vector3(0, 1.0, 1.4), 0.0)
					await get_tree().create_timer(0.4).timeout
					player.call("look_at_point", (ct["card_table"] as Node3D).global_position)
				_lines.append("TOWN cards: tcg near %s, prompt '%s'" % [str(session.get("_tcg").call("spot_near", player.global_position)), String(session.call("_prompt"))])
			elif sub_t == "moor":  # anchor ship n (default 0) at berth k
				var fl: Node = sea_t.get("ships")
				var sh: Node = (fl.get("ships") as Array)[int(words[3]) if words.size() > 3 else 0]
				var b: Array = (town_t.get("rules").get("cfg")["berths"] as Array)[int(words[2])]
				var st_m: Dictionary = sh.get("state")
				st_m["x"] = float(b[0])
				st_m["z"] = float(b[1])
				st_m["anchored"] = true
				st_m["hull"] = float(st_m["hull"]) * 0.5
				_lines.append("TOWN moor: ship hull %.0f" % float(st_m["hull"]))
			elif sub_t == "hull":
				var st_h: Dictionary = ((sea_t.get("ships").get("ships") as Array)[0] as Node).get("state")
				_lines.append("TOWN hull %s: %.0f" % [" ".join(words.slice(2)), float(st_h["hull"])])
			elif sub_t == "effects":
				var r_e: RefCounted = town_t.get("rules")
				_lines.append("TOWN effects: sell x%.2f, build share %.2f, mend x%.2f, finer %.2f, chest %d slots shared %d, rest %.2f; shop has %d goods; galleon lock '%s'" % [float(r_e.call("effect", "harbour_master", "sell_mult", 1.0)), float(r_e.call("effect", "shipyard", "build_share", 1.0)), float(r_e.call("effect", "shipyard", "mend_mult", 1.0)), float(r_e.call("effect", "workshop", "finer", 0.0)), int(r_e.call("effect", "storage", "slots", 0)), int(r_e.call("effect", "storage", "shared", 0)), float(r_e.call("effect", "garden", "rest_heal", 0.0)), (sea_t.get("port").call("stock") as Array).size(), String(r_e.call("recipe_lock", {"town": {"plot": "shipyard", "level": 4}}))])
			elif sub_t == "grow":  # every plot to this share of its top level
				var rules_t: RefCounted = town_t.get("rules")
				for id_g: String in rules_t.call("ids"):
					rules_t.get("levels")[id_g] = roundi(float(words[2]) * float(rules_t.call("top", id_g)))
			elif sub_t == "view":  # from the trophy hall's plot, up the hill, looking down the town to the harbour
				var th_t: Node3D = town_t.get("_plots")["trophy_hall"]["holder"]
				player.call("teleport", th_t.global_position + Vector3(-6.0, 4.0, -22.0), 0.0)
				await get_tree().create_timer(0.4).timeout
				player.call("look_at_point", th_t.global_position + Vector3(120.0, -6.0, 10.0))
			elif sub_t == "hall":  # !town hall: what the trophy hall holds; !town hall in: stand inside the door, looking in
				var hall_t: Node = town_t.get("hall")
				if words.size() > 2 and words[2] == "in":
					var hd_t: Node3D = town_t.call("marker", "trophy_hall", "Door")
					var hh_t: Node3D = town_t.get("_plots")["trophy_hall"]["holder"]
					var in_t: Vector3 = hh_t.global_position.lerp(hd_t.global_position, 0.3)
					player.call("teleport", Vector3(in_t.x, hd_t.global_position.y + 1.5, in_t.z), 0.0)
					await get_tree().create_timer(0.6).timeout
					player.call("look_at_point", hh_t.global_position + Vector3(0, 1.2, 0) - (hd_t.global_position - hh_t.global_position) * 0.6)
					await get_tree().create_timer(0.4).timeout
				var room_t: Variant = hall_t.get("room")
				_lines.append("TOWN hall: level %d, cabinets %d, cases %d filled %s, plinths %d, legend %s, lamps %d lit %s, prompt '%s', card '%s'" % [int(town_t.get("rules").call("level", "trophy_hall")), (room_t.get("_cabinets") as Array).size() if room_t != null else 0, (hall_t.get("_case_spots") as Array).size(), str(hall_t.get("cases")), (hall_t.get("_plinths") as Array).size(), str(hall_t.get("_legend") != null), (hall_t.get("_lamps") as Array).size(), str(not (hall_t.get("_lamps") as Array).is_empty() and (hall_t.get("_lamps")[0] as Node3D).visible), String(sea_t.call("prompt", "F")), String((town_t.get("card_hud").get("trophy") as Dictionary).get("title", ""))])
			elif sub_t == "case":  # !town case <collection>: given its trophy, stand at its case, put it in
				sea_t.get("skills").call("give", "trophy_" + words[2], 1)
				for spot_c: Array in town_t.get("hall").get("_case_spots"):
					if String(spot_c[0]) == words[2]:
						var jar_c: Node3D = spot_c[1]
						var side_c := jar_c.get_parent_node_3d().global_basis * Vector3(0, 0, signf(jar_c.position.z) * 1.0)  # stand on that row's side of the table
						player.call("teleport", jar_c.global_position + Vector3(0, 1.0, 0.0) + side_c.normalized() * 0.95, 0.0)
						await get_tree().create_timer(0.4).timeout
				var pr_c := String(sea_t.call("prompt", "F"))
				var ok_c: bool = sea_t.call("interact")
				_lines.append("TOWN case %s: prompt '%s', interact %s, cases %s, trophy left %d" % [words[2], pr_c, str(ok_c), str(town_t.get("hall").get("cases")), int(sea_t.get("skills").get("bag").call("count", "trophy_" + words[2]))])
			elif sub_t == "plinth":  # !town plinth <region n> [give]: stand before that boss plinth, looking at it, and set its trophy (give = put the trophy in the bag first)
				var hall_p: Node = town_t.get("hall")
				var tro_p := String(hall_p.call("plinth_trophy", int(words[2])))
				if words.size() > 3 and tro_p != "":
					sea_t.get("skills").call("give", tro_p, 1)
				for spot_p: Array in hall_p.get("_plinths"):
					if int(spot_p[0]) == int(words[2]):
						var pl_p: Node3D = spot_p[1]
						player.call("teleport", pl_p.global_position + pl_p.global_basis.z.normalized() * 1.0 + Vector3(0, 1.0, 0), 0.0)
						await get_tree().create_timer(0.4).timeout
						player.call("look_at_point", pl_p.global_position + Vector3(0, 1.3, 0))
				await get_tree().create_timer(1.0, true, false, true).timeout
				var spot_p: Array = town_t.call("spot_here")
				var near_p := int(hall_p.call("plinth_near", player.global_position, player.call("view_forward")))
				_lines.append("  plinth spot %s, near %d, window %s, climbing %s, town prompt '%s', dungeon prompt '%s'" % [str(spot_p), near_p, str((town_t.get("window") as CanvasItem).visible), str(sea_t.get("swim").call("climbing")), String(town_t.call("prompt", "F")), String(sea_t.get("dungeons").call("prompt", "F"))])
				var pr_p := String(sea_t.call("prompt", "F"))
				var ok_p: bool = sea_t.call("interact")
				await get_tree().create_timer(0.4).timeout
				_lines.append("TOWN plinth %s: prompt '%s', interact %s, plinths %s, trophy left %d, card '%s'" % [words[2], pr_p, str(ok_p), str(hall_p.get("plinths")), int(sea_t.get("skills").get("bag").call("count", tro_p)) if tro_p != "" else -1, String((town_t.get("card_hud").get("trophy") as Dictionary).get("title", ""))])
			elif sub_t == "gallery":  # !town gallery [slot]: stand before painting slot n, looking at it
				var gal_t: Node = town_t.get("gallery")
				var frames_t: Array = gal_t.get("_frames")
				var k_t := int(words[2]) if words.size() > 2 else 0
				if k_t < frames_t.size():
					var fr_t: Node3D = frames_t[k_t][1]
					player.call("teleport", fr_t.global_position + fr_t.global_basis.z.normalized() * 2.0 - Vector3(0, 1.2, 0), 0.0)
					await get_tree().create_timer(0.5).timeout
					player.call("look_at_point", fr_t.global_position)
					await get_tree().create_timer(0.3).timeout
				_lines.append("TOWN gallery: level %d, frames %d, bought %s, prompt '%s', doubloons %d" % [int(town_t.get("rules").call("level", "gallery")), frames_t.size(), str(gal_t.get("bought")), String(sea_t.call("prompt", "F")), int(session.call("doubloons").get("balance"))])
			elif sub_t == "hide":  # !town hide plots|houses|people|hall_room <on|off>: what costs what in a view (measuring)
				var on_h := words.size() < 4 or words[3] != "off"
				match words[2]:
					"plots":
						for id_h: String in town_t.get("_plots"):
							(town_t.get("_plots")[id_h]["holder"] as Node3D).visible = not on_h
					"houses":
						for e_h: Dictionary in town_t.get("_houses"):
							(e_h["holder"] as Node3D).visible = not on_h
					"people":
						(town_t.get("people") as Node3D).visible = not on_h
					"island":
						for n_h in sea_t.find_children("*isle_start*", "", true, false):
							(n_h as Node3D).visible = not on_h
					_:  # one plot by its id
						if (town_t.get("_plots") as Dictionary).has(words[2]):
							(town_t.get("_plots")[words[2]]["holder"] as Node3D).visible = not on_h
			elif sub_t == "tris":  # !town tris <plot>: the heaviest drawn pieces under that plot (measuring)
				var rows_t: Array = []
				for n_t in (town_t.get("_plots")[words[2]]["holder"] as Node).find_children("*", "GeometryInstance3D", true, false):
					var g_t := n_t as GeometryInstance3D
					var mesh_t: Mesh = null
					var count_t := 1
					if g_t is MeshInstance3D:
						mesh_t = (g_t as MeshInstance3D).mesh
					elif g_t is MultiMeshInstance3D and (g_t as MultiMeshInstance3D).multimesh != null:
						mesh_t = (g_t as MultiMeshInstance3D).multimesh.mesh
						count_t = (g_t as MultiMeshInstance3D).multimesh.visible_instance_count if (g_t as MultiMeshInstance3D).multimesh.visible_instance_count >= 0 else (g_t as MultiMeshInstance3D).multimesh.instance_count
					if mesh_t == null:
						continue
					var tri_t := 0
					for k_t in mesh_t.get_surface_count():
						var arr_t: Array = mesh_t.surface_get_arrays(k_t)
						var idx_t: Variant = arr_t[Mesh.ARRAY_INDEX]
						tri_t += floori(float((idx_t as PackedInt32Array).size() if idx_t != null else (arr_t[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3.0)
					rows_t.append([tri_t * count_t, str(g_t.get_path()).right(70), g_t.is_visible_in_tree()])
				rows_t.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) > int(b[0]))
				_lines.append("TOWN tris %s: %s" % [words[2], str(rows_t.slice(0, 8))])
			elif sub_t == "up":  # !town up <plot>: the upgrade button (a guest asks the host)
				_lines.append("TOWN up %s: %s" % [words[2], String(town_t.call("upgrade", words[2]))])
			elif sub_t == "crew":  # the crew chest's goods and the hall / gallery as this copy sees them
				_lines.append("TOWN crew %s: chest %s, cases %s, paintings %s, doubloons %d, damage boon %.0f" % [" ".join(words.slice(2)), str((town_t.get("crew_chest") as RefCounted).call("to_list")), str(town_t.get("hall").get("cases")), str(town_t.get("gallery").get("bought")), int(session.call("doubloons").get("balance")), float(player.call("boon", "damage_pct"))])
			elif sub_t == "wait":  # !town wait case|paint|boon <id>: up to 60 s until it is so here
				var until_w := Time.get_ticks_msec() + 60000
				while Time.get_ticks_msec() < until_w:
					if words[2] == "case" and (town_t.get("hall").get("cases") as Dictionary).has(words[3]):
						break
					if words[2] == "paint" and (town_t.get("gallery").get("bought") as Array).has(words[3]):
						break
					if words[2] == "boon" and float(player.call("boon", words[3])) > 0.0:
						break
					if words[2] == "chest" and str((town_t.get("crew_chest") as RefCounted).call("to_list")).contains(words[3]):
						break
					await get_tree().create_timer(0.5).timeout
				_lines.append("TOWN wait %s %s: %s" % [words[2], words[3], "yes" if Time.get_ticks_msec() < until_w else "TIMED OUT"])
			elif sub_t == "nobars":  # empty the bag of ore and bars (they may not pass a painting)
				var bag_n: RefCounted = sea_t.get("skills").get("bag")
				for id_n: String in bag_n.call("all_ids"):
					if (id_n.ends_with("_ore") or id_n.ends_with("_bar")) and int(bag_n.call("count", id_n)) > 0:
						bag_n.call("remove", id_n, int(bag_n.call("count", id_n)))
			elif sub_t == "step":  # !town step: press interact where the player stands (a painting: the trip)
				var pr_s := String(sea_t.call("prompt", "F"))
				var ok_s: bool = sea_t.call("interact")
				await get_tree().create_timer(1.5).timeout
				_lines.append("TOWN step: prompt '%s', interact %s, in sea %s, in fantasy %s" % [pr_s, str(ok_s), str(session.get("_in_sea")), str(session.get("_in_fantasy"))])
			elif sub_t == "stock":
				for item_t in ["oak_plank", "palm_plank", "stormoak_plank", "iron_bar", "copper_bar", "skysteel_bar", "sailcloth", "cut_gem", "brilliant_gem"]:
					sea_t.get("skills").call("give", item_t, 600)
				session.call("doubloons").set("balance", 20000)
			elif sub_t == "wait_level":
				var until_t := Time.get_ticks_msec() + 30000
				while Time.get_ticks_msec() < until_t and int(town_t.get("rules").call("level", words[2])) < int(words[3]):
					await get_tree().create_timer(0.5).timeout
				_lines.append("TOWN wait %s >= %s: %d" % [words[2], words[3], int(town_t.get("rules").call("level", words[2]))])
			else:
				_lines.append("TOWN %s: %s, doubloons %d, oak planks %d" % [" ".join(words.slice(2)), String(town_t.call("status")), int(session.call("doubloons").get("balance")), int(sea_t.get("skills").get("bag").call("count", "oak_plank"))])
		"portart":  # sea step 7b-4: !portart go <island|aurelind> (stand before that return painting) | back (step in) | status
			var pp: Dictionary = session.get("_port_paintings")
			if words.size() > 2 and words[1] == "go" and pp.has(words[2]):
				var at_pp: Vector3 = pp[words[2]]
				player.call("teleport", at_pp + Vector3(0, 1.0, 3.0), 0.0)
				await get_tree().create_timer(0.5).timeout
				player.call("look_at_point", at_pp + Vector3(0, 2.0, 0))
			elif words.size() > 1 and words[1] == "back":
				session.call("port_travel")
				await get_tree().create_timer(3.0).timeout
			_lines.append("PORTART %s: hung %s, near '%s', prompt '%s', in sea %s, in fantasy %s" % [" ".join(words.slice(1)), str(pp.keys()), String(session.call("_port_painting_near")), String(session.call("_prompt")), str(session.get("_in_sea")), str(session.get("_in_fantasy"))])
		"chart":  # sea step 6: !chart open | close | pin <x> <z> | status <note>
			var sea_c2: Node = session.call("sea")
			if sea_c2 == null:
				_lines.append("chart: no sea")
			elif words.size() > 1 and words[1] in ["open", "close"]:
				if bool(sea_c2.get("chart_window").visible) != (words[1] == "open"):
					sea_c2.call("toggle_chart")
			elif words.size() > 3 and words[1] == "pin":
				sea_c2.get("chart").call("toggle_pin", Vector2(float(words[2]), float(words[3])))
			else:
				var ch: RefCounted = sea_c2.get("chart")
				var here_c: Vector3 = sea_c2.call("local_of", player.global_position)
				_lines.append("CHART %s: square %s, squares complete %d, explored %s, unfinished %s, pins %d, secrets shown %d, saved %d bytes" % [" ".join(words.slice(1)), String(ch.call("square_name", ch.call("square_of", here_c.x, here_c.z))), int(ch.call("complete_count")), str((ch.get("explored") as Dictionary).keys()), str((ch.call("unfinished") as Array).map(func(q: Vector2i) -> String: return String(ch.call("square_name", q)))), (ch.get("pins") as Array).size(), (sea_c2.call("chart_secrets") as Array).size(), JSON.stringify(ch.call("to_dict")).length()])
		"crane":  # sea step 5e: !crane post (stand at the crane of the ship in use) | use | status <note>
			var sea_k: Node = session.call("sea")
			var fleet_k: Node = sea_k.get("ships") if sea_k != null else null
			var crane_k: Node = fleet_k.get("crane") if fleet_k != null else null
			var sub_k := words[1] if words.size() > 1 else "status"
			if crane_k == null:
				_lines.append("crane: no sea")
			elif sub_k == "post":
				var ship_k: Node3D = (fleet_k.get("ships") as Array)[clampi(_ship_i, 0, (fleet_k.get("ships") as Array).size() - 1)]
				var spot_k: Array = load("res://game/sea_crane.gd").spot_of(ship_k.get("spec"))
				player.call("teleport", ship_k.call("deck_spot", [float(spot_k[0]) - signf(float(spot_k[0])) * 0.9, float(spot_k[1])], 0.3), 0.0)
				player.call("look_at_point", ship_k.global_transform * Vector3(float(spot_k[0]) * 3.0, 0.0, float(spot_k[1])))
			elif sub_k == "use":
				_lines.append("CRANE use: '%s'" % String(crane_k.call("prompt", "F")))
				crane_k.set("dev_use", true)
			else:
				var seen_k: Variant = session.get("net").get_node_or_null("Sea").get("crane_seen") if session.get("net") != null and session.get("net").get_node_or_null("Sea") != null else 0
				_lines.append("CRANE %s: %s; logbook found %d; others' hauls seen here %s" % [" ".join(words.slice(2)), String(crane_k.call("status")), (sea_k.get("salvage").get("book").get("found") as Dictionary).size(), str(seen_k)])
		"board":  # sea step 5d-3: !board rail <ship n> | do | status <note> | wait_lash | wait_plank | wait_none | cross
			var sea_b: Node = session.call("sea")
			var fleet_b: Node = sea_b.get("ships") if sea_b != null else null
			var board: Node = fleet_b.get("boarding") if fleet_b != null else null
			var sub_b := words[1] if words.size() > 1 else "status"
			if board == null:
				_lines.append("board: no sea")
			elif sub_b == "rail":  # stand at our ship's rail, on the side towards ship n
				var all_b: Array = fleet_b.get("ships")
				var ours: Node3D = all_b[clampi(_ship_i, 0, all_b.size() - 1)]
				var theirs_b: Node3D = all_b[clampi(int(words[2]) if words.size() > 2 else 1, 0, all_b.size() - 1)]
				var rail: Vector2 = board.call("rail_point", ours, ours.global_transform.affine_inverse() * theirs_b.global_position + Vector3(0, 0, float(words[3]) if words.size() > 3 else 0.0))  # "!board rail 1 3": 3 m further aft
				player.call("teleport", ours.call("deck_spot", [rail.x - signf(rail.x) * 0.7, rail.y], 0.3), 0.0)
				player.call("look_at_point", theirs_b.global_position + Vector3(0, 1.5, 0))
			elif sub_b == "do":
				_lines.append("BOARD do: '%s' -> %s" % [String(board.call("prompt", "F")), str(board.call("interact"))])
			elif sub_b.begins_with("wait_"):
				var began_b := Time.get_ticks_msec()
				while Time.get_ticks_msec() - began_b < 60000:
					var n_l := (board.get("lashes") as Array).size()
					var n_p := (board.get("planks") as Array).size()
					if (sub_b == "wait_lash" and n_l > 0) or (sub_b == "wait_plank" and n_p > 0) or (sub_b == "wait_none" and n_l == 0 and n_p == 0):
						break
					await get_tree().create_timer(0.5, true, false, true).timeout
			elif sub_b == "cross":  # walk over the first plank to the other ship (the real move keys)
				var plank_c: Array = board.get("planks")
				if plank_c.is_empty():
					_lines.append("BOARD cross: no plank")
				else:
					var p0: Dictionary = plank_c[0]
					var start_ship: Node3D = fleet_b.call("ship_aboard")
					var far_ship: Node3D = p0["b"] if start_ship == p0["a"] else p0["a"]
					var far_p: Vector2 = p0["pb"] if far_ship == p0["b"] else p0["pa"]
					var near_p: Vector2 = p0["pa"] if far_ship == p0["b"] else p0["pb"]
					player.call("teleport", board.call("ramp_foot", start_ship, near_p) + Vector3(0, 0.3, 0), 0.0)
					await get_tree().create_timer(0.3, true, false, true).timeout
					var began_x := Time.get_ticks_msec()
					var lowest := INF
					Input.action_press("move_forward")
					while Time.get_ticks_msec() - began_x < 12000 and fleet_b.call("ship_aboard") != far_ship:
						player.call("look_at_point", (board.call("ramp_foot", far_ship, far_p) as Vector3) + Vector3(0, 1.6, 0))
						lowest = minf(lowest, player.global_position.y - float(sea_b.call("water_height", player.global_position)))
						await get_tree().process_frame
					await get_tree().create_timer(0.6, true, false, true).timeout
					Input.action_release("move_forward")
					var arrived: bool = fleet_b.call("ship_aboard") == far_ship
					_lines.append("BOARD cross: %s after %.1f s, lowest %.1f m above the sea, swimming %s" % ["ON the other ship" if arrived else "NOT across", (Time.get_ticks_msec() - began_x) / 1000.0, lowest, str(player.get("swimming"))])
			else:
				var ships_b: Array = fleet_b.get("ships")
				var hold_b := PackedStringArray()
				for ship_b: Node in ships_b:
					hold_b.append("%s (%.0f, %.0f) yaw %.0f" % [String(ship_b.get("state")["ship"]), float(ship_b.get("state")["x"]), float(ship_b.get("state")["z"]), rad_to_deg(float(ship_b.get("state")["yaw"]))])
				var asks: Variant = session.get("net").get_node_or_null("Sea").get("board_log") if session.get("net") != null and session.get("net").get_node_or_null("Sea") != null else PackedStringArray()
				_lines.append("BOARD %s: %s; ships %s; aboard %d; host asks %s" % [" ".join(words.slice(2)), String(board.call("status")), ", ".join(hold_b), ships_b.find(fleet_b.call("ship_aboard")), str(asks)])
		"cannon":  # sea step 5d-2: !cannon target <ship n> (sit at the cannon facing it and aim) | fire | wait_ships <n> | status <note> | leave
			var sea_c: Node = session.call("sea")
			var fleet_c: Node = sea_c.get("ships") if sea_c != null else null
			var guns: Node = fleet_c.get("cannons") if fleet_c != null else null
			var sub := words[1] if words.size() > 1 else "status"
			if guns == null:
				_lines.append("cannon: no sea")
			elif sub == "wait_ships":
				var began_c := Time.get_ticks_msec()
				while Time.get_ticks_msec() - began_c < 60000 and (fleet_c.get("ships") as Array).size() < int(words[2]):
					await get_tree().create_timer(0.5, true, false, true).timeout
			elif sub == "target":
				var all: Array = fleet_c.get("ships")
				var mine: Node3D = all[clampi(_ship_i, 0, all.size() - 1)]
				var aim_at: Node3D = all[clampi(int(words[2]) if words.size() > 2 else 1, 0, all.size() - 1)]
				var best := -1
				var best_dot := -2.0
				var list_c: Array = (guns.get("_guns") as Dictionary).get(mine, [])
				for i in list_c.size():
					var holder: Node3D = list_c[i]["holder"]
					var outward := holder.global_transform.basis * (list_c[i]["m"] as Vector3)
					var dot := outward.normalized().dot((aim_at.global_position - holder.global_position).normalized())
					if dot > best_dot:
						best_dot = dot
						best = i
				if best >= 0:
					guns.call("sit", mine, best)
					player.call("teleport", mine.call("deck_spot", [float(list_c[best]["spot"][0]) - float(list_c[best]["side"]) * 1.3, float(list_c[best]["spot"][1])], 0.3), 0.0)
					player.call("look_at_point", aim_at.global_position + Vector3(0, 2.0, 0))
					var holder_b: Node3D = list_c[best]["holder"]
					guns.set("dev_target", aim_at)
					_lines.append("CANNON target ship %d: cannon %d (facing %.2f), %.0f m" % [all.find(aim_at), best, best_dot, aim_at.global_position.distance_to(holder_b.global_position)])
			elif sub == "fire":
				guns.set("dev_fire", true)
			elif sub == "leave":
				guns.call("stand_up")
			else:
				var hulls: Array = []
				for ship_c: Node in fleet_c.get("ships"):
					hulls.append("%s %.0f%s" % [String(ship_c.get("state")["ship"]), float(ship_c.get("state")["hull"]), " holed %s" % str(ship_c.get("state")["leaks"]) if float(load("res://core/sea/hull_rules.gd").new({}).holes(ship_c.get("state"))) > 0.0 else ""])
				_lines.append("CANNON %s: %s; hulls %s" % [" ".join(words.slice(2)), String(guns.call("status")), ", ".join(hulls)])
		"isle":  # island paths (director: every place reachable by a path that can be walked): !isle routes [island] | walk [place|all] [island] [snap] | ghosts | lookghost | wait_ghost [m]
			var sea_isle: Node = session.call("sea")
			if sea_isle == null:
				_lines.append("isle: no sea (use /tp sea first)")
			elif words.size() > 1 and words[1] in ["ghosts", "lookghost", "wait_ghost"]:  # online: the other players on the island as this machine shows them
				var bodies: Array = session.get("net").call("target_nodes") if session.get("net") != null else []
				if words[1] == "wait_ghost":  # "!isle wait_ghost 300": wait (up to 90 s) for another player within that many metres
					var began := Time.get_ticks_msec()
					var within := float(words[2]) if words.size() > 2 else 300.0
					while Time.get_ticks_msec() - began < 90000:
						bodies = session.get("net").call("target_nodes")
						if bodies.any(func(b: Node3D) -> bool: return b.global_position.distance_to(player.global_position) < within):
							break
						await get_tree().create_timer(0.5, true, false, true).timeout
				var island_at := Vector2.ZERO
				for island: Dictionary in sea_isle.get("islands").get("_cfg")["islands"]:
					if String(island["id"]) == "start":
						island_at = Vector2(float(island["pos"][0]), float(island["pos"][1]))
				var me: Vector3 = sea_isle.call("local_of", player.global_position)
				var notes := PackedStringArray(["me at island (%.0f, %.1f, %.0f)" % [me.x - island_at.x, me.y, me.z - island_at.y]])
				var nearest: Node3D = null
				for body: Node3D in bodies:
					var there: Vector3 = sea_isle.call("local_of", body.global_position)
					var down := PhysicsRayQueryParameters3D.create(body.global_position + Vector3(0, 2.0, 0), body.global_position + Vector3(0, -30.0, 0))
					down.exclude = [player.get_rid()]
					down.collision_mask = 1  # the ground only: ghosts are on layer 8 (shots only) and would be hit first
					var hit := player.get_world_3d().direct_space_state.intersect_ray(down)
					var gap := "no ground under" if hit.is_empty() else "%.2f m above the ground" % (body.global_position.y - (hit["position"] as Vector3).y)
					notes.append("other at island (%.0f, %.1f, %.0f), %.0f m from me, %s, swimming %s" % [there.x - island_at.x, there.y, there.z - island_at.y, body.global_position.distance_to(player.global_position), gap, str(body.get("_swimming"))])
					if nearest == null or body.global_position.distance_to(player.global_position) < nearest.global_position.distance_to(player.global_position):
						nearest = body
				var shown: Dictionary = (sea_isle.get("islands").get("_shown") as Dictionary).get("start", {})
				if shown.get("full") != null and (shown["full"] as Node).has_node("Stream"):
					notes.append("start island chunks (all, solid, clutter) %s" % str((shown["full"] as Node).get_node("Stream").call("chunk_counts")))
				else:
					notes.append("start island not loaded here")
				_lines.append("ISLE GHOSTS " + "; ".join(notes))
				if words[1] == "lookghost" and nearest != null:
					player.call("look_at_point", nearest.global_position + Vector3(0, 1.2, 0))
			elif words.size() > 7 and words[1] == "scan":  # "!isle scan <island> x0 z0 x1 z1 step": (sea step 13g) island-local grid: ground height and '#' where a standing body would not fit
				for island_s: Dictionary in sea_isle.get("islands").get("_cfg")["islands"]:
					if String(island_s["id"]) == words[2]:
						var space_s := (player as Node3D).get_world_3d().direct_space_state
						var body_s := CapsuleShape3D.new()
						body_s.radius = 0.4
						body_s.height = 1.7
						var fit_s := PhysicsShapeQueryParameters3D.new()
						fit_s.shape = body_s
						fit_s.exclude = [player.get_rid()]
						fit_s.collision_mask = 1
						var step_s := float(words[7])
						var z_s := float(words[4])
						while z_s <= float(words[6]) + 0.01:
							var row := PackedStringArray()
							var x_s := float(words[3])
							while x_s <= float(words[5]) + 0.01:
								var top: Vector3 = sea_isle.call("world_of", Vector3(float(island_s["pos"][0]) + x_s, 30.0, float(island_s["pos"][1]) + z_s))
								var down_s := PhysicsRayQueryParameters3D.create(top, top + Vector3(0, -40.0, 0), 1)
								down_s.exclude = [player.get_rid()]
								var hit_s := space_s.intersect_ray(down_s)
								if hit_s.is_empty():
									row.append("  -  ")
								else:
									var y_s := float((sea_isle.call("local_of", hit_s["position"]) as Vector3).y)
									fit_s.transform = Transform3D(Basis(), (hit_s["position"] as Vector3) + Vector3(0, 0.45 + 0.85 + 0.05, 0))
									row.append("%5.1f%s" % [y_s, "#" if not space_s.intersect_shape(fit_s, 1).is_empty() else " "])
								x_s += step_s
							_lines.append("SCAN z %6.1f |%s" % [z_s, "".join(row)])
							z_s += step_s
			elif words.size() > 1 and words[1] == "builds":  # "!isle builds": ms of each island's last full build, cumulative: model load, instance, list read, ground + props, water (sea step 13g)
				_lines.append("ISLE BUILDS %s | retired %s | events %s" % [str(sea_isle.get("islands").get("build_ms")), str(sea_isle.get("islands").get("retired")), str(sea_isle.get("islands").get("events"))])
			elif words.size() > 3 and words[1] == "view":  # "!isle view <island> <place n> [m] [compass deg]": (sea step 13g look pictures) on the ground that far from that set piece (default 18 m, toward the landing), facing it
				for island_v: Dictionary in sea_isle.get("islands").get("_cfg")["islands"]:
					if String(island_v["id"]) == words[2] and island_v.has("props"):
						var data_v: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/sea/isles/%s.json" % String(island_v["props"])))
						var piece_v: Array = data_v["places"][clampi(int(words[3]), 0, (data_v["places"] as Array).size() - 1)]
						var origin_v := Vector2(float(island_v["pos"][0]), float(island_v["pos"][1]))
						var at_v := Vector2(float(piece_v[1]), float(piece_v[3]))
						var land_v: Array = data_v["pois"][String(data_v["start"])]
						var dir_v := (Vector2(float(land_v[0]), float(land_v[1])) - at_v).normalized()
						if words.size() > 5:
							dir_v = Vector2(sin(deg_to_rad(float(words[5]))), -cos(deg_to_rad(float(words[5]))))
						var stand_v := at_v + dir_v * (float(words[4]) if words.size() > 4 else 18.0)
						player.call("teleport", sea_isle.call("world_of", Vector3(origin_v.x + stand_v.x, 140.0, origin_v.y + stand_v.y)), 0.0)
						var waited_v := 0.0
						await get_tree().create_timer(0.5, true, false, true).timeout  # (the floor flag is the old spot's until he has moved)
						while waited_v < 20.0 and not player.is_on_floor():
							await get_tree().create_timer(0.25, true, false, true).timeout
							waited_v += 0.25
						await get_tree().create_timer(1.0, true, false, true).timeout
						player.call("look_at_point", sea_isle.call("world_of", Vector3(origin_v.x + at_v.x, float(piece_v[2]) + 2.0, origin_v.y + at_v.y)))
						_lines.append("ISLE VIEW %s %s (%s): stand at island (%.0f, %.0f), %.1f m up, on floor %s" % [words[2], words[3], String(piece_v[0]), stand_v.x, stand_v.y, (sea_isle.call("local_of", player.global_position) as Vector3).y, str(player.is_on_floor())])
			elif words.size() > 1 and words[1] == "walk":
				var walker := IsleWalker.new()
				add_child(walker)
				var pictures := func(shot: String) -> void:
					await _stage(renderer, shot, 0.2)
				await walker.walk(player as CharacterBody3D, sea_isle, words[3] if words.size() > 3 else "", words[2] if words.size() > 2 else "all", pictures if words.has("snap") else Callable())
				_lines.append_array(walker.lines)
				walker.queue_free()
			else:
				var wanted := words[2] if words.size() > 2 else "start"
				for island: Dictionary in sea_isle.get("islands").get("_cfg")["islands"]:
					if String(island["id"]) == wanted and island.has("props"):
						var routes := IsleRoutes.new(JSON.parse_string(FileAccess.get_file_as_string("res://data/sea/isles/%s.json" % String(island["props"]))))
						var found := routes.problems()
						_lines.append("ROUTES %s: %d places, %d path points, problems %d %s" % [wanted, routes.pois.size(), routes.points.size(), found.size(), "; ".join(found)])
		"swim":  # sea swimming (step 5b): !swim status | drop <x> <z> | spot <n> | take | ladder | rope | stamina <n> | log
			var sea_w: Node = session.call("sea")
			if sea_w == null:
				_lines.append("swim: no sea (use /tp sea first)")
			else:
				var swim_n: Node = sea_w.get("swim")
				var salv: Node = sea_w.get("salvage")
				var first_ship: Node = (sea_w.get("ships").get("ships") as Array)[0]
				match words[1] if words.size() > 1 else "status":
					"drop":
						player.call("teleport", sea_w.call("world_of", Vector3(float(words[2]), -1.0, float(words[3]))), 0.0)
					"spot":
						salv.call("dev_to_spot", int(words[2]) if words.size() > 2 else 0)
					"take":
						_lines.append("take: %s" % str(salv.call("interact")))
					"ladder":
						var foot: Vector3 = first_ship.global_transform * Vector3(float(first_ship.get("spec")["outline"][2][1]) + 1.2, -0.8, float(first_ship.get("spec")["ladder_z"]))
						player.call("teleport", foot, 0.0)
						_lines.append("ladder near: %s" % str(not (swim_n.call("ladder_near") as Dictionary).is_empty()))
					"climb":
						var spot: Dictionary = swim_n.call("ladder_near")
						if not spot.is_empty():
							swim_n.call("climb_ladder", spot)
						_lines.append("climb: %s" % str(not spot.is_empty()))
					"off":  # into the water this many metres off the first ship's starboard side, midships
						var away: Vector3 = first_ship.global_transform * Vector3(float(first_ship.get("spec")["outline"][3][1]) + float(words[2]), -0.8, 0.0)
						player.call("teleport", away, 0.0)
					"throw":  # the interact key at the rail: a rope to the nearest swimming player (tries for up to 25 s)
						var tried := Time.get_ticks_msec()
						var thrown := false
						while not thrown and Time.get_ticks_msec() - tried < 25000:
							thrown = bool(swim_n.call("interact"))
							if not thrown:
								await get_tree().create_timer(0.5, true, false, true).timeout
						_lines.append("throw: %s after %.1f s" % [str(thrown), (Time.get_ticks_msec() - tried) / 1000.0])
					"wait_aboard":  # waits (up to 30 s) until we stand on a ship again (hauled up by a rope)
						var began := Time.get_ticks_msec()
						while sea_w.get("ships").call("ship_aboard") == null and Time.get_ticks_msec() - began < 30000:
							await get_tree().create_timer(0.25, true, false, true).timeout
						_lines.append("wait_aboard: %s after %.1f s" % [str(sea_w.get("ships").call("ship_aboard") != null), (Time.get_ticks_msec() - began) / 1000.0])
					"rope":
						var hw := float(first_ship.get("spec")["outline"][3][1])
						swim_n.call("throw_rope", first_ship, Vector3(hw, float(first_ship.get("spec")["deck"]) + 0.75, 0.0), player.global_position + Vector3(0.8, 0.0, 0.0))
					"stamina":
						swim_n.set("stamina", float(words[2]))
					"log":
						sea_w.call("toggle_logbook")
					_:
						_lines.append("swim: swimming %s aboard %s climbing %s health %.0f y %.2f | %s" % [str(player.get("swimming")), str(sea_w.get("ships").call("ship_aboard") != null), str(swim_n.call("climbing")), float(player.get("health").get("hp")), player.global_position.y, String(salv.call("status"))])
		"nearclimb":  # fantasy world: stand at the foot of the nearest cliff shortcut (searches the cells round the player)
			var land: Node = session.call("fantasy")
			var here: Vector3 = land.call("player_local")
			var size := float(land.get("data")["agility"]["shortcuts"]["cell"])
			var best := {}
			for dx in range(-6, 7):
				for dz in range(-6, 7):
					var spot: Dictionary = ShortcutSpots.spot(land.get("terrain"), land.get("layout"), Vector2i(floori(here.x / size) + dx, floori(here.z / size) + dz), land.get("data")["agility"]["shortcuts"])
					if not spot.is_empty() and (best.is_empty() or here.distance_to(spot["base"]) < here.distance_to(best["base"])):
						best = spot
			if not best.is_empty():
				var dir: Vector2 = best["dir"]
				var stand: Vector3 = best["base"] - Vector3(dir.x, 0.0, dir.y) * 1.2
				player.call("teleport", land.call("world_of", stand) + Vector3(0, 0.3, 0), atan2(-dir.x, -dir.y))
				land.get("agility").call("follow", stand)
			_lines.append("nearest climb: %s" % ("none" if best.is_empty() else "%s at %s up %.1f m" % [best["kind"], str(best["base"].snapped(Vector3.ONE * 0.1)), best["top"].y - best["base"].y]))
		"animals":  # fantasy world: every wild animal near, with what it is doing, for the log
			var seen := PackedStringArray()
			for enemy: Variant in session.call("director").call("enemy_list"):
				if is_instance_valid(enemy) and (enemy as Node).has_meta("animal"):
					var e := enemy as Node3D
					seen.append("%s %.0f m hp %d moving %.1f m/s" % [String(e.get("enemy_id")), e.global_position.distance_to(player.global_position), int(e.get("health").hp), Vector2(e.get("velocity").x, e.get("velocity").z).length()])
			_lines.append("animals %s: [%s]" % [" ".join(words.slice(1)), ", ".join(seen)])
			var closest: Node3D = null
			for enemy: Variant in session.call("director").call("enemy_list"):
				if is_instance_valid(enemy) and (enemy as Node).has_meta("animal") and (closest == null or (enemy as Node3D).global_position.distance_to(player.global_position) < closest.global_position.distance_to(player.global_position)):
					closest = enemy
			if closest != null and words.size() > 1 and words[1] == "go":  # "!animals go": stand 6 m from the nearest one
				var off := (player.global_position - closest.global_position)
				off.y = 0.0
				player.call("teleport", closest.global_position + off.normalized() * 6.0 + Vector3(0, 0.5, 0), 0.0)
				player.call("look_at_point", closest.global_position)
			elif closest != null and words.size() > 1 and words[1] == "kill":  # "!animals kill": the nearest one falls to the player
				closest.call("on_hit", 99999.0)
		"neardoor":  # fantasy world: stand at the nearest door of a building that is entered into a room
			var doors: Array = session.call("fantasy").get("rooms").get("_doors")
			_lines.append("doors here: %d" % doors.size())
			if not doors.is_empty():
				var best: Dictionary = doors[0]
				var me: Vector3 = session.call("fantasy").call("player_local")
				for door: Dictionary in doors:
					if Vector2(me.x, me.z).distance_to(door["at"]) < Vector2(me.x, me.z).distance_to(best["at"]):
						best = door
				player.call("teleport", session.call("fantasy").call("ground_world", best["at"].x, best["at"].y), 0.0)
				_lines.append("door of a %s" % best["kind"])
		"nearbox":  # fantasy world: stand next to the first container of the room, or outdoors of the walk-in house here
			var land: Node = session.call("fantasy")
			if not bool(land.get("rooms").call("inside")):
				var chests: Array = land.get("rooms").get("_boxes")
				_lines.append("containers of walk-in houses here: %d" % chests.size())
				if not chests.is_empty():
					var spot: Vector3 = chests[0]["at"]
					player.call("teleport", land.call("ground_world", spot.x + 0.8, spot.z + 0.8) + Vector3(0, 0.2, 0), 0.0)
					player.call("look_at_point", land.call("world_of", spot) + Vector3(0, 0.5, 0))
				return
			var boxes: Array = land.get("rooms").get("_room_boxes")
			_lines.append("containers in the room: %d" % boxes.size())
			if not boxes.is_empty():
				player.call("teleport", (boxes[0]["at"] as Vector3) + Vector3(0.9, 0.2, -0.9), 0.0)
				player.call("look_at_point", (boxes[0]["at"] as Vector3) + Vector3(0, 0.6, 0))
		"roomexit":  # fantasy world, inside a room: stand at its door
			player.call("teleport", (session.call("fantasy").get("rooms").get("_exit") as Vector3) + Vector3(0, 0.2, 0.2), 0.0)
		"panel":  # fantasy world: open a page of the window (Skills, Bag, Quests, Spells) and pick the thing named after it
			var window: Control = session.call("fantasy").get("panel")
			window.call("open", words[1])
			if words.size() > 2:
				window.call("pick", words[2])
		"fgive":  # "!fgive oak_plank 40": items straight into the fantasy bag (also from the sea: the skills' world)
			session.get("_fantasy").call("give", words[1], int(words[2]) if words.size() > 2 else 1)
		"flevel":  # "!flevel carpentry 45": a skill's level (dev runs never save)
			session.get("_fantasy").get("skills").call("set_level", words[1], int(words[2]))
		"fmake":  # "!fmake build_sloop": make a recipe through the station code (needs its level and materials)
			var land_w: Node = session.get("_fantasy")
			for recipe: Dictionary in land_w.get("skilling")["recipes"]:
				if String(recipe["id"]) == words[1]:
					var why := String(land_w.get("work").call("make", recipe))
					_lines.append("make %s: %s" % [words[1], "made" if why == "" else why])
		"station":  # fantasy world: open the window of a station (fire, forge, workbench, cauldron) and pick a recipe
			var window: Control = session.call("fantasy").get("panel")
			window.call("open_station", words[1])
			if words.size() > 2:
				window.call("pick", words[2])
		"armour":  # "!armour [note]": worn armour totals (core/armor_math.gd) and max health into the log
			var worn: Dictionary = player.get("armor")
			_lines.append("ARMOUR %s: defense %.1f block %.2f resist %s bonus %s sets %s max health %d" % [" ".join(words.slice(1)), float(worn.get("defense", 0)), float(worn.get("block", 0)), str(worn.get("resist", {})), str(worn.get("bonus", {})), str(worn.get("sets", {})), roundi(float(player.get("health").max_hp))])
		"inv":  # the inventory window: "!inv" opens or shuts it, "!inv hover 5" puts the mouse on slot 5 (0-35), "!inv drop" presses the drop key, "!inv shift on|off" holds Shift, "!inv log" lists rolled guns and what lies on the ground, "!inv tab guns tier" picks a tab and sort
			var window: Control = session.get("_inventory_screen")
			match words[1] if words.size() > 1 else "":
				"bank":  # "!inv bank": the window as the bank opens it (the bank's slots on the left)
					session.call("_open_bank")
				"hoverarm":  # "!inv hoverarm [n]": the mouse on the n-th backpack slot holding a rolled armour piece (0 = first)
					var seen := 0
					for i in InventoryState.SIZE:
						if not (player.get("inventory").call("arm_at", i) as Dictionary).is_empty():
							if seen == (int(words[2]) if words.size() > 2 else 0):
								window.set("_mouse", (window.call("_slot_rect", i) as Rect2).get_center())
								break
							seen += 1
				"hovergear":  # "!inv hovergear head": the mouse on a gear slot
					window.set("_mouse", (window.call("_equip_rect", InventoryState.EQUIP_SLOTS.find(words[2])) as Rect2).get_center())
				"weararm":  # "!inv weararm": Wear on the first backpack slot holding a rolled armour piece
					for i in InventoryState.SIZE:
						if not (player.get("inventory").call("arm_at", i) as Dictionary).is_empty():
							window.set("_focus", i)
							window.call("_act", "wear")
							break
				"wear":  # "!inv wear 3": the card's Wear button on backpack slot 3 (a piece of armour)
					window.set("_focus", int(words[2]))
					window.call("_act", "wear")
				"tab":  # "!inv tab guns|gear|items|all [sort]": the header's tab and sort (slot, tier, level, type)
					window.set("tab", words[2])
					if words.size() > 3:
						window.set("sort_by", words[3])
				"hover":  # a backpack slot (0-35), a holster ("h0".."h3") or "knife"
					if words[2] == "knife":
						window.set("_mouse", (window.call("_holster_rect", int(player.get("inventory").get("holster_count"))) as Rect2).get_center())
					elif words[2].begins_with("h"):
						window.set("_mouse", (window.call("_holster_rect", int(words[2].substr(1))) as Rect2).get_center())
					else:
						window.set("_mouse", (window.call("_slot_rect", int(words[2])) as Rect2).get_center())
				"press", "shiftpress":  # a REAL left mouse click through the window's own input: a backpack slot (0-35), a holster ("h0".."h3"), a bank slot ("b0".."b59") or "bankbutton"; "shiftpress" with Shift held (polish1 item 69)
					var spot := Rect2()
					if words[2] == "bankbutton":
						spot = window.call("_bank_button")
					elif words[2].begins_with("b"):
						spot = window.call("_bank_rect", int(words[2].substr(1)))
					elif words[2].begins_with("h"):
						spot = window.call("_holster_rect", int(words[2].substr(1)))
					else:
						spot = window.call("_slot_rect", int(words[2]))
					for down: bool in [true, false]:
						var click := InputEventMouseButton.new()
						click.button_index = MOUSE_BUTTON_LEFT
						click.pressed = down
						click.shift_pressed = words[1] == "shiftpress"
						click.position = spot.get_center()
						click.global_position = spot.get_center()
						window.call("_gui_input", click)
				"click":  # a left click on a backpack slot (0-35) or a holster ("h0".."h3")
					if words[2].begins_with("h"):
						player.get("inventory").call("click_holster", int(words[2].substr(1)))
					else:
						player.get("inventory").call("click_slot", int(words[2]))
					session.call("_on_inventory_changed")
				"drop":
					var press := InputEventAction.new()
					press.action = "drop_item"
					press.pressed = true
					Input.parse_input_event(press)
				"shift":
					var key := InputEventKey.new()
					key.keycode = KEY_SHIFT
					key.physical_keycode = KEY_SHIFT
					key.pressed = words[2] == "on"
					Input.parse_input_event(key)
				"log":
					var guns := PackedStringArray()
					var bag: RefCounted = player.get("inventory")
					for i in 36:
						if not (bag.call("gun_at", i) as Dictionary).is_empty():
							guns.append("%d:%s" % [i, String((bag.call("gun_at", i) as Dictionary)["tier"])])
					_lines.append("rolled guns in slots %s; on the ground %d; shift %s  %s" % [", ".join(guns), int((session.get("_field") as Node).call("count")), str(Input.is_key_pressed(KEY_SHIFT)), " ".join(words.slice(2))])
				_:
					session.call("_toggle_inventory")
		"isle":  # "!isle 2 [dx dz]": stand on island n (0 = the spawn island), that far from its middle
			var land: RefCounted = session.get("_land")
			var mid: Vector2 = (land.get("islands") as Array)[int(words[1])]["at"]
			player.call("teleport", Vector3(500.0 + mid.x + (float(words[2]) if words.size() > 3 else 0.0), 0.2, mid.y + (float(words[3]) if words.size() > 3 else 3.0)), 0.0)
		"box":  # "!box goto": stand at the mystery box; "!box <note>": what it does, where, whose gun, what is in our hands
			var box: RefCounted = session.get("_box")
			var spot: Vector2 = (session.get("_box_spots") as Array)[int(box.get("spot"))]
			if words.size() > 1 and words[1] == "goto":
				player.call("teleport", Vector3(500.0 + spot.x + 1.3, 0.15, spot.y + 1.3), 0.0)
				player.call("look_at_point", Vector3(500.0 + spot.x, 0.9, spot.y))
			else:
				var bag: RefCounted = player.get("inventory")
				var held := PackedStringArray()
				for i in int(bag.get("holster_count")):
					var rolled: Dictionary = bag.call("holster_gun", i)
					held.append("%s%s" % [String(bag.call("holster_body", i)), "" if rolled.is_empty() else " (" + String(rolled["tier"]) + ")"])
				_lines.append("BOX %s: %s on spot %d, offers %s, ready [%s], points %d" % [" ".join(words.slice(1)), String(box.get("state")), int(box.get("spot")), str((session.get("_box_gun") as Dictionary).get("tier", "-")) + " " + str((session.get("_box_gun") as Dictionary).get("body", "")), ", ".join(held), int((session.call("score") as RefCounted).get("points"))])
		"upgrade":  # "!upgrade goto": stand at the upgrade machine
			var spot: Vector2 = session.get("_upgrade_spot")
			var uy := float(session.get("_upgrade_y"))
			var uyaw := float((session.get("_upgrade_node") as Node3D).rotation.y)
			var ufront := spot + Vector2(sin(uyaw), cos(uyaw)) * 1.6 if uy > 0.0 else spot + Vector2(1.2, 1.2)  # (polish1 D4c: up on the complex, in front of it)
			player.call("teleport", Vector3(500.0 + ufront.x, uy + 0.15, ufront.y), 0.0)
			await get_tree().create_timer(0.3).timeout
			player.call("look_at_point", Vector3(500.0 + spot.x, uy + 1.2, spot.y))
		"trap":  # "!trap goto 3": stand at trap n's lever; "!trap <note>": which run, the living enemies, health
			if words.size() > 2 and words[1] == "goto":
				var spot: Vector2 = (session.get("_trap_levers") as Array)[int(words[2])]
				var middle: Vector2 = (session.get("_trap_centres") as Array)[int(words[2])]
				player.call("teleport", Vector3(500.0 + spot.x, 0.15, spot.y), 0.0)
				player.call("look_at_point", Vector3(500.0 + middle.x, 1.0, middle.y))
			else:
				var timing: RefCounted = session.get("_traps")
				var on := PackedStringArray()
				for i in (session.get("_trap_levers") as Array).size():
					on.append("%d:%s" % [i, "runs %.0f s" % float(timing.call("left", i, float(session.get("_time")))) if bool(timing.call("running", i, float(session.get("_time")))) else ("waits %.0f s" % float(timing.call("wait", i, float(session.get("_time")))))])
				_lines.append("TRAP %s: %s | enemies %d | health %d | points %d" % [" ".join(words.slice(1)), ", ".join(on), (session.call("director").call("enemy_list") as Array).size(), roundi(float(player.get("health").hp)), int((session.call("score") as RefCounted).get("points"))])
		"perk":  # "!perk goto iron_gut": stand at that perk's machine; "!perk <note>": perks carried, health, holsters, power
			if words.size() > 2 and words[1] == "goto":
				var spot: Vector2 = (session.get("_perk_spots") as Dictionary)[words[2]]
				var mid: Vector2 = ((session.get("_land") as RefCounted).get("islands") as Array)[int((session.get("_land") as RefCounted).call("island_near", spot.x, spot.y))]["at"]
				var front := spot + (mid - spot).normalized() * 1.8
				var py := float((session.get("_perk_y") as Dictionary).get(words[2], 0.0))
				if py > 0.0:  # (polish1 D4c) up high: in front of the machine (it faces the deck's opening)
					var pyaw := float(((session.get("_perk_machines") as Dictionary)[words[2]] as Node3D).rotation.y)
					front = spot + Vector2(sin(pyaw), cos(pyaw)) * 1.8
				player.call("teleport", Vector3(500.0 + front.x, py + 0.15, front.y), 0.0)
				await get_tree().create_timer(0.3).timeout
				player.call("look_at_point", Vector3(500.0 + spot.x, py + 1.3, spot.y))
			else:
				var power: RefCounted = session.get("_power")
				_lines.append("PERK %s: carried %s, health %d / %d, ready slots %d, power parts %d on %s, points %d" % [" ".join(words.slice(1)), str((session.get("_perks") as RefCounted).get("owned")), roundi(float(player.get("health").hp)), roundi(float(player.get("health").max_hp)),
					int((player.get("inventory") as RefCounted).get("holster_count")), int(power.call("found_count")), str(power.get("on")), int((session.call("score") as RefCounted).get("points"))])
		"power":  # "!power part 1": stand at power part n; "!power bench": stand at the workbench; "!power <note>": parts found and the switch;
			# "!power on": (polish pass) the island's power on at once (every part found), lamps and the lighthouse shown
			if words.size() > 1 and words[1] == "on":
				var pw: RefCounted = session.get("_power")
				for k in (pw.get("found") as Array).size():
					(pw.get("found") as Array)[k] = true
				pw.set("on", true)
				session.call("_show_reforge")
				return
			if not (words[1] in ["bench", "part"]):
				var ps: RefCounted = session.get("_power")
				_lines.append("POWER %s: found %d, all %s, on %s" % [" ".join(words.slice(1)), int(ps.call("found_count")), str(ps.call("all_found")), str(ps.get("on"))])
				return
			var spot: Vector2 = session.get("_bench_spot") if words[1] == "bench" else (session.get("_part_spots") as Array)[int(words[2])]
			player.call("teleport", Vector3(500.0 + spot.x + 1.2, 0.15, spot.y + 1.2), 0.0)
			player.call("look_at_point", Vector3(500.0 + spot.x, 0.8, spot.y))
		"hut":  # "!hut in 0": stand inside hut n; "!hut window 4 [out]": stand at window n inside (or outside), looking at it; "!hut <note>": every window's boards, who is inside, points
			var huts: Node3D = session.get("_shelters")
			var hut_rules: RefCounted = huts.get("rules")
			if words.size() > 2 and words[1] == "in":
				var mid: Vector2 = (hut_rules.get("huts") as Array)[int(words[2])]["at"]
				player.call("teleport", Vector3(500.0 + mid.x, 0.15, mid.y), 0.0)
			elif words.size() > 2 and words[1] == "door":  # (polish1 D4b) "!hut door 0": open / shut hut n's door (as if we stood at it)
				session.call("_toggle_door", int((hut_rules.get("doors") as Array)[int(words[2])]["entry"]))
			elif words.size() > 2 and words[1] == "crate":  # (polish1 D4b) "!hut crate 0": empty our spare ammo, stand at ammo crate n and use it
				var crate: Node3D = (session.get("_ammo_crates") as Array)[int(words[2])]
				var pools_c: RefCounted = player.get("pools")
				for body_c: String in pools_c.call("bodies"):
					pools_c.call("take", body_c, int(pools_c.call("left", body_c)))
				var spare0 := PackedStringArray()
				for body_c: String in pools_c.call("bodies"):
					spare0.append("%s %d" % [body_c, int(pools_c.call("left", body_c))])
				var mid_c := crate.global_position + (Vector3(500.0, 0.0, 0.0) - crate.global_position).normalized() * 1.4
				player.call("teleport", Vector3(mid_c.x, crate.global_position.y + 0.15, mid_c.z), 0.0)
				await get_tree().create_timer(0.3).timeout
				player.call("look_at_point", crate.global_position + Vector3(0, 0.6, 0))
				(session.call("score") as RefCounted).call("give", 3000)
				var pts0 := int((session.call("score") as RefCounted).get("points"))
				var here_c := int(session.call("_ammo_crate_here"))
				session.call("_use_ammo_crate", int(words[2]))
				var spare1 := PackedStringArray()
				for body_c: String in pools_c.call("bodies"):
					spare1.append("%s %d" % [body_c, int(pools_c.call("left", body_c))])
				_lines.append("HUT crate %s: crate here %d, points %d -> %d, spare before [%s] after [%s]" % [words[2], here_c, pts0, int((session.call("score") as RefCounted).get("points")), ", ".join(spare0), ", ".join(spare1)])
			elif words.size() > 2 and words[1] == "window":
				var opening: Dictionary = (hut_rules.get("windows") as Array)[int(words[2])]
				var side: Vector2 = ((opening["out"] as Vector2) - (opening["mid"] as Vector2)) * (1.3 if words.size() > 3 else -1.3)
				player.call("teleport", Vector3(500.0 + (opening["mid"] as Vector2).x + side.x, 0.15, (opening["mid"] as Vector2).y + side.y), 0.0)
				player.call("look_at_point", Vector3(500.0 + (opening["mid"] as Vector2).x, 1.5, (opening["mid"] as Vector2).y))
			else:
				var inside := 0
				for enemy: Variant in session.call("director").call("enemy_list"):
					if is_instance_valid(enemy) and int(hut_rules.call("hut_of", (enemy as Node3D).global_position.x - 500.0, (enemy as Node3D).global_position.z)) >= 0:
						inside += 1
				_lines.append("HUT %s: boards %s, doors open %s, player in hut %d, enemies inside huts %d of %d, points %d" % [" ".join(words.slice(1)), str(hut_rules.get("boards")), str(Array(hut_rules.get("open") as PackedByteArray)), int(hut_rules.call("hut_of", player.global_position.x - 500.0, player.global_position.z)), inside,
					(session.call("director").call("enemy_list") as Array).size(), int((session.call("score") as RefCounted).get("points"))])
		"tree":  # (polish1 D4c) the treetop village: "!tree open all|<way id>", "!tree goto <deck id>", "!tree way <way id> [end 0/1]" (stand at
			# that end facing the way), "!tree use" (interact with the way here), "!tree climb <ladder id>" (from its foot, climb, report), "!tree note"
			var tt: Node3D = session.get("_treetops")
			var tops_r: RefCounted = tt.get("rules")
			var ways_t: Array = tops_r.get("ways")
			var find_way := func(id: String) -> int:
				for i in ways_t.size():
					if String(ways_t[i]["id"]) == id:
						return i
				return -1
			match words[1]:
				"open":
					for i in ways_t.size():
						if words[2] == "all" or String(ways_t[i]["id"]) == words[2]:
							session.call("_open_way", i, false)
							if session.get("net") != null:
								(session.get("net") as Node).get("rounds").call("tell_way", i)
				"goto":
					var dk: Dictionary = (tops_r.get("decks") as Array)[int(tops_r.call("deck_of", words[2]))]
					var at_d: Vector2 = dk["at"]
					var spot_d := at_d + (Vector2(float(dk["outer"]) - 1.0, 0.0) if dk["kind"] == "ring" else Vector2(0.0, 0.0))
					player.call("teleport", Vector3(500.0 + spot_d.x, float(dk["y"]) + 0.2, spot_d.y), 0.0)
					if words.size() > 3:  # "!tree goto <deck> <yaw deg> [pitch deg]": look that way (as !nav view)
						await get_tree().create_timer(0.4).timeout
						var yaw_g := deg_to_rad(float(words[3]))
						var pitch_g := deg_to_rad(float(words[4]) if words.size() > 4 else 0.0)
						player.call("look_at_point", player.global_position + Vector3(0, 1.6, 0) + Vector3(-sin(yaw_g) * cos(pitch_g), sin(pitch_g), -cos(yaw_g) * cos(pitch_g)) * 20.0)
				"way":
					var wi := int(find_way.call(words[2]))
					var e := int(words[3]) if words.size() > 3 else 0
					var stand: Vector3 = ways_t[wi]["ends"][e]
					player.call("teleport", Vector3(500.0 + stand.x, stand.y + 0.15, stand.z), 0.0)
					await get_tree().create_timer(0.3).timeout
					var look_at: Vector3 = ways_t[wi]["ends"][1 - e] if ways_t[wi]["kind"] == "bridge" else ((ways_t[wi]["foot"] as Vector3) + (ways_t[wi]["top"] as Vector3)) * 0.5
					player.call("look_at_point", Vector3(500.0 + look_at.x, look_at.y + 1.4, look_at.z))
				"at":  # "!tree at <x> <y> <z> [yaw] [pitch]": stand at a spot of the islands' frame (decks, the platform), looking that way
					player.call("teleport", Vector3(500.0 + float(words[2]), float(words[3]) + 0.2, float(words[4])), 0.0)
					await get_tree().create_timer(0.4).timeout
					var yaw_a := deg_to_rad(float(words[5]) if words.size() > 5 else 0.0)
					var pitch_a := deg_to_rad(float(words[6]) if words.size() > 6 else 0.0)
					player.call("look_at_point", player.global_position + Vector3(0, 1.6, 0) + Vector3(-sin(yaw_a) * cos(pitch_a), sin(pitch_a), -cos(yaw_a) * cos(pitch_a)) * 20.0)
				"use":
					session.call("_use_treetop_way", int(session.call("_treetop_way_here")))
				"give":
					(session.call("score") as RefCounted).call("give", int(words[2]))
				"spawn":  # (polish1 D4d) "!tree spawn <enemy id> <x> <z> [y]": one island enemy there (islands' frame), as in round 5, after the nearest player
					var rounds_s: Node = session.get("_rounds")
					var e_s: Node3D = rounds_s.call("send_at", words[2], Vector3(500.0 + float(words[3]), float(words[5]) if words.size() > 5 else 0.3, float(words[4])), 5)
					e_s.remove_meta("quest_boss")
				"cuts":
					_lines.append("TREE cuts %s: cut %s, open %d" % [" ".join(words.slice(2)), str((tops_r.get("cut") as Dictionary).keys()), (tops_r.call("open_list") as PackedInt32Array).size()])
				"climb":
					var ci := int(find_way.call(words[2]))
					var cw: Dictionary = ways_t[ci]
					var foot: Vector3 = cw["foot"]
					var face: Vector2 = cw["face"]
					var start_c := Vector2(foot.x, foot.z) - face * 0.6
					player.call("teleport", Vector3(500.0 + start_c.x, foot.y + 0.15, start_c.y), 0.0)
					await get_tree().create_timer(0.3).timeout
					player.call("look_at_point", Vector3(500.0 + foot.x + face.x * 2.0, foot.y + 4.0, foot.z + face.y * 2.0))
					var t0_c := Time.get_ticks_msec()
					Input.action_press("move_forward")
					while Time.get_ticks_msec() - t0_c < 12000 and player.global_position.y < (cw["top"] as Vector3).y + 0.5:
						await get_tree().process_frame
					await get_tree().create_timer(0.8).timeout
					Input.action_release("move_forward")
					await get_tree().create_timer(0.5).timeout
					var pc := player.global_position - Vector3(500.0, 0.0, 0.0)
					_lines.append("TREE climb %s: %.1f s, now at y %.1f (top %.1f), on deck %d (wanted %d), on floor %s" % [words[2], (Time.get_ticks_msec() - t0_c) / 1000.0, pc.y, (cw["top"] as Vector3).y, int(tops_r.call("deck_at", pc.x, pc.y, pc.z)), int(cw["to"]), str(player.is_on_floor())])
				_:
					var pn := player.global_position - Vector3(500.0, 0.0, 0.0)
					_lines.append("TREE %s: at (%.1f, %.1f, %.1f) deck %d, ladder %s, way here %d, open %d of %d, points %d" % [" ".join(words.slice(1)), pn.x, pn.y, pn.z, int(tops_r.call("deck_at", pn.x, pn.y, pn.z)), str(player.get("ladder")), int(session.call("_treetop_way_here")), (tops_r.call("open_list") as PackedInt32Array).size(), ways_t.size(), int((session.call("score") as RefCounted).get("points"))])
		"wall":  # "!wall goto 3": stand in front of wall buy n, looking at its board
			var land: RefCounted = session.get("_land")
			var board: Dictionary = (land.get("wall_buys") as Array)[int(words[2])]
			var at: Vector2 = board["at"]
			var front := Vector2(sin(float(board["yaw"])), cos(float(board["yaw"])))
			var by := float(board.get("y", 0.0))  # (polish1 D4c: some stand up in the village / on the complex)
			player.call("teleport", Vector3(500.0 + at.x + front.x * 2.2, by + 0.15, at.y + front.y * 2.2), 0.0)
			await get_tree().create_timer(0.3).timeout
			player.call("look_at_point", Vector3(500.0 + at.x, by + 1.5, at.y))
		"debris":  # "!debris goto 0": stand 2.5 m before debris n on its first island's side, looking at it; "!debris <note>": where we are and what is cleared
			var land: RefCounted = session.get("_land")
			if words.size() > 2 and words[1] == "goto":
				var way: Dictionary = (land.get("bridges") as Array)[int(words[2])]
				var before: Vector2 = (way["mid"] as Vector2) + ((way["a"] as Vector2) - (way["mid"] as Vector2)).normalized() * 2.5
				player.call("teleport", Vector3(500.0 + before.x, float(land.call("deck_height", int(words[2]))) + 0.15, before.y), 0.0)
				player.call("look_at_point", Vector3(500.0 + (way["mid"] as Vector2).x, 1.4, (way["mid"] as Vector2).y))
			else:
				var at: Vector3 = player.global_position - Vector3(500, 0, 0)
				_lines.append("DEBRIS %s: on island %d, y %.2f, land %s, deck %d, debris here %d, cleared %s, reachable %s, points %d" % [" ".join(words.slice(1)), int(land.call("island_near", at.x, at.z)), at.y,
					str(land.call("on_land", at.x, at.z)), int(land.call("deck_at", at.x, at.z)), int(session.call("_debris_here")), str(land.call("open_list")), str(land.call("reachable")), int((session.call("score") as RefCounted).get("points"))])
		"shield":  # "!shield <note>": whether a shield is carried, the hits it still takes, whether it is held up, our health
			var carried: RefCounted = player.get("shield")
			_lines.append("SHIELD %s: owned %s, hits %d of %d, in hand %s, hand %d, held '%s', health %.0f" % [" ".join(words.slice(1)), str(carried.get("owned")), int(carried.get("hits_left")), int(carried.call("max_hits")), str(int(player.call("hand_index")) == -2), int(player.call("hand_index")), String(player.call("held_id")), float((player.get("health") as RefCounted).get("hp"))])
		"build":  # "!build goto shield 1": stand at part 1 of the shield; "!build goto boat bench": at its bench; "!build <note>": what is found and built
			var state: RefCounted = session.get("_builds")
			if words.size() > 3 and words[1] == "goto":
				var which := int(state.call("index_of", words[2]))
				var to: Vector2 = (session.get("_build_benches") as Array)[which] if words[3] == "bench" else ((session.get("_build_parts") as Array)[which] as Array)[int(words[3])]
				player.call("teleport", Vector3(500.0 + to.x + 0.9, 0.15, to.y + 0.9), 0.0)
				player.call("look_at_point", Vector3(500.0 + to.x, 0.6, to.y))
			else:
				var told := PackedStringArray()
				for which in (state.get("ids") as Array).size():
					told.append("%s %d of %d%s" % [String((state.get("ids") as Array)[which]), int(state.call("found_count", which)), int(state.call("part_count", which)), " BUILT" if bool(state.call("built", which)) else ""])
				_lines.append("BUILD %s: %s | here %d" % [" ".join(words.slice(1)), ", ".join(told), int(session.call("_build_thing_at", player.global_position))])
		"boat":  # "!boat goto": stand on the sand nearest the boat, looking at it; "!boat <note>": where it is, its speed, who sits in it, our place; "!boat wait_other": wait until another player sits in it
			if words.size() > 1 and words[1] == "wait_other":  # "!boat wait_other": wait (up to 60 s) until another player sits in the boat
				var link: Node = session.get("net")
				var began := Time.get_ticks_msec()
				var seen := false
				while not seen and Time.get_ticks_msec() - began < 60000:
					var seats_line := String(session.call("boat_note")).get_slice("seats [", 1).get_slice("]", 0)
					for id: int in (link.get("roster") as Dictionary):
						if id != int(link.call("my_id")) and seats_line.contains(str(id)):
							seen = true
					await get_tree().create_timer(0.25, true, false, true).timeout
				return
			if words.size() > 1 and words[1] == "goto":
				player.call("teleport", session.call("boat_shore"), 0.0)
				var hull: Node3D = session.get("_boat_node")
				player.call("look_at_point", hull.global_position + Vector3(0, 0.6, 0))
			else:
				var me: Vector3 = player.global_position - Vector3(500, 0, 0)
				_lines.append("BOAT %s: %s | we are at %.1f %.1f %.1f" % [" ".join(words.slice(1)), String(session.call("boat_note")), me.x, me.y, me.z])
		"ticket":  # "!ticket goto": stand at the colosseum painting; "!ticket buy 1 [mod,mod]": choose that ticket (0 = the shortest) and those modifiers on the board and press Go in;
			# "!ticket points n"; "!ticket open": the board; "!ticket press <key>": press a board control (go, again, back, ticket 1, banner 0, mod <id>); "!ticket note": the banners on the board now
			if words.size() > 2 and words[1] == "points":  # "!ticket points n": n points more (online /give is the host's)
				(session.call("score") as RefCounted).call("give", int(words[2]))
			elif words.size() > 1 and words[1] == "open":
				session.call("_open_board")
			elif words.size() > 2 and words[1] == "press":
				_lines.append("TICKET press %s: %s" % [" ".join(words.slice(2)), (session.get("_board") as Control).call("press", " ".join(words.slice(2)))])
			elif words.size() > 1 and words[1] == "note":
				var banners: RefCounted = session.get("_banners")
				var now := Time.get_unix_time_from_system()
				_lines.append("TICKET banners now %s, %d s left; run banner '%s', mods %s" % [str((banners.call("live", now) as Array).map(func(b: Dictionary) -> String: return String(b["id"]))), int(banners.call("seconds_left", now)), String((session.get("_run_banner") as Dictionary).get("id", "")), str(session.get("_run_mods"))])
			elif words.size() > 1 and words[1] == "goto":
				var painting: Vector3 = session.get("_painting")
				player.call("teleport", painting + Vector3(1.5, 0.15, 1.5), 0.0)
				player.call("look_at_point", painting + Vector3(0, 1.6, 0))
			elif words.size() > 2 and words[1] == "buy":
				var board: Control = session.get("_board")
				var mods := PackedStringArray(words[3].split(",", false)) if words.size() > 3 else PackedStringArray()
				board.call("choose", int(words[2]), mods)
				board.emit_signal("chosen", int(words[2]), mods, "")
		"quest":  # "!quest goto <step id>": stand at that step's spot; "!quest lamp n": shoot lamp n; "!quest jump n": the quest is at step n (host); "!quest <note>": where it stands
			if words.size() > 2 and words[1] == "goto":
				var to: Vector2 = (session.get("_quest_spots") as Dictionary)[words[2]]
				var up_q := float((session.get("_quest_heights") as Dictionary).get(words[2], (session.get("_land") as RefCounted).call("height_at", to.x, to.y)))  # (polish1 D4f) decks, the Re-forge, hills
				var off_q := Vector2(1.2, 1.2)
				if words[2] == "key":
					var fwd_q := (session.get("_upgrade_node") as Node3D).global_basis.z
					off_q = Vector2(fwd_q.x, fwd_q.z) * 2.6
				var step_q: Dictionary = (session.get("_quest") as RefCounted).call("steps")[int(session.call("_quest_step_of", words[2]))]
				if step_q.has("deck"):  # stand on the deck, toward the trunk
					var tops_q: RefCounted = session.get("_tops_rules")
					var deck_q: Dictionary = (tops_q.get("decks") as Array)[int(tops_q.call("deck_of", String(step_q["deck"])))]
					off_q = ((deck_q["at"] as Vector2) - to).normalized() * 1.1
				player.call("teleport", Vector3(500.0 + to.x + off_q.x, up_q + 0.5, to.y + off_q.y), 0.0)  # (above a deck's planks: inside them the unstuck would move us)
				player.call("look_at_point", Vector3(500.0 + to.x, up_q + 0.4, to.y))
			elif words.size() > 2 and words[1] == "lamp":
				session.call("_on_lamp_shot", int(words[2]))
			elif words.size() > 2 and words[1] == "jump":
				var quest: RefCounted = session.get("_quest")
				quest.call("from_dict", {"step": int(words[2])})
				session.call("_show_quest")
				if session.get("net") != null:  # (polish1 D4f) online: the clients hear of the jump
					((session.get("net") as Node).get("rounds") as Node).call("tell_quest", quest.call("to_dict"), -1)
			else:
				var quest: RefCounted = session.get("_quest")
				_lines.append("QUEST %s: step %d (%s, %s), count %d, lamps %s, boss out %s, tracker '%s', points %d" % [" ".join(words.slice(1)), int(quest.get("step")), String((quest.call("current") as Dictionary).get("id", "done")), String(quest.call("kind")), int(quest.get("count")), str(quest.get("shot")), str(quest.get("boss_out")),
					String((session.get("_player_hud") as Node).get("quest_text")).replace("\n", " | "), int((session.call("score") as RefCounted).get("points"))])
		"reforge":  # (polish1 D4e) "!reforge goto lens|lighthouse|foghorn|tide_wheel|forge [m]": stand there (m in front of the forge, or m off a piece); "!reforge use": interact where we stand;
			# "!reforge crank": hold interact (5.5 s); "!reforge kills n": n kills by the turning tide wheel (host); "!reforge wake": every piece done
			# (host); "!reforge <note>": where it stands
			var rq: RefCounted = session.get("_reforge")
			if words.size() > 2 and words[1] == "goto":
				var to_r: Vector2
				if words[2] == "lens":
					to_r = (session.get("_lens_spots") as Array)[int(rq.get("lens_at"))]
				elif words[2] == "forge":
					var fg: Node3D = session.get("_upgrade_node")
					player.call("teleport", fg.global_position + fg.global_basis.z * (float(words[3]) if words.size() > 3 else 2.4) + Vector3(0, 0.2, 0), 0.0)
					player.call("look_at_point", fg.global_position + Vector3(0, 1.6, 0))
					to_r = Vector2.INF
				else:
					to_r = (session.get("_reforge_spots") as Dictionary)[words[2]]
				if to_r != Vector2.INF:
					var land_g: RefCounted = session.get("_land")
					var back := 1.0 if words[2] == "lens" else float(rq.call("piece", words[2]).get("solid", 1.0)) + 1.2
					if words.size() > 3 and words[2] != "lens":  # "!reforge goto lighthouse 30": stand that far off instead
						back = float(words[3])
					var mid_g: Vector2 = (land_g.get("islands") as Array)[int(land_g.call("island_near", to_r.x, to_r.y))]["at"]
					var stand := to_r + (mid_g - to_r).normalized() * back
					player.call("teleport", Vector3(500.0 + stand.x, float(land_g.call("height_at", stand.x, stand.y)) + 0.2, stand.y), 0.0)
					player.call("look_at_point", Vector3(500.0 + to_r.x, float(land_g.call("height_at", to_r.x, to_r.y)) + 1.0, to_r.y))
			elif words.size() > 1 and words[1] == "use":
				session.call("_interact")
			elif words.size() > 1 and words[1] == "crank":
				Input.action_press("interact")
				await get_tree().create_timer(5.5).timeout
				Input.action_release("interact")
			elif words.size() > 2 and words[1] == "kills":
				var wheel: Vector2 = (session.get("_reforge_spots") as Dictionary)["tide_wheel"]
				for k in int(words[2]):
					var r_k := String(rq.call("killed_at", wheel + Vector2(1, 1), wheel, float(session.get("_time"))))
					if r_k == "done":
						session.call("_reforge_announce", "tide_wheel", false)
					elif r_k == "kill":
						session.call("_reforge_announce", "kill", false)
			elif words.size() > 1 and words[1] == "wake":
				for id_w: String in ["lighthouse", "foghorn", "tide_wheel"]:
					(rq.get("done") as Dictionary)[id_w] = true
				session.call("_reforge_announce", "tide_wheel", false)
			else:
				var forge_n: Node3D = session.get("_upgrade_node")
				_lines.append("REFORGE %s: lens at %d found %s, done %s, turning %s (%.0f s left), kills %d, awake %s, prompt '%s', forge at %s, crank %.1f" % [" ".join(words.slice(1)), int(rq.get("lens_at")), str(rq.get("lens_found")), str((rq.get("done") as Dictionary).keys()), str(rq.call("turning", float(session.get("_time")))),
					maxf(float(rq.get("turning_until")) - float(session.get("_time")), 0.0), int(rq.get("kills")), str(rq.call("awake")), String(session.call("_prompt")), str(forge_n.global_position - Vector3(500, 0, 0)), float(session.get("_crank_held"))])
		"song":  # "!song n": shoot all three floats of hidden song n (1-based); "!song <note>": unlocked songs, the files found, what plays
			var book: RefCounted = session.get("_songs")
			if words.size() > 1 and words[1].is_valid_int():
				for thing in 3:
					session.call("_on_float_shot", int(words[1]) - 1, thing)
			else:
				_lines.append("SONG %s: unlocked %s, files %s, playing %s" % [" ".join(words.slice(1)), str(book.get("unlocked")), str(book.get("files")), str((session.get("music_box") as Node).call("playing_id"))])
		"crosshair":  # "!crosshair menu": Settings > Crosshair over the game; "!crosshair n": click design n (1-based); "!crosshair code <code>": paste a share code; "!crosshair close"; "!crosshair <note>": what the HUD shows
			var main := _find_with(get_tree().root, "_show_only")
			var page: Node = main.get("_crosshair_menu")
			if words.size() > 1 and words[1] == "menu":
				main.call("_show_only", page)
			elif words.size() > 1 and words[1] == "close":
				main.call("_show_only", null)  # NOT main._close_controls: that writes the settings file, and a test must not change his crosshair
			elif words.size() > 2 and words[1] == "code":
				(page.get("_code") as LineEdit).text = words[2]
				page.call("_use_code")
			elif words.size() > 1 and words[1].is_valid_int():
				page.call("_pick", int(words[1]) - 1)
			else:
				var shown: Dictionary = (session.get("_cross") as Control).get("style")
				var styles: RefCounted = page.get("styles")
				_lines.append("CROSSHAIR %s: HUD '%s' (design %d), code %s, saved %s, note '%s'" % [" ".join(words.slice(1)), String(shown.get("name", "")), int(styles.call("preset_of", shown)) + 1, String(styles.call("code_of", shown)), str(not ((session.get("settings") as RefCounted).get("crosshair") as Dictionary).is_empty()), (page.get("_note") as Label).text])
		"inspect":  # "!inspect": the inspect key; "!inspect <note>": what is being looked over and the pose now
			if words.size() == 1:
				player.call("start_inspect")
			else:
				var pose: Array = player.call("inspect_pose")
				_lines.append("INSPECT %s: '%s', moved %s, turned %s" % [" ".join(words.slice(1)), String(player.call("inspecting")), str(pose[0]), str(pose[1])])
		"photo":  # "!photo on": photo mode (pictures go to tools/userdata/photos, not his Pictures folder); "!photo off"; "!photo take"; "!photo fly x y z" (metres in the view); "!photo zoom n"; "!photo <note>"
			var photo: Node = session.get("_photo")
			photo.set("folder_override", ProjectSettings.globalize_path(OUT + "photos"))
			if words.size() > 1 and words[1] == "on":
				photo.call("enter", true)
			elif words.size() > 1 and words[1] == "off":
				photo.call("leave")
			elif words.size() > 1 and words[1] == "take":
				photo.call("take")
				await get_tree().create_timer(0.5).timeout
			elif words.size() > 4 and words[1] == "fly":
				var cam: Camera3D = photo.get("_camera")
				cam.global_position += cam.global_basis * Vector3(float(words[2]), float(words[3]), float(words[4]))
				cam.global_position = (photo.get("rules") as RefCounted).call("keep_near", player.global_position + Vector3(0, 1.6, 0), cam.global_position)
			elif words.size() > 2 and words[1] == "zoom":
				var lens: Camera3D = photo.get("_camera")
				lens.fov = float((photo.get("rules") as RefCounted).call("zoomed", lens.fov, int(words[2])))
			else:
				_lines.append("PHOTO %s: on %s, paused %s, picture '%s' (%s), camera %.1f m from the head, fov %d, screens hidden %d" % [" ".join(words.slice(1)), str(photo.get("active")), str(get_tree().paused), String(photo.get("last_path")), str(FileAccess.file_exists(String(photo.get("last_path")))), ((photo.get("_camera") as Camera3D).global_position - player.global_position - Vector3(0, 1.6, 0)).length(), int((photo.get("_camera") as Camera3D).fov), (photo.get("_hidden") as Array).size()])
		"course":  # "!course goto n": stand on pad n of the hop course (0 = start); "!course run a b": a scripted hopper (sprint, forward, faces the next pad, perfect hops on small pads, no strafing) from pad a toward pad b; "!course <note>": clock, state, best
			var rules: RefCounted = session.get("_course")
			if words.size() > 2 and words[1] == "goto":
				if session.get("_course_root") == null:
					session.call("_go_to_course")
				session.call("_put_on_course", int(words[2]))
			elif words.size() > 3 and words[1] == "run":
				if session.get("_course_root") == null:
					session.call("_go_to_course")
				session.call("_put_on_course", int(words[2]))
				await get_tree().create_timer(0.5, true, false, true).timeout
				var root: Node3D = session.get("_course_root")
				var pads: Array = rules.get("pads")
				var last := int(words[2])
				var goal := int(words[3])
				var log_text := PackedStringArray()
				var began := Time.get_ticks_msec()
				var top := 0
				Input.action_press("move_forward")
				Input.action_press("sprint")
				while Time.get_ticks_msec() - began < 60000 and last < goal:
					var local: Vector3 = player.global_position - root.position
					if local.y < -2.0:
						log_text.append("FELL after pad %d" % last)
						break
					var flight: Vector3 = player.get("velocity")
					var speed := Vector2(flight.x, flight.z).length()
					top = maxi(top, int(player.call("speed_units")))
					var target: Dictionary = pads[mini(last + 1, pads.size() - 1)]
					var aim := Vector3(float(target["at"][0]), 0.0, float(target["at"][1]))
					if player.is_on_floor():
						var under := int(rules.call("pad_at", local.x, local.z))
						if under > last:
							last = under
							log_text.append("pad %d at %.2f s, %d u/s" % [under, float(Time.get_ticks_msec() - began) / 1000.0, int(player.call("speed_units"))])
							if last >= goal:
								break
							target = pads[mini(last + 1, pads.size() - 1)]
							aim = Vector3(float(target["at"][0]), 0.0, float(target["at"][1]))
						player.call("look_at_point", root.position + aim + Vector3(0, 1.6, 0))
						var here: Dictionary = pads[maxi(under, 0)]
						var small := maxf(float(here["size"][0]), float(here["size"][1])) <= 2.5 and String(here["kind"]) == "pad"
						var ahead := local + Vector3(flight.x, 0.0, flight.z) * 0.06
						var leaving := int(rules.call("pad_at", ahead.x, ahead.z)) != under
						var far := Vector2(aim.x - local.x, aim.z - local.z).length()
						if small or leaving or (far <= speed * 0.72 and far > 1.0):
							_tap("jump", true)
							await get_tree().process_frame
							_tap("jump", false)
					else:  # in the air: hold back while the flight would carry well past the target's middle (as a player brakes)
						var fall_left := (flight.y + sqrt(maxf(flight.y * flight.y + 2.0 * 20.32 * maxf(local.y, 0.0), 0.0))) / 20.32
						var landing := Vector2(local.x + flight.x * fall_left, local.z + flight.z * fall_left)
						var past := (landing - Vector2(aim.x, aim.z)).dot(Vector2(flight.x, flight.z).normalized()) if speed > 0.1 else 0.0
						if past > 0.8:
							Input.action_release("move_forward")
							Input.action_press("move_back")
						else:
							Input.action_release("move_back")
							Input.action_press("move_forward")
					await get_tree().process_frame
				Input.action_release("move_forward")
				Input.action_release("move_back")
				Input.action_release("sprint")
				_lines.append("COURSE RUN %s -> %s: reached pad %d, top %d u/s; %s" % [words[2], words[3], last, top, "; ".join(log_text)])
			else:
				_lines.append("COURSE %s: state %s, clock %.2f, checkpoint %d, best %.2f, last %.2f, on course %s, even ground %s, hud '%s'" % [" ".join(words.slice(1)), String(rules.get("state")), float(rules.get("time")), int(rules.get("checkpoint")), float(rules.get("best")), float(rules.get("last")), str(session.get("_on_course")), str(player.get("even_ground")), String((session.get("_player_hud") as Node).get("course_text"))])
		"net":  # "!net wait_guest": wait (up to 120 s) until a second player is in the session; "!net <note>": who is connected
			var link: Node = session.get("net")
			if words.size() > 1 and words[1] == "to_other":  # "!net to_other": stand 1 m from the other player, facing them
				for id: int in (link.get("roster") as Dictionary):
					var body: Node3D = link.call("player_node", id)
					if id != int(link.call("my_id")) and body != null:
						player.call("teleport", body.global_position + Vector3(0, 0.2, 1.0), 0.0)
						break
			if words.size() > 1 and words[1] == "leave":  # "!net leave": this player quits the session (a host leaving: the others migrate)
				link.call("leave", "")
				return
			if words.size() > 1 and words[1] == "wait_host":  # "!net wait_host [s]": wait until this machine hosts (after a migration)
				var began_h := Time.get_ticks_msec()
				while not (bool(link.call("is_host")) and bool(link.call("can_send")) and not bool(link.call("is_migrating"))) and Time.get_ticks_msec() - began_h < (int(words[2]) if words.size() > 2 else 60) * 1000:
					await get_tree().create_timer(0.5, true, false, true).timeout
			if words.size() > 1 and words[1] == "askbuild":  # "!net askbuild <ship>": ask the host to launch that ship (as the shipyard does after building it)
				(link.get("sea") as Node).call("request_build", words[2])
				return
			if words.size() > 1 and words[1] == "claims":  # "!net claims <note>": the host's guest-claim records (sea step 12c)
				var parts_c := PackedStringArray()
				var now_c := Time.get_ticks_msec() / 1000.0
				for pid: int in (link.get("claims") as Dictionary):
					var cl: RefCounted = link.get("claims")[pid]
					parts_c.append("%d: sailing %d (now up to %d), carpentry %d (now up to %d)" % [pid, int(cl.call("level_at_join", "sailing")), int(cl.call("allowed_level", "sailing", now_c)), int(cl.call("level_at_join", "carpentry")), int(cl.call("allowed_level", "carpentry", now_c))])
				var fl_c: Node = (session.call("sea") as Node).get("ships") if session.call("sea") != null else null
				_lines.append("CLAIMS %s: refused %d, ships %d | %s" % [" ".join(words.slice(2)), int(link.get("claims_refused")), (fl_c.get("ships") as Array).size() if fl_c != null else -1, "; ".join(parts_c)])
				return
			if words.size() > 1 and words[1] == "mig":  # "!net mig <note>": the sea as this machine holds it (sea step 12 migration checks)
				var sea_m: Node = session.call("sea")
				var fleet_m: Node = sea_m.get("ships") if sea_m != null else null
				var line_m := "no sea"
				if fleet_m != null:
					var foes_m: Node = fleet_m.get("foes")
					var men_m: Dictionary = (foes_m.get("crews") as Node).get("men")
					var puppets := 0
					for mid: int in men_m:
						if is_instance_valid(men_m[mid]["enemy"]) and bool((men_m[mid]["enemy"] as Node).get("puppet")):
							puppets += 1
					var ships_m: Array = fleet_m.get("ships")
					var foe_n := 0
					for sh: Node3D in ships_m:
						if (sh.get("state") as Dictionary).has("foe"):
							foe_n += 1
					var s0: Dictionary = (ships_m[0] as Node3D).get("state") if not ships_m.is_empty() else {}
					line_m = "ships %d (foes %d), ship 0 at %.0f %.0f speed %.1f hull %.0f, crews %d (puppets %d), flotsam %d, adopted %d, frozen %s, town %s" % [ships_m.size(), foe_n, float(s0.get("x", 0.0)), float(s0.get("z", 0.0)), float(s0.get("speed", 0.0)), float(s0.get("hull", 0.0)),
						men_m.size(), puppets, ((foes_m.get("flotsam") as Node).get("pieces") as Dictionary).size(), int(link.get("sea").get("adopted")), str(sea_m.get("frozen")), str((sea_m.get("town") as Node).call("world_dict").get("levels", "?"))]
				_lines.append("MIG %s: host %s, migrating %s, my id %d, roster %s | %s" % [" ".join(words.slice(2)), str(link.call("is_host")), str(link.call("is_migrating")), int(link.call("my_id")), str((link.get("roster") as Dictionary).keys()), line_m])
				return
			if words.size() > 1 and words[1] == "wait_guest":
				var began := Time.get_ticks_msec()
				while (link.get("roster") as Dictionary).size() < 2 and Time.get_ticks_msec() - began < 120000:
					await get_tree().create_timer(0.5, true, false, true).timeout
			var shared: Node = link.get("rounds")
			_lines.append("NET %s: can send %s, host %s, my id %d, roster %s, ghosts %d, net enemies %d, states seen %d, last run '%s'" % [" ".join(words.slice(1)), str(link.call("can_send")), str(link.call("is_host")), int(link.call("my_id")), str(link.get("roster")), (link.call("target_nodes") as Array).size(), (shared.get("_enemies") as Dictionary).size(), int(shared.get("states_seen")), String(session.get("run_note"))])
		"trade":  # online trading: "!trade ask <name>", "!trade yes" (answer an ask), "!trade gun" (offer the first rolled gun in the bag), "!trade card <id>" (offer one copy), "!trade ready", "!trade confirm", "!trade <note>"
			var ts: Control = session.get("_trade_screen")
			var inv: RefCounted = player.get("inventory")
			match words[1]:
				"ask":
					_lines.append("TRADE ask: %s" % String(session.call("_trade_by_name", words[2])))
				"yes":
					((session.get("net") as Node).get("trade") as Node).call("answer", true)
				"wait_ask", "wait_open":  # wait (up to 30 s) until somebody asks us / the trade window is open
					var began := Time.get_ticks_msec()
					while Time.get_ticks_msec() - began < 30000:
						if (words[1] == "wait_ask" and String(session.get("_trade_asker")) != "") or (words[1] == "wait_open" and bool(ts.call("is_open"))):
							break
						await get_tree().create_timer(0.25, true, false, true).timeout
				"gun":
					for slot in 36:
						var g: Dictionary = inv.call("gun_at", slot)
						if not g.is_empty():
							ts.offered.emit({"ref": slot, "gun": g})
							break
				"mask":  # (polish1 D5c) "!trade mask <id>": offer one copy of a mask, as a click on its tile would
					(ts.get("offered_masks") as Dictionary)[700000] = words[2]
					ts.offered.emit({"ref": 700000, "mask": words[2]})
				"knife":  # (polish1 D5b) "!trade knife": offer the first skinned knife
					var kl: Array = (session.get("_knife_locker") as RefCounted).get("items")
					if not kl.is_empty():
						(ts.get("offered_knives") as Dictionary)[600000] = (kl[0] as Dictionary).duplicate()
						ts.offered.emit({"ref": 600000, "knife": (kl[0] as Dictionary).duplicate()})
				"camo":  # (polish1 D5a) "!trade camo": offer the first camo of the locker, as a click on its tile would
					var lk: Array = (session.get("_camo_locker") as RefCounted).get("items")
					if not lk.is_empty():
						(ts.get("offered_camos") as Dictionary)[500000] = (lk[0] as Dictionary).duplicate()
						ts.offered.emit({"ref": 500000, "camo": (lk[0] as Dictionary).duplicate()})
				"card":
					(ts.get("offered_cards") as Dictionary)[1000] = {"card": words[2], "finish": "", "leader": false}
					ts.offered.emit({"ref": 1000, "card": words[2], "finish": "", "leader": false})
				"ready":
					ts.ready_set.emit(true)
				"confirm":
					ts.confirmed.emit()
				_:
					var guns := 0
					for slot in 36:
						if not (inv.call("gun_at", slot) as Dictionary).is_empty():
							guns += 1
					var owned: RefCounted = session.get("_cards")
					_lines.append("TRADE %s: window open %s, rolled guns %d, harbor_gull %d, total cards %d" % [" ".join(words.slice(1)), str(ts.call("is_open")), guns, int(owned.call("count", "harbor_gull")), int(owned.call("total")) if owned.has_method("total") else -1])
		"hurt":  # "!hurt 40": we take that much damage (going down online needs it)
			if words.size() > 3:  # "!hurt 40 <right m> <ahead m>": (polish1 item 42) the blow comes from there (the hit-direction marker)
				var cam_h: Camera3D = get_viewport().get_camera_3d()  # relative to where we look
				player.set("struck_from", cam_h.global_position + cam_h.global_basis * Vector3(float(words[2]), 0.0, -float(words[3])))
			player.call("take_damage", float(words[1]))
		"downs":  # "!downs <note>": who is down or out online, whether we lie down, our health; "!downs wait_down" waits (up to 60 s) until somebody is down, "!downs wait_up" until we are up again
			var dl: Node = session.get("net")
			if words.size() > 1 and words[1] in ["wait_down", "wait_up"]:
				var began := Time.get_ticks_msec()
				while Time.get_ticks_msec() - began < 60000:
					var lying: bool = (dl.get("downs") as Node).get("states").values().has("down")
					if (words[1] == "wait_down" and lying) or (words[1] == "wait_up" and not bool(player.get("downed"))):
						break
					await get_tree().create_timer(0.25, true, false, true).timeout
			_lines.append("DOWNS %s: states %s, me downed %s, hp %d, revives %d, downs %d" % [" ".join(words.slice(1)), str((dl.get("downs") as Node).get("states")), str(player.get("downed")), int(player.get("health").hp), int(session.call("score").get("revives")), int(session.call("score").get("downs"))])
		"e1":  # (polish1 stage E1, Aurelind guidance) "!e1 kill <enemy>": a kill paid at our feet (named areas count it); "!e1 sign <place> [n]": stand 5 m in front of
			# that place's n-th road sign looking at it; "!e1 map" / "!e1 quests": open the map / the quest page; "!e1 close"; "!e1 face <x> <z>": look toward map metres; "!e1 note"
			var fw: Node = session.call("fantasy")
			match words[1] if words.size() > 1 else "note":
				"kill":
					fw.call("_on_slain", words[2], player.global_position)
				"nodes":  # "!e1 nodes <node id> [go]": every loaded node of that kind: its foot against the ground under it (a ray down); "go" stands by the deepest
					var g_n: Node = fw.get("gather")
					var space := player.get_world_3d().direct_space_state
					var deep := -INF
					var deep_at := Vector3.ZERO
					var deep_info := ""
					var n_all := 0
					var n_low := 0
					var sum_d := 0.0
					for key_n: Vector2i in g_n.get("_nodes"):
						for nd: Dictionary in g_n.get("_nodes")[key_n]:
							if String(nd["id"]) != words[2]:
								continue
							var w_at: Vector3 = fw.call("world_of", nd["at"])
							var q_n := PhysicsRayQueryParameters3D.create(w_at + Vector3(0, 30, 0), w_at - Vector3(0, 30, 0))
							q_n.exclude = [player.get_rid()]
							var hit_n := space.intersect_ray(q_n)
							if hit_n.is_empty():
								continue
							var below := float((hit_n["position"] as Vector3).y) - w_at.y  # how far the foot is under the ground there
							n_all += 1
							sum_d += below
							if below > 0.25:
								n_low += 1
							if below > deep:
								deep = below
								deep_at = nd["at"]
								deep_info = "node y %.2f, smooth %.2f, drawn %s, ray %.2f on %s" % [float((nd["at"] as Vector3).y), float(fw.get("terrain").call("height", (nd["at"] as Vector3).x, (nd["at"] as Vector3).z)), str(fw.get("land").call("ground", (nd["at"] as Vector3).x, (nd["at"] as Vector3).z)), float((fw.call("local_of", hit_n["position"]) as Vector3).y), str((hit_n["collider"] as Node).get_path()) if hit_n["collider"] is Node else "?"]
					_lines.append("E1 nodes %s: %d checked, %d sunk more than 25 cm, mean %.2f m, deepest %.2f m at (%.1f, %.1f)" % [words[2], n_all, n_low, sum_d / maxf(float(n_all), 1.0), deep, deep_at.x, deep_at.z] + " | " + deep_info)
					if words.size() > 3 and n_all > 0:
						player.call("teleport", fw.call("ground_world", deep_at.x + 2.0, deep_at.z + 2.0), 0.0)
						player.call("look_at_point", fw.call("world_of", deep_at) + Vector3(0, 0.4, 0))
				"near":  # "!e1 near <node id> [m]": stand m metres (4) from the nearest awake one, looking at it
					for nd_n: Dictionary in fw.get("gather").call("near_list", fw.call("player_local"), 400.0, 80):
						if String(nd_n["id"]) == words[2]:
							var at_n: Vector3 = nd_n["at"]
							var m_n := float(words[3]) if words.size() > 3 else 4.0
							player.call("teleport", fw.call("ground_world", at_n.x + m_n * 0.7, at_n.z + m_n * 0.7), 0.0)
							player.call("look_at_point", fw.call("world_of", at_n) + Vector3(0, 0.8, 0))
							break
				"spots":  # (polish1 item 114) "!e1 spots <node id>": loaded spots of that kind awake / dormant / hibernating
					_lines.append("E3 " + String(fw.get("gather").call("note", words[2])))
				"use":  # "!e1 use <node id> <n>": the nearest awake one of that kind used up n times the normal way (respawn 2 s)
					for _u in int(words[3]):
						var near_u: Array = fw.get("gather").call("near_list", fw.call("player_local"), 400.0, 60)
						for nd_u: Dictionary in near_u:
							if String(nd_u["id"]) == words[2]:
								fw.call("gather_use", nd_u, 2.0)
								break
						await get_tree().create_timer(3.6, true, false, true).timeout
					_lines.append("E3 after use: " + String(fw.get("gather").call("note", words[2])))
				"zonekill":  # (polish1 item 111) "!e1 zonekill <n>": n kills counted in the zone here
					var here_z: Vector3 = fw.call("player_local")
					for _z in int(words[2]):
						fw.get("spawner").call("_zone_kill", here_z.x, here_z.z)
					_lines.append("E3 " + String(fw.get("spawner").call("zone_note", here_z.x, here_z.z)))
				"foes":  # "!e1 foes": the roaming creatures: how many, how many aloof, nearest distance
					var n_f := 0
					var aloof_f := 0
					for en_f in session.get("_director").call("enemy_list"):
						if is_instance_valid(en_f) and (en_f as Node).has_meta("fantasy"):
							n_f += 1
							if bool((en_f as Node).get("aloof")):
								aloof_f += 1
					var here_f: Vector3 = fw.call("player_local")
					_lines.append("E3 foes %d, aloof %d, magic %d | %s" % [n_f, aloof_f, int(fw.get("skills").call("level", "magic")), String(fw.get("spawner").call("zone_note", here_f.x, here_f.z))])
				"give":  # "!e1 give <item> [n]": into the bag the normal way (the loot list)
					fw.call("give", words[2], int(words[3]) if words.size() > 3 else 1)
				"xp":  # "!e1 xp <skill> <amount>": experience the normal way (a level-up shows its banner)
					fw.call("gain_xp", words[2], int(words[3]))
				"sign":
					var pl: Node = fw.get("places")
					var n_s := int(words[3]) if words.size() > 3 else 0
					var mine_s: Array = []
					for sg: Dictionary in pl.get("signs"):
						if String(sg["place"]) == words[2]:
							mine_s.append(sg)
					if n_s < mine_s.size():
						var sg2: Dictionary = mine_s[n_s]
						var face2: Vector2 = sg2["face"]
						var at2: Vector3 = sg2["at"]
						player.call("teleport", fw.call("ground_world", at2.x + face2.x * 5.0, at2.z + face2.y * 5.0), 0.0)
						player.call("look_at_point", fw.call("world_of", at2) + Vector3(0, 2.2, 0))
					_lines.append("E1 signs at %s: %d" % [words[2], mine_s.size()])
				"map":
					fw.get("map").call("toggle")
				"quests":
					fw.get("panel").call("open", "Quests")
				"close":
					fw.call("close_panel")
					fw.call("close_panel")
				"face":
					player.call("look_at_point", fw.call("world_of", Vector3(float(words[2]), 0.0, float(words[3]))) + Vector3(0, 1.6, 0))
				"person":  # "!e1 person <npc id> [m]": stand m metres (6) from that person looking at them
					var who_e: Dictionary = fw.get("places").call("person", words[2])
					if not who_e.is_empty():
						var at_e: Vector3 = who_e["at"]
						var m_e := float(words[3]) if words.size() > 3 else 6.0
						player.call("teleport", fw.call("ground_world", at_e.x + m_e * 0.7, at_e.z + m_e * 0.7), 0.0)
						player.call("look_at_point", fw.call("world_of", at_e) + Vector3(0, 1.8, 0))
				_:
					var q_e: RefCounted = fw.get("quests")
					var act: PackedStringArray = []
					for id_e: String in q_e.get("active"):
						act.append("%s: %s" % [id_e, String(q_e.call("step_text", id_e))])
					var here_e: Vector3 = fw.call("player_local")
					var comp: RefCounted = (fw.get("hud_node") as Node).get("compass")
					_lines.append("E1 at (%d, %d) areas %s | quests %s | rumours %s | compass marks %d" % [roundi(here_e.x), roundi(here_e.z), str(fw.get("terrain").call("areas_at", here_e.x, here_e.z)), " ; ".join(act), str(q_e.call("rumours", 3)), (comp.get("marks") as Array).size()])
		"go":  # "!go club": travel there without the chat command (a joiner may not use /tp)
			session.call("travel", words[1])
		"geomtrace":  # "!geomtrace": every mesh node that enters the tree from now on is printed into the engine log (with its
			# script, mesh and materials), so an engine error about a material shows up right after the node that caused it
			get_tree().node_added.connect(func(n: Node) -> void:
				if n is GeometryInstance3D:
					var mesh_g: Mesh = n.get("mesh") if n is MeshInstance3D else ((n as MultiMeshInstance3D).multimesh.mesh if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null else null)
					var mats := PackedStringArray()
					if mesh_g != null:
						for k in mesh_g.get_surface_count():
							var m: Material = mesh_g.surface_get_material(k)
							mats.append("null" if m == null else "%s:%s" % [m.get_class(), m.resource_path.get_file()])
					var over: Material = (n as GeometryInstance3D).material_override
					print("[geom] f%d %s script=%s mesh=%s mats=%s override=%s" % [Engine.get_frames_drawn(), n.get_path(), String((n.get_script() as Script).resource_path) if n.get_script() != null else "", mesh_g.resource_name if mesh_g != null else "none", ",".join(mats), "none" if over == null else over.get_class()]))
		"immortal":  # "!immortal": no damage taken, also on a joiner (where /god is the host's to give); "!immortal off" ends it
			player.set("cheat_god", not (words.size() > 1 and words[1] == "off"))
		"unstuck":  # (polish1 item 110) "!unstuck bury <m>": the body pushed that far down into the ground, then 1.5 s; "!unstuck <note>": what it did
			if words.size() > 2 and words[1] == "rule":  # "!unstuck rule smooth|drawn": (polish1 H1) Aurelind's under-the-land test against the smooth terrain rule (old) or the drawn ground (new)
				var fw: Node = session.call("fantasy")
				player.get("unstuck").set("ground_height", Callable(fw, "land_height") if words[2] == "smooth" else Callable(fw, "drawn_height"))
			elif words.size() > 2 and words[1] == "bury":
				var y0: float = (player as Node3D).global_position.y
				(player as Node3D).global_position.y -= float(words[2])
				await get_tree().create_timer(1.5, true, false, true).timeout
				_lines.append("UNSTUCK buried %s m at y %.2f: now y %.2f, on floor %s, freed %d (%s)" % [words[2], y0, (player as Node3D).global_position.y, str((player as CharacterBody3D).is_on_floor()), int(player.get("unstuck").get("freed")), String(player.get("unstuck").get("last_reason"))])
			else:
				_lines.append("UNSTUCK %s: freed %d (%s), y %.2f" % [" ".join(words.slice(1)), int(player.get("unstuck").get("freed")), String(player.get("unstuck").get("last_reason")), (player as Node3D).global_position.y])
		"drawsplit":  # "!drawsplit <note>": (low-end pass) mesh surfaces shown under each child of the fantasy world (an upper bound of its draw calls: nothing culled)
			var fws: Node = session.get("_fantasy")
			var parts := PackedStringArray()
			if words.size() > 1 and words[1] == "rest":  # "!drawsplit rest <note>": the same for everything OUTSIDE the fantasy world, counting only meshes within the camera's reach
				var cam_r := get_viewport().get_camera_3d()
				for kid_r: Node in session.get_children():
					if kid_r == fws:
						continue
					var n_r := _surfaces_near(kid_r, cam_r.global_position, cam_r.far)
					if n_r > 0:
						parts.append("%s %d" % [(kid_r.get_script() as Script).resource_path.get_file().get_basename() if kid_r.get_script() != null else String(kid_r.name), n_r])
				for kid_v: Node in get_tree().root.get_children():  # and beside the session (the sky, the light, the player's view model)
					if kid_v != session and kid_v != session.get_parent():
						var n_v := _surfaces_near(kid_v, cam_r.global_position, cam_r.far)
						if n_v > 0:
							parts.append("root/%s %d" % [String(kid_v.name), n_v])
				_lines.append("DRAWSPLIT REST %s: %s" % [" ".join(words.slice(2)), ", ".join(parts)])
			else:
				for kid: Node in fws.get_children():
					var n_s := _surfaces(kid)
					if n_s > 0:
						parts.append("%s %d" % [(kid.get_script() as Script).resource_path.get_file().get_basename() if kid.get_script() != null else String(kid.name), n_s])
				_lines.append("DRAWSPLIT %s: %s" % [" ".join(words.slice(1)), ", ".join(parts)])
		"proclist":  # "!proclist": (low-end pass) every node under the game session that runs each frame, counted by script
			var counts := {}
			_proc_count(session, counts)
			var keys: Array = counts.keys()
			keys.sort_custom(func(a_p: String, b_p: String) -> bool: return int(counts[a_p]) > int(counts[b_p]))
			var listed := PackedStringArray()
			for k_p: String in keys.slice(0, 40):
				listed.append("%s %d" % [k_p, counts[k_p]])
			_lines.append("PROCLIST: " + ", ".join(listed))
		"procoff", "procon":  # "!procoff <script name>": (low-end pass) stop that script's per-frame work everywhere ("!procon" starts it again), to time it
			var hits := _proc_set(session, words[1], words[0] == "procon")
			_lines.append("%s %s: %d nodes" % [words[0], words[1], hits])
		"fdone":  # "!fdone": (polish1 play-through) the party's finished quests, how many and the last few, and the country here; "!fdone left <prefix> [<prefix> ...]": quests of those id prefixes (as, gs ...) NOT finished, with their state
			var fwd: Node = session.get("_fantasy")
			var done_d: Array = fwd.get("quests").get("done")
			if words.size() > 2 and words[1] == "left":
				var left_d := PackedStringArray()
				var active_d: Dictionary = fwd.get("quests").get("active")
				for qid_v: Variant in fwd.get("quests").call("ids"):
					var qid_d := String(qid_v)
					for pre_d in words.slice(2):
						if qid_d.begins_with(pre_d) and not done_d.has(qid_d):
							left_d.append("%s(%s)" % [qid_d, "active step %s" % str(active_d[qid_d]) if active_d.has(qid_d) else "not taken"])
				_lines.append("FDONE LEFT %s in %s: %d: %s" % [" ".join(words.slice(2)), String(fwd.get("country")), left_d.size(), ", ".join(left_d)])
			else:
				_lines.append("FDONE in %s: %d done, last %s" % [String(fwd.get("country")), done_d.size(), str(done_d.slice(maxi(done_d.size() - 6, 0)))])
		"fat":  # "!fat <place or area id>": (polish1 side run) stand at the very middle of that place or named area of this country (a reach step counts there, kills count in the area)
			var fwa: Node = session.get("_fantasy")
			var ter_a: RefCounted = fwa.get("terrain")
			var pl_a: Dictionary = ter_a.call("place", words[1])
			var at_a := Vector2.INF
			if not pl_a.is_empty():
				at_a = Vector2(float(pl_a["pos"][0]), float(pl_a["pos"][1]))
			else:
				for ar_a: Dictionary in ter_a.get("areas"):
					if String(ar_a["id"]) == words[1]:
						at_a = Vector2(float(ar_a["x"]), float(ar_a["z"]))
			if at_a == Vector2.INF:
				_lines.append("FAT %s: no such place or area here" % words[1])
			else:
				player.call("teleport", fwa.call("ground_world", at_a.x, at_a.y), 0.0)
				fwa.get("land").call("load_now", fwa.call("player_local"))
		"ftalk":  # "!ftalk <npc id>": (polish1 A6) stand 1 m from that person of Aurelind (inside their room if they live indoors) and talk; "!ftalk marks <note>": every person's mark over the head and the map's quest marks
			var fw: Node = session.get("_fantasy")
			if words[1] == "marks":
				var heads := PackedStringArray()
				for who_m: Dictionary in fw.get("places").get("people"):
					if who_m["mark"] != null and (who_m["mark"] as Label3D).text != "":
						heads.append("%s %s%s" % [who_m["id"], (who_m["mark"] as Label3D).text, " grey" if (who_m["mark"] as Label3D).modulate.r < 0.8 else ""])
				var maps := PackedStringArray()
				for m_m: Dictionary in fw.call("map_marks"):
					maps.append("%s(%s)" % [m_m["mark"], String(m_m.get("who", ""))])
				_lines.append("FMARKS %s: heads %s | map %s" % [" ".join(words.slice(2)), ", ".join(heads), ", ".join(maps)])
			else:
				var who_t: Dictionary = fw.get("places").call("person", words[1])
				var at_t: Vector3 = who_t["at"]
				player.call("teleport", fw.call("ground_world", at_t.x + 1.0, at_t.z), 0.0)
				await get_tree().create_timer(0.8, true, false, true).timeout
				player.call("look_at_point", fw.call("ground_world", at_t.x, at_t.z) + Vector3(0.0, 1.5, 0.0))
				var heard: Dictionary = fw.get("places").call("person_near", fw.call("player_local"), 3.0)
				_lines.append("FTALK %s -> %s" % [words[1], String(heard.get("id", "NOBODY"))])  # who is really in reach: a person too near a fire or a wall is not
				fw.get("work").call("interact")
				await get_tree().create_timer(0.6, true, false, true).timeout
		"lootprobe":  # "!lootprobe <note>": (polish1 B3) what the drops lying here show: name, beam, name tag, model
			var lf: Node = session.get("_field")
			var seen_l := PackedStringArray()
			for d_l: Dictionary in lf.get("_drops"):
				var lab: Label3D = d_l["label"]
				var beam_v: Variant = d_l.get("beam")
				seen_l.append("%s [beam %s, name %s, model %s]" % [lab.text, str((beam_v as Node3D).visible) if beam_v != null else "-", str(lab.visible), (d_l["holder"] as Node3D).get_child(0).name])
			_lines.append("LOOTPROBE %s: %s" % [" ".join(words.slice(1)), "; ".join(seen_l)])
		"lootfilter":  # "!lootfilter <min tier> [chase|traits|maker:<id>]...": (polish1 B3) set the loot filter as the page would
			var lfil := {"min": words[1], "no_beam": [], "chase": words.has("chase"), "traits": words.has("traits"), "makers": []}
			for w_l: String in words:
				if w_l.begins_with("maker:"):
					(lfil["makers"] as Array).append(w_l.substr(6))
			session.get("settings").set("loot_filter", lfil)
			session.call("apply_settings")
		"droparmour":  # "!droparmour": (polish1 item 66) one armour drop of each slot in a row 3 m ahead, looked at
			var lf_d: Node = session.get("_field")
			var fwd_a := -(player as Node3D).global_transform.basis.z
			fwd_a.y = 0.0
			fwd_a = fwd_a.normalized()
			var side_a := fwd_a.cross(Vector3.UP)
			var done_slots := {}
			var n_a := 0
			for id_a: String in player.get("items").call("armour_drops"):
				var slot_a := String(player.get("items").call("equip_slot", id_a))
				if done_slots.has(slot_a) or n_a >= 9:
					continue
				done_slots[slot_a] = true
				lf_d.call("spawn_item", id_a, String(player.get("items").call("item_name", id_a)), Color(0.95, 0.75, 0.25), (player as Node3D).global_position + fwd_a * 3.5 + side_a * (float(n_a) - 4.0) * 0.9)
				n_a += 1
			await get_tree().create_timer(0.3, true, false, true).timeout
			player.call("look_at_point", (player as Node3D).global_position + fwd_a * 3.5 + Vector3(0, 0.6, 0))
		"lootpreset":  # "!lootpreset <id>": (director 2026-11-20) the Loot filter page's preset button
			var main_lp: Node = session.get_parent()
			for preset_lp: Dictionary in (JSON.parse_string(FileAccess.get_file_as_string("res://data/loot_filter_presets.json")) as Dictionary).get("presets", []):
				if String(preset_lp["id"]) == words[1]:
					(main_lp.get("_loot_menu") as Node).call("_use_preset", preset_lp)
			session.call("apply_settings")
		"sightinfo":  # "!sightinfo <note>": (polish1 item 59) the gun in hand: sight kind, its optic, scope or dot
			_lines.append("SIGHT %s: kind '%s', scope %.2f, use_optic %s" % [" ".join(words.slice(1)), String(player.call("sight_kind")), float(player.call("scope_amount")), str(player.get("use_optic"))])
		"islestand":  # "!islestand <x> <z> <toward x> <toward z>": (polish1 A2) on the islands, metres from the spawn island's middle, looking at a spot; "!islestand where <note>": where we are and how high
			if words[1] == "where":
				var p_w: Vector3 = (player as Node3D).global_position
				_lines.append("ISLESTAND %s: at %.1f %.2f %.1f (island metres), on floor %s" % [" ".join(words.slice(2)), p_w.x - 500.0, p_w.y, p_w.z, str((player as CharacterBody3D).is_on_floor())])
			else:
				player.call("teleport", Vector3(500.0 + float(words[1]), 0.4, float(words[2])), 0.0)
				await get_tree().create_timer(0.6, true, false, true).timeout
				player.call("look_at_point", Vector3(500.0 + float(words[3]), 1.5, float(words[4])))
		"decor":  # (depth pass) "!decor <n> [m] [set]": stand m metres (default 9) from the n-th overrun-village scene (only scenes of that set when given) on the islands, looking at it; "!decor list": how many of each set where; "!decor hide|show"
			var scenes: Array = (load("res://game/island_decor.gd") as GDScript).get("placed_scenes")
			if words.size() > 1 and words[1] in ["hide", "show"]:  # "!decor hide|show": all of it out of / back in the picture (what does it cost?)
				for found: Node in get_tree().root.find_children("IslandDecor", "StaticBody3D", true, false):
					(found as Node3D).visible = words[1] == "show"
				_lines.append("DECOR %s" % words[1])
			elif words.size() > 1 and words[1] == "list":
				var count := {}
				for sc: Array in scenes:
					count["%s@%d" % [sc[2], sc[0]]] = int(count.get("%s@%d" % [sc[2], sc[0]], 0)) + 1
				_lines.append("DECOR %d scenes: %s" % [scenes.size(), str(count)])
			else:
				if words.size() > 3:
					scenes = scenes.filter(func(sc: Array) -> bool: return String(sc[2]) == words[3])
				if scenes.is_empty():
					_lines.append("DECOR none")
				else:
					var sc: Array = scenes[int(words[1]) % scenes.size()]
					var at: Vector2 = sc[1]
					var back := float(words[2]) if words.size() > 2 else 9.0
					var from := at + (Vector2(at.x, at.y) * -1.0).normalized() * back if at.length() > 1.0 else at + Vector2(back, 0.0)  # (from the island's middle side)
					player.call("teleport", Vector3(500.0 + from.x, 1.0, from.y), 0.0)
					await get_tree().create_timer(0.6, true, false, true).timeout
					player.call("look_at_point", Vector3(500.0 + at.x, 0.6, at.y))
					_lines.append("DECOR at %s %s (island %d)" % [sc[2], str(at), sc[0]])
		"c3":  # (polish1 C3) "!c3 at x z tx tz" / "perk <id> [m]" / "boat": stand and look (island metres); "!c3 worm x z": a worm drop there; "!c3 fire on|off": the fire pit burns (looks only); "!c3 crab x z": a crab there, killed at once (its remains and the gulls); "!c3 skiff": the skiff builds itself (looks only); "!c3 note": quick revive, perks, down
			match words[1] if words.size() > 1 else "note":
				"at":  # "!c3 at x z tx tz": stand there (island metres) and, once there, look at tx tz (1 m up)
					player.call("teleport", Vector3(500.0 + float(words[2]), 0.15, float(words[3])), 0.0)
					await get_tree().create_timer(0.4, true, false, true).timeout
					player.call("look_at_point", Vector3(500.0 + float(words[4]), 1.0, float(words[5])))
				"perk":  # "!c3 perk <id> [m]": stand m (default 5) in front of that perk's machine, looking at it
					var spot3: Vector2 = (session.get("_perk_spots") as Dictionary)[words[2]]
					var land3: RefCounted = session.get("_land")
					var mid3: Vector2 = (land3.get("islands") as Array)[int(land3.call("island_near", spot3.x, spot3.y))]["at"]
					var front3 := spot3 + (mid3 - spot3).normalized() * (float(words[3]) if words.size() > 3 else 5.0)
					player.call("teleport", Vector3(500.0 + front3.x, 0.15, front3.y), 0.0)
					await get_tree().create_timer(0.4, true, false, true).timeout
					player.call("look_at_point", Vector3(500.0 + spot3.x, 1.9, spot3.y))
				"boat":  # "!c3 boat": stand on the shore 7 m from where the skiff lies, looking at it
					var b3: RefCounted = session.get("_boat")
					var shore3: Vector3 = session.call("boat_shore")
					player.call("teleport", shore3, 0.0)
					await get_tree().create_timer(0.4, true, false, true).timeout
					player.call("look_at_point", Vector3(500.0 + float(b3.get("x")), 0.8, float(b3.get("z"))))
				"worm":  # "!c3 worm x z": a worm drop there
					(session.get("_field") as Node).call("spawn_item", "worm", "Pink Earthworm", Color(0.95, 0.55, 0.6), Vector3(500.0 + float(words[2]), 0.1, float(words[3])))
				"fire":
					var cfg3: Array = (session.get("_trap_cfg") as Dictionary)["traps"]
					for i3 in cfg3.size():
						if String(cfg3[i3]["kind"]) == "fire":
							(session.get("_trap_nodes") as Node).call("show_running", i3, words.size() > 2 and words[2] == "on")
				"crab":  # "!c3 crab x z": a crab there, killed at once
					var rounds3: Node = session.get("_rounds")
					var crab: Node3D = rounds3.call("send_at", "sea_crawler", Vector3(500.0 + float(words[2]), 0.1, float(words[3])), 1)
					await get_tree().create_timer(0.5, true, false, true).timeout
					if is_instance_valid(crab):
						crab.call("on_hit", 1000000.0, crab.global_position + Vector3(0, 0.3, 0), Vector3.UP)
				"skiff":
					session.call("_assemble_boat")
				_:
					_lines.append("C3 %s: perks %s, quick revives used %d, down %s, health %d, round %d, feasts %d, building %s" % [" ".join(words.slice(1)), str((session.get("_perks") as RefCounted).get("owned")), int(session.get("_quick_revives_used")), str(player.get("downed")), roundi(float(player.get("health").hp)), int(session.call("_island_round")), get_tree().get_nodes_in_group("gull_feasts").size(), str(session.get("_boat_building") != null)])
		"crow":  # (polish1 C2) "!crow fly a|b": crow a (home island) flies us to the club, b back home, as after feeding / asking it; "!crow look a|b": stand 7 m from that crow looking at it; "!crow note": the flight now
			if words.size() > 2 and words[1] == "fly":
				if words.has("fed"):  # "!crow fly a fed": as after feeding it worms (the crowd's models were sent loading at the first worm)
					load("res://game/rigged_body.gd").call("prefetch")
					await get_tree().create_timer(5.0, true, false, true).timeout
				if words[2] == "a":
					session.call("_start_flight", session.get("_crow_a"), session.get("_crow_a_pos"), session.get("_crow_b_land"), session.get("_club_spawn"))
				else:
					session.call("_start_flight", session.get("_crow_b"), session.get("_crow_b_pos"), session.get("_crow_a_land"), session.get("_island_spawn"))
			elif words.size() > 2 and words[1] == "look":
				var bird: Node3D = session.get("_crow_a" if words[2] == "a" else "_crow_b")
				var off: Vector3 = -bird.global_basis.z * 7.0
				player.call("teleport", bird.global_position + off + Vector3(0, 0.3, 0), 0.0)
				await get_tree().create_timer(0.6, true, false, true).timeout
				player.call("look_at_point", bird.global_position + Vector3(0, 2.0, 0))
			else:
				var ride: Node3D = session.get("_ride_crow")
				_lines.append("CROW %s: flight t %.2f phase '%s', ride crow at %s visible %s, player at %s, third %s" % [" ".join(words.slice(1)), float(session.get("_flight_t")), String(session.get("_flight_phase")), str(ride.global_position.round()), str(ride.visible), str((player as Node3D).global_position.round()), str(player.get("third_person"))])
				_lines.append("  plan: rise %.1f m, cruise high points y %.1f, comes down %.1f m (polish1 item 162); club pieces built in ms %s" % [float(session.get("_flight_up")), float(session.get("_flight_high")), float(session.get("_flight_down")), str(session.get("_flight_step_ms"))])
		"dropgun":  # "!dropgun [body] [tier]": (polish1 A1, item 67) a rolled gun on the ground 3 m in front of us, looked at
			var fwd_d := -(player as Node3D).global_transform.basis.z
			fwd_d.y = 0.0
			var at_d: Vector3 = (player as Node3D).global_position + fwd_d.normalized() * 3.0
			(session.get("_field") as Node).call("spawn", GunGen.generate(player.get("gun_db"), RandomNumberGenerator.new(), 0.0, words[1] if words.size() > 1 else "sniper_basic", words[2] if words.size() > 2 else "purple"), at_d)
			await get_tree().create_timer(0.5, true, false, true).timeout
			player.call("look_at_point", at_d + Vector3(0.0, 0.9, 0.0))
		"lookset":  # polish1 A1 (body sliders online): "!lookset height 1.12 weight 1.3 bust 0.8 glutes 0.6" = saved from the customize menu
			var look_s: Dictionary = (player.get("appearance") as Dictionary).duplicate()
			var i_s := 1
			while i_s + 1 < words.size():
				look_s[words[i_s]] = float(words[i_s + 1])
				i_s += 2
			session.call("_on_look_applied", look_s)
			_lines.append("LOOKSET mine now %s" % str(player.get("appearance")))
		"lookof":  # "!lookof <note>": every other player's look as this machine has it, and the size of the body built for it
			var ghosts_l: Dictionary = session.get("net").get("_ghosts") if session.get("net") != null else {}
			for id_l: int in ghosts_l:
				var node_l: Node = ghosts_l[id_l]["node"]
				var app_l: Dictionary = node_l.get("appearance")
				var model_l := node_l.get("_model") as Node3D
				_lines.append("LOOKOF %s: peer %d height %s weight %s bust %s glutes %s outfit %s; body scale %s" % [" ".join(words.slice(1)), id_l, str(app_l.get("height")), str(app_l.get("weight")), str(app_l.get("bust")), str(app_l.get("glutes")), str(app_l.get("rig_outfit")), str(model_l.scale) if model_l != null else "none"])
		"camo":  # (polish1 D5a) "!camo <id> [ch] [wear] [seed]": the rolled gun in hand wears that camo (ch = its challenge version; a plain gun becomes a rolled one); "!camo off"; "!camo <note>": what it wears
			var hand_c := int(player.call("hand_index"))
			var bag_c: RefCounted = player.get("inventory")
			var looks_c := load("res://game/camo_skin.gd")
			var locker_c: RefCounted = session.get("_camo_locker")
			if words.size() > 1 and words[1] in ["give", "tab", "press", "locker", "pics"]:  # (D5a part 2) "!camo give <id|roll:<crate>> ...", "!camo tab", "!camo press <key>", "!camo locker <note>", "!camo pics <note>"
				match words[1]:
					"give":
						if words[2].begins_with("roll:"):
							locker_c.call("add", locker_c.call("roll", RandomNumberGenerator.new(), words[2].trim_prefix("roll:")))
						else:
							locker_c.call("add", {"id": words[2], "wear": 0.05, "seed": 42, "uses": int(locker_c.call("uses_of", String((locker_c.call("look", words[2]) as Dictionary).get("tier", "green"))))})
						(session.get("_camo_tab") as Control).call("refresh")
					"tab":
						session.call("_open_card")
						var tabs_m: TabContainer = (session.get("_card_screen") as Node).get("_tabs")
						for t_m in tabs_m.get_tab_count():
							if tabs_m.get_tab_title(t_m) == "Camos":
								tabs_m.current_tab = t_m
					"press":
						var opening_m: Control = session.get("_opening")
						var key_m := " ".join(words.slice(2))
						var target_m: Node = opening_m if opening_m.visible else session.get("_camo_tab")
						_lines.append("CAMO press %s: %s" % [key_m, target_m.call("press", key_m)])
					"locker":
						_lines.append("CAMO locker %s: %s" % [" ".join(words.slice(2)), str(locker_c.get("items"))])
					"pics":
						var icons_m: Node = session.get("_camo_icons")
						_lines.append("CAMO pics %s: done %d, queued %d" % [" ".join(words.slice(2)), (icons_m.get("_done") as Dictionary).size(), (icons_m.get("_queue") as Array).size()])
						var k_m := 0
						for key_p: String in (icons_m.get("_done") as Dictionary):
							if k_m < 3:
								((icons_m.get("_done") as Dictionary)[key_p] as ImageTexture).get_image().save_png(OUT + "camo_pic_%d.png" % k_m)
							k_m += 1
			elif words.size() > 1 and hand_c >= 0 and (words[1] == "off" or not (looks_c.call("look_of", words[1]) as Dictionary).is_empty()):
				var gun_c: Dictionary = bag_c.call("holster_gun", hand_c)
				if gun_c.is_empty():
					gun_c = load("res://core/gun_gen.gd").call("generate", player.get("gun_db"), RandomNumberGenerator.new(), 0.0, String(bag_c.call("holster_body", hand_c)), "purple")
				if words[1] == "off":
					gun_c.erase("camo")
				else:
					gun_c["camo"] = {"id": words[1], "challenge": words.size() > 2 and words[2] == "ch", "wear": float(words[3]) if words.size() > 3 else 0.05, "seed": int(words[4]) if words.size() > 4 else 42}
				bag_c.call("set_holster_gun", hand_c, gun_c)
				player.call("refresh_held")
			else:
				var held_c: Dictionary = bag_c.call("holster_gun", hand_c) if hand_c >= 0 else {}
				_lines.append("CAMO %s: in hand %s wears %s" % [" ".join(words.slice(1)), String(bag_c.call("holster_body", hand_c)) if hand_c >= 0 else "-", str(held_c.get("camo", "none"))])
		"f3":  # (polish1 F3, Amberfield lived in) "!f3 note": animals / carts built, travellers standing, bridges; "!f3 deck <n>": stand on bridge n's deck
			# looking along it; "!f3 walker <n> [cart] [side]": stand 7 m in front of the n-th traveller (cart: the n-th carter; side: beside his ox and cart) looking at them
			var fw3: Node = session.call("fantasy")
			var ter3: RefCounted = fw3.get("terrain")
			var folk3: Array = (fw3.get("places") as Node).get("people")
			match words[1] if words.size() > 1 else "note":
				"deck":
					var br3: Dictionary = (ter3.get("bridges") as Array)[int(words[2])]
					var sp3: Array = (br3["spans"] as Array)[0]
					var along3 := Vector2(-sin(float(sp3[2])), -cos(float(sp3[2])))
					var on3: Vector3 = fw3.call("ground_world", float(br3["x"]), float(br3["z"]))
					on3.y = (fw3 as Node3D).global_position.y + float(br3["y"]) + 0.3
					player.call("teleport", on3, 0.0)
					player.call("look_at_point", on3 + Vector3(along3.x * 20.0, 1.2, along3.y * 20.0))
				"walker":
					var seen3 := 0
					for who3: Dictionary in folk3:
						if not String(who3["id"]).begins_with("traveller") or (words.size() > 3 and not who3.has("cart")):
							continue
						if seen3 == int(words[2]):
							var path3: PackedVector2Array = who3["path"]
							var next3 := path3[int(who3["next"])]
							var way3 := (next3 - Vector2(who3["at"].x, who3["at"].z)).normalized()
							var ahead3 := -3.0 if words.size() > 4 else 7.0  # "side": beside the ox and cart behind him
							var beside3 := 8.0 if words.size() > 4 else 2.5
							player.call("teleport", fw3.call("ground_world", who3["at"].x + way3.x * ahead3 + way3.y * beside3, who3["at"].z + way3.y * ahead3 - way3.x * beside3), 0.0)
							player.call("look_at_point", fw3.call("ground_world", who3["at"].x - way3.x * 3.0, who3["at"].z - way3.y * 3.0) + Vector3(0, 1.0, 0))
							break
						seen3 += 1
				_:
					var stood3 := 0
					var walkers3 := 0
					for who3: Dictionary in folk3:
						if String(who3["id"]).begins_with("traveller"):
							walkers3 += 1
							if who3["node"] != null:
								stood3 += 1
					var stock3: Vector2i = (fw3.get("livestock") as Node).call("counts")
					_lines.append("F3 animals %d carts %d travellers %d (standing %d) bridges %d" % [stock3.x, stock3.y, walkers3, stood3, (ter3.get("bridges") as Array).size()])
		"f1a":  # (polish1 F1a, countries) "!f1a at <n>": stand at this country's crossing n (0..), facing out; "!f1a cross <n>": take crossing n (the whole
			# party goes); "!f1a go <country>": into that country at its heart; "!f1a air <x> <z> <height> [tx tz]": a view from above; "!f1a spawn"; "!f1a note": the country, its crossings, where we stand
			var fwf: Node = session.call("fantasy")
			var terf: RefCounted = fwf.get("terrain") if fwf != null else null
			var crossf: Array = []
			if terf != null:
				for pf: Dictionary in terf.get("places"):
					if String(pf["kind"]) == "crossing":
						crossf.append(pf)
			match words[1] if words.size() > 1 else "note":
				"at":
					var cf: Dictionary = crossf[int(words[2])]
					var spf: Array = terf.get("data")["spawn"]
					var outf := (Vector2(float(cf["pos"][0]), float(cf["pos"][1])) - Vector2(float(spf[0]), float(spf[1]))).normalized()
					player.call("teleport", fwf.call("ground_world", float(cf["pos"][0]) - outf.x * 4.0, float(cf["pos"][1]) - outf.y * 4.0), 0.0)
					player.call("look_at_point", fwf.call("ground_world", float(cf["pos"][0]) + outf.x * 30.0, float(cf["pos"][1]) + outf.y * 30.0) + Vector3(0, 2.0, 0))
				"use":  # "!f1a use": press the use key where we stand (a crossing takes the party over the border, as a player does)
					_lines.append("F1A use: prompt '%s'" % String(fwf.call("prompt", "E")))
					fwf.call("interact")
				"cross":
					var cc: Dictionary = crossf[int(words[2])]
					session.call("_cross_country", String(cc["to"]), String(cc["id"]))
				"go":  # "!f1a go <country>": (F1c) straight into that country, at its heart (the whole party goes)
					var net_g: Node = session.get("net")
					if net_g != null and net_g.call("is_active") and net_g.call("is_host"):  # online the host only lets real crossings through: a dev jump sends everyone itself
						Callable(net_g.get("fantasy"), "_cross").rpc(words[2], "")
						session.call("_do_cross", words[2], "")
					else:
						session.call("_cross_country", words[2], "")
				"air":
					var tx := float(words[5]) if words.size() > 6 else float(words[2])
					var tz := float(words[6]) if words.size() > 6 else float(words[3]) - 1.0
					player.call("teleport", fwf.call("ground_world", float(words[2]), float(words[3])) + Vector3(0, float(words[4]), 0), 0.0)
					player.call("look_at_point", fwf.call("ground_world", tx, tz))
				"spawn":
					player.call("teleport", fwf.call("spawn_world"), 0.0)
				"ground":  # "!f1a ground": every scattered piece in the dressed land (trees, nodes, rock, clutter) against the drawn ground under it
					var landg: Node = fwf.get("land")
					var scat: Node = fwf.get("scatter")
					var tally := {}  # model -> [pieces, floating > 0.15 m, deep > 2 m (crags excepted)]
					for mmi in scat.find_children("*", "MultiMeshInstance3D", true, false):
						var mm: MultiMesh = (mmi as MultiMeshInstance3D).multimesh
						if mm == null or mm.mesh == null or mm.use_colors:
							continue  # grass tufts are coloured instances: skipped
						var label := String(mm.mesh.resource_name) if mm.mesh.resource_name != "" else str(mm.mesh.get_instance_id())
						for i in mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count:
							if mm.get_instance_transform(i).basis.get_scale().x < 0.01:
								continue  # a dormant or spent gather node, parked out of sight (game/gather_nodes.gd _hidden)
							var at: Vector3 = mm.get_instance_transform(i).origin
							var g: Vector2 = landg.call("ground", at.x, at.z)
							if is_nan(g.x):
								continue
							if not tally.has(label):
								tally[label] = [0, 0, 0]
							tally[label][0] += 1
							if at.y > g.x + 0.15:
								tally[label][1] += 1
							if at.y < g.x - 2.0:
								tally[label][2] += 1
					var parts_g := PackedStringArray()
					for k: String in tally:
						parts_g.append("%s %d/%d/%d" % [k, tally[k][0], tally[k][1], tally[k][2]])
					var ex: Vector3 = fwf.call("exit_world")
					var exl: Vector3 = fwf.call("local_of", ex)
					var exg: Vector2 = landg.call("ground", exl.x, exl.z)
					_lines.append("F1A GROUND (pieces/floating>0.15/deep>2) %s | painting foot %.2f vs drawn %.2f" % [", ".join(parts_g), exl.y + 0.3, exg.x])
				"view":  # "!f1a view <name> x z height tx tz": a picture (no HUD) from a camera that high over the ground at x z, looking at tx tz
					var was_f := get_viewport().get_camera_3d()
					var cam_f := Camera3D.new()
					get_tree().root.add_child(cam_f)
					cam_f.global_position = (fwf.call("ground_world", float(words[3]), float(words[4])) as Vector3) + Vector3(0.0, float(words[5]), 0.0)
					cam_f.look_at((fwf.call("ground_world", float(words[6]), float(words[7])) as Vector3) + Vector3(0.0, 2.0, 0.0), Vector3.UP)
					cam_f.fov = 60.0
					cam_f.far = was_f.far
					cam_f.current = true
					var layers_f: Array = []
					for found_f in get_tree().root.find_children("*", "CanvasLayer", true, false):
						if (found_f as CanvasLayer).visible:
							(found_f as CanvasLayer).visible = false
							layers_f.append(found_f)
					for i_f in 6:
						await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_jpg(OUT + "boot_compatibility_%s.jpg" % words[2], 0.9)
					for layer_f: CanvasLayer in layers_f:
						layer_f.visible = true
					cam_f.queue_free()
					was_f.current = true
				_:
					var namesf := PackedStringArray()
					for i in crossf.size():
						namesf.append("%d:%s->%s(%s)" % [i, String(crossf[i]["id"]), String(crossf[i]["to"]), String(crossf[i]["crossing"])])
					var mef: Vector3 = fwf.call("player_local")
					_lines.append("F1A country %s, crossings %s, here %s ground %.1f water '%s' level %d, seen %s" % [String(fwf.get("country")), ", ".join(namesf), str(mef.snapped(Vector3.ONE)),
						float(terf.call("height", mef.x, mef.z)), String(terf.call("water_at", mef.x, mef.z)), int(terf.call("level_at", mef.x, mef.z)), str((fwf.get("countries_seen") as Dictionary).keys())])
		"e5":  # (polish1 stage E5, places) "!e5 chapel [place]": go in the chapel of that place (millbrook); "!e5 view <x> <y> <z> <tx> <ty> <tz>": inside a room, stand
			# at room-local metres looking at another room-local point; "!e5 note": the room's size and pieces
			var fw5: Node = session.call("fantasy")
			var rooms5: Node = fw5.get("rooms")
			match words[1] if words.size() > 1 else "note":
				"chapel":
					fw5.call("travel", words[2] if words.size() > 2 else "millbrook")
					await get_tree().create_timer(3.0, true, false, true).timeout
					var best5: Dictionary = {}
					var me5: Vector3 = fw5.call("player_local")
					for door5: Dictionary in rooms5.get("_doors"):
						if String(door5["kind"]) == "chapel" and (best5.is_empty() or Vector2(me5.x, me5.z).distance_to(door5["at"]) < Vector2(me5.x, me5.z).distance_to(best5["at"])):
							best5 = door5
					_lines.append("E5 chapel door found %s" % str(not best5.is_empty()))
					if not best5.is_empty():
						rooms5.call("_enter", best5)
				"coach":  # "!e5 coach [place]": stand before that town's coachman (millbrook) and hire him (the coach page opens)
					fw5.call("travel", words[2] if words.size() > 2 else "millbrook")
					await get_tree().create_timer(2.0, true, false, true).timeout
					var man5: Dictionary = (fw5.get("places") as Node).call("person", "coachman:" + (words[2] if words.size() > 2 else "millbrook"))
					_lines.append("E5 coachman found %s" % str(not man5.is_empty()))
					if not man5.is_empty():
						var at5: Vector3 = man5["at"]
						var mid5: Dictionary = (fw5.get("terrain") as RefCounted).call("place", words[2] if words.size() > 2 else "millbrook")
						var way5 := (Vector2(float(mid5["pos"][0]), float(mid5["pos"][1])) - Vector2(at5.x, at5.z)).normalized()
						player.call("teleport", fw5.call("ground_world", at5.x + way5.x * 7.0, at5.z + way5.y * 7.0), 0.0)
						player.call("look_at_point", fw5.call("world_of", at5) + Vector3(0, 1.5, 0))
						await get_tree().create_timer(1.0, true, false, true).timeout
						await _stage(renderer, "e5_coach_house", 0.1)
						player.call("teleport", fw5.call("ground_world", at5.x + way5.x * 1.6, at5.z + way5.y * 1.6), 0.0)
						player.call("look_at_point", fw5.call("world_of", at5) + Vector3(0, 1.5, 0))
						await get_tree().create_timer(1.5, true, false, true).timeout
						fw5.call("interact")
				"house":  # "!e5 house [place]": stand 10 m before that town's coach house, looking at it
					var pl5: Dictionary = (fw5.get("terrain") as RefCounted).call("place", words[2] if words.size() > 2 else "millbrook")
					for it5: Dictionary in (fw5.get("layout") as RefCounted).call("place_items", pl5):
						if String(it5["station"]) == "coach":
							var fr5 := Vector2(-sin(float(it5["turn"])), -cos(float(it5["turn"])))
							player.call("teleport", fw5.call("ground_world", float(it5["x"]) + fr5.x * 9.0, float(it5["z"]) + fr5.y * 9.0), 0.0)
							player.call("look_at_point", fw5.call("ground_world", float(it5["x"]), float(it5["z"])) + Vector3(0, 1.8, 0))
				"pick":  # "!e5 pick <town>": pick a town on the coach page
					fw5.get("panel").set("picked", words[2])
					(fw5.get("panel") as CanvasItem).queue_redraw()
				"ride":  # "!e5 ride <town>": ride there the normal way (fare paid)
					_lines.append("E5 ride %s: '%s'" % [words[2], String(fw5.call("coach_ride", words[2]))])
				"gil":  # "!e5 gil <n>": n more chips (gil)
					(session.get("_wallet") as RefCounted).call("add", int(words[2]))
				"found":  # "!e5 found <region>": that country counts as visited
					(fw5.get("found") as Dictionary)[words[2]] = true
				"view":
					var room5: Node3D = rooms5.get("_room")
					player.call("teleport", room5.global_position + Vector3(float(words[2]), float(words[3]), float(words[4])), 0.0)
					player.call("look_at_point", room5.global_position + Vector3(float(words[5]), float(words[6]), float(words[7])))
				_:
					var room5n: Node3D = rooms5.get("_room")
					_lines.append("E5 %s: inside %s, room children %d, gil %d, here %s, at %s" % [" ".join(words.slice(1)), str(rooms5.call("inside")), room5n.get_child_count() if is_instance_valid(room5n) else -1, int((session.get("_wallet") as RefCounted).get("balance")), String((fw5.call("coach_here") as Dictionary).get("id", "-")), str((fw5.call("player_local") as Vector3).snapped(Vector3.ONE))])
		"e4":  # (polish1 stage E4, bosses) "!e4 arena <boss> [m]": stand m metres (22) from its arena's middle looking in (it wakes at 45 m); "!e4 kill": the awake boss dies to our blow;
			# "!e4 slain <boss> [off]": the lobby counts it beaten (its echo wakes next) or not; "!e4 respawn": every boss may wake now; "!e4 odds <ghost> <spectral>": the echo's drop chances;
			# "!e4 look": face the awake boss; "!e4 page <boss> [phantom]"; "!e4 hud"; "!e4 trophy give|wear|off <id>", "!e4 tab", "!e4 press <key>", "!e4 note": trophies owned / worn, the relic, the awake boss
			var fw4: Node = session.call("fantasy")
			var keeper4: RefCounted = session.get("_trophies")
			var sp4: Node = fw4.get("spawner") if fw4 != null else null
			match words[1] if words.size() > 1 else "note":
				"arena":
					for pl4: Dictionary in fw4.get("terrain").get("places"):
						if String(pl4.get("boss", "")) == words[2]:
							var m4 := float(words[3]) if words.size() > 3 else 22.0
							var mid4 := Vector2(float(pl4["pos"][0]), float(pl4["pos"][1]))
							player.call("teleport", fw4.call("ground_world", mid4.x + m4, mid4.y), 0.0)
							player.call("look_at_point", fw4.call("ground_world", mid4.x, mid4.y) + Vector3(0, 1.5, 0))
				"kill":
					for b4: Dictionary in sp4.get("_bosses"):
						if is_instance_valid(b4["enemy"]) and not (b4["enemy"] as Node).get("health").call("is_dead"):
							(b4["enemy"] as Node).call("on_hit", 1.0e9)
				"look":  # "!e4 look": face the awake boss (or its echo)
					for b4l: Dictionary in sp4.get("_bosses"):
						if is_instance_valid(b4l["enemy"]):
							player.call("look_at_point", (b4l["enemy"] as Node3D).global_position + Vector3(0, 2.0, 0))
				"slain":
					if words.size() > 3 and words[3] == "off":
						(fw4.get("quests").get("slain") as Dictionary).erase(words[2])
					else:
						(fw4.get("quests").get("slain") as Dictionary)[words[2]] = true
				"hud":  # "!e4 hud": the Aurelind HUD as drawn (debug)
					var h4: Control = fw4.get("hud_node")
					var kids4 := PackedStringArray()
					for k4 in h4.get_parent().get_children():
						kids4.append("%s:%s:%s:%s" % [k4.name, (k4.get_script() as Script).resource_path.get_file() if k4.get_script() != null else k4.get_class(), str(k4.visible) if k4 is CanvasItem else "-", str((k4 as CanvasItem).z_index) if k4 is CanvasItem else "-"])
					_lines.append("E4 layer: " + ", ".join(kids4))
					_lines.append("E4 hud dbg %s lines %s visible %s in tree %s size %s pos %s pages %s, huds in layer %d" % [str(h4.get_meta("dbg", 0)), str((h4.get("feedback") as RefCounted).get("lines")), str(h4.is_visible_in_tree()), str(h4.is_inside_tree()), str(h4.size), str(h4.global_position), str((h4.get("vanquished") as RefCounted).get("_pages")), h4.get_parent().get_child_count()])
				"page":  # "!e4 page <boss> [phantom]": this player's share of that boss's fall, as if it had just died
					fw4.call("boss_paid", words[2] + ("_phantom" if words.size() > 3 else ""), sp4.call("stats_of", words[2] + ("_phantom" if words.size() > 3 else "")))
				"respawn":
					for b4r: Dictionary in sp4.get("_bosses"):
						b4r["respawn_at"] = 0.0
				"odds":
					var odds4: Dictionary = (fw4.get("data") as Dictionary)["enemies"]["phantom"]
					odds4["ghost_trophy"] = float(words[2])
					odds4["spectral"] = float(words[3])
				"trophy":
					match words[2]:
						"give":
							_lines.append("E4 trophy give %s: %s" % [words[3], str(keeper4.call("earn", words[3], "(dev)"))])
						"wear", "off":
							if bool((keeper4.get("locker") as RefCounted).call("is_worn", words[3])) == (words[2] == "off"):
								keeper4.call("toggle", words[3])
				"tab":
					session.call("_open_card")
					var tabs4: TabContainer = (session.get("_card_screen") as Node).get("_tabs")
					for t4 in tabs4.get_tab_count():
						if tabs4.get_tab_title(t4) == "Trophies":
							tabs4.current_tab = t4
				"press":
					var key4 := " ".join(words.slice(2))
					_lines.append("E4 press %s: %s" % [key4, (session.get("_trophy_tab") as Control).call("press", key4)])
				_:
					var lk4: RefCounted = keeper4.get("locker")
					var awake4: Dictionary = sp4.call("boss_awake") if sp4 != null else {}
					_lines.append("E4 %s: owned %s, worn %s, look %s, relic '%s', boss awake %s, slain %s, page up %s" % [" ".join(words.slice(1)), str(lk4.call("order")), str(lk4.get("worn")), str((player.get("appearance") as Dictionary).get("boss_trophies", [])), String((fw4.get("bag").get("equipped") as Dictionary).get("relic", "")) if fw4 != null else "-", str(awake4), str((fw4.get("quests").get("slain") as Dictionary).keys()) if fw4 != null else "-", str((fw4.get("hud_node").get("vanquished") as RefCounted).call("busy")) if fw4 != null else "-"])
		"mask":  # (polish1 D5c) masks: "!mask give <id>", "!mask wear <id>", "!mask off", "!mask tab", "!mask press <key>", "!mask tier <0-4>", "!mask <note>": owned, worn, what the body wears
			var lk_m: RefCounted = session.get("_mask_locker")
			match words[1] if words.size() > 1 else "":
				"give":
					_lines.append("MASK give %s: %s" % [words[2], str(session.call("give_mask", words[2], "(dev)"))])
				"wear":
					session.call("_wear_mask", words[2])
				"off":
					session.call("_wear_mask", "")
				"tier":
					MaskModelDev.tier = int(words[2])
				"ghosts":  # what the other players' bodies wear on their heads here
					var seen_m := PackedStringArray()
					for g_m: Node in session.get("net").call("target_nodes"):
						var mod_m: Node = g_m.get("_model")
						var anc_m: Node = mod_m.call("head_anchor") if mod_m != null and mod_m.has_method("head_anchor") else null
						seen_m.append("%s look '%s' mask on head %s" % [g_m.name, String((g_m.get("appearance") as Dictionary).get("mask", "")), str(anc_m != null and anc_m.get_node_or_null("Mask") != null)])
					_lines.append("MASK ghosts %s: %s" % [" ".join(words.slice(2)), "; ".join(seen_m)])
				"tab":
					session.call("_open_card")
					var tabs_m2: TabContainer = (session.get("_card_screen") as Node).get("_tabs")
					for t_m2 in tabs_m2.get_tab_count():
						if tabs_m2.get_tab_title(t_m2) == "Masks":
							tabs_m2.current_tab = t_m2
				"press":
					var key_m2 := " ".join(words.slice(2))
					_lines.append("MASK press %s: %s" % [key_m2, (session.get("_mask_tab") as Control).call("press", key_m2)])
				_:
					var body_m: Node = player.get("_body")
					var anchor_m: Node = body_m.call("head_anchor") if body_m != null and body_m.has_method("head_anchor") else null
					var on_m: Node = anchor_m.get_node_or_null("Mask") if anchor_m != null else null
					var mesh_m: MeshInstance3D = on_m.get_node_or_null("MaskMesh") if on_m != null else null
					var hair_m := 0
					if body_m != null and body_m.has_method("skeleton"):
						for c_m in (body_m.call("skeleton") as Node).get_children():
							if c_m is MeshInstance3D and (String(c_m.name).to_lower().contains("hair") or String(c_m.name) == "Eyes"):
								hair_m += 1
					_lines.append("MASK %s: owned %s, worn '%s', look mask '%s', on the head %s, mesh %s tris, fx %d, hair / eye pieces left %d" % [" ".join(words.slice(1)), str(lk_m.get("owned")), String(lk_m.get("worn")), String((player.get("appearance") as Dictionary).get("mask", "")), str(on_m != null), str(floori(mesh_m.mesh.get_faces().size() / 3.0)) if mesh_m != null and mesh_m.mesh != null else "-", on_m.get_child_count() - 1 if on_m != null else 0, hair_m])
		"knife":  # (polish1 D5b) skinned knives: "!knife give <finish|roll> [pattern] [type] [kills]", "!knife force" (the next crate gives one), "!knife tab", "!knife press <key>", "!knife equip <i>", "!knife kills <n>" (the carried one), "!knife <note>": the locker and what is carried
			var lk_k: RefCounted = session.get("_knife_locker")
			var rules_k: RefCounted = lk_k.get("rules")
			match words[1] if words.size() > 1 else "":
				"give":
					var item_k: Dictionary = rules_k.call("roll", RandomNumberGenerator.new())
					if words.size() > 2 and words[2] != "roll":
						item_k["finish"] = words[2]
					if words.size() > 3:
						item_k["pattern"] = int(words[3])
					if words.size() > 4:
						item_k["type"] = words[4]
					if words.size() > 5:
						item_k["kills"] = int(words[5])
					item_k["wear"] = 0.03
					_lines.append("KNIFE give: %s %s" % [str(lk_k.call("add", item_k)), str(item_k)])
					(session.get("_knife_tab") as Control).call("refresh")
					if words.has("carry"):  # "... carry": and carry it straight away
						session.call("_equip_knife", (lk_k.get("items") as Array).size() - 1)
				"force":
					session.set("_force_knife", true)
				"tab":
					session.call("_open_card")
					var tabs_k: TabContainer = (session.get("_card_screen") as Node).get("_tabs")
					for t_k in tabs_k.get_tab_count():
						if tabs_k.get_tab_title(t_k) == "Knives":
							tabs_k.current_tab = t_k
				"press":
					var key_k := " ".join(words.slice(2))
					_lines.append("KNIFE press %s: %s" % [key_k, (session.get("_knife_tab") as Control).call("press", key_k)])
				"equip":
					session.call("_equip_knife", int(words[2]))
				"blow":  # "!knife blow <slash|stab> [n] [boss] [tap] [near]": n knife blows on the nearest living enemy (or boss), as if landed, so the power answers; "tap" = 1 damage (the foe lives), "near" = we stand 3 m from it, facing it
					var kp_k: Node = player.get("knife_powers")
					var sc_k: RefCounted = session.get("_score")
					var landed_k := 0
					var last_k := "none"
					for b_k in (int(words[3]) if words.size() > 3 and words[3].is_valid_int() else 1):
						var near_k: Node3D = null
						for e_k: Variant in (session.call("director").call("enemy_list") as Array):
							if is_instance_valid(e_k) and not ((e_k as Node).get("health") as RefCounted).call("is_dead") and (not words.has("boss") or String((e_k as Node).get("enemy_id")).begins_with("boss")) and (near_k == null or (e_k as Node3D).global_position.distance_to(player.global_position) < near_k.global_position.distance_to(player.global_position)):
								near_k = e_k
						if near_k == null or kp_k == null:
							break
						if words.has("near"):
							var flat_k := (player.global_position - near_k.global_position) * Vector3(1, 0, 1)
							player.global_position = near_k.global_position + (flat_k.normalized() if flat_k.length() > 0.1 else Vector3.BACK) * 3.0 + Vector3.UP * 0.3
							player.call("look_at_point", near_k.global_position + Vector3.UP)
						var dealt_k := 1.0 if words.has("tap") else float(player.call("knife_damage", words[2]))
						last_k = String(near_k.get("enemy_id"))
						sc_k.set("blow", "melee")
						near_k.call("on_hit", dealt_k, near_k.global_position + Vector3.UP, Vector3.UP)
						if is_instance_valid(near_k):
							kp_k.call("on_hit", words[2], near_k, near_k.global_position + Vector3.UP, dealt_k)
						sc_k.set("blow", "")
						landed_k += 1
						await get_tree().create_timer(0.35).timeout
					_lines.append("KNIFE blow %s: %d landed, last on %s, power '%s'" % [words[2], landed_k, last_k, String((kp_k.get("fx") as RefCounted).get("power")) if kp_k != null else "none"])
				"drain", "pools":  # "!knife drain <note>": every carried gun's spare pool emptied (to see Party Ammo); "!knife pools <note>": what is in them
					var inv_k: RefCounted = player.get("inventory")
					var pl_k: RefCounted = player.get("pools")
					var left_k := PackedStringArray()
					for i_k in int(inv_k.get("holster_count")):
						var body_k := String(inv_k.call("holster_body", i_k))
						if body_k != "":
							if words[1] == "drain":
								pl_k.call("take", body_k, 99999)
							left_k.append("%s %d/%d" % [body_k, int(pl_k.call("left", body_k)), int(pl_k.call("size_of", body_k))])
					_lines.append("KNIFE %s %s: %s" % [words[1], " ".join(words.slice(2)), ", ".join(left_k)])
				"laugh":  # "!knife laugh": a blow that would down us, twice (Last Laugh saves the first only)
					var hp_k: RefCounted = player.get("health")
					var before_k := float(hp_k.get("hp"))
					player.call("_hurt", before_k + 50.0)
					var after_k := float(hp_k.get("hp"))
					var dodge_k := float(player.get("knife_powers").call("incoming", 80.0)) if player.get("knife_powers") != null else -1.0
					_lines.append("KNIFE laugh: hp %.0f -> %.0f, a blow right after does %.0f, downed %s" % [before_k, after_k, dodge_k, str(player.get("downed"))])
				"power":  # "!knife power <note>": the carried power, its strength and the live buffs
					var kp2_k: Node = player.get("knife_powers")
					var fx_k: RefCounted = kp2_k.get("fx") if kp2_k != null else null
					_lines.append("KNIFE power %s: %s strength %.2f speed x%.2f rate x%.2f luck %.0f hp %.0f/%.0f" % [" ".join(words.slice(2)), String(fx_k.get("power")) if fx_k != null else "none", float(fx_k.get("scale")) if fx_k != null else 0.0, float(kp2_k.call("speed_mult")) if kp2_k != null else 1.0, float(kp2_k.call("rate_mult")) if kp2_k != null else 1.0, float(kp2_k.call("luck_pct")) if kp2_k != null else 0.0, float((player.get("health") as RefCounted).get("hp")), float((player.get("health") as RefCounted).get("max_hp"))])
				"bossdrop":  # "!knife bossdrop": the boss knife drop as if a boss died and the roll won (host / alone)
					var keep_k: Dictionary = (rules_k.get("cfg") as Dictionary)["drops"]
					var odds_k := float(keep_k["boss"])
					keep_k["boss"] = 1.0
					var had_k := (lk_k.get("items") as Array).size()
					session.call("_boss_knives")
					keep_k["boss"] = odds_k
					_lines.append("KNIFE bossdrop: owned %d -> %d, newest %s" % [had_k, (lk_k.get("items") as Array).size(), str((lk_k.get("items") as Array)[-1])])
				"kills":
					var carried_k: Dictionary = lk_k.call("carried")
					if not carried_k.is_empty():
						carried_k["kills"] = int(words[2])
						player.call("set_knife_skin", carried_k)
				_:
					var c_k: Dictionary = lk_k.call("carried")
					_lines.append("KNIFE %s: %d owned, carried %s, level %d, held id '%s'" % [" ".join(words.slice(1)), (lk_k.get("items") as Array).size(), str(c_k), int(rules_k.call("level", c_k)) if not c_k.is_empty() else 0, String(player.call("held_id"))])
		"skins":  # (polish1 D5a part 3) a gun's skins menu + camo challenges: "!skins key" presses the skins key in the open inventory; "!skins open" opens the menu of the gun in hand (a plain gun becomes a rolled one); "!skins press <key>"; "!skins kill <n> [head] [aim] [air] [low] [dist <m>] [boss] [elite]" counts n kills with the gun in hand; "!skins grant <tier> <n>" earns the first n camos of a tier on it; "!skins <note>": its challenges
			var hand_s := int(player.call("hand_index"))
			var bag_s: RefCounted = player.get("inventory")
			var chal_s: RefCounted = session.get("_camo_chal")
			var gun_s: Dictionary = bag_s.call("holster_gun", hand_s) if hand_s >= 0 else {}
			if gun_s.is_empty() and hand_s >= 0 and words.size() > 1 and words[1] in ["open", "kill", "grant"]:
				gun_s = load("res://core/gun_gen.gd").call("generate", player.get("gun_db"), RandomNumberGenerator.new(), 0.0, String(bag_s.call("holster_body", hand_s)), "purple")
				bag_s.call("set_holster_gun", hand_s, gun_s)
				player.call("refresh_held")
			match words[1] if words.size() > 1 else "":
				"key":
					var ev_s := InputEventAction.new()
					ev_s.action = "gun_skins"
					ev_s.pressed = true
					Input.parse_input_event(ev_s)
					await get_tree().process_frame
					_lines.append("SKINS key: menu open %s" % str((session.get("_skins_menu") as Control).visible))
				"open":
					if not (session.get("_inventory_screen") as Control).visible:
						session.call("_toggle_inventory")
					session.call("_open_skins", {"holster": hand_s})
				"press":
					var key_s := " ".join(words.slice(2))
					_lines.append("SKINS press %s: %s" % [key_s, (session.get("_skins_menu") as Control).call("press", key_s)])
				"kill":
					var head_s := words.has("head")
					player.set("dev_aim", words.has("aim"))
					var dist_s := 10.0
					if words.has("dist"):
						dist_s = float(words[words.find("dist") + 1])
					var hp_s: RefCounted = player.get("health")
					var keep_hp := float(hp_s.get("hp"))
					if words.has("low"):
						hp_s.set("hp", float(hp_s.get("max_hp")) * 0.2)
					await get_tree().process_frame  # (aim_held follows dev_aim in the player's frame)
					var score_s: RefCounted = session.get("_score")
					for k_s in int(words[2]):
						score_s.set("blow", "headshot" if head_s else "")
						session.call("_camo_kill", gun_s, (player as Node3D).global_position + Vector3(dist_s, 0, 0), "champion" if words.has("elite") else "", "boss_x" if words.has("boss") else "drowned")
					score_s.set("blow", "")
					hp_s.set("hp", keep_hp)
					player.set("dev_aim", false)
					_lines.append("SKINS kill %s: mastery %d, under way %s" % [" ".join(words.slice(2)), int(chal_s.call("mastery", gun_s)), str(gun_s.get("chal", {}))])
				"ghosts":  # what the other players' copies hold here, and whether a camo is painted on it
					var link_s: Node = session.get("net")
					for id_g: int in (link_s.get("roster") as Dictionary):
						var body_g: Node = link_s.call("player_node", id_g)
						if body_g != null and body_g.has_method("set_held"):
							var held_g: Node = body_g.get("_held_model")
							var painted := false
							if held_g != null:
								for mi_g in held_g.find_children("*", "MeshInstance3D", true, false):
									for si_g in (mi_g as MeshInstance3D).get_surface_override_material_count():
										var mat_g: Material = (mi_g as MeshInstance3D).get_surface_override_material(si_g)
										if mat_g is ShaderMaterial and ((mat_g as ShaderMaterial).shader == load("res://game/camo_skin.gd").call("shader") or (mat_g as ShaderMaterial).shader == load("res://game/knife_skin.gd").call("shader")):
											painted = true
							_lines.append("SKINS ghost %d: holds '%s', camo painted %s, fx %s" % [id_g, String(body_g.get("_held_shown")), str(painted), str(held_g != null and held_g.get_node_or_null("CamoFx") != null)])
				"grant":
					var ids_s: Array = chal_s.call("ids_of", words[2])
					var have_s: Array = gun_s.get("chal_done", [])
					for id_s: String in ids_s.slice(0, int(words[3])):
						if not have_s.has(id_s):
							have_s.append(id_s)
					gun_s["chal_done"] = have_s
				_:
					_lines.append("SKINS %s: gun %s, mastery %d, open %s, under way %s, camo %s, menu %s, valid '%s'" % [" ".join(words.slice(1)), String(gun_s.get("body", "-")), int(chal_s.call("mastery", gun_s)) if not gun_s.is_empty() else 0,
						str(["green", "blue", "purple", "gold", "pony"].filter(func(t: String) -> bool: return not gun_s.is_empty() and bool(chal_s.call("is_open", gun_s, t)))), str(gun_s.get("chal", {})), str(gun_s.get("camo", "none")),
						str((session.get("_skins_menu") as Control).visible), String(load("res://core/gun_gen.gd").call("validate", player.get("gun_db"), gun_s)) if not gun_s.is_empty() else "-"])
		"wkills":  # "!wkills 5": the rolled gun in hand gets the W kills counter at 5 (a plain gun becomes a rolled one first); "!wkills <note>": what it shows
			var hand_now := int(player.call("hand_index"))
			var bag: RefCounted = player.get("inventory")
			if words.size() > 1 and words[1].is_valid_int() and hand_now >= 0:
				var gun: Dictionary = bag.call("holster_gun", hand_now)
				if gun.is_empty():
					gun = load("res://core/gun_gen.gd").call("generate", player.get("gun_db"), RandomNumberGenerator.new(), 0.0, String(bag.call("holster_body", hand_now)), "purple")
					bag.call("set_holster_gun", hand_now, gun)
				gun["wkills"] = int(words[1])
				player.call("refresh_held")
			else:
				var held: Dictionary = bag.call("holster_gun", hand_now) if hand_now >= 0 else {}
				_lines.append("WKILLS %s: gun in hand '%s', counter %s" % [" ".join(words.slice(1)), String(load("res://core/gun_stats.gd").call("display_name", player.get("gun_db"), held)) if not held.is_empty() else "plain", str(held.get("wkills", "none"))])
		"card":  # "!card 4": the player card (P) open on tab 4 (0 = Card ... 4 = Combat Report); "!card close"; "!card <note>": the record's main numbers
			var screen: Control = session.get("_card_screen")
			if words.size() > 1 and words[1] == "close":
				screen.call("close")
			elif words.size() > 1 and words[1].is_valid_int():
				session.call("_open_card")
				await get_tree().process_frame
				(screen.get("_tabs") as TabContainer).current_tab = int(words[1])
			else:
				var book: RefCounted = session.get("_stats")
				_lines.append("CARD %s: totals %s | kills by enemy %s | by weapon %s | gathered %s | spells %s" % [" ".join(words.slice(1)), JSON.stringify(book.get("totals")), str(book.call("group", "kills_by_enemy")), str(book.call("group", "kills_by_weapon")), str(book.call("group", "gathered")), str(book.call("group", "spells"))])
		"hillwalk":  # "!hillwalk <seconds> <yaw deg> [hill <island> <n>]": (polish1 H1) hold forward that long facing yaw (from the foot of island hill n if given) and
			# count what fights the slope: ticks off the floor while not jumping, unstuck frees, the biggest drop of the feet in one step
			if words.size() > 5 and words[3] == "hill":
				var land_h: RefCounted = session.get("_land")
				var hill_h: Array = (land_h.get("islands")[int(words[4])]["hills"] as Array)[int(words[5])]
				var at_h: Vector2 = hill_h[0]
				var dir_h := Vector2(-sin(deg_to_rad(float(words[2]))), -cos(deg_to_rad(float(words[2]))))
				var foot_h := at_h - dir_h * float(hill_h[1]) * 1.3
				var c_h := Vector3(500, 0, 0)  # game/island.gd CENTER
				player.call("teleport", c_h + Vector3(foot_h.x, float(land_h.call("height_at", foot_h.x, foot_h.y)) + 0.3, foot_h.y), deg_to_rad(float(words[2])))
				await get_tree().create_timer(0.6, true, false, true).timeout
			elif words.size() > 5 and words[3] == "at":  # "... at <x> <z>": from that Aurelind spot (its own metres), on the drawn ground
				var fw_h: Node = session.call("fantasy")
				var off_h := Vector3(20000.0, 0.0, 0.0)  # game/fantasy_world.gd OFFSET
				var wx := float(words[4]) + off_h.x
				var wz := float(words[5]) + off_h.z
				player.call("teleport", Vector3(wx, float(fw_h.call("land_height", wx, wz)) + 0.5, wz), deg_to_rad(float(words[2])))
				await get_tree().create_timer(2.0, true, false, true).timeout
				player.call("teleport", Vector3(wx, float(fw_h.call("drawn_height", wx, wz)) + 0.3, wz), deg_to_rad(float(words[2])))
				await get_tree().create_timer(0.5, true, false, true).timeout
			player.call("look_at_point", (player as Node3D).global_position + Vector3(-sin(deg_to_rad(float(words[2]))), 0.0, -cos(deg_to_rad(float(words[2])))) * 20.0 + Vector3(0, 1.6, 0))
			var freed0 := int(player.get("unstuck").get("freed"))
			(player.get("unstuck").get("notes") as PackedStringArray).clear()
			var y_start: float = (player as Node3D).global_position.y
			var xz_start := Vector2((player as Node3D).global_position.x, (player as Node3D).global_position.z)
			Input.action_press("move_forward")
			var off_floor := 0
			var ticks := 0
			var worst_drop := 0.0
			var last_y: float = y_start
			var t_h := 0.0
			while t_h < float(words[1]):
				await get_tree().physics_frame
				t_h += get_physics_process_delta_time()
				ticks += 1
				var y_now: float = (player as Node3D).global_position.y
				if not (player as CharacterBody3D).is_on_floor():
					off_floor += 1
				worst_drop = maxf(worst_drop, last_y - y_now)
				last_y = y_now
			Input.action_release("move_forward")
			var went_h := Vector2((player as Node3D).global_position.x, (player as Node3D).global_position.z).distance_to(xz_start)
			_lines.append("HILLWALK %s s yaw %s: went %.1f m, climbed %.2f m, off the floor %d of %d ticks, unstuck frees %d (%s), worst drop in a tick %.3f m" % [words[1], words[2], went_h, last_y - y_start, off_floor, ticks, int(player.get("unstuck").get("freed")) - freed0, String(player.get("unstuck").get("last_reason")), worst_drop])
			if not (player.get("unstuck").get("notes") as PackedStringArray).is_empty():
				_lines.append("  frees: " + "; ".join(player.get("unstuck").get("notes")))
		"poker":  # (polish1 item 167) "!poker": stand at the poker table and sit (its screen opens); "!poker press <key>" a control of its screen
			# ("stakes 1", "buyin max", "sit", "fold", "call", "check", "raise", "min", "pot", "allin", "rebuy", "leave"); "!poker auto <n>": the house AI plays our seat n hands; "!poker note"
			var games: Node = session.get("_games")
			var pk: Node = games.get("_poker")
			if pk == null:
				_lines.append("POKER: no table (go to the club first)")
				return
			match words[1] if words.size() > 1 else "":
				"":
					var pt: Node3D = pk.get("table")
					player.call("teleport", pt.to_global(pt.call("seat_spot", 0) * 1.2) + Vector3(0, 0.1, 0), 0.0)
					await get_tree().create_timer(0.3, true, false, true).timeout
					games.call("open", "poker")
				"press":
					_lines.append("POKER press %s: %s" % [" ".join(words.slice(2)), str((pk.get("screen") as Control).call("press", " ".join(words.slice(2))))])
				"auto":
					pk.call("set_auto", int(words[2]))
				"chips":  # "!poker chips <n>": the wallet holds n chips (dev runs never save)
					(session.get("_wallet") as RefCounted).set("balance", int(words[2]))
				"note":
					_lines.append("POKER %s" % String(pk.call("note")))
		"report":  # "!report <section title>": that section of the Combat Report, row by row (polish1 item 170: "!report Cases")
			var rep: Dictionary = session.call("_combat_report")
			for sec: Dictionary in rep.get("sections", []):
				if String(sec["title"]).to_lower() == " ".join(words.slice(1)).to_lower():
					_lines.append("REPORT %s: %s" % [sec["title"], str(sec["rows"])])
		"uiclose":  # "!uiclose": shuts the skins menu, the card screen (P) and the inventory, whichever are open
			if (session.get("_skins_menu") as Control).visible:
				(session.get("_skins_menu") as Control).call("close")
			if (session.get("_card_screen") as Control).visible:
				(session.get("_card_screen") as Control).call("close")
			if (session.get("_inventory_screen") as Control).visible:
				session.call("_toggle_inventory")
			await get_tree().process_frame
		"timed":  # "!timed <seconds> <command words ...>": (polish1 H3) how long the command itself took, then every frame for that long:
			# the slowest frames, how many took over 50 ms, and how many pictures the gun-picture maker still had queued at the end
			var t_us := Time.get_ticks_usec()
			await _dev(renderer, session, words.slice(2))
			var cmd_ms := float(Time.get_ticks_usec() - t_us) / 1000.0
			var frames_t: PackedFloat32Array = []
			var last_t := Time.get_ticks_usec()
			var end_t := last_t + int(float(words[1]) * 1000000.0)
			while Time.get_ticks_usec() < end_t:
				await get_tree().process_frame
				var now_t := Time.get_ticks_usec()
				frames_t.append(float(now_t - last_t) / 1000.0)
				last_t = now_t
			var sorted_t := frames_t.duplicate()
			sorted_t.sort()
			var slow_t := 0
			for ms_t in frames_t:
				if ms_t > 50.0:
					slow_t += 1
			var top_t: PackedStringArray = []
			for k_t in mini(5, sorted_t.size()):
				top_t.append("%.0f" % sorted_t[sorted_t.size() - 1 - k_t])
			var per_s: PackedStringArray = []  # the slowest frame of each second, in order
			var acc_t := 0.0
			var worst_s := 0.0
			for ms_t in frames_t:
				worst_s = maxf(worst_s, ms_t)
				acc_t += ms_t
				if acc_t >= 1000.0:
					per_s.append("%.0f" % worst_s)
					acc_t = 0.0
					worst_s = 0.0
			var icons_t: Node = load("res://game/camo_icons.gd").get("instance")
			_lines.append("TIMED %s: the command %.0f ms; then %d frames in %s s, median %.1f ms, slowest %s ms, %d over 50 ms, slowest per second [%s]; pictures still queued %d" % [" ".join(words.slice(2)), cmd_ms, frames_t.size(), words[1], sorted_t[sorted_t.size() >> 1] if not sorted_t.is_empty() else 0.0, ", ".join(top_t), slow_t, " ".join(per_s), (icons_t.get("_queue") as Array).size() if icons_t != null else -1])
		"stand":  # "!stand x y z [yaw deg]": stand at that world spot (any world), facing yaw
			player.call("teleport", Vector3(float(words[1]), float(words[2]), float(words[3])), deg_to_rad(float(words[4])) if words.size() > 4 else 0.0)
		"window":  # "!window 1600 900": the quiet test window's size from now on (pictures at that size; it never takes focus)
			QuietTestScript.size = Vector2i(int(words[1]), int(words[2]))
		"prompt":  # "!prompt <note>": the interact prompt shown now
			_lines.append("PROMPT %s: '%s'" % [" ".join(words.slice(1)), String(session.call("_prompt"))])
		"lclick":  # "!lclick 300 400": a real left click at that window spot (press, then release), through the GUI as a player's would
			var at_c := Vector2(float(words[1]), float(words[2]))
			get_viewport().warp_mouse(at_c)
			var mv := InputEventMouseMotion.new()
			mv.position = at_c
			mv.global_position = at_c
			mv.relative = Vector2(1, 0)
			get_viewport().push_input(mv, true)
			for down_c: bool in [true, false]:
				var btn := InputEventMouseButton.new()
				btn.button_index = MOUSE_BUTTON_LEFT
				btn.pressed = down_c
				btn.position = at_c
				btn.global_position = at_c
				get_viewport().push_input(btn, true)
				await get_tree().process_frame
			var hov := get_viewport().gui_get_hovered_control()
			_lines.append("LCLICK %s: hovered %s" % [str(at_c), str(hov.get_path()) if hov != null else "none"])
		"mouse":  # "!mouse 300 400": the mouse moves to that window spot (tooltips show after their delay)
			var at := Vector2(float(words[1]), float(words[2]))
			get_viewport().warp_mouse(at)
			var motion := InputEventMouseMotion.new()
			motion.position = at
			motion.global_position = at
			motion.relative = Vector2(1, 0)
			get_viewport().push_input(motion)
		"record":  # "!record kills 500" / "!record kills_by_enemy:harvest_king 1": adds to the combat record (core/stat_book.gd)
			var book: RefCounted = session.get("_stats")
			if words[1].contains(":"):
				book.call("add_to", words[1].get_slice(":", 0), words[1].substr(words[1].find(":") + 1), float(words[2]))
			else:
				book.call("add", words[1], float(words[2]))
		"ach":  # "!ach <note>": reads the stat achievements now and lists what is unlocked; "!ach wear <emblem> <title>": puts them on the card
			session.call("_read_achievements")
			var progress: RefCounted = session.get("_progress")
			if words.size() > 3 and words[1] == "wear":
				progress.call("set_card", progress.get("callsign"), words[2], words[3])
			elif words.size() > 2 and words[1] == "grant":  # "!ach grant n": the first n achievements count as earned today (trophy room pictures)
				var all: Dictionary = (progress.get("_ach") as Dictionary)["achievements"]
				var n := 0
				for id: String in all:
					if n >= int(words[2]):
						break
					if not (progress.get("unlocked") as Array).has(id):
						progress.call("_unlock", id)
					n += 1
				if words.size() > 3 and words[3] == "quiet":  # "!ach grant n quiet": no cards slide in for them (clean pictures)
					progress.call("take_unlocked")
			_lines.append("ACH %s: %d unlocked %s | emblem %s title %s" % [" ".join(words.slice(1)), (progress.get("unlocked") as Array).size(), str(progress.get("unlocked")), str(progress.get("emblem")), str(progress.get("title"))])
		"jukebox":  # "!jukebox goto": stand in front of the club's jukebox
			var box: Node3D = session.get("_jukebox")
			if box != null:
				player.call("teleport", box.global_position + box.global_transform.basis.z * -1.8 + Vector3(0, 0.1, 0), 0.0)
				player.call("look_at_point", box.global_position + Vector3(0, 1.0, 0))
		"smoke":  # "!smoke 5": the cigarette being smoked has 5 s left; "!smoke <note>": what is in the mouth, seconds left, the HUD bar, whether the model shows
			var smoke: RefCounted = session.get("_smoke")
			if words.size() > 1 and words[1].is_valid_float():
				smoke.set("left", float(words[1]))
			else:
				var mouth: Dictionary = ((player.get("inventory") as RefCounted).get("equipment") as Dictionary).get("mouth", {})
				var hud: Node = session.get("_player_hud")
				_lines.append("SMOKE %s: mouth '%s', left %.1f s, bar %.3f%s, smoking %s, bag cigarettes %d, butts %d" % [" ".join(words.slice(1)), String(mouth.get("id", "")), float(smoke.get("left")), float(hud.get("cigarette")), " (red)" if bool(hud.get("cigarette_warn")) else "", str(player.call("smoking")),
					int((player.get("inventory") as RefCounted).call("count_of", "cigarette")), int((player.get("inventory") as RefCounted).call("count_of", "cigarette_butt"))])
		"wear":  # "!wear steel_chestplate+holster": that armour item is put on (as if dragged onto its slot)
			var bag: RefCounted = player.get("inventory")
			var slot := String((player.get("items") as RefCounted).call("equip_slot", words[1]))
			(bag.get("equipment") as Dictionary)[slot] = {"id": words[1], "count": 1}
			session.call("_on_inventory_changed")
		"casino":  # (polish1 C5) "!casino bj | roulette | slot [n]": stand at that table / machine and sit (its screen opens); "!casino press <key>": press a control of the open screen;
			# "!casino leave": Esc there; "!casino view x z yaw pitch": stand at club x z (metres from the club's centre) looking that way
			var games: Node = session.get("_games")
			var club := Vector3(1000, 0, 0)
			match words[1]:
				"bj", "roulette":
					var table: Node3D = (session.get("_casino") as Dictionary).get("blackjack" if words[1] == "bj" else "roulette")
					player.call("teleport", table.global_position + Vector3(1.6, 0.1, 0.0), 0.0)
					await get_tree().create_timer(0.4).timeout
					games.call("open", "blackjack" if words[1] == "bj" else "roulette")
				"slot":
					var machines: Array = (session.get("_casino") as Dictionary).get("slots")
					var m: Node3D = machines[int(words[2]) if words.size() > 2 else 0]
					player.call("teleport", m.global_position + m.global_basis.z * 1.3 + Vector3(0, 0.1, 0), 0.0)
					await get_tree().create_timer(0.4).timeout
					session.call("_open_slots", m)
				"rigjack":  # (shared slot jackpot) the NEXT spin this machine rolls (its own, or a client's as host) hits the jackpot
					var math: RefCounted = session.get("_slot_math")
					var srng: RandomNumberGenerator = session.get("_rng")
					var probe := RandomNumberGenerator.new()
					probe.seed = 7
					for i in 400000:
						var st := probe.state
						if bool(math.call("evaluate", math.call("random_stops", probe), int(math.get("jackpot_bet")), 1.0)["jackpot_won"]):
							srng.state = st
							srng.seed = probe.seed
							srng.state = st
							_lines.append("CASINO rigjack: next roll is a jackpot (try %d)" % i)
							break
				"pot":
					var cards_s: Array = []
					for m2: Node3D in (session.get("_casino") as Dictionary).get("slots"):
						cards_s.append(String((m2.get("_pot_label") as Label3D).text))
					_lines.append("CASINO pot %.1f solo %.1f machines %s chips %d" % [float(session.get("_jackpot")), float(session.get("_solo_jackpot")), ", ".join(cards_s), int((session.get("_wallet") as RefCounted).get("balance"))])
				"press":
					var key := " ".join(words.slice(2))
					var hit := false
					for screen: Node in [games.get("_bj_screen"), games.get("_rt_screen"), session.get("_slot_screen")]:
						if (screen as Control).visible and screen.has_method("press"):
							hit = bool(screen.call("press", key))
					_lines.append("CASINO press %s: %s, chips %d" % [key, hit, int((session.get("_wallet") as RefCounted).get("balance"))])
				"leave":
					games.call("request_close")
					if (session.get("_slot_screen") as Control).visible:
						session.get("_slot_screen").call("close")
				"view":
					player.call("teleport", club + Vector3(float(words[2]), 0.1, float(words[3])), 0.0)
					await get_tree().create_timer(0.4).timeout
					var yaw_c := deg_to_rad(float(words[4]))
					var pitch_c := deg_to_rad(float(words[5]) if words.size() > 5 else 0.0)
					player.call("look_at_point", player.global_position + Vector3(0, 1.6, 0) + Vector3(-sin(yaw_c) * cos(pitch_c), sin(pitch_c), -cos(yaw_c) * cos(pitch_c)) * 20.0)
		"bhop":  # (polish1 C7) "!bhop hub" | "!bhop stage <i>" | "!bhop pad <n>" (stand on that pad of the stage) | "!bhop note" | "!bhop at x y z" | "!bhop walk <s> [keys]" | "!bhop bug n off h" | "!bhop best id s" | "!bhop board"
			match words[1]:
				"hub":
					session.call("_go_to_course")
				"stage":
					session.call("_enter_stage", int(words[2]))
				"pad":
					session.call("_put_on_course", int(words[2]))
				"bug":  # "!bhop bug <n> <offset> <height>": hang over edgebug pillar n's near face, offset metres out from it (minus = over its top), height over its top, facing the way the stage runs
					var blocks_b: Array = (session.get("_course") as RefCounted).get("cfg")["parts"].filter(func(q: Dictionary) -> bool: return String(q["kind"]) == "block")
					var post_b: Dictionary = blocks_b[int(words[2])]
					var yaw_b := deg_to_rad(float(post_b["yaw"]))
					var way_b := Vector3(-sin(yaw_b), 0.0, -cos(yaw_b))
					var top_b := Vector3(float(post_b["at"][0]), float(post_b["at"][1]) + float(post_b["size"][1]) * 0.5, float(post_b["at"][2]))
					var spot_b := top_b - way_b * (float(post_b["size"][2]) * 0.5 + float(words[3])) + Vector3(0, float(words[4]), 0)
					player.call("teleport", (session.get("_course_root") as Node3D).global_position + spot_b, yaw_b)
				"best":  # "!bhop best <stage id> <seconds>": a record for this character (sent to the lobby like a real one)
					var bests_b: Dictionary = session.get("_bhop_best")
					bests_b[words[2]] = float(words[3])
					(session.get("_progress") as RefCounted).set("bhop", bests_b.duplicate())
					session.emit_signal("card_changed", (session.get("_progress") as RefCounted).call("to_dict"))
					session.call("_show_bests")
				"board":  # "!bhop board": the hub board's text and the first portal's label
					var hub_b: Node3D = session.get("_hub_root")
					_lines.append("BHOP board: %s | portal 0: %s" % [String((hub_b.get_meta("board") as Label3D).text).replace("\n", " / "), String((hub_b.get_meta("labels")[0] as Label3D).text).replace("\n", " / ")])
				"at":  # "!bhop at <x> <y> <z>": stand at that spot of the stage (the view keeps its way)
					player.global_position = (session.get("_course_root") as Node3D).global_position + Vector3(float(words[2]), float(words[3]), float(words[4]))
					player.velocity = Vector3.ZERO
				"walk":  # "!bhop walk <seconds> [keys]": hold forward (or keys like right, forward+right) that long (a ladder climb, a surf ride)
					var keys_b := (words[3] if words.size() > 3 else "forward").split("+")
					for key_b in keys_b:
						Input.action_press("move_" + key_b)
					var left_b := float(words[2])
					while left_b > 0.0:  # a line every 0.2 s: where the feet are against the stage, and the speed
						await get_tree().create_timer(minf(left_b, 0.2)).timeout
						left_b -= 0.2
						var root_w: Node3D = session.get("_course_root")
						_lines.append("  walk: feet %s, floor %s, wall %s, velocity %s" % [str((player.global_position - root_w.global_position).snapped(Vector3.ONE * 0.01)), str(player.is_on_floor()), str(player.is_on_wall()), str(player.velocity.snapped(Vector3.ONE * 0.1))])
					for key_b in keys_b:
						Input.action_release("move_" + key_b)
				_:
					var rules_b: RefCounted = session.get("_course")
					var root_b: Node3D = session.get("_course_root")
					var local_b: Vector3 = player.global_position - (root_b.global_position if root_b != null else Vector3.ZERO)
					_lines.append("BHOP %s: stage %d, state %s, time %.2f, pad under %d, feet %s, ladder %s, on floor %s, speed %d u/s, edgebug at %.2f, checkpoint %d, bests %s" % [words[1], int(session.get("_stage")), String(rules_b.get("state")), float(rules_b.get("time")), int(rules_b.call("pad_at", local_b.x, local_b.z, local_b.y)), str(local_b.snapped(Vector3.ONE * 0.01)), str(player.get("ladder")), str(player.is_on_floor()), int(player.call("speed_units")), float(player.get("edgebug_at")), int(rules_b.get("checkpoint")), str(session.get("_bhop_best"))])
		"cardtab":  # (polish1 item 81) "!cardtab <n>": the player card open on tab n (0 Card, 1 Stats, 2 Traits, 3 Achievements, 4 Combat Report, 5 Binder, 6 Cases)
			session.call("_open_card")
			var tabs_c: TabContainer = (session.get("_card_screen") as Node).get("_tabs")
			tabs_c.current_tab = clampi(int(words[1]), 0, tabs_c.get_tab_count() - 1)
		"case":  # (polish1 item 72) "!case give <id> [n]": crates into our cases; "!case tab": the player card on its Cases tab; "!case press <key>": a control of the
			# Cases tab ("open <id>") or of the opening screen ("open", "skip", "again", "done"); "!case buy <id>": buy at that kiosk as a player would (twice for Are you sure); "!case note"
			var shelf: RefCounted = session.get("_cases")
			var opening: Control = session.get("_opening")
			match words[1]:
				"give":
					shelf.call("add", words[2], int(words[3]) if words.size() > 3 else 1)
				"tab":
					session.call("_open_card")
					var tabs: TabContainer = (session.get("_card_screen") as Node).get("_tabs")
					for t_i in tabs.get_tab_count():
						if tabs.get_tab_title(t_i) == "Cases":
							tabs.current_tab = t_i
				"press":
					var key_c := " ".join(words.slice(2))
					var target: Node = opening if opening.visible else session.get("_case_tab")
					_lines.append("CASE press %s: %s" % [key_c, target.call("press", key_c)])
				"rclick":  # "!case rclick <key>": a REAL left click on that control (polish1 item 169: the click path, not press())
					var key_r := " ".join(words.slice(2))
					var tgt: Control = opening if opening.visible else session.get("_case_tab")
					var found := false
					for hit_r: Array in tgt.get("_hits"):
						if String(hit_r[2]) == key_r:
							found = true
							var at_r: Vector2 = tgt.get_global_transform_with_canvas() * (hit_r[0] as Rect2).get_center()
							var mv_r := InputEventMouseMotion.new()
							mv_r.position = at_r
							mv_r.global_position = at_r
							get_viewport().push_input(mv_r, true)
							for down_r: bool in [true, false]:
								var b_r := InputEventMouseButton.new()
								b_r.button_index = MOUSE_BUTTON_LEFT
								b_r.pressed = down_r
								b_r.position = at_r
								b_r.global_position = at_r
								get_viewport().push_input(b_r, true)
								await get_tree().process_frame
							var hv_r := get_viewport().gui_get_hovered_control()
							_lines.append("CASE rclick %s at %s: hovered %s, opening visible %s phase %s rect %s index %d of %d, cases %s, free slots %d" % [key_r, str(at_r), str(hv_r.get_path()) if hv_r != null else "none", str(opening.visible), str(opening.get("_phase")), str(opening.get_global_rect()), opening.get_index(), opening.get_parent().get_child_count(), str(shelf.get("counts")), int(session.call("_free_slots"))])
					if not found:
						_lines.append("CASE rclick %s: no such control on %s (keys %s)" % [key_r, tgt.name, str((tgt.get("_hits") as Array).map(func(h: Array) -> String: return String(h[2])))])
				"buy":
					for c: Dictionary in session.get("_crates"):
						if String(c["id"]) == words[2]:
							session.call("_buy_crate", c)
				"heard":  # "!case heard": the chat box's last lines (did an unboxing reach us?)
					var kept: Array = (session.get("_chat") as Node).get("_lines")
					_lines.append("CASE heard: %s" % " | ".join(kept.slice(maxi(kept.size() - 4, 0)).map(func(l: Array) -> String: return String(l[0]))))
				"close":  # "!case close": Esc as a player would (the opening screen, then the player card)
					session.call("close_inventory")
				"say":  # "!case say <text>": tell the lobby an unboxing (the announcement path alone)
					(session.get("net") as Node).get("chat").call("announce_unbox", " ".join(words.slice(2)))
				"note":
					var gun_c: Dictionary = opening.call("winner") if opening.visible else {}
					_lines.append("CASE %s: cases %s, chips %d, opening %s spinning %s, winner %s %s, bag guns %d" % [" ".join(words.slice(2)), str(shelf.get("counts")), int((session.get("_wallet") as RefCounted).get("balance")), opening.visible, opening.call("is_spinning"), String(gun_c.get("tier", "")), String(gun_c.get("body", "")), int((player.get("inventory") as RefCounted).call("gun_count")) if (player.get("inventory") as RefCounted).has_method("gun_count") else -1])
		"nav":  # (polish1 D4a) "!nav note" (the islands' navigation mesh), "!nav path x z" (a path from us to that spot, metres from the
			# spawn island's middle), "!nav view x z yaw pitch" (stand there on the ground, look that way), "!nav enemies" (where the island's enemies are)
			var nv: Node3D = session.get("_island_nav")
			var centre := Vector3(500, 0, 0)
			match words[1]:
				"note":
					var reg_mesh: NavigationMesh = null
					for c in nv.get_children():
						if c is NavigationRegion3D:
							reg_mesh = (c as NavigationRegion3D).navigation_mesh
					_lines.append("NAV: ready %s polygons %d" % [str(nv.call("ready_to_use")), reg_mesh.get_polygon_count() if reg_mesh != null else -1])
				"path":
					var goal := centre + Vector3(float(words[2]), 0.0, float(words[3]))
					var path := NavigationServer3D.map_get_path(nv.get("map"), player.global_position, goal, true)
					var length := 0.0
					for i in range(1, path.size()):
						length += path[i].distance_to(path[i - 1])
					_lines.append("NAV path to (%s, %s): %d points, %.1f m (straight %.1f m), ends %s" % [words[2], words[3], path.size(), length, player.global_position.distance_to(goal), str(path[path.size() - 1] - centre) if path.size() > 0 else "-"])
				"view":
					var land: RefCounted = session.get("_land")
					var vx := float(words[2])
					var vz := float(words[3])
					player.call("teleport", centre + Vector3(vx, float(land.call("height_at", vx, vz)) + 0.1, vz), 0.0)
					await get_tree().create_timer(0.4).timeout
					var yaw_n := deg_to_rad(float(words[4]))
					var pitch_n := deg_to_rad(float(words[5]) if words.size() > 5 else 0.0)
					player.call("look_at_point", player.global_position + Vector3(0, 1.6, 0) + Vector3(-sin(yaw_n) * cos(pitch_n), sin(pitch_n), -cos(yaw_n) * cos(pitch_n)) * 20.0)
				"sweep":  # "!nav sweep <island id>": walk the body past every ridge / ruin / boulder of that island (grazing it from 4 sides) and up its
					# hills; lines for every stall (moved under 1.5 m in 1.5 s), how often the unstuck acted, and how far up each hill it got
					var land2: RefCounted = session.get("_land")
					var isle := int(land2.call("index_of", words[2] if words.size() > 2 else "home"))
					var unst: RefCounted = player.get("unstuck")
					var freed0 := int(unst.get("freed"))
					var tries := 0
					var stalls: PackedStringArray = []
					for b: Dictionary in land2.get("blocks"):
						if int(b["island"]) != isle:
							continue
						var a2: Vector2 = b["a"]
						var b2: Vector2 = b["b"]
						if String(b["kind"]) == "tree":  # (polish1 D4b) round the trunk over the roots, both ways, leaning in; and in over the roots at it
							for k in 10:
								var ang := TAU * float(k % 5) / 5.0
								var way := 1.0 if k < 5 else -1.0
								var ring_r := float(b["core"]) + 1.0
								var start_t := a2 + Vector2(cos(ang), sin(ang)) * ring_r
								var tangent := Vector2(-sin(ang), cos(ang)) * way
								var goal_t := a2 + (start_t + tangent * 5.0 - a2).normalized() * (ring_r - 0.6)
								if k % 5 == 4:  # straight in from outside the roots, aimed past the trunk's side
									start_t = a2 + Vector2(cos(ang), sin(ang)) * (float(b["half_width"]) + 1.5)
									goal_t = a2 + Vector2(cos(ang + 0.5 * way), sin(ang + 0.5 * way)) * (float(b["core"]) + 0.5)
								player.call("teleport", centre + Vector3(start_t.x, float(land2.call("height_at", start_t.x, start_t.y)) + 0.6, start_t.y), 0.0)
								await get_tree().create_timer(0.3).timeout
								player.call("look_at_point", centre + Vector3(goal_t.x, float(land2.call("height_at", goal_t.x, goal_t.y)) + 1.6, goal_t.y))
								var from_t := player.global_position
								Input.action_press("move_forward")
								await get_tree().create_timer(1.5).timeout
								Input.action_release("move_forward")
								tries += 1
								var moved_t := Vector2(player.global_position.x - from_t.x, player.global_position.z - from_t.z).length()
								if moved_t < 1.5:
									stalls.append("tree at (%.0f, %.0f) run %d moved %.2f, in front: %s, touching: %s, at %.1f %.1f" % [a2.x, a2.y, k, moved_t, _what_ahead(player), _touching(player), player.global_position.x - centre.x, player.global_position.z - centre.z])
							continue
						var mid2 := (a2 + b2) * 0.5
						var along2 := (b2 - a2).normalized() if a2.distance_to(b2) > 0.01 else Vector2(1, 0)
						var side2 := Vector2(-along2.y, along2.x)
						for k in 4:
							var off := side2 * (1.0 if k % 2 == 0 else -1.0) * (float(b["half_width"]) + 1.3)
							var start := mid2 + off - along2 * (a2.distance_to(b2) * 0.5 + 2.0) * (1.0 if k < 2 else -1.0)
							if bool(land2.call("blocked", start.x, start.y, 0.6, false)) or float(land2.call("height_at", start.x, start.y)) < -0.3:
								continue
							var goal2 := start + along2 * (1.0 if k < 2 else -1.0) * 6.0 - off.normalized() * 1.2  # running along it, leaning in
							player.call("teleport", centre + Vector3(start.x, float(land2.call("height_at", start.x, start.y)) + 0.2, start.y), 0.0)
							await get_tree().create_timer(0.25).timeout
							player.call("look_at_point", centre + Vector3(goal2.x, float(land2.call("height_at", goal2.x, goal2.y)) + 1.6, goal2.y))
							var from3 := player.global_position
							Input.action_press("move_forward")
							await get_tree().create_timer(1.5).timeout
							Input.action_release("move_forward")
							tries += 1
							var moved := Vector2(player.global_position.x - from3.x, player.global_position.z - from3.z).length()
							if moved < 1.5:
								stalls.append("%s at (%.0f, %.0f) side %d moved %.2f, in front: %s, touching: %s, at %.1f %.1f" % [b["kind"], start.x, start.y, k, moved, _what_ahead(player), _touching(player), player.global_position.x - centre.x, player.global_position.z - centre.z])
					var hills_l: PackedStringArray = []
					for hill: Array in (land2.get("islands")[isle]["hills"] as Array):
						var c2: Vector2 = hill[0]
						var start2 := c2 + Vector2(float(hill[1]) + 2.0, 0.0)
						player.call("teleport", centre + Vector3(start2.x, float(land2.call("height_at", start2.x, start2.y)) + 0.2, start2.y), 0.0)
						await get_tree().create_timer(0.25).timeout
						player.call("look_at_point", centre + Vector3(c2.x, float(hill[2]) + 1.6, c2.y))
						Input.action_press("move_forward")
						await get_tree().create_timer(2.6).timeout
						Input.action_release("move_forward")
						hills_l.append("%.1f of %.1f m (ended at %.0f, %.0f; in front: %s)" % [player.global_position.y, float(hill[2]), player.global_position.x - centre.x, player.global_position.z - centre.z, _what_ahead(player)])
					_lines.append("NAV sweep %s: %d runs, %d stalls, unstuck acted %d; hills climbed %s%s" % [words[2] if words.size() > 2 else "home", tries, stalls.size(), int(unst.get("freed")) - freed0, ", ".join(hills_l), ("; " + "; ".join(stalls)) if not stalls.is_empty() else ""])
				"chase":  # (polish1 item 144) "!nav chase <island id> <enemy id> [max] [seconds]": for each ridge / ruin / boulder / tree of that
					# island, we stand just past one side and an enemy starts on the far side; a line per enemy that does not reach us in time
					var land4: RefCounted = session.get("_land")
					var isle4 := int(land4.call("index_of", words[2]))
					var foe_id := words[3] if words.size() > 3 else "drowned"
					var most := int(words[4]) if words.size() > 4 else 40
					var limit := float(words[5]) if words.size() > 5 else 9.0
					var rounds4: Node = session.call("rounds")
					var runs4 := 0
					var slow_l: PackedStringArray = []
					var took := 0.0
					for b: Dictionary in land4.get("blocks"):
						if int(b["island"]) != isle4 or runs4 >= most:
							continue
						var a4: Vector2 = b["a"]
						var b4: Vector2 = b["b"]
						var mid4 := (a4 + b4) * 0.5
						var along4 := (b4 - a4).normalized() if a4.distance_to(b4) > 0.01 else Vector2(1, 0)
						var side4 := Vector2(-along4.y, along4.x) * (1.0 if runs4 % 2 == 0 else -1.0)
						var reach4 := float(b["half_width"])
						var me4 := mid4 + side4 * (reach4 + 1.6)
						var foe4 := mid4 - side4 * (reach4 + 4.0)
						if bool(land4.call("blocked", me4.x, me4.y, 0.6, false)) or bool(land4.call("blocked", foe4.x, foe4.y, 0.6, false)) or float(land4.call("height_at", me4.x, me4.y)) < -0.3 or float(land4.call("height_at", foe4.x, foe4.y)) < -0.3:
							continue
						runs4 += 1
						player.call("teleport", centre + Vector3(me4.x, float(land4.call("height_at", me4.x, me4.y)) + 0.2, me4.y), 0.0)
						await get_tree().create_timer(0.3).timeout
						var foe: Node3D = rounds4.call("send_at", foe_id, centre + Vector3(foe4.x, float(land4.call("height_at", foe4.x, foe4.y)) + 0.3, foe4.y), 1)
						foe.call("set_target", player)
						var t0 := Time.get_ticks_msec()
						var got := false
						var best := INF
						while float(Time.get_ticks_msec() - t0) / 1000.0 < limit and is_instance_valid(foe):
							await get_tree().physics_frame
							var dd := Vector2(foe.global_position.x - player.global_position.x, foe.global_position.z - player.global_position.z).length()
							best = minf(best, dd)
							if dd < 1.9:
								got = true
								break
						var secs4 := float(Time.get_ticks_msec() - t0) / 1000.0
						if got:
							took += secs4
						else:
							var why4 := ""
							if is_instance_valid(foe):
								var nv4: Node = session.get("_island_nav")
								var p4 := NavigationServer3D.map_get_path(nv4.get("map"), foe.global_position, player.global_position, true)
								var len4 := 0.0
								for i4 in range(1, p4.size()):
									len4 += p4[i4].distance_to(p4[i4 - 1])
								why4 = ", way %d points %.1f m ending %.1f m from us, first %s, foe nav %s, in front of it: %s, me at %.1f %.1f" % [p4.size(), len4, p4[p4.size() - 1].distance_to(player.global_position) if p4.size() > 0 else -1.0, str((p4[0] - foe.global_position).snapped(Vector3.ONE * 0.1)) if p4.size() > 0 else "-", str((foe.get("nav_map") as RID).is_valid()), _what_ahead(foe), player.global_position.x - centre.x, player.global_position.z - centre.z]
							slow_l.append("%s (%.0f, %.0f) %.0f m wide: closest %.1f m, ended at %.1f %.1f%s" % [b["kind"], mid4.x, mid4.y, reach4 * 2.0, best, foe.global_position.x - centre.x if is_instance_valid(foe) else 0.0, foe.global_position.z - centre.z if is_instance_valid(foe) else 0.0, why4])
						if is_instance_valid(foe):
							foe.call("on_hit", 1000000.0, foe.global_position + Vector3(0, 1, 0), Vector3.UP)
						await get_tree().create_timer(0.3).timeout
					_lines.append("NAV chase %s %s: %d runs, %d did not reach us in %.0f s, the rest took %.1f s on average%s" % [words[2], foe_id, runs4, slow_l.size(), limit, took / maxf(float(runs4 - slow_l.size()), 1.0), ("; " + "; ".join(slow_l)) if not slow_l.is_empty() else ""])
				"huts":  # (polish1 D4b) "!nav huts <island id>": open each hut's door, then run past its walls outside (both ways, 1.2 m off),
					# in through the door, round the inside (past the table, wall buy, perk and ammo crate) and out again; a line per stall
					var land3: RefCounted = session.get("_land")
					var isle3 := int(land3.call("index_of", words[2] if words.size() > 2 else "home"))
					var sh: Node3D = session.get("_shelters")
					var hr: RefCounted = sh.get("rules")
					var hut_runs := 0
					var hut_stalls: PackedStringArray = []
					var inside_ok := 0
					for hut in (hr.get("huts") as Array).size():
						if int((land3.get("shelters") as Array)[hut]["island"]) != isle3:
							continue
						var door_e := int((hr.get("doors") as Array)[hut]["entry"])
						if (hr.get("open") as PackedByteArray)[door_e] == 0:
							session.call("_toggle_door", door_e)
						await get_tree().create_timer(0.8).timeout
						var hat: Vector2 = (hr.get("huts") as Array)[hut]["at"]
						var hyaw := float((hr.get("huts") as Array)[hut]["yaw"])
						var hx := 6.0 + 1.2
						var hz := 4.5 + 1.2
						var runs: Array = [
							[Vector2(-hx - 2, -hz), Vector2(hx + 2, -hz), "back wall"], [Vector2(hx + 2, -hz), Vector2(-hx - 2, -hz), "back wall rev"],
							[Vector2(-hx, -hz - 2), Vector2(-hx, hz + 2), "left wall"], [Vector2(-hx, hz + 2), Vector2(-hx, -hz - 2), "left wall rev"],
							[Vector2(hx, -hz - 2), Vector2(hx, hz + 2), "right wall"], [Vector2(hx, hz + 2), Vector2(hx, -hz - 2), "right wall rev"],
							[Vector2(-hx - 2, hz), Vector2(hx + 2, hz), "front wall"], [Vector2(hx + 2, hz), Vector2(-hx - 2, hz), "front wall rev"],
							[Vector2(0, hz + 3.0), Vector2(0, 0.5), "in by the door"],
							[Vector2(0, 3.2), Vector2(-4.9, -3.4), "to back left"], [Vector2(0, 3.2), Vector2(3.0, -3.6), "to back right"],
							[Vector2(-4.9, -0.65), Vector2(0.5, -0.65), "past the table's side"], [Vector2(-1.15, -3.6), Vector2(-1.15, 2.6), "past the table's end"],
							[Vector2(-1.0, 1.8), Vector2(-5.2, 1.8), "past the ammo crate"], [Vector2(3.4, 2.6), Vector2(3.4, -3.6), "past the perk"],
							[Vector2(1.5, -3.4), Vector2(1.5, 3.4), "past the trap lever"], [Vector2(-4.9, 0.6), Vector2(4.9, 0.6), "across the middle"],
							[Vector2(-1.0, -3.0), Vector2(0, hz + 3.0), "out by the door"]]
						for run: Array in runs:
							var s_l: Vector2 = run[0]
							var g_l: Vector2 = run[1]
							var s_w: Vector2 = hat + Vector2(s_l.x * cos(hyaw) + s_l.y * sin(hyaw), -s_l.x * sin(hyaw) + s_l.y * cos(hyaw))
							var g_w: Vector2 = hat + Vector2(g_l.x * cos(hyaw) + g_l.y * sin(hyaw), -g_l.x * sin(hyaw) + g_l.y * cos(hyaw))
							if float(land3.call("height_at", s_w.x, s_w.y)) < -0.3:
								continue
							player.call("teleport", centre + Vector3(s_w.x, float(land3.call("height_at", s_w.x, s_w.y)) + 0.2, s_w.y), 0.0)
							await get_tree().create_timer(0.25).timeout
							player.call("look_at_point", centre + Vector3(g_w.x, float(land3.call("height_at", g_w.x, g_w.y)) + 1.6, g_w.y))
							var from4 := player.global_position
							var want := minf(s_w.distance_to(g_w) - 0.6, 6.0)
							Input.action_press("move_forward")
							var held := 0.0
							while held < 1.5 and Vector2(player.global_position.x - from4.x, player.global_position.z - from4.z).length() < want:
								await get_tree().process_frame
								held += get_process_delta_time()
							Input.action_release("move_forward")
							hut_runs += 1
							var moved4 := Vector2(player.global_position.x - from4.x, player.global_position.z - from4.z).length()
							if String(run[2]) == "in by the door" and int(hr.call("hut_of", player.global_position.x - centre.x, player.global_position.z - centre.z)) == hut:
								inside_ok += 1
							if moved4 < minf(1.5, want):
								hut_stalls.append("hut %d %s moved %.2f, in front: %s, touching: %s" % [hut, run[2], moved4, _what_ahead(player), _touching(player)])
						# the shut door holds: walking at it from outside leaves us outside
						session.call("_toggle_door", door_e)
						await get_tree().create_timer(0.6).timeout
						var out_l := Vector2(0, hz + 3.0)
						var out_w: Vector2 = hat + Vector2(out_l.x * cos(hyaw) + out_l.y * sin(hyaw), -out_l.x * sin(hyaw) + out_l.y * cos(hyaw))
						player.call("teleport", centre + Vector3(out_w.x, float(land3.call("height_at", out_w.x, out_w.y)) + 0.2, out_w.y), 0.0)
						await get_tree().create_timer(0.25).timeout
						player.call("look_at_point", centre + Vector3(hat.x, 1.6, hat.y))
						Input.action_press("move_forward")
						await get_tree().create_timer(2.0).timeout
						Input.action_release("move_forward")
						if int(hr.call("hut_of", player.global_position.x - centre.x, player.global_position.z - centre.z)) == hut:
							hut_stalls.append("hut %d: walked in through the SHUT door" % hut)
						session.call("_toggle_door", door_e)
					_lines.append("NAV huts %s: %d runs, %d stalls, got inside by the door %d%s" % [words[2] if words.size() > 2 else "home", hut_runs, hut_stalls.size(), inside_ok, ("; " + "; ".join(hut_stalls)) if not hut_stalls.is_empty() else ""])
				"reforge":  # (polish1 D4e) "!nav reforge": run past the Re-forge (on the rig's main deck), the three pieces of its quest and the main quest's jars, bell and logbook (D4f)
					# on all four sides both ways, grazing them; a line per stall (under 1.5 m in 1.5 s)
					var land_r: RefCounted = session.get("_land")
					var things: Array = []  # [centre Vector2, half size, floor y, label]
					var forge: Node3D = session.get("_upgrade_node")
					things.append([Vector2(forge.global_position.x - centre.x, forge.global_position.z - centre.z), 2.5, forge.global_position.y - centre.y, "re-forge"])
					var halves := {"lighthouse": 2.6, "foghorn": 1.6, "tide_wheel": 3.2}
					for id: String in (session.get("_reforge_spots") as Dictionary):
						var at_r: Vector2 = (session.get("_reforge_spots") as Dictionary)[id]
						things.append([at_r, float(halves.get(id, 2.0)), float(land_r.call("height_at", at_r.x, at_r.y)), id])
					for id_q: String in ["jars", "bell", "log"]:  # (polish1 D4f) the main quest's things on the ground
						if (session.get("_quest_spots") as Dictionary).has(id_q):
							var at_q: Vector2 = (session.get("_quest_spots") as Dictionary)[id_q]
							things.append([at_q, {"jars": 1.1, "bell": 1.8, "log": 0.6}[id_q], float(land_r.call("height_at", at_q.x, at_q.y)), "quest " + id_q])
					var runs_r := 0
					var stalls_r: PackedStringArray = []
					for thing: Array in things:
						var c_r: Vector2 = thing[0]
						var h_r := float(thing[1]) + 0.9
						for side in 4:
							var along := Vector2(1, 0) if side % 2 == 0 else Vector2(0, 1)
							var off := Vector2(0, 1) if side % 2 == 0 else Vector2(1, 0)
							off *= (h_r if side < 2 else -h_r)
							for dir: float in [1.0, -1.0]:
								var s_r := c_r + off - along * (h_r + 1.5) * dir
								var g_r := c_r + off + along * (h_r + 1.5) * dir
								var y_s := float(thing[2]) if thing[3] == "re-forge" else float(land_r.call("height_at", s_r.x, s_r.y))
								var y_g := float(thing[2]) if thing[3] == "re-forge" else float(land_r.call("height_at", g_r.x, g_r.y))
								if y_s < -0.3 or y_g < -0.3:
									continue  # in the sea
								var tries_r := 0
								while tries_r < 8 and _solid_at(player, centre + Vector3(s_r.x, y_s + 0.9, s_r.y)):  # a start inside another prop: step along the run
									s_r += along * 0.5 * dir
									tries_r += 1
								player.call("teleport", centre + Vector3(s_r.x, y_s + 0.2, s_r.y), 0.0)
								await get_tree().create_timer(0.25).timeout
								player.call("look_at_point", centre + Vector3(g_r.x, y_g + 1.6, g_r.y))
								var from_r := player.global_position
								var want_r := minf(s_r.distance_to(g_r) - 0.6, 6.0)
								Input.action_press("move_forward")
								var held_r := 0.0
								while held_r < 1.5 and Vector2(player.global_position.x - from_r.x, player.global_position.z - from_r.z).length() < want_r:
									await get_tree().process_frame
									held_r += get_process_delta_time()
								Input.action_release("move_forward")
								runs_r += 1
								var moved_r := Vector2(player.global_position.x - from_r.x, player.global_position.z - from_r.z).length()
								if moved_r < minf(1.5, want_r):
									stalls_r.append("%s side %d dir %d moved %.2f, in front: %s, touching: %s" % [thing[3], side, int(dir), moved_r, _what_ahead(player), _touching(player)])
					_lines.append("NAV reforge: %d runs, %d stalls%s" % [runs_r, stalls_r.size(), ("; " + "; ".join(stalls_r)) if not stalls_r.is_empty() else ""])
				"decks":  # (polish1 D4c) "!nav decks <island>": every way open first; round each ring deck both ways, across each stilt deck, over
					# each bridge both ways; a line per stall (under 1.5 m in 1.5 s) or fall (more than 2 m down)
					var tt2: Node3D = session.get("_treetops")
					var tr2: RefCounted = tt2.get("rules")
					var isle_d := -1 if words.size() > 2 and words[2] == "sea" else int((session.get("_land") as RefCounted).call("index_of", words[2] if words.size() > 2 else "home"))  # "sea" = the offshore complex
					for i in (tr2.get("ways") as Array).size():
						session.call("_open_way", i, false)
					await get_tree().create_timer(0.5).timeout
					var runs_d: Array = []  # [from Vector3, to Vector3, label]
					for dk: Dictionary in tr2.get("decks"):
						if int(dk["island"]) != isle_d:
							continue
						var c: Vector2 = dk["at"]
						var y := float(dk["y"])
						if dk["kind"] == "ring":
							var mid_r := (float(dk["outer"]) + float(dk["inner"])) * 0.5
							for k in 4:
								var a0 := TAU * float(k) / 4.0
								for way_s: float in [1.0, -1.0]:
									var p0 := c + Vector2(cos(a0), sin(a0)) * mid_r
									var p1 := c + Vector2(cos(a0 + 0.9 * way_s), sin(a0 + 0.9 * way_s)) * mid_r
									runs_d.append([Vector3(p0.x, y, p0.y), Vector3(p1.x, y, p1.y), "%s round" % dk["id"]])
						elif dk["kind"] == "stilts":
							var h2: Vector2 = dk["outer"]
							for corner: Vector2 in [Vector2(1, 0), Vector2(0, 1)]:  # along the hut's sides, between its posts and the railing (its buy stands in the middle)
								var side_off := Vector2(corner.y, corner.x) * (h2.x - 0.75)
								var p0 := c - corner * (h2 - Vector2(0.8, 0.8)) + side_off
								var p1 := c + corner * (h2 - Vector2(0.8, 0.8)) + side_off
								runs_d.append([Vector3(p0.x, y, p0.y), Vector3(p1.x, y, p1.y), "%s across" % dk["id"]])
					for w: Dictionary in tr2.get("ways"):
						var on_isle := int((tr2.get("decks") as Array)[int(w["to"])]["island"]) == isle_d
						if (w["kind"] == "bridge" or w["kind"] == "catwalk") and on_isle:
							runs_d.append([w["ends"][0], w["ends"][1], "%s over" % w["id"]])
							runs_d.append([w["ends"][1], w["ends"][0], "%s back" % w["id"]])
						elif w["kind"] == "link" and on_isle:
							var la: Vector3 = w["a"]
							var lb: Vector3 = w["b"]
							var ld := (lb - la).normalized()
							runs_d.append([la - ld * 1.5, lb + ld * 1.5, "%s over" % w["id"]])
							runs_d.append([lb + ld * 1.5, la - ld * 1.5, "%s back" % w["id"]])
						elif w["kind"] == "stairs" and on_isle:
							var sa: Vector3 = w["start"]
							var sb: Vector3 = w["end"]
							var sd := Vector3(sb.x - sa.x, 0, sb.z - sa.z).normalized()
							var jn: Vector3 = w["join"]
							var past: Vector3 = jn + (Vector3(jn.x - sb.x, 0, jn.z - sb.z).normalized() * 1.5 if Vector2(jn.x - sb.x, jn.z - sb.z).length() > 0.1 else sd * 1.5)
							runs_d.append([sa - sd * 1.0, sb, "%s up" % w["id"]])
							runs_d.append([sb, sa - sd * 1.0, "%s down" % w["id"]])
							runs_d.append([sb, past, "%s onto the deck" % w["id"]])
					var bad_d: PackedStringArray = []
					for run: Array in runs_d:
						var s3: Vector3 = run[0]
						var g3: Vector3 = run[1]
						player.call("teleport", Vector3(500.0 + s3.x, s3.y + 0.2, s3.z), 0.0)
						await get_tree().create_timer(0.3).timeout
						player.call("look_at_point", Vector3(500.0 + g3.x, g3.y + 1.6, g3.z))
						var from_d := player.global_position
						var want_d := Vector2(g3.x - s3.x, g3.z - s3.z).length()
						Input.action_press("move_forward")
						var held_d := 0.0
						while held_d < maxf(1.5, want_d / 4.5) and Vector2(player.global_position.x - from_d.x, player.global_position.z - from_d.z).length() < want_d - 0.4:
							await get_tree().process_frame
							held_d += get_process_delta_time()
						Input.action_release("move_forward")
						await get_tree().create_timer(0.3).timeout
						var moved_d := Vector2(player.global_position.x - from_d.x, player.global_position.z - from_d.z).length()
						if player.global_position.y < minf(s3.y, g3.y) - 2.0:  # (going down stairs drops by design)
							bad_d.append("%s FELL to y %.1f at %.1f %.1f" % [run[2], player.global_position.y, player.global_position.x - 500.0, player.global_position.z])
						elif moved_d < minf(1.5, want_d - 0.5):
							bad_d.append("%s moved %.2f, in front: %s, touching: %s" % [run[2], moved_d, _what_ahead(player), _touching(player)])
					_lines.append("NAV decks %s: %d runs, %d problems%s" % [words[2] if words.size() > 2 else "home", runs_d.size(), bad_d.size(), ("; " + "; ".join(bad_d)) if not bad_d.is_empty() else ""])
				"enemies":
					var spots: PackedStringArray = []
					for e: Variant in ((session.get("_rounds") as Node).get("_alive") as Array):
						if is_instance_valid(e):
							var p3 := (e as Node3D).global_position - centre
							spots.append("%s (%.0f, %.1f, %.0f)%s" % [String(e.get("enemy_id")), p3.x, p3.y, p3.z, " nav" if (e.get("nav_map") as RID).is_valid() else ""])
					_lines.append("NAV enemies %d: %s" % [spots.size(), " ".join(spots)])
		"pool":  # (polish1 item 71) "!pool open <table>" (stand there, open the menu); "!pool start <ai id> <stake>"; "!pool auto" = our next
			# shot as the Shark would play it (waits for our turn; places the cue ball first if in hand); "!pool shot <deg> <power> [spin x] [spin y]";
			# "!pool cam" (switch the view); "!pool note"; "!pool wait" (until our turn or the end, 60 s); "!pool esc"; "!pool aim ..." (below)
			var pg: Node3D = session.get("_pool")
			match words[1]:
				"open":
					var tb: Node3D = (pg.get("tables") as Array)[int(words[2]) if words.size() > 2 else 0]
					player.call("teleport", tb.global_position + tb.global_basis.z * 1.4 + Vector3(0, 0.1, 0), 0.0)
					await get_tree().create_timer(0.3).timeout
					pg.set("player_name", "Tester")
					pg.call("open", int(words[2]) if words.size() > 2 else 0)
				"start":
					pg.call("_on_start", words[2], int(words[3]) if words.size() > 3 else 0)
				"aim":  # (bug update) "!pool aim <deg> [power] [spin x] [spin y]": aim without shooting (a picture of the guide); "!pool aim ball <n>" = at ball n
					if words[2] == "ai":  # "!pool aim ai": the shot the Shark would pick, aimed but not played
						var Ai3: GDScript = load("res://core/pool_ai.gd")
						var rules3: RefCounted = pg.get("rules")
						var sh3: Dictionary = Ai3.call("choose", pg.get("_sim"), rules3, int(rules3.get("current")), {"aim_error": 0.0, "power_error": 0.0}, RandomNumberGenerator.new())
						pg.set("_angle", float(sh3["angle"]))
						pg.set("_power", sqrt(float(sh3["power"])))
						pg.set("_spin", sh3["spin"])
						return
					if words[2] == "ball":
						var psa: RefCounted = pg.get("_sim")
						var pp: PackedVector2Array = psa.get("pos")
						pg.set("_angle", (pp[int(words[3])] - pp[0]).angle() + (deg_to_rad(float(words[4])) if words.size() > 4 else 0.0))
					else:
						pg.set("_angle", deg_to_rad(float(words[2])))
					var o_a := 2 if words[2] == "ball" else 0  # ("!pool aim ball <n> <deg off> [power] [spin x] [spin y]")
					pg.set("_power", float(words[3 + o_a]) if words.size() > 3 + o_a else 0.0)
					pg.set("_spin", Vector2(float(words[4 + o_a]), float(words[5 + o_a])) if words.size() > 5 + o_a else Vector2.ZERO)
				"wait":
					var wt := 0.0
					while wt < 60.0 and String(pg.get("_state")) not in ["aim", "place", "result", ""]:
						await get_tree().create_timer(0.1).timeout
						wt += 0.1
				"auto", "shot":
					var wt2 := 0.0
					while wt2 < 60.0 and String(pg.get("_state")) not in ["aim", "place", "result", ""]:
						await get_tree().create_timer(0.1).timeout
						wt2 += 0.1
					var psim: RefCounted = pg.get("_sim")
					var prules: RefCounted = pg.get("rules")
					if String(pg.get("_state")) == "place":
						var Ai: GDScript = load("res://core/pool_ai.gd")
						var spot: Vector2 = Ai.call("place_cue", psim, prules, int(prules.get("current")))
						psim.call("place", 0, spot)
						pg.set("_placed", spot)
						pg.set("_state", "aim")
					if String(pg.get("_state")) != "aim":
						return
					var ang := 0.0
					var pw := 0.5
					var sp := Vector2.ZERO
					var called := -1
					if words[1] == "auto":
						var Ai2: GDScript = load("res://core/pool_ai.gd")
						var sh: Dictionary = Ai2.call("choose", psim, prules, int(prules.get("current")), {"aim_error": 0.3, "power_error": 0.03}, RandomNumberGenerator.new()) if not bool(prules.get("break_shot")) else {"angle": ((psim.call("foot_spot") as Vector2) - (psim.get("pos") as PackedVector2Array)[0]).angle(), "power": 0.97, "spin": Vector2.ZERO, "called": -1}
						ang = float(sh["angle"])
						pw = sqrt(float(sh["power"]))
						sp = sh["spin"]
						called = int(sh["called"])
					else:
						ang = deg_to_rad(float(words[2]))
						pw = float(words[3])
						if words.size() > 5:
							sp = Vector2(float(words[4]), float(words[5]))
					pg.set("_angle", ang)
					pg.set("_spin", sp)
					pg.set("_power", pw)
					pg.set("_pulling", true)
					await get_tree().create_timer(0.5).timeout
					pg.set("_pulling", false)
					pg.call("_take_shot", ang, pw, sp, called)
				"cam":
					pg.set("_top_view", not bool(pg.get("_top_view")))
				"join":
					pg.call("_on_join")
				"note":
					var nsim: RefCounted = pg.get("_sim")
					var nrules: RefCounted = pg.get("rules")
					var on := 0
					for i in 16:
						on += int((nsim.get("on_table") as PackedByteArray)[i])
					_lines.append("POOL: net %s me %d tables %s | state %s current %d groups %s in hand %s break %s winner %d on table %d message '%s' chips %d" % [str(pg.get("_net")), int(pg.get("_me")), str((pg.get("link") as Node).get("tables")) if pg.get("link") != null else "-", pg.get("_state"), int(nrules.get("current")), str(nrules.get("groups")), str(nrules.get("ball_in_hand")), str(nrules.get("break_shot")), int(nrules.get("winner")), on, nrules.get("message"), int((session.get("_wallet") as RefCounted).get("balance"))])
				"esc":
					pg.call("request_close")
		"darts":  # (polish1 item 71) "!darts open <board>" stand at its line and open the menu; "!darts start <501|clock> <ai id> <stake>";
			# "!darts throw [target]" the player's next dart (at the hand's aim with its sway, or at a target like T20 as aimed); "!darts turn" = our whole
			# turn at the AI's choice of targets; "!darts note"; "!darts esc"
			var dg: Node3D = session.get("_darts")
			match words[1]:
				"open":
					var bd: Node3D = (dg.get("boards") as Array)[int(words[2]) if words.size() > 2 else 0]
					player.call("teleport", bd.call("oche_position") + Vector3(0, 0.1, 0), 0.0)
					await get_tree().create_timer(0.3).timeout
					dg.set("player_name", "Tester")
					dg.call("open", int(words[2]) if words.size() > 2 else 0)
				"start":
					dg.call("_on_start", words[2], words[3], int(words[4]) if words.size() > 4 else 0)
				"throw":
					var rl: RefCounted = dg.get("rules")
					if words.size() > 2:
						dg.set("_aim", rl.call("target_point", words[2]))
					var ev := InputEventMouseButton.new()
					ev.button_index = MOUSE_BUTTON_LEFT
					ev.pressed = true
					dg.call("_unhandled_input", ev)
				"turn":
					var rl2: RefCounted = dg.get("rules")
					for i in 3:
						while String(dg.get("_state")) != "aim":
							await get_tree().process_frame
						if int(rl2.get("current")) != 0:
							break
						dg.set("_aim", rl2.call("target_point", rl2.call("ai_target")))
						var ev2 := InputEventMouseButton.new()
						ev2.button_index = MOUSE_BUTTON_LEFT
						ev2.pressed = true
						dg.call("_unhandled_input", ev2)
						await get_tree().create_timer(0.5).timeout
				"note":
					var rl3: RefCounted = dg.get("rules")
					var lk: Node = dg.get("link")
					_lines.append("DARTS: state %s net %s me %d mode %s scores %s current %d darts_left %d winner %d hits %s chips %d tables %s" % [dg.get("_state"), str(dg.get("_net")), int(dg.get("_me")), rl3.get("mode"), str(rl3.get("scores")), int(rl3.get("current")), int(rl3.get("darts_left")), int(rl3.get("winner")), str(rl3.get("turn_hits")), int((session.get("_wallet") as RefCounted).get("balance")), str(lk.get("tables")) if lk != null else "-"])
				"join":
					dg.call("_on_join")
				"play":  # "!darts play [target]": our next turn (waits up to 40 s for it), three darts at the target or the AI's choice
					var rl4: RefCounted = dg.get("rules")
					var waited := 0.0
					while String(dg.get("_state")) != "aim" and waited < 40.0:
						await get_tree().create_timer(0.1).timeout
						waited += 0.1
					for i in 3:
						var w2 := 0.0
						while String(dg.get("_state")) != "aim" and w2 < 6.0:
							await get_tree().create_timer(0.05).timeout
							w2 += 0.05
						if String(dg.get("_state")) != "aim" or int(rl4.get("current")) != int(dg.get("_me")):
							break
						dg.set("_aim", rl4.call("target_point", words[2] if words.size() > 2 else rl4.call("ai_target")))
						var ev3 := InputEventMouseButton.new()
						ev3.button_index = MOUSE_BUTTON_LEFT
						ev3.pressed = true
						dg.call("_unhandled_input", ev3)
						await get_tree().create_timer(0.7).timeout
				"exact":  # "!darts exact": no hand drift and (as host) no throw spread, so a dart lands where aimed
					var acfg: Dictionary = (dg.get("cfg") as Dictionary)["aim"]
					acfg["sway"] = 0.0
					acfg["spread"] = 0.0
					var lk2: Node = dg.get("link")
					if lk2 != null:
						((lk2.get("_cfg") as Dictionary)["aim"] as Dictionary)["spread"] = 0.0
				"hostset":  # host: "!darts hostset <board> <score 0> <score 1>" sets a running match's scores
					var lk3: Node = dg.get("link")
					var mt: Dictionary = (lk3.get("_matches") as Dictionary).get(int(words[2]), {})
					if not mt.is_empty():
						var hr: RefCounted = mt["rules"]
						var sc: PackedInt32Array = hr.get("scores")
						sc[0] = int(words[3])
						sc[1] = int(words[4])
						hr.set("scores", sc)
						hr.set("turn_start", sc[int(hr.get("current"))])
						_lines.append("DARTS hostset: %s" % str(hr.get("scores")))
				"esc":
					dg.call("request_close")
		"pachinko":  # "!pachinko": stand in front of the casino's pachinko wall (the chips show at the top right there)
			# (polish1 item 75) "!pachinko launch <n>" fires n paid balls, "fever" = a FEVER pocket lands, "jackpot" = the lamps are all lit,
			# "tickets <n>" sets the prize tickets, "prizes" = stand at the prize counter and open it, "redeem <id>", "close", "note"
			var wall: Node3D = session.get("_pachinko")
			if wall == null:
				_lines.append("PACHINKO: no wall (go to the club first)")
				return
			var sub := words[1] if words.size() > 1 else ""
			match sub:
				"launch":
					for i in (int(words[2]) if words.size() > 2 else 1):
						session.call("_launch_pachinko")
				"hold":  # (polish1 item 168) "!pachinko hold <s>": hold the interact key at the console that long (the real hold path), then the chips and the prompt
					var wallet_h: RefCounted = session.get("_wallet")
					var before_h := int(wallet_h.get("balance"))
					Input.action_press("interact")
					await get_tree().create_timer(float(words[2]), true, false, true).timeout
					var prompt_h := String(session.call("_prompt"))
					Input.action_release("interact")
					await get_tree().create_timer(12.0, true, false, true).timeout  # the last balls land
					_lines.append("PACHINKO hold %s s: chips %d -> %d, prompt at the end '%s'" % [words[2], before_h, int(wallet_h.get("balance")), prompt_h])
				"fever":
					var kinds: Array = (session.get("_pachinko_cfg") as Dictionary)["pocket_kinds"]
					session.call("_on_pachinko_landed", kinds.find("fever"), 0, "FEVER")
				"jackpot":
					wall.emit_signal("jackpot_won")
				"tickets":
					session.set("_prize_tickets", int(words[2]))
				"prizes":
					player.call("teleport", wall.call("prize_position") + wall.global_basis.z * 1.6 + Vector3(0, 0.1, 0), 0.0)
					await get_tree().create_timer(0.3).timeout
					player.call("look_at_point", wall.call("prize_position") + Vector3(0, 1.2, 0))
					session.call("_open_prizes")
				"redeem":
					session.call("_on_prize_redeem", words[2])
				"close":
					session.call("_close_prizes")
				"note":
					var cards: RefCounted = session.get("_cards")
					var cases: RefCounted = session.get("_cases")
					_lines.append("PACHINKO: chips %d tickets %d pot %.1f fever %.1f lamps %d balls %d | packs %d items %s | cases %s" % [int((session.get("_wallet") as RefCounted).get("balance")), int(session.get("_prize_tickets")), float(session.get("_pachinko_pot")), float(wall.get("fever_left")), int(wall.get("jackpot_lamps")), int(wall.call("balls_in_play")), int(cards.call("pack_count")), str(cards.get("items")), str(cases.get("counts"))])
				_:
					player.global_position = wall.global_position + wall.global_basis.z * 4.0
		"tcg":  # "!tcg tide [auto]": stand at the card table, sit, start a match with that starter (auto = the AI plays our side too); "!tcg esc" = press Esc there; "!tcg move" = our next move as a click; "!tcg shop [buy <item>]" = the card machine; "!tcg binder [decks]" = the binder; "!tcg look" = view of the tables; "!tcg put <card> [foe]" = a creature onto the mat; "!tcg mat <id>" = own and lay that play mat; "!tcg ptable <i> / pdeck / pmove / pnote" = the player tables online; "!tcg note" = the match in one line
			var tcg: Node = session.get("_tcg")
			if words[1] == "note":
				var m: RefCounted = tcg.get("match_state")
				if m == null:
					_lines.append("TCG: hovered %s" % str(get_viewport().gui_get_hovered_control()))
					_lines.append("TCG: no match, seated %s, chips %d" % [str(tcg.call("is_open")), int((session.get("_wallet") as RefCounted).get("balance"))])
				else:
					var sd: Array = m.get("sides")
					var hov := get_viewport().gui_get_hovered_control()
					_lines.append("TCG: hovered %s %s, viewport %s" % [str(hov), str(hov.get_path()) if hov != null else "", str(get_viewport().get_visible_rect())])
					_lines.append("TCG: phase %s turn %d current %d winner %d | me %s hp %d mana %d/%d hand %d board %d deck %d | dealer %s hp %d hand %d board %d deck %d | chips %d" % [m.get("phase"), int(m.get("turn")), int(m.get("current")), int(m.get("winner")),
						sd[0]["leader"], int(sd[0]["hp"]), int(sd[0]["mana"]), int(sd[0]["crystals"]), (sd[0]["hand"] as Array).size(), (sd[0]["board"] as Array).size(), (sd[0]["deck"] as Array).size(),
						sd[1]["leader"], int(sd[1]["hp"]), (sd[1]["hand"] as Array).size(), (sd[1]["board"] as Array).size(), (sd[1]["deck"] as Array).size(), int((session.get("_wallet") as RefCounted).get("balance"))])
			elif words[1] == "esc":
				tcg.call("request_close")
			elif words[1] == "shop":  # stand at the card vending machine and open it; "!tcg shop buy <item>" buys too
				var shop: Node = session.get("_shop")
				if words.size() > 2 and words[2] == "close":
					shop.call("close")
					return
				var machine: Node3D = (session.get("_casino") as Dictionary).get("card_vendor")
				player.call("teleport", machine.call("front") + Vector3(0, 0.1, 0), 0.0)
				player.call("look_at_point", machine.global_position + Vector3(0, 1.4, 0))
				shop.call("open")
				if words.size() > 3:
					shop.call("_on_buy", words[3])
				if words.size() > 2 and words[2] == "odds":  # "!tcg shop odds": the odds board shown (polish1 item 79)
					((shop.get("_screen") as Control).get("_odds") as Control).visible = true
				if words.size() > 2 and words[2] == "mats":  # "!tcg shop mats": the play mats tab (polish1 item 78)
					var scr_m: Control = shop.get("_screen")
					for tab_m: Node in scr_m.find_children("*", "Label", true, false):
						if (tab_m as Label).text == "PLAY MATS":
							var ev_m := InputEventMouseButton.new()
							ev_m.button_index = MOUSE_BUTTON_LEFT
							ev_m.pressed = true
							(tab_m as Label).gui_input.emit(ev_m)
					var owned: RefCounted = session.get("_cards")
					_lines.append("TCG SHOP %s: packs %d, box %s, chips %d" % [words[3], int(owned.call("pack_count")), str(owned.get("box")), int((session.get("_wallet") as RefCounted).get("balance"))])
			elif words[1] == "sit":  # "!tcg sit": sit at the House Dealer's table (the deck pick shows)
				var sit_table: Node3D = (session.get("_casino") as Dictionary).get("card_table")
				player.call("teleport", sit_table.global_position + Vector3(0, 0.1, -1.6), 0.0)
				tcg.call("open")
			elif words[1] == "look":  # "!tcg look": stand on the beach looking at the four card tables
				var house_table: Node3D = (session.get("_casino") as Dictionary).get("card_table")
				player.call("teleport", house_table.global_position + Vector3(-1.8, 0.1, -3.2), 0.0)
				player.call("look_at_point", house_table.global_position + Vector3(-1.8, 0.4, 1.5))
			elif words[1] == "binder":  # "!tcg binder [decks]": the player card's Binder tab (owning the Tide starter at least); "decks" = the builder on slot 1
				if words.size() > 2 and words[2] == "close":
					session.get("_card_screen").call("close")
					return
				var owned: RefCounted = session.get("_cards")
				if String(owned.get("starter")) == "":
					var starters: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/tcg/starters.json"))["starters"]
					owned.call("give_starter", "tide", starters["tide"], "standard")
					owned.call("add", "harbor_gull", "rainbow")
				session.call("_open_card")
				var screen: Node = session.get("_card_screen")
				var tabs: TabContainer = screen.get("_tabs")
				tabs.current_tab = tabs.get_tab_idx_from_control(screen.get("_binder"))  # (the Cases tab comes after it now)
				if words.size() > 2:
					screen.get("_binder").call("_open_slots")
			elif words[1] == "packs":  # "!tcg packs [give] | half | tear | turn | all | single | bundle_5 | bundle_10 | box": 3 more single packs (give: + a 5-pack, 10-pack, box) and the opening's list from the binder; then a pick from the list / the drag / a click / Open all done for us
				var screen: Node = session.get("_card_screen")
				var binder: Node = screen.get("_binder")
				var opening: Node = binder.get("_opening") if binder != null else null
				if words.size() == 2 or words[2] == "give":  # "!tcg packs give": also a 5-pack, a 10-pack and a box (polish1 item 77)
					var col: RefCounted = session.get("_cards")
					col.call("add_pack", "standard", 3)
					col.call("add_item", "single", 3)
					if words.size() > 2:
						col.call("add_pack", "standard", 15)
						col.call("add_item", "bundle_5")
						col.call("add_item", "bundle_10")
						col.call("add_box", 50, 5, 12)
						col.call("add_item", "box")
					session.call("_open_card")
					var tabs: TabContainer = screen.get("_tabs")
					binder = screen.get("_binder")
					tabs.current_tab = tabs.get_tab_idx_from_control(binder)
					binder.call("refresh")
					(binder.get("_open_button") as Button).pressed.emit()
				elif opening != null and words[2] == "click":  # "!tcg packs click [note]": a REAL left click on the card stack's middle (polish1 item 165)
					var stg: Control = opening.get("_stage")
					var at_p: Vector2 = stg.get_global_transform_with_canvas() * Vector2(576, 225)
					var mv_p := InputEventMouseMotion.new()
					mv_p.position = at_p
					mv_p.global_position = at_p
					get_viewport().push_input(mv_p, true)
					await get_tree().process_frame
					for down_p: bool in [true, false]:
						var bt := InputEventMouseButton.new()
						bt.button_index = MOUSE_BUTTON_LEFT
						bt.pressed = down_p
						bt.position = at_p
						bt.global_position = at_p
						get_viewport().push_input(bt, true)
						await get_tree().process_frame
					var hv := get_viewport().gui_get_hovered_control()
					_lines.append("TCG PACKS click %s at %s: state %s busy %s stack %d row %d hovered %s" % [" ".join(words.slice(3)), str(at_p), str(opening.get("_state")), str(opening.get("_busy")), (opening.get("_stack") as Array).size(), (opening.get("_row") as Array).size(), str(hv.get_path()) if hv != null else "none"])
				elif opening != null:
					opening.call("dev_step", words[2])
			elif words[1] == "mat":  # "!tcg mat <id>": own that play mat and lay it as ours
				var mb: GDScript = load("res://core/tcg/mat_book.gd")
				var mats_cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/tcg/mats.json"))
				mb.call("give", session.get("_cards"), words[2])
				mb.call("choose", session.get("_cards"), mats_cfg, words[2])
				_lines.append("TCG MAT %s: now %s" % [words[2], mb.call("current", session.get("_cards"), mats_cfg)])
			elif words[1] == "foil":  # "!tcg foil <card> <rainbow|pony>": that card looks like that foil on our side of the House table
				((tcg.get("_screen") as Control).get("finishes")[0] as Dictionary)[words[2]] = words[3]
			elif words[1] == "cover":  # (polish1 item 82) "!tcg cover": a click on the closed binder
				((session.get("_card_screen") as Node).get("_binder") as Node).call("_open_cover")
			elif words[1] == "inspect":  # (polish1 item 82) "!tcg inspect <card id>" (owned) | "!tcg inspect press <plain|rainbow|pony|spin|close>"
				var bi: Node = (session.get("_card_screen") as Node).get("_binder")
				var ins: Control = bi.get("_inspect")
				if words[2] == "press":
					_lines.append("TCG inspect press %s: %s" % [words[3], ins.call("press", words[3])])
				else:
					(session.get("_cards") as RefCounted).call("add", words[2], "rainbow")
					(session.get("_cards") as RefCounted).call("add", words[2], "pony")
					ins.call("open", bi.get("db"), session.get("_cards"), words[2], false)
			elif words[1] == "starter":  # (polish1 item 80) "!tcg starter <id>": that starter deck above the slots clicked (bought if not owned, then loaded)
				var bt: Node = (session.get("_card_screen") as Node).get("_binder")
				bt.call("_take_starter", words[2])
				_lines.append("TCG starter %s: %s, chips %d" % [words[2], String((bt.get("_status") as Label).text), int((session.get("_wallet") as RefCounted).get("balance"))])
			elif words[1] == "pickall":  # (polish1 items 163 / 164) "!tcg pickall": for every card on the 3D table, 25 spots over its face are
				# projected to the screen and asked of the view's picker (no mouse moved): how many give that card back, and what is picked instead
				var scr_p: Control = tcg.get("_screen")
				var v3p: Node3D = scr_p.get("view3d")
				var cam_p: Camera3D = v3p.get("_cam")
				var rows_p: PackedStringArray = []
				var cards_p: Array = (v3p.get("_cards") as Array).duplicate()
				for c: Dictionary in cards_p:
					var node_p: Node3D = c["node"]
					var face_p: Variant = c["face"]
					var name_p := "back"
					if face_p is Dictionary:
						name_p = "leader%d" % int((face_p as Dictionary)["side"])
					elif face_p is Control:
						var cr: Variant = (face_p as Control).get("creature")
						name_p = ("%s %s" % ["foe" if cr is Dictionary and not (cr as Dictionary).is_empty() and int((cr as Dictionary).get("side", 0)) != int(scr_p.get("_me")) else ("mine" if cr is Dictionary and not (cr as Dictionary).is_empty() else "hand"), String((face_p as Control).get("id"))])
					var good := 0
					var instead := {}
					var home_t: Transform3D = node_p.global_transform
					for gx in 5:
						for gy in 5:
							var local_p := Vector3(-0.4 + 0.2 * gx, -0.4 + 0.2 * gy, 0.0)
							var at_p := cam_p.unproject_position(home_t * local_p)
							var got: Variant = v3p.call("pick", at_p)
							if is_same(got, face_p) or (got is Dictionary and face_p is Dictionary and int((got as Dictionary)["side"]) == int((face_p as Dictionary)["side"])):
								good += 1
							else:
								var what := "nothing" if got == null else ("leader" if got is Dictionary else ("back" if bool((got as Control).get("back")) else String((got as Control).get("id"))))
								instead[what] = int(instead.get(what, 0)) + 1
					rows_p.append("%s %d/25%s" % [name_p, good, (" (instead: %s)" % str(instead)) if good < 25 else ""])
				v3p.call("pick", Vector2(-10000.0, -10000.0))
				_lines.append("TCG pickall: " + "; ".join(rows_p))
			elif words[1] == "hover":  # (polish1 item 95) "!tcg hover <n> [foe]": the mouse moves onto our (or the dealer's) n-th creature on the 3D table
				var scr: Control = tcg.get("_screen")
				var v3: Node3D = scr.get("view3d")
				var want_foe := words.has("foe")
				var seen := 0
				var hit_note := "no such card"
				for c: Dictionary in v3.get("_cards"):
					var f: Variant = c["face"]
					if not f is Control or (f as Control).get("creature") == null or ((f as Control).get("creature") as Dictionary).is_empty():
						continue
					var mine := int(((f as Control).get("creature") as Dictionary).get("side", 0)) == int(scr.get("_me"))
					if mine == want_foe:
						continue
					if seen == int(words[2]):
						var cam: Camera3D = v3.get("_cam")
						var at := cam.unproject_position((c["node"] as Node3D).global_position)
						var motion := InputEventMouseMotion.new()
						motion.position = at
						motion.global_position = at
						get_viewport().warp_mouse(at)
						if words.has("real"):  # through the real input path (what a player's mouse does)
							Input.parse_input_event(motion)
							await get_tree().process_frame
							await get_tree().process_frame
						else:
							scr.call("_felt_3d", motion)
						var zoom: Control = scr.get("_zoom")
						hit_note = "at %s: hovered %s, zoom %s %s" % [str(at), str(scr.get("_hovered")), zoom.visible, String(zoom.get("id"))]
						break
					seen += 1
				_lines.append("TCG hover %s: %s" % [" ".join(words.slice(2)), hit_note])
			elif words[1] == "put":  # "!tcg put <card> [foe]": a creature onto our side (or the dealer's) of the running match, then a redraw
				var m2: RefCounted = tcg.get("match_state")
				if m2 != null:
					m2.call("summon", 1 if words.size() > 3 and words[3] == "foe" else 0, words[2])
					tcg.call("_after_move")
			elif words[1] in ["ptable", "pdeck", "pmove", "pnote"]:  # player tables online: "!tcg ptable <i>" sit (0-1 the hub's, 2-4 the beach's), "pdeck" first deck slot, "pmove" the AI's move for us, "pnote" the state
				var pt: Node = session.get("_ptables")
				if words[1] == "ptable":
					var spot: Node3D = (pt.get("_tables") as Array)[int(words[2])]
					player.call("teleport", spot.global_position + spot.global_basis * Vector3(0, 0.1, -1.6), 0.0)
					pt.call("open", int(words[2]))
				elif words[1] == "pdeck":
					pt.call("_on_deck", "slot:0")
				elif words[1] == "pmove":
					var mir: RefCounted = pt.get("_mirror")
					if mir != null:
						var side := int(pt.get("_side"))
						if String(mir.get("phase")) == "mulligan":
							pt.call("_send", {"do": "mulligan", "indices": []})
						elif int(mir.get("current")) == side and String(mir.get("phase")) == "play":
							pt.call("_send", load("res://core/tcg/ai_player.gd").call("next_move", mir, side))
				else:
					var mir2: RefCounted = pt.get("_mirror")
					_lines.append("PTABLE %s: at %d watching %s side %d seats %s | %s" % [" ".join(words.slice(2)), int(pt.get("_at")), str(pt.get("_watching")), int(pt.get("_side")), str(pt.get("_seats")),
						"no match" if mir2 == null else "phase %s turn %d current %d winner %d hp %d/%d boards %d/%d" % [mir2.get("phase"), int(mir2.get("turn")), int(mir2.get("current")), int(mir2.get("winner")), int(mir2.get("sides")[0]["hp"]), int(mir2.get("sides")[1]["hp"]), (mir2.get("sides")[0]["board"] as Array).size(), (mir2.get("sides")[1]["board"] as Array).size()]])
					var rec: Dictionary = (session.get("_cards") as RefCounted).get("record")
					_lines.append("PTABLE record: wins %d losses %d vs %s, chips %d" % [int(rec["wins"]), int(rec["losses"]), str(rec["vs"]), int((session.get("_wallet") as RefCounted).get("balance"))])
			elif words[1] == "wake":  # (polish1 A3) every creature on our side may attack this turn
				var m3: RefCounted = tcg.get("match_state")
				m3.set("phase", "play")
				m3.set("current", 0)
				for c3: Dictionary in m3.get("sides")[0]["board"]:
					c3["born"] = -1
					c3["attacks"] = 1
				tcg.call("_after_move")
			elif words[1] == "click":  # "!tcg click mine|foe <i> | leader": (polish1 A3) a real mouse move + click at that card of the 3D table
				var scr: Control = tcg.get("_screen")
				var v3: Node3D = scr.get("view3d")
				var want_face: Variant = null
				if words[2] == "leader":
					for c4: Dictionary in v3.get("_cards"):
						if c4["face"] is Dictionary and int((c4["face"] as Dictionary).get("side", -1)) == 1:
							want_face = c4
				else:
					var row4: Control = scr.get("_my_row" if words[2] == "mine" else "_foe_row")
					var face4: Control = row4.get_child(int(words[3]))
					for c4: Dictionary in v3.get("_cards"):
						if is_same(c4["face"], face4):
							want_face = c4
				if want_face == null:
					_lines.append("TCG click: no such card")
				else:
					var cam4: Camera3D = v3.get("_cam")
					var at4 := cam4.unproject_position(((want_face as Dictionary)["node"] as Node3D).global_position)
					var got: Variant = v3.call("pick", at4)  # what the table finds under that screen point (the mouse itself cannot be moved in a test copy)
					var same := is_same(got, (want_face as Dictionary)["face"])
					if got is Control:
						scr.call("_on_card", got, false)
					elif got is Dictionary and bool((got as Dictionary).get("leader", false)):
						var code4 := int((scr.get_script() as Script).get_script_constant_map()["HERO"]) - (int(scr.get("_me")) if int((got as Dictionary)["side"]) == 0 else 1 - int(scr.get("_me")))
						if str(scr.get("_mode")) != "" and (scr.get("_valid") as Array).has(code4):
							scr.call("_fire", code4)
					await get_tree().process_frame
					_lines.append("TCG click %s at %s: picked the right card %s; mode '%s' valid %s" % [" ".join(words.slice(2)), str(at4), str(same), str(scr.get("_mode")), str(scr.get("_valid"))])
			elif words[1] == "move":  # our side: the move the AI would make, sent as if clicked (or keep the opening hand)
				tcg.call("dev_move")
			else:
				var table: Node3D = (session.get("_casino") as Dictionary).get("card_table")
				player.call("teleport", table.global_position + Vector3(0, 0.1, -1.6), 0.0)
				tcg.call("dev_start", words[1], words.size() > 2 and words[2] == "auto")
		"take":  # "!take <item id>": walk onto the nearest lying drop of that item and pick it up; logs how many we carry after
			var field: Node = session.get("_field")
			for d: Dictionary in field.get("_drops"):
				if String(d.get("item", "")) == words[1]:
					player.global_position = (d["node"] as Node3D).global_position
					session.call("_pick_up", d)
					break
			var bag: RefCounted = player.get("inventory")
			_lines.append("TAKE %s: carrying %d" % [words[1], int(bag.call("count_of", words[1]))])
		"slay":  # every enemy takes a blow it cannot survive (real kills: points, drops, the wave goes on)
			for enemy: Variant in (session.call("director").call("enemy_list") as Array).duplicate():
				if is_instance_valid(enemy):
					(enemy as Node3D).call("on_hit", 1000000.0, (enemy as Node3D).global_position + Vector3(0, 1, 0), Vector3.UP)
		"arena":  # "!arena <note>": the run's wave, who is alive with how much health, what lies about, our points and ready slots
			var waves: Node = session.call("director")
			var alive := PackedStringArray()
			for enemy: Variant in waves.call("enemy_list"):
				if is_instance_valid(enemy):
					var hp: RefCounted = (enemy as Node).get("health")
					var marks := ("P" if bool((enemy as Node).get("puppet")) else "") + ("I" if (enemy as Node).has_meta("island") else "") + ("A" if (enemy as Node).has_meta("arena") else "") + ("#%d" % int((enemy as Node).get_meta("net_id")) if (enemy as Node).has_meta("net_id") else "")
					alive.append("%s%s %.0f/%.0f %s" % [String((enemy as Node).get("enemy_id")), "" if String((enemy as Node).get("elite")) == "" else "(" + String((enemy as Node).get("elite")) + ")", float(hp.get("hp")), float(hp.get("max_hp")), marks])
			var lying := PackedStringArray()
			for drop: Dictionary in (session.get("_field") as Node).get("_drops"):
				lying.append(String(drop["item"]) if drop.has("item") else String((drop["gun"] as Dictionary)["tier"]))
			_lines.append("ARENA %s: in arena %s, wave %d of %d, left %d, cleared %s | alive [%s] | lying [%s] | points %d, ready slots %d, mods %s" % [" ".join(words.slice(1)), str(session.get("_in_arena")), int(waves.call("wave_number")), int(waves.call("wave_count")), int(waves.call("enemies_left")), str(waves.call("is_cleared")),
				", ".join(alive), ", ".join(lying), int((session.call("score") as RefCounted).get("points")), int((player.get("inventory") as RefCounted).get("holster_count")), str(session.get("_run_mods"))])
		"weather":  # "!weather <note>": the islands' weather on screen now (stage, fog, sun, rain drops, the looping sound)
			_lines.append("WEATHER %s: %s" % [" ".join(words.slice(1)), String(session.call("weather_note"))])
		"powers":  # "!powers <note>": the power-ups lying around and running, and what points are multiplied by; "!powers goto": stand on the first one lying
			if words.size() > 1 and words[1] == "goto":
				var field: Node = session.get("_power_field")
				var ids: PackedInt32Array = field.get("_ids")
				for i in ids.size():
					if ids[i] != 0:
						player.call("teleport", (field.get("_holders")[i] as Node3D).global_position + Vector3(0, 0.2, 0), 0.0)
						break
				return
			var rules: RefCounted = session.get("_powerups")
			var running := PackedStringArray()
			for kind: String in rules.call("timed"):
				if bool(rules.call("is_on", kind, float(session.get("_time")))):
					running.append("%s %.0f s" % [kind, float(rules.call("left", kind, float(session.get("_time"))))])
			var card: RefCounted = session.call("score")
			_lines.append("POWERS %s: lying %d | running [%s] | points x%d = %d | enemies %d" % [" ".join(words.slice(1)), int((session.get("_power_field") as Node).call("count")), ", ".join(running), int(card.get("mult")), int(card.get("points")), (session.call("director").call("enemy_list") as Array).size()])
		"watch":  # "!watch": the camera follows the nearest enemy as it would a teammate while we are out of the round; "!watch off": back to our own eyes
			var seen: Node3D = null
			if words.size() < 2 or words[1] != "off":
				for enemy: Variant in session.call("director").call("enemy_list"):
					if is_instance_valid(enemy) and (seen == null or (enemy as Node3D).global_position.distance_to(player.global_position) < seen.global_position.distance_to(player.global_position)):
						seen = enemy
			player.call("watch", seen)
			_lines.append("WATCH %s" % ("off" if seen == null else "the nearest enemy, %.0f m away" % seen.global_position.distance_to(player.global_position)))
		"pack":  # "!pack <note>": is a backpack lying, where and with how much; what is in the holsters and the bag. "!pack goto": stand next to it
			var lying: Node3D = session.get("_pack")
			if words.size() > 1 and words[1] == "goto":
				if lying != null:
					player.call("teleport", lying.global_position + Vector3(0.8, 0.3, 0.0), 0.0)
			else:
				var bag: RefCounted = player.get("inventory")
				var in_bag := 0
				for i in 36:
					in_bag += 0 if String(bag.call("item_id", i)) == "" else 1
				var ready_now := PackedStringArray()
				for i in int(bag.get("holster_count")):
					ready_now.append(String(bag.call("holster_body", i)) if String(bag.call("holster_body", i)) != "" else "-")
				_lines.append("PACK %s: %s; holsters [%s], %d stacks in the bag, best round %d, downs %d, game-over screen %s" % [" ".join(words.slice(1)), "none lying" if lying == null else "lying %.0f m away with %d things" % [lying.global_position.distance_to(player.global_position), (lying.get("bundle")["things"] as Array).size()], ", ".join(ready_now), in_bag, int(session.get("_best_round")), int(session.call("score").get("downs")), "up" if (session.get("_game_over") as Control).visible else "gone"])
		"bank":  # "!bank goto" stand at the bank, "!bank click 3" a click on its slot 3, "!bank upgrade" its button, "!bank <note>" what is in it
			var vault: RefCounted = session.get("_bank")
			match words[1] if words.size() > 1 else "":
				"goto":
					player.call("teleport", (session.get("_bank_pos") as Vector3) + Vector3(-1.2, 0.2, 0.6), 0.0)
				"click":
					vault.call("click", int(words[2]), player.get("inventory"))
					session.call("_on_inventory_changed")
				"upgrade":
					session.call("_on_bank_upgrade")
				_:
					_lines.append("BANK %s: %d of %d slots used, next upgrade %s, points %d" % [" ".join(words.slice(1)), int(vault.call("used")), int(vault.call("capacity")), str(vault.call("next_upgrade")), int(session.call("score").get("points"))])
		"rounds":  # "!rounds <note>": the island's round, its kind, what is left and alive, and how far away and how deep the living are
			var island: Node = session.call("rounds")
			var rules: RefCounted = island.get("rules")
			var spots := PackedStringArray()
			for enemy: Variant in island.get("_alive"):
				if is_instance_valid(enemy):
					spots.append("%s %.0fm y%.1f hp%d%s" % [String(enemy.get("enemy_id")), (enemy as Node3D).global_position.distance_to(player.global_position), (enemy as Node3D).global_position.y, int(enemy.health.hp), " crawling" if bool(enemy.call("crawling")) else ""])
			var nr: Node = (session.get("net") as Node).get("rounds")
			_lines.append("ROUNDS %s: round %d %s, fighting %s, left %d, alive %d [%s], player hp %d | as told by the host: round %d left %d fighting %s, puppets %d" % [" ".join(words.slice(1)), int(rules.get("number")), String(rules.get("kind")), str(rules.call("fighting")), int(island.call("left")), int(island.call("alive")), ", ".join(spots.slice(0, 4)), int(player.get("health").hp),
				int(nr.get("round_number")), int(nr.get("round_left")), str(nr.get("fighting")), (nr.get("_enemies") as Dictionary).size()])
		"ammo":  # "!ammo <note>": what is in hand, the rounds in it and in its pool, every holster, the knife type
			var bag: RefCounted = player.get("inventory")
			var pools: RefCounted = player.get("pools")
			var ready_now := PackedStringArray()
			for i in int(bag.get("holster_count")):
				var body := String(bag.call("holster_body", i))
				ready_now.append("%d:%s loaded %d pool %d/%d" % [i + 1, body if body != "" else "-", int((bag.get("loaded") as Array)[i]), int(pools.call("left", body)), int(pools.call("size_of", body))])
			_lines.append("AMMO %s: in hand %s | %s | knife %s | %d u/s top" % [" ".join(words.slice(1)), String(player.call("held_id")), "; ".join(ready_now), String(player.get("knife")), roundi(float(player.get("_top_units")))])
		"slot":  # "!slot 2": take the gun of holster n (1-4) in hand; "!slot knife": the knife
			player.call("select_hand", -1 if words[1] == "knife" else int(words[1]) - 1)
		"closepanel":
			session.call("fantasy").call("close_panel")
		"accept":
			session.call("fantasy").call("accept", words[1])
		"use":  # fantasy world: eat, equip or light an item from the bag
			_lines.append("use %s -> '%s'" % [words[1], str(session.call("fantasy").call("use_item", words[1]))])
		"make":  # fantasy world: craft a recipe by id (as if standing at its station)
			var land: Node = session.call("fantasy")
			for recipe: Dictionary in land.get("skilling")["recipes"]:
				if String(recipe["id"]) == words[1]:
					_lines.append("make %s -> '%s'" % [words[1], str(land.get("work").call("make", recipe))])
		"above":  # a picture from the air: "!above name [height] [yaw degrees]" looks down at the player's spot from that height and side (no HUD)
			var was := get_viewport().get_camera_3d()
			var high := Camera3D.new()
			get_tree().root.add_child(high)
			var up := float(words[2]) if words.size() > 2 else 60.0
			var turn := deg_to_rad(float(words[3])) if words.size() > 3 else 0.0
			high.global_position = player.global_position + Vector3(sin(turn) * up * 1.3, up, cos(turn) * up * 1.3)
			high.look_at(player.global_position, Vector3.UP)
			high.fov = 60.0
			high.far = was.far
			high.current = true
			var layers: Array = []
			for found in get_tree().root.find_children("*", "CanvasLayer", true, false):
				if (found as CanvasLayer).visible:
					(found as CanvasLayer).visible = false
					layers.append(found)
			for i in 4:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(OUT + "boot_%s_%s.jpg" % ["forward_plus" if RenderingServer.get_rendering_device() != null else "compatibility", words[1]], 0.9)
			for layer: CanvasLayer in layers:
				layer.visible = true
			was.current = true
			high.queue_free()
		"photo":  # a clean picture for the loading screens (no HUD, no held gun): assets/ui/loading/<name>.jpg, listed in data/loading.json
			var old := get_viewport().get_camera_3d()
			var eye := Camera3D.new()
			get_tree().root.add_child(eye)
			eye.global_transform = old.global_transform.translated_local(Vector3(0.0, 0.5, -2.5))  # ahead of the player: nothing of them in view
			eye.fov = 70.0
			eye.far = old.far
			eye.current = true
			var hidden: Array = []
			for found in get_tree().root.find_children("*", "CanvasLayer", true, false):
				if (found as CanvasLayer).visible:
					(found as CanvasLayer).visible = false
					hidden.append(found)
			for i in 4:
				await RenderingServer.frame_post_draw
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/ui/loading/"))
			get_viewport().get_texture().get_image().save_jpg("res://assets/ui/loading/%s.jpg" % words[1], 0.88)
			for layer: CanvasLayer in hidden:
				layer.visible = true
			old.current = true
			eye.queue_free()
			var listed: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/loading.json"))
			if not (listed["pictures"] as Array).has(words[1]):
				(listed["pictures"] as Array).append(words[1])
				var list_file := FileAccess.open("res://data/loading.json", FileAccess.WRITE)
				list_file.store_string(JSON.stringify(listed, " "))
				list_file.close()
			_lines.append("photo %s" % words[1])
		"heard":  # which sounds were audible in the last seconds (default 3), for the log
			var board: GDScript = load("res://game/sound_board.gd")
			var list: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/sound_list.json"))
			var lately := PackedStringArray()
			for group: Dictionary in list["groups"]:
				for sound: Dictionary in group["sounds"]:
					if bool(board.call("hearing", String(sound["id"]), Time.get_ticks_msec(), int(float(words[1]) * 1000.0) if words.size() > 1 and words[1].is_valid_float() else 3000)):
						lately.append(String(sound["id"]))
			_lines.append("heard %s: %s" % [" ".join(words.slice(1)), ", ".join(lately)])
		"sounds":  # opens the Sounds page of the settings (as Settings > Sounds does); "!sounds off" closes it
			get_parent().call("_show_only", null if words.size() > 1 else get_parent().get("_sound_menu"))
		"loading":  # shows the loading picture as a session start does; "!loading off" lets it fade
			get_parent().get("_loading").call("finish" if words.size() > 1 else "begin", 4)
		"uncap":  # no vsync and no frame cap for the rest of the run, so "!measure" reads what the machine can do
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
			Engine.max_fps = 0
			_lines.append("window %s, vsync and frame cap off" % str(DisplayServer.window_get_size()))
		"lighting":  # "!lighting realistic": the lighting preset for the rest of the run (the settings FILE is not touched)
			(session.get("settings") as RefCounted).set("shaders", words[1])
			session.call("apply_settings")
			_lines.append("lighting %s" % words[1])
		"fx":  # "!fx sdfgi off": one effect of the lighting off or on (ssao, sdfgi, ssr, ssil, fog, glow, msaa, shadows) to see what it costs or causes
			var look: Environment = (session.get("_render_style") as Object).get("env")
			var on := words[2] == "on"
			match words[1]:
				"ssao":
					look.ssao_enabled = on
				"sdfgi":
					look.sdfgi_enabled = on
				"ssr":
					look.ssr_enabled = on
				"ssil":
					look.ssil_enabled = on
				"fog":
					look.volumetric_fog_enabled = on
				"glow":
					look.glow_enabled = on
				"msaa":
					if _msaa < 0:
						_msaa = int(get_viewport().msaa_3d)
					get_viewport().msaa_3d = (_msaa if on else int(Viewport.MSAA_DISABLED)) as Viewport.MSAA
				"shadows":
					for light in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
						(light as DirectionalLight3D).shadow_enabled = on
			_lines.append("fx %s %s" % [words[1], words[2]])
		"sun":  # "!sun light_angular_distance 0": one property of every sun in the scene, for the rest of the run or until settings are applied again; "!sun atlas 4096": the size of the sun's shadow map
			if words[1] == "atlas":
				RenderingServer.directional_shadow_atlas_set_size(int(words[2]), true)
				_lines.append("sun atlas = %s" % words[2])
				return
			for light in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
				if words[2].contains("."):
					light.set(words[1], float(words[2]))
				else:
					light.set(words[1], int(words[2]))
			_lines.append("sun %s = %s" % [words[1], words[2]])
		"nodes":  # where the scene's nodes are: per part of the session and of the fantasy world, and the commonest kinds
			var kinds := {}
			_count_kinds(get_tree().root, kinds)
			var names: Array = kinds.keys()
			names.sort_custom(func(x: String, y: String) -> bool: return int(kinds[x]) > int(kinds[y]))
			var top := PackedStringArray()
			for kind: String in names.slice(0, 14):
				top.append("%s %d" % [kind, int(kinds[kind])])
			_lines.append("NODES by kind: " + ", ".join(top))
			for holder: Variant in [session, session.call("fantasy")]:
				if holder == null:
					continue
				var parts := PackedStringArray()
				for child in (holder as Node).get_children():
					var inside := child.find_children("*", "", true, false).size()
					if inside >= 20:
						parts.append("%s %d" % [child.name, inside])
				_lines.append("NODES under %s: %s" % [(holder as Node).name, ", ".join(parts)])
		"cut":  # "!cut places freeze|hide|off|on": one part of the fantasy world (a field of game/fantasy_world.gd, or "enemies") stops running, stops being drawn, both, or comes back: what does it cost?
			var targets: Array = []
			if words[1] == "enemies":
				targets = session.call("director").call("enemy_list")
			elif words[1] == "others":  # everything of the session that is not the fantasy world or the player: island, club, colosseum ...
				for child in session.get_children():
					if child is Node3D and child != session.call("fantasy") and child != player:
						targets.append(child)
			elif words[1] == "hud":
				targets = session.find_children("*", "CanvasLayer", true, false)
			else:
				targets = [session.call("fantasy").get(words[1])]
			for target: Variant in targets:
				if not is_instance_valid(target):
					continue
				var part := target as Node
				if words[2] == "freeze" or words[2] == "off":
					part.process_mode = Node.PROCESS_MODE_DISABLED
				if (words[2] == "hide" or words[2] == "off") and (part is Node3D or part is CanvasItem):
					part.set("visible", false)
				if words[2] == "on":
					part.process_mode = Node.PROCESS_MODE_INHERIT
					part.set("visible", true)
			_lines.append("cut %s %s (%d)" % [words[1], words[2], targets.size()])
		"gi":  # the bounce light's cost knobs: "!gi half on|off" (half resolution), "!gi rays 0-6", "!gi converge 0-5", "!gi update 0-4" (engine quality steps), "!gi cascades n", "!gi cell metres"
			var mood: Environment = (session.get("_render_style") as Object).get("env")
			match words[1]:
				"half":
					RenderingServer.gi_set_use_half_resolution(words[2] == "on")
				"rays":
					RenderingServer.environment_set_sdfgi_ray_count(int(words[2]) as RenderingServer.EnvironmentSDFGIRayCount)
				"converge":
					RenderingServer.environment_set_sdfgi_frames_to_converge(int(words[2]) as RenderingServer.EnvironmentSDFGIFramesToConverge)
				"update":
					RenderingServer.environment_set_sdfgi_frames_to_update_light(int(words[2]) as RenderingServer.EnvironmentSDFGIFramesToUpdateLight)
				"cascades":
					mood.sdfgi_cascades = int(words[2])
				"cell":
					mood.sdfgi_min_cell_size = float(words[2])
			_lines.append("gi %s %s" % [words[1], words[2]])
		"measure":  # "!measure note": 90 frames of this view into the log: whole frame, GPU, main thread split into drawing and the rest, physics
			var view := get_viewport().get_viewport_rid()
			RenderingServer.viewport_set_measure_render_time(view, true)
			for _i in 12:
				await RenderingServer.frame_post_draw
			var began := Time.get_ticks_usec()
			var before := began
			var slowest := 0.0
			var gpu_ms := 0.0
			var draw_cpu_ms := 0.0
			var script_ms := 0.0
			var physics_ms := 0.0
			for _i in 90:
				await RenderingServer.frame_post_draw
				var now := Time.get_ticks_usec()
				slowest = maxf(slowest, float(now - before) / 1000.0)
				before = now
				gpu_ms += RenderingServer.viewport_get_measured_render_time_gpu(view)
				draw_cpu_ms += RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.get_frame_setup_time_cpu()
				script_ms += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
				physics_ms += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
			# TIME_PROCESS is the whole main-thread frame, drawing included: what is left after the drawing is scripts, animation and node upkeep
			_lines.append("MEASURE %s: frame %.2f ms (worst %.1f); gpu %.2f; main thread %.2f = drawing %.2f + scripts and the rest %.2f; physics %.2f; draws %d, tris %d, nodes %d, objects drawn %d; video %.0f MB, ram %.0f MB" % [" ".join(words.slice(1)),
				float(Time.get_ticks_usec() - began) / 90000.0, slowest, gpu_ms / 90.0, script_ms / 90.0, draw_cpu_ms / 90.0, maxf(script_ms - draw_cpu_ms, 0.0) / 90.0, physics_ms / 90.0,
				int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
				int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
				Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
		"tier":  # "!tier low": the graphics tier for the rest of the run (the settings FILE is not touched)
			(session.get("settings") as RefCounted).set("graphics", words[1])
			session.call("apply_settings")
			_lines.append("graphics tier %s" % words[1])
		"pick":  # "!pick bounce_light off": one of the player's own graphics choices (data/graphics.json "options") for the rest of the run
			((session.get("settings") as RefCounted).get("picks") as Dictionary)[words[1]] = words[2]
			session.call("apply_settings")
			_lines.append("pick %s = %s" % [words[1], words[2]])
		"menu":  # "!menu settings" / "!menu controls" shows that page (for a picture), "!menu none" hides the menus again
			var main_scene: Node = session.get_parent()
			var pages := {"settings": "_settings_menu", "controls": "_controls_menu", "sounds": "_sound_menu", "loot": "_loot_menu"}  # (polish1 B2) + the Sounds page
			main_scene.call("_show_only", main_scene.get(String(pages[words[1]])) if pages.has(words[1]) else null)
			if words[1] == "sounds" and words.size() > 2:  # "!menu sounds open": the first two groups opened
				var opened := 0
				for b_m in (main_scene.get("_sound_menu") as Node).find_children("*", "Button", true, false):
					if (b_m as Button).text == ">" and opened < 2:
						(b_m as Button).pressed.emit()
						opened += 1
			if words[1] == "music":  # "!menu music": the jukebox window
				var mm: Node = session.get("music_menu")
				if mm != null:
					mm.call("open")
		"buildings":  # "!buildings full" / "!buildings plain": which building models places built from now on use, whatever the tier says (to measure one against the other)
			(session.call("fantasy").get("places") as Node).set("plain", words[1] == "plain")
			_lines.append("buildings %s" % words[1])
		"ledge":  # "!ledge 0.3": a solid block of that height (4 m wide, 6 m deep) starting 1.3 m ahead of the player (does _step_up climb it or not?)
			var block := StaticBody3D.new()
			var shape := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(4.0, float(words[1]), 6.0)
			shape.shape = box
			block.add_child(shape)
			session.add_child(block)
			var forward: Vector3 = -player.global_transform.basis.z
			block.global_position = player.global_position + Vector3(forward.x, 0.0, forward.z).normalized() * 4.3 + Vector3.UP * (float(words[1]) * 0.5 - 0.05)
			_lines.append("ledge %s m ahead, player at height %.2f" % [words[1], player.global_position.y])
		"bind":  # "!bind jump 1 mouse:5": a binding for the rest of the run (slot 0-2; mouse:4 / mouse:5 = wheel up / down), not saved
			var InputSetup: GDScript = load("res://game/input_setup.gd")
			_lines.append("bind %s slot %s = %s (taken from \"%s\")" % [words[1], words[2], words[3], InputSetup.call("bind", session.get("settings"), words[1], int(words[2]), words[3])])
		"hud":  # "!hud round 7 [of 12]", "!hud left 9", "!hud party 3": what the HUD shows of rounds and other players, held for the rest of the run (for pictures before the mode that sets them exists)
			session.set("_hud_timer", -100000.0)  # the session stops refreshing these
			var hud: Control = session.get("_player_hud")
			match words[1]:
				"round":
					hud.set("round_number", int(words[2]))
					hud.set("round_of", int(words[4]) if words.size() > 4 else 0)
				"left":
					hud.set("enemies_left", int(words[2]))
				"party":
					var fake: Array = []
					for i in int(words[2]):
						fake.append({"name": ["Mara", "Okonkwo", "Jules", "Tessa", "Brandt"][i % 5], "points": 2350 - i * 410, "kills": 31 - i * 5, "headshots": 12 - i * 2, "downs": i, "revives": (i * 2) % 3})
					hud.set("party", fake)
		"score":  # "!score <note>": points and the session's kills and headshots into the log
			var card: RefCounted = session.call("score")
			_lines.append("SCORE %s: %s, held hp of nearest %s" % [" ".join(words.slice(1)), str(card.call("row")), str(session.call("director").call("enemy_count"))])
		"place":  # "!place x y z [yaw]": puts the player at a WORLD spot without starting anything (the empty colosseum floor is 0 0.1 10)
			player.call("teleport", Vector3(float(words[1]), float(words[2]), float(words[3])), deg_to_rad(float(words[4])) if words.size() > 4 else 0.0)
		"speed":  # "!speed <note>": ground speed in Source units, what is in hand, fatigue
			var rules: RefCounted = player.get("move")
			_lines.append("SPEED %s: %d u/s, in hand %s, on floor %s, stamina %.1f" % [" ".join(words.slice(1)), int(player.call("speed_units")), String(player.call("held_id")), str(player.is_on_floor()), float(rules.get("stamina"))])
		"jumptest":  # one jump on the spot: how high (units) and how long
			var rules: RefCounted = player.get("move")
			var ground := player.global_position.y
			var top := ground
			var began := Time.get_ticks_msec()
			if words.has("wheel"):  # "!jumptest <note> wheel": the jump comes from one tick of the wheel (down and up in the same frame)
				for pressed: bool in [true, false]:
					var roll := InputEventMouseButton.new()
					roll.button_index = MOUSE_BUTTON_WHEEL_DOWN
					roll.pressed = pressed
					Input.parse_input_event(roll)
			else:
				_tap("jump", true)
			var frames := 0
			while Time.get_ticks_msec() - began < 60000:
				await get_tree().process_frame
				frames += 1
				top = maxf(top, player.global_position.y)
				if player.is_on_floor() and frames > 3:
					break
			Input.action_release("jump")
			_lines.append("JUMP %s: %.1f units high, %.2f s" % [" ".join(words.slice(1)), (top - ground) / float(rules.get("unit")), float(Time.get_ticks_msec() - began) / 1000.0])
		"bhop":  # "!bhop 6 [late_ms] [strafe]": runs up, then hops with no keys held. late 0 = jump is tapped every other frame while falling (what scrolling the wheel does); late_ms = one tap that long after landing; strafe = holds strafe-right and keeps the view on the flight path (flawless air strafing). Logs the speed after each hop.
			var hops := int(words[1])
			var late := int(words[2]) if words.size() > 2 else 0
			var strafe := words.size() > 3
			Input.action_release("jump")
			Input.action_press("move_forward")
			await get_tree().create_timer(1.2, true, false, true).timeout
			var speeds := PackedStringArray([str(int(player.call("speed_units")))])
			_tap("jump", true)
			await get_tree().process_frame
			await get_tree().process_frame
			_tap("jump", false)
			Input.action_release("move_forward")
			if strafe:
				Input.action_press("move_right")
			for hop in hops:
				var began := Time.get_ticks_msec()
				while player.is_on_floor() and Time.get_ticks_msec() - began < 500:
					await get_tree().process_frame  # leaving the ground
				var down := false
				while not player.is_on_floor() and Time.get_ticks_msec() - began < 3000:
					var flight: Vector3 = player.get("velocity")
					if strafe and Vector2(flight.x, flight.z).length() > 0.5:
						player.call("look_at_point", player.global_position + Vector3(flight.x, 0.0, flight.z).normalized() * 20.0 + Vector3(0, 1.6, 0))
					if late == 0 and flight.y < 0.0:
						down = not down
						_tap("jump", down)
					await get_tree().process_frame
				if late > 0:
					await get_tree().create_timer(float(late) / 1000.0, true, false, true).timeout
					_tap("jump", true)
				await get_tree().process_frame
				await get_tree().process_frame
				_tap("jump", false)
				await get_tree().process_frame
				speeds.append(str(int(player.call("speed_units"))))
			Input.action_release("move_right")
			_lines.append("BHOP %s%s: run %s u/s, after each hop %s" % ["tapped while falling" if late == 0 else "%d ms late" % late, ", flawless strafing" if strafe else "", speeds[0], " ".join(speeds.slice(1))])
		"custom":  # the character customize menu: "!custom open" / "!custom close" / "!custom note" (open? the preview model's turn: it must not spin by itself)
			var cz: Control = session.get("_customizer")
			if words.size() > 1 and words[1] == "open":
				session.call("_open_customizer")
			elif words.size() > 1 and words[1] == "close":
				session.call("_close_customizer")
			else:
				var mdl: Node3D = cz.get("_model")
				_lines.append("CUSTOM %s: open %s model turn %.4f" % [" ".join(words.slice(2)), str(cz.visible), mdl.rotation.y if mdl != null else -9.0])
		"hub":  # the safe hub: "!hub note" = in it? its view in the log; "!hub at x z" = stand at hub metres (from its middle)
			var hub: Node = session.get("net").get("hub")
			if words.size() > 3 and words[1] == "at":
				player.call("teleport", (hub.get("center") as Vector3) + Vector3(float(words[2]), 0.1, float(words[3])), 0.0)
			elif words.size() > 1 and words[1] == "press":  # "!hub press": the big red button (the countdown stops: long hub tests)
				(hub.get("rules") as RefCounted).call("press_button")
			elif words.size() > 1 and words[1] == "heavy":  # "!hub heavy": the session's children that still draw the most triangles
				var rows: Array = []
				for child: Node in session.get_children():
					var n := _tris_under(child)
					if n > 2000:
						rows.append([n, "%s %s at %s" % [child.name, child.get_class(), str((child as Node3D).global_position.round()) if child is Node3D else "-"]])
				rows.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) > int(b[0]))
				for r: Array in rows.slice(0, 14):
					_lines.append("HEAVY %d %s" % [int(r[0]), String(r[1])])
			else:
				var style: Node = session.get("_render_style")
				var env: Environment = style.get("env")
				_lines.append("HUB %s: inside %s safe %s dark %s (background %d, ambient %s, sun %.2f, fog %.3f) view %s" % [" ".join(words.slice(1)), str(hub.call("inside", player.global_position)), str(player.get("safe")), str(session.get("_hub_dark")),
					env.background_mode, str(env.ambient_light_color), (style.get("sun") as DirectionalLight3D).light_energy, env.fog_density if env.fog_enabled else 0.0, str(hub.get("view"))])
				var hud: Control = session.get("_hub_hud")
				_lines.append("HUB HUD visible %s in tree %s size %s drawn view %s" % [str(hud.is_visible_in_tree()), str(hud.is_inside_tree()), str(hud.size), str(not (hud.get("view") as Dictionary).is_empty())])
		"shelf":  # (polish1 item 16) "!shelf aim <cabinet> <podium|eye|row|button> <spot>": stand before it and look at it (then !key interact); "!shelf note": prompt, saved choice, what cabinet 0 shows
			var room: Node = (session.get("_hub_room") as Node).get("trophies")
			if words.size() > 4 and words[1] == "aim":
				var pts: Array = room.call("dev_point", int(words[2]), words[3], int(words[4]))
				player.call("teleport", Vector3((pts[1] as Vector3).x, (room as Node3D).global_position.y + 0.1, (pts[1] as Vector3).z), 0.0)
				player.call("look_at_point", pts[0])
			else:
				var lay: Dictionary = (room.get("_layouts") as Array)[0]
				_lines.append("SHELF %s: prompt '%s' | saved %s | podium %s | eye %s | row0 %s | pages %d" % [" ".join(words.slice(1)), String(session.call("_prompt")), str((session.get("_progress") as RefCounted).get("shelves")),
					str(lay.get("podium", [])), str((lay.get("eye", []) as Array).slice(0, 4)), str((lay.get("rows", [[]]) as Array)[0].slice(0, 4)), int(lay.get("pages", 0))])
		"where":  # the player's spot for the log: map metres in the fantasy world, world metres elsewhere
			var here: Vector3 = player.global_position
			if session.call("fantasy") != null:
				here = session.call("fantasy").call("player_local")
			_lines.append("at %.1f %.1f (height %.1f) %s" % [here.x, here.z, here.y, " ".join(words.slice(1))])
		"usemove":  # fantasy world: the nearest creature starts its own attack at the player right now (to picture its warning)
			var nearest_one: Node3D = null
			for enemy: Variant in session.call("director").call("enemy_list"):
				if is_instance_valid(enemy) and ((enemy as Node).get("_stats") as Dictionary).has("moves") and (nearest_one == null or (enemy as Node3D).global_position.distance_to(player.global_position) < nearest_one.global_position.distance_to(player.global_position)):
					nearest_one = enemy
			if nearest_one != null:
				session.call("fantasy").get("moves").call("_begin", nearest_one, ((nearest_one.get("_stats") as Dictionary)["moves"] as Array)[0], player.global_position, 7, false)
		"moves":  # fantasy world: which creatures have used their own attack since the last !moves (the first call only starts listening)
			var special: Node = session.call("fantasy").get("moves")
			if not _listening:
				_listening = true
				special.connect("started", func(who: Node3D, index: int, _at: Vector3, _roll: int) -> void:
					_used.append("%s:%s" % [String(who.get("enemy_id")), String(((who.get("_stats") as Dictionary)["moves"] as Array)[index]["id"])]))
			_lines.append("moves %s: %s" % [" ".join(words.slice(1)), ", ".join(_used)])
			_used.clear()
		"cross":  # sea step 11: !cross start | quest (host: the quest's last step done) | near (host: the boat 45 m short of the bank) | ready (boat built, me in its seat or asking for one) | sail (host: the boat into the fog bank) | painting | lectern (stand at the hub's sea painting / NG+ lectern) | back (host: our ship into the home fog) | wait_sea [s] | wait_island [s] | status <note>
			var cr: Node = session.get("_crossing")
			var ccfg_d: Dictionary = cr.get("cfg")
			match words[1] if words.size() > 1 else "status":
				"start":
					cr.call("start")
				"quest":  # (host) the island quest's last step finished the real way: everyone hears, the crossing starts
					var qs: RefCounted = session.get("_quest")
					qs.call("from_dict", {"step": (qs.call("steps") as Array).size() - 1})
					session.call("_quest_advance")
				"near":  # (host) the boat 45 m short of the fog bank, its bow toward it
					var fog_n := Vector2(float(ccfg_d["fog_at"][0]), float(ccfg_d["fog_at"][1]))
					var from_n := Vector2(float(ccfg_d["uboat_from"][0]), float(ccfg_d["uboat_from"][1]))
					var dir_n := (fog_n - from_n).normalized()
					var at_n := fog_n - dir_n * 45.0
					(session.get("_boat") as RefCounted).call("place", at_n, atan2(-dir_n.x, -dir_n.y))
				"ready":
					var bs: RefCounted = session.get("_builds")
					var bt := int(session.get("_boat_thing"))
					if not bool(bs.call("built", bt)):
						for part_n in int(bs.call("part_count", bt)):
							bs.call("take", bt, part_n)
						bs.call("build", bt)
						session.call("_show_builds")
						var link_b: Node = session.get("net")
						if link_b != null and bool(link_b.call("can_send")):
							(link_b.get("rounds") as Node).call("tell_build_state", int(bs.call("to_bits")))
					player.call("teleport", session.call("boat_shore"), 0.0)
					await get_tree().create_timer(0.5, true, false, true).timeout
					session.call("_board_boat")
					await get_tree().create_timer(1.0, true, false, true).timeout
				"sail":
					var boat_r: RefCounted = session.get("_boat")
					var fog_at := Vector2(float(ccfg_d["fog_at"][0]), float(ccfg_d["fog_at"][1]))
					boat_r.call("place", fog_at, 0.0)
				"painting", "lectern":
					var spot_c: Vector3 = session.get("_sea_painting" if words[1] == "painting" else "_ng_lectern")
					player.call("teleport", spot_c + Vector3(1.6, 0.15, 0.0), 0.0)
					await get_tree().create_timer(0.3, true, false, true).timeout
					player.call("look_at_point", spot_c + Vector3(0, 1.2, 0))
				"back":
					var sea_c: Node = session.call("sea")
					var ship_c: Node3D = (sea_c.get("ships") as Node).call("ship_aboard")
					if ship_c == null:
						_lines.append("CROSS back: not aboard a ship")
					else:
						var st_c: Dictionary = ship_c.get("state")
						st_c["x"] = float(ccfg_d["back"]["at"][0])
						st_c["z"] = float(ccfg_d["back"]["at"][1]) - float(ccfg_d["back"]["radius"]) * 0.5
						st_c["speed"] = 0.0
						await get_tree().create_timer(0.5, true, false, true).timeout
						if bool(session.get("_in_sea")):  # (not already sailed back by the ship carrying us in)
							player.call("teleport", ship_c.call("deck_spot", [0.0, -1.0], 0.4), float(st_c["yaw"]))
				"wait_sea", "wait_island":
					var want_sea := words[1] == "wait_sea"
					var began_c := Time.get_ticks_msec()
					while bool(session.get("_in_sea")) != want_sea and Time.get_ticks_msec() - began_c < (int(words[2]) if words.size() > 2 else 30) * 1000:
						await get_tree().create_timer(0.25, true, false, true).timeout
				_:
					var sea_s: Node = session.call("sea")
					var where_s := ""
					if sea_s != null and bool(session.get("_in_sea")):
						var loc: Vector3 = sea_s.call("local_of", player.global_position)
						var ship_s: Node3D = (sea_s.get("ships") as Node).call("ship_aboard")
						var bd: MeshInstance3D = session.get("_backdrop")
						where_s = "sea at %.0f %.0f, aboard %s, fog x%.2f, backdrop %s" % [loc.x, loc.z, "ship" if ship_s != null else "nothing", float((sea_s.get("look") as RefCounted).get("crossing_fog")),
							("alpha %.2f" % (bd.material_override as StandardMaterial3D).albedo_color.a) if bd != null and is_instance_valid(bd) else "none"]
					else:
						var me_c: Vector3 = player.global_position - Vector3(500, 0, 0)
						where_s = "island at %.1f %.1f, weather fog %.3f" % [me_c.x, me_c.z, float(((session.get("_weather") as Node).get("_bank")))]
					_lines.append("CROSS %s: %s | crossed %s, in sea %s, %s | quest step %d, boat built %s seats %s | NG+ %d" % [" ".join(words.slice(2)), String(cr.call("status")), str(session.get("_crossed")), str(session.get("_in_sea")), where_s,
						int((session.get("_quest") as RefCounted).get("step")), str((session.get("_builds") as RefCounted).call("built", int(session.get("_boat_thing")))), str((session.get("_boat") as RefCounted).get("seats")), int(Threat.ng)] + " | island wins %d" % int((session.get("_stats") as RefCounted).call("total", "island_wins")))
		"ng":  # sea step 11: !ng vault (the Vault counts as beaten here) | use (two [F]s at the lectern, wherever we stand) | set <n> | status <note>
			match words[1] if words.size() > 1 else "status":
				"vault":
					session.set("_vault_beaten", true)
				"use":
					session.call("_ng_use")
					session.call("_ng_use")
				"set":
					Threat.ng = int(words[2])
				_:
					var thr: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://data/sea/encounters.json")) as Dictionary)["threat"]
					_lines.append("NG %s: NG+ %d, vault %s, enemy mult region 1 %.2f region 2 %.2f, sea loot level 20 -> %d, 70 -> %d, luck %.2f | prompt '%s'" % [" ".join(words.slice(2)), Threat.ng, str(session.get("_vault_beaten")),
						Threat.player_mult(thr, 1), Threat.player_mult(thr, 2), Threat.loot_level(20), Threat.loot_level(70), Threat.ng_luck(), String(session.call("_prompt"))])
		"gate":  # sea step 13a: !gate move <x> <z> (host: the ship we are aboard to that sea spot, we on her deck) | wait <s> | status <note>
			var sea_g: Node = session.call("sea")
			var fl_g: Node = sea_g.get("ships") if sea_g != null else null
			var ship_g: Node3D = fl_g.call("ship_aboard") if fl_g != null else null
			if ship_g == null and fl_g != null and not (fl_g.get("ships") as Array).is_empty():
				ship_g = (fl_g.get("ships") as Array)[0]
			if fl_g == null or ship_g == null:
				_lines.append("GATE: no ship")
			elif words.size() > 3 and words[1] == "move":
				var st_g: Dictionary = ship_g.get("state")
				st_g["x"] = float(words[2])
				st_g["z"] = float(words[3])
				st_g["speed"] = 0.0
				await get_tree().create_timer(0.6, true, false, true).timeout
				player.call("teleport", ship_g.call("deck_spot", [0.0, -1.0], 0.4), float(st_g["yaw"]))
			elif words.size() > 2 and words[1] == "wait":
				await get_tree().create_timer(float(words[2]), true, false, true).timeout
			elif words.size() > 2 and words[1] == "part":  # "!gate part <id>": (host / alone, sea step 13g two-copy test) that gate part fitted to the ship at once (the real way: the shipyard)
				var parts_g: Array = ship_g.get("state").get("parts", [])
				if not parts_g.has(words[2]):
					parts_g.append(words[2])
				ship_g.get("state")["parts"] = parts_g
			else:
				var st_s: Dictionary = ship_g.get("state")
				var dg: Dictionary = (fl_g.get("gates") as RefCounted).call("danger", float(st_s["x"]), float(st_s["z"]), st_s.get("parts", []))
				_lines.append("GATE %s: ship %s at %.0f %.0f in %s, parts %s, hazard %.2f back %s, hull %.0f / %.0f, fog x%.2f, aboard %s" % [" ".join(words.slice(1)), String(ship_g.get("spec")["name"]), float(st_s["x"]), float(st_s["z"]), String(dg["region"]), str(st_s.get("parts", [])), float(dg["s"]), str((dg["back"] as Vector2).snapped(Vector2(0.01, 0.01))),
					float(st_s["hull"]), float(st_s["hull_max"]), float((sea_g.get("look") as RefCounted).get("gate_fog")), str(fl_g.call("ship_aboard") == ship_g)])
		"party":  # sea step 12d: !party send rally|banner|hearth|bloom (test values) | prompt (what [F] says here) | status <note>
			var np: Node = get_tree().get_first_node_in_group("net_party")
			var vals := {"rally": [Vector3(10, 25, 2), Vector3.ZERO], "banner": [Vector3(10, 20, 15), Vector3(8, 0, 0)], "hearth": [Vector3(30, 0, 0), Vector3.ZERO], "bloom": [Vector3(4, 10, 5), Vector3.ZERO]}
			if words.size() > 2 and words[1] == "send" and vals.has(words[2]):
				player.call("tell_party", words[2], player.global_position, vals[words[2]][0], vals[words[2]][1])
			elif words.size() > 1 and words[1] == "prompt":
				_lines.append("PARTY prompt: '%s'" % String(session.call("_prompt")))
			else:
				var hp_p: RefCounted = player.get("health")
				_lines.append("PARTY %s: sent %d, heard %d, applied %s | health %.0f / %.0f, rally %.1f s left (+%.0f%%), banner damage x%.2f" % [" ".join(words.slice(1)), int(np.get("sent")) if np != null else -1, int(np.get("heard")) if np != null else -1, str(np.get("applied")) if np != null else "{}",
					float(hp_p.get("hp")), float(hp_p.get("max_hp")), maxf(float(player.get("_rally_until")) - Time.get_ticks_msec() / 1000.0, 0.0), float(player.get("_rally_dmg")), float((player.get("self_fx") as RefCounted).call("damage_mult", Time.get_ticks_msec() / 1000.0, bool(player.call("_near_banner"))))])
		"gunfire":  # sea step 12b: !gunfire <note> = bursts sent / heard here and what the copies showed; !gunfire wait <n> [s] = wait until n shots of others were shown
			var nf: Node = get_tree().get_first_node_in_group("net_fire")
			if nf == null:
				_lines.append("GUNFIRE: no net")
			elif words.size() > 2 and words[1] == "wait":
				var began_f := Time.get_ticks_msec()
				while int((nf.get("copies") as Node).get("shown")) + int((nf.get("copies") as Node).get("slow_shown")) < int(words[2]) and Time.get_ticks_msec() - began_f < (int(words[3]) if words.size() > 3 else 40) * 1000:
					await get_tree().create_timer(0.25, true, false, true).timeout
			else:
				_lines.append("GUNFIRE %s: sent %d, heard %d, %s" % [" ".join(words.slice(1)), int(nf.get("sent")), int(nf.get("heard")), String((nf.get("copies") as Node).call("status"))])
		"squad":  # fantasy world: every creature's order, how far it is and where it stands round the player (0 = dead ahead, 180 = behind)
			var command: Node = session.call("fantasy").get("squads")
			var ahead: Vector3 = player.call("view_forward")
			var told := PackedStringArray()
			for enemy: Variant in session.call("director").call("enemy_list"):
				if is_instance_valid(enemy):
					var off: Vector3 = (enemy as Node3D).global_position - player.global_position
					told.append("%s [%s]%s %.0f m at %.0f deg" % [String((enemy as Node).get("enemy_id")), String(command.call("order_of", enemy)), " winding up" if float((enemy as Node).get("_strike_at")) > 0.0 else "", Vector2(off.x, off.z).length(), absf(rad_to_deg(Vector2(ahead.x, ahead.z).angle_to(Vector2(off.x, off.z))))])
			_lines.append("squad %s: %s" % [" ".join(words.slice(1)), "; ".join(told)])
		"marks":  # fantasy world: what lies on the ground, for the log
			var lying: Node = session.call("fantasy").get("marks")
			_lines.append("marks %s: spikes=%d fire=%d water=%d widest water %.1f m" % [" ".join(words.slice(1)), int(lying.call("count_of", "spikes")), int(lying.call("count_of", "fire")), int(lying.call("count_of", "water")), float(lying.call("widest", "water"))])
		"face":  # turn to the nearest creature
			var nearest: Node3D = null
			for enemy: Variant in session.call("director").call("enemy_list"):
				if is_instance_valid(enemy) and (nearest == null or (enemy as Node3D).global_position.distance_to(player.global_position) < nearest.global_position.distance_to(player.global_position)):
					nearest = enemy
			if nearest != null and words.size() > 1 and words[1] == "away":  # "!face away" turns our back on it
				player.call("look_at_point", player.global_position * 2.0 - nearest.global_position + Vector3(0, 1.6, 0))
			elif nearest != null and words.size() > 1 and words[1] == "head" and nearest.has_method("head_point"):  # "!face head" aims at its head (bug update: the head piece where it is)
				player.call("look_at_point", nearest.call("head_point"))
				_lines.append("FACE head of %s %.1f m away" % [String(nearest.get("enemy_id")), nearest.global_position.distance_to(player.global_position)])
			elif nearest != null:  # (chest height)
				player.call("look_at_point", nearest.global_position + Vector3(0, float(nearest.call("head_height")) * (0.93 if words.size() > 1 and words[1] == "head" else 0.55), 0))
		"fight":  # fantasy world: health, mana, ward and the creatures around, for the log
			var hub: Node = session.call("fantasy")
			if not _counting:  # from the first !fight on: how many blows the ward stopped, and how many it threw back
				_counting = true
				hub.get("combat").connect("warded", func(perfect: bool) -> void:
					_wards[1 if perfect else 0] += 1)
			var left := PackedStringArray()
			for enemy: Variant in session.call("director").call("enemy_list"):
				if is_instance_valid(enemy):
					left.append("%s %d (%.0f m)" % [String((enemy as Node).get("enemy_id")), int((enemy as Node).get("health").hp), (enemy as Node3D).global_position.distance_to(player.global_position)])
			_lines.append("fight %s: health=%d mana=%d warding=%s dodge_ready=%.2f blocked=%d thrown_back=%d creatures=[%s]" % [" ".join(words.slice(1)), int(player.get("health").hp), int(hub.get("mana")), str(hub.get("combat").get("warding")), float(hub.get("combat").call("dodge_ready")), _wards[0], _wards[1], ", ".join(left)])
		"state":  # fantasy world: what the player has, for the log
			var land: Node = session.call("fantasy")
			_lines.append("bag=%s levels=%s active=%s done=%s mana=%d slots=%d" % [str(land.get("bag").items), str(land.get("skills").levels()), str(land.get("quests").active), str(land.get("quests").done), int(land.get("mana")), int(land.call("slots"))])


# Lets the game run for a while, then measures 30 frames and saves a picture.
func _stage(renderer: String, stage: String, seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout
	var started := Time.get_ticks_usec()
	var last := started
	var worst := 0.0  # the longest single frame: tells a hitch from a steadily slow view
	for i in 30:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		worst = maxf(worst, float(now - last) / 1000.0)
		last = now
	var ms := float(Time.get_ticks_usec() - started) / 30000.0
	get_viewport().get_texture().get_image().save_jpg(OUT + "boot_%s_%s.jpg" % [renderer, stage], 0.9)
	_lines.append("%s frame_ms=%.2f worst_frame_ms=%.1f draws=%d tris=%d video_mb=%.0f" % [stage, ms, worst,
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])


func _tap(action: String, down: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = down
	Input.parse_input_event(event)


func _count_kinds(node: Node, into: Dictionary) -> void:
	into[node.get_class()] = int(into.get(node.get_class(), 0)) + 1
	for child in node.get_children():
		_count_kinds(child, into)


func _find_player(node: Node) -> Node:
	return _find_with(node, "set_third_person")


func _find_with(node: Node, method: String) -> Node:
	if node.has_method(method):
		return node
	for child in node.get_children():
		var found := _find_with(child, method)
		if found != null:
			return found
	return null


# Triangles a node and its visible children draw (meshes and multimeshes; dev numbers only).
func _tris_under(node: Node) -> int:
	if node is Node3D and not (node as Node3D).visible:
		return 0
	var n := 0
	var mesh: Mesh = null
	var copies := 1
	if node is MeshInstance3D:
		mesh = (node as MeshInstance3D).mesh
	elif node is MultiMeshInstance3D and (node as MultiMeshInstance3D).multimesh != null:
		mesh = (node as MultiMeshInstance3D).multimesh.mesh
		copies = (node as MultiMeshInstance3D).multimesh.visible_instance_count if (node as MultiMeshInstance3D).multimesh.visible_instance_count >= 0 else (node as MultiMeshInstance3D).multimesh.instance_count
	if mesh != null:
		for s in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(s)
			var idx: Variant = arrays[Mesh.ARRAY_INDEX]
			n += floori(float((idx as PackedInt32Array).size() if idx != null else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3.0) * copies
	for child: Node in node.get_children():
		n += _tris_under(child)
	return n


# The first live ball on this machine that is a copy of somebody else's (game/beach_balls.gd), or -1.
func _copy_ball(pool: Node) -> int:
	for k in (pool.get("_life") as PackedFloat32Array).size():
		if (pool.get("_life") as PackedFloat32Array)[k] > 0.0 and (pool.get("_owner") as PackedInt32Array)[k] != 0:
			return k
	return -1


# A dev fire for "!gasfire": answers fire_near like a fire pit (group "fire_sources").
class _DevFire extends Node:
	var at := Vector3.ZERO

	func fire_near(point: Vector3, reach: float) -> bool:
		return point.distance_to(at) <= 0.5 + reach


# (D4a stuck sweep) What a ray from the chest straight ahead hits within 1.5 m: the collider's path, or "nothing".
func _what_ahead(body: Node3D) -> String:
	var from := body.global_position + Vector3(0, 1.0, 0)
	var ahead := -body.global_basis.z
	ahead.y = 0.0
	var q := PhysicsRayQueryParameters3D.create(from, from + ahead.normalized() * 1.5)
	q.exclude = [(body as CollisionObject3D).get_rid()]
	var hit := body.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		var low := PhysicsRayQueryParameters3D.create(body.global_position + Vector3(0, 0.25, 0), body.global_position + Vector3(0, 0.25, 0) + ahead.normalized() * 1.5)
		low.exclude = q.exclude
		hit = body.get_world_3d().direct_space_state.intersect_ray(low)
		if hit.is_empty():
			return "nothing"
	var c: Node = hit["collider"]
	return "%s (%s)" % [str(c.get_path()).get_slice("/", -1), str(c.get_parent().name) if c.get_parent() != null else ""]


# (polish1 D4b) What a 0.6 m ball round the body's middle touches: "Node (parent) at x z" each, for stall lines.
# Is there something solid within 0.45 m of a world spot (the player's own body left out)?
func _solid_at(body: Node3D, at: Vector3) -> bool:
	var ball := PhysicsShapeQueryParameters3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.45
	ball.shape = sphere
	ball.transform = Transform3D(Basis(), at)
	ball.exclude = [(body as CollisionObject3D).get_rid()]
	return not body.get_world_3d().direct_space_state.intersect_shape(ball, 1).is_empty()


func _touching(body: Node3D) -> String:
	var ball := PhysicsShapeQueryParameters3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.6
	ball.shape = sphere
	ball.transform = Transform3D(Basis(), body.global_position + Vector3(0, 0.9, 0))
	ball.exclude = [(body as CollisionObject3D).get_rid()]
	var found := PackedStringArray()
	for t: Dictionary in body.get_world_3d().direct_space_state.intersect_shape(ball, 6):
		var c: Node = t["collider"]
		var at := (c as Node3D).global_position if c is Node3D else Vector3.ZERO
		if c is CollisionObject3D:  # a body of many shapes (the island's rocks): where that one shape is
			var owner_n := (c as CollisionObject3D).shape_owner_get_owner((c as CollisionObject3D).shape_find_owner(int(t["shape"])))
			if owner_n is CollisionShape3D:
				var sh3: Shape3D = (owner_n as CollisionShape3D).shape
				if sh3 is ConvexPolygonShape3D and (sh3 as ConvexPolygonShape3D).points.size() > 0:
					var sum := Vector3.ZERO
					for q3: Vector3 in (sh3 as ConvexPolygonShape3D).points:
						sum += q3
					at = (owner_n as Node3D).global_transform * (sum / float((sh3 as ConvexPolygonShape3D).points.size()))
				else:
					at = (owner_n as Node3D).global_position
		found.append("%s (%s) at %.1f %.1f" % [c.name, str(c.get_parent().name) if c.get_parent() != null else "", at.x - 500.0, at.z])
	return ", ".join(found) if not found.is_empty() else "nothing"


# (low-end pass) Mesh surfaces drawn under a node that are visible in the tree (MultiMesh = one per surface).
func _surfaces(node: Node) -> int:
	if node is Node3D and not (node as Node3D).visible:
		return 0
	var n := 0
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		n += (node as MeshInstance3D).mesh.get_surface_count()
	elif node is MultiMeshInstance3D and (node as MultiMeshInstance3D).multimesh != null and (node as MultiMeshInstance3D).multimesh.mesh != null and (node as MultiMeshInstance3D).multimesh.visible_instance_count != 0:
		n += (node as MultiMeshInstance3D).multimesh.mesh.get_surface_count()
	for kid: Node in node.get_children():
		n += _surfaces(kid)
	return n


# (polish1 looks) As _surfaces, counting only meshes whose middle is within `reach` of `eye` (what the camera can draw).
func _surfaces_near(node: Node, eye: Vector3, reach: float) -> int:
	if node is Node3D and not (node as Node3D).visible:
		return 0
	var n := 0
	if node is GeometryInstance3D and (node as Node3D).global_position.distance_to(eye) < reach + 50.0:
		if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
			n += (node as MeshInstance3D).mesh.get_surface_count()
		elif node is MultiMeshInstance3D and (node as MultiMeshInstance3D).multimesh != null and (node as MultiMeshInstance3D).multimesh.mesh != null and (node as MultiMeshInstance3D).multimesh.visible_instance_count != 0:
			n += (node as MultiMeshInstance3D).multimesh.mesh.get_surface_count()
	for kid: Node in node.get_children():
		n += _surfaces_near(kid, eye, reach)
	return n


# (low-end pass) Nodes running _process / _physics_process under `node`, by script file name.
func _proc_count(node: Node, counts: Dictionary) -> void:
	if (node.is_processing() or node.is_physics_processing()) and node.can_process():  # a paused or disabled node does not run
		var key := (node.get_script() as Script).resource_path.get_file().get_basename() if node.get_script() != null else node.get_class()
		counts[key] = int(counts.get(key, 0)) + 1
	for kid: Node in node.get_children():
		_proc_count(kid, counts)


func _proc_set(node: Node, script_name: String, on: bool) -> int:
	var n := 0
	if node.get_script() != null and (node.get_script() as Script).resource_path.get_file().get_basename() == script_name:
		node.set_process(on)
		node.set_physics_process(on)
		n += 1
	for kid: Node in node.get_children():
		n += _proc_set(kid, script_name, on)
	return n
