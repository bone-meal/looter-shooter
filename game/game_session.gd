# Purpose: one play session: light, starting island, colosseum, local player, wave director, reward area (chest + door) after the arena is cleared, damage numbers, inventory screen and the HUD layers.
# Dependencies: game/pachinko_wall.gd, core/wallet.gd, data/casino.json, game/player.gd, game/island.gd, game/club_island.gd, game/crow_model.gd, game/reward_area.gd, game/damage_numbers.gd, game/inventory_screen.gd, core/loot_roll.gd, core/inventory_state.gd, game/input_setup.gd, game/colosseum.gd, game/wave_director.gd, game/player_hud.gd, game/enemy_bars.gd, game/debug_overlay.gd, game/scope_overlay.gd, core/settings_state.gd.
extends Node3D

const Player = preload("res://game/player.gd")
const Island = preload("res://game/island.gd")
const InputSetup = preload("res://game/input_setup.gd")
const RewardArea = preload("res://game/reward_area.gd")
const Explosives = preload("res://game/explosives.gd")
const ShotBolts = preload("res://game/shot_bolts.gd")
const SkillEffects = preload("res://game/skill_effects.gd")
const DamageNumbers = preload("res://game/damage_numbers.gd")
const InventoryScreen = preload("res://game/inventory_screen.gd")
const LootRoll = preload("res://core/loot_roll.gd")
const GunGen = preload("res://core/gun_gen.gd")
const ItemLevel = preload("res://core/item_level.gd")
const ArmourGen = preload("res://core/armour_gen.gd")
const ArmourStats = preload("res://core/armour_stats.gd")
const TierStyle = preload("res://game/tier_style.gd")
const GunStats = preload("res://core/gun_stats.gd")
const DropRules = preload("res://core/drop_rules.gd")
const LootField = preload("res://game/loot_field.gd")
const VENDOR_RANGE := 2.0
const DataStore = preload("res://core/data_store.gd")
const ClubIsland = preload("res://game/club_island.gd")
const CasinoRoom = preload("res://game/casino_room.gd")
const CrowModel = preload("res://game/crow_model.gd")
const Colosseum = preload("res://game/colosseum.gd")
const WaveDirector = preload("res://game/wave_director.gd")
const DebugOverlay = preload("res://game/debug_overlay.gd")
const ScopeOverlay = preload("res://game/scope_overlay.gd")
const LoadClock = preload("res://game/load_clock.gd")
const PlayerHud = preload("res://game/player_hud.gd")
const EnemyBars = preload("res://game/enemy_bars.gd")
const PaintingArt = preload("res://game/painting_art.gd")
const CrosshairStyle = preload("res://core/crosshair_style.gd")
const CrosshairView = preload("res://game/crosshair_view.gd")
const PhotoMode = preload("res://game/photo_mode.gd")
const StatBook = preload("res://core/stat_book.gd")
const AchievementReader = preload("res://core/achievement_reader.gd")
const CombatReport = preload("res://game/combat_report.gd")
const CourseRules = preload("res://core/course_rules.gd")
const BhopCourse = preload("res://game/bhop_course.gd")
const BhopStages = preload("res://core/bhop_stages.gd")
const SettingsState = preload("res://core/settings_state.gd")
const ProfileIO = preload("res://game/profile_io.gd")
const Lifeguard = preload("res://game/lifeguard.gd")
const ProgressState = preload("res://core/progress_state.gd")
const CardScreen = preload("res://game/card_screen.gd")
const CaseShelf = preload("res://core/case_shelf.gd")
const PackShop = preload("res://core/tcg/pack_shop.gd")
const CaseTab = preload("res://game/case_tab.gd")
const CaseOpening = preload("res://game/case_opening.gd")
const CamoLocker = preload("res://core/camo_locker.gd")
const CamoChallenges = preload("res://core/camo_challenges.gd")
const CamoIcons = preload("res://game/camo_icons.gd")
const CamoTab = preload("res://game/camo_tab.gd")
const SkinsMenu = preload("res://game/skins_menu.gd")
const KnifeTab = preload("res://game/knife_tab.gd")
const KnifeLocker = preload("res://core/knife_locker.gd")
const MaskTab = preload("res://game/mask_tab.gd")
const BossTrophyKeeper = preload("res://game/boss_trophy_keeper.gd")
const BossTrophyTab = preload("res://game/boss_trophy_tab.gd")
const MaskLocker = preload("res://core/mask_locker.gd")
const MaskModel = preload("res://game/mask_model.gd")
const KnifeSkin = preload("res://game/knife_skin.gd")
const ItemIcons = preload("res://game/item_icons.gd")
const NpcChatter = preload("res://game/npc_chatter.gd")
const RenderStyle = preload("res://game/render_style.gd")
const CustomizeMenu = preload("res://game/customize_menu.gd")
const Wallet = preload("res://core/wallet.gd")
const PachinkoWall = preload("res://game/pachinko_wall.gd")
const PrizeScreen = preload("res://game/prize_screen.gd")
const PrizeBook = preload("res://core/prize_book.gd")
const DartsGame = preload("res://game/darts_game.gd")
const PoolGame = preload("res://game/pool_game.gd")
const SlotMachine = preload("res://game/slot_machine.gd")
const SlotScreen = preload("res://game/slot_screen.gd")
const SlotMath = preload("res://core/slot_math.gd")
const CasinoGames = preload("res://game/casino_games.gd")
const CardTable = preload("res://game/tcg/card_table.gd")
const CardShop = preload("res://game/tcg/card_shop.gd")
const PlayerTable = preload("res://game/tcg/player_table.gd")
const TcgStats = preload("res://core/tcg/tcg_stats.gd")
const CardCollection = preload("res://core/tcg/collection.gd")
const CardDb = preload("res://core/tcg/card_db.gd")
const ChatBox = preload("res://game/chat_box.gd")
const ChatCommand = preload("res://core/chat_command.gd")
const AdminCommands = preload("res://game/admin_commands.gd")
const FantasyWorld = preload("res://game/fantasy_world.gd")
const CountryWorld = preload("res://core/country_world.gd")
const SeaWorld = preload("res://game/sea_world.gd")
const BossBar = preload("res://game/boss_bar.gd")
const Crossing = preload("res://game/crossing.gd")
const FogBank = preload("res://game/fog_bank.gd")
const Threat = preload("res://core/sea/threat_rules.gd")
const TradeScreen = preload("res://game/trade_screen.gd")
const InventoryState = preload("res://core/inventory_state.gd")
const ScoreCard = preload("res://core/score_card.gd")
const KnifeModels = preload("res://game/knife_models.gd")
const IslandRounds = preload("res://game/island_rounds.gd")
const IslandNav = preload("res://game/island_nav.gd")
const RiggedBody = preload("res://game/rigged_body.gd")  # (polish1 item 162) prefetch of the crowd models before a crow flight
const PachinkoSim = preload("res://core/pachinko_sim.gd")  # (polish1 item 168) the hot-streak rule
const AmmoCrate = preload("res://game/ammo_crate.gd")
const Treetops = preload("res://game/treetops.gd")
const TreetopRules = preload("res://core/treetop_rules.gd")
const PowerupRules = preload("res://core/powerup_rules.gd")
const Archipelago = preload("res://core/archipelago.gd")
const WallBuy = preload("res://game/wall_buy.gd")
const Shelters = preload("res://game/shelters.gd")
const PerkState = preload("res://core/perk_state.gd")
const NetRounds = preload("res://game/net_rounds.gd")
const PowerState = preload("res://core/power_state.gd")
const PerkMachine = preload("res://game/perk_machine.gd")
const PowerStation = preload("res://game/power_station.gd")
const MysteryBox = preload("res://core/mystery_box.gd")
const MysteryBoxNode = preload("res://game/mystery_box_node.gd")
const TrapState = preload("res://core/trap_state.gd")
const Traps = preload("res://game/traps.gd")
const IslandWeather = preload("res://game/island_weather.gd")
const BuildState = preload("res://core/build_state.gd")
const BuildSite = preload("res://game/build_site.gd")
const BoatRules = preload("res://core/boat_rules.gd")
const ColosseumRules = preload("res://core/colosseum_rules.gd")
const ColosseumBanners = preload("res://core/colosseum_banners.gd")
const ColosseumBoard = preload("res://game/colosseum_board.gd")
const CigaretteState = preload("res://core/cigarette_state.gd")
const QuestState = preload("res://core/quest_state.gd")
const ReforgeQuest = preload("res://core/reforge_quest.gd")
const ReforgeThings = preload("res://game/reforge_things.gd")
const ReforgeMachine = preload("res://game/reforge_machine.gd")
const QuestThings = preload("res://game/quest_things.gd")
const SongBook = preload("res://core/song_book.gd")
const SongFloats = preload("res://game/song_floats.gd")
const TrophyShelves = preload("res://core/trophy_shelves.gd")
const Jukebox = preload("res://game/jukebox.gd")
const MusicLibrary = preload("res://game/music_library.gd")
const TextBook = preload("res://core/text_book.gd")
const BoatAssembly = preload("res://game/boat_assembly.gd")
const Boat = preload("res://game/boat.gd")
const PowerupField = preload("res://game/powerup_field.gd")
const DroppedPack = preload("res://game/dropped_pack.gd")
const GameOverScreen = preload("res://game/game_over_screen.gd")
const BankState = preload("res://core/bank_state.gd")
const BankBox = preload("res://game/bank_box.gd")
const Scoreboard = preload("res://game/scoreboard.gd")
const HubRoom = preload("res://game/hub_room.gd")
const HubHud = preload("res://game/hub_hud.gd")
const InkBlackout = preload("res://game/ink_blackout.gd")

const HUD_REFRESH := 0.25
const ARENA_SPAWN := Vector3(0, 0.1, 10)
const JUKEBOX_AT := Vector3(-8.8, 0.0, 0.3)  # in the club, from its middle: by the left wall, between the bar and the front wall
const JUKEBOX_YAW := -PI * 0.5  # its front (-Z) toward the middle of the room
const PAINTING_RANGE := 4.5
const REWARD_RANGE := 3.0
const CROW_RANGE := 6.0
const DOWN_RED := Color(0.95, 0.22, 0.2)
const LIFEGUARD_RANGE := 3.2
const PACHINKO_RANGE := 2.8
const PACHINKO_HOLD_DELAY := 0.25
const PACHINKO_HOLD_EVERY := 0.07  # polish1 item 75: holding F fires faster (was 0.15 s)
const SLOT_RANGE := 2.0
const TRADE_RANGE := 4.0  # metres: look at a player this near and hold the interact key to ask for a trade
const TRADE_HOLD := 0.6  # seconds the key must be held
const CLUB_NEAR := 150.0  # metres from the club's middle within which its inside is built and runs (was 300: the boat at the islands' east edge came within 267 m and built the club under a loading picture)
const PACK_RANGE := 15.0  # gun trait Pack Hunter (game/gun_traits.gd)

signal look_changed(look: Dictionary)
signal table_event(op: String, args: Array)  # our blackjack table actions, sent to other players so they can watch
signal card_changed(progress: Dictionary)  # level, achievements or card edited: main.gd sends it to the other players

var settings: SettingsState  # set before add_child
var net: Node3D  # game/net_session.gd, set before add_child (idle when playing alone)
var loading: Control  # game/loading_screen.gd, set before add_child (may be null in test scenes)
var player_name := ""  # set before add_child when playing online (the lobby name)
var _save_key := ""  # which save file (the typed name)
var _profile_name := ""  # saved with the inventory (see game/profile_io.gd)
var run_note := ""  # why we went along with the last run or not (developer checks)
var no_save := false  # scripted developer runs (tools/dev_boot.gd) leave the save file alone

var _player: Player
var _director: WaveDirector
var _hud := Label.new()
var _overlay := DebugOverlay.new()
var _scope := ScopeOverlay.new()
var _player_hud := PlayerHud.new()
var _bars := EnemyBars.new()
var _cross := CrosshairView.new()  # the player's crosshair (Settings > Crosshair)
var _cross_styles := CrosshairStyle.new()
var _photo := PhotoMode.new()  # F10: free camera and pictures into the Pictures folder
var _stats := StatBook.new()  # everything this character has done (the Combat Report on the card; saved as "stats")
var _last_wave := 0  # the colosseum wave last seen (a higher one = the one before was cleared)
var _stat_from := Vector3.INF  # where the player stood last frame (distance travelled)
var _ach_wait := 2.0  # seconds to the next reading of the stat achievements
var _course := CourseRules.new()  # the hop course in the sky (data/course.json): clock, checkpoints, best time
var _course_root: Node3D  # built on the first trip there
var _course_door := Vector3.ZERO  # the arch on Home Sand
var _course_spot := Vector2.ZERO
var _on_course := false
var _server := {}  # (polish1 item 26) data/bhop_server.json: the hub and its 18 stages
var _hub_root: Node3D  # the server's hub, built on the first trip
var _stage := -1  # the stage being run (index into _server.stages), -1 = on the hub
var _hard_landing := INF  # (polish1 edgebugs) m/s: on an edgebug stage a landing faster than this sends you back
var _was_floor := true
var _last_bug := -10.0  # the player's edgebug time already called out
var _stage_roots := {}  # stage index -> its built Node3D (built when first entered)
var _bhop_best := {}  # stage id -> best time of this character (saved "bhop_best"; classic_1 is the old "course_best")
var _ocean: Node3D  # (polish1 item 25) the gun side's one sea, kept under the camera
var _course_fog := false  # the server's horizon haze is on
const COURSE_DOOR_REACH := 2.6
const MEND_SECONDS := 3.0  # (polish1 D4d) holding interact this long mends a rope a rope-cutter cut
var _hud_timer := 0.0
var _painting := Vector3.ZERO
var _painting_fantasy := Vector3.ZERO
var _in_fantasy := false
var _sea: Node3D  # game/sea_world.gd, built on the first trip (sea step 4)
var _town_mine_saved: Variant = null  # this player's own chest and garden picking times at the home port (sea step 7b)
var _tools_saved: Variant = null  # the sea tools this player owns (sea step 9b)
var _dungeons_saved: Variant = null  # the sea dungeons' puzzle states (the host's world, sea step 9)
var _town_saved: Variant = null  # the home port town's levels from the save (this player's own world), until the sea is built (sea step 7)
var _fleet_saved: Variant = null  # the sea's world fleet from the save (this player's own world), until the sea is built (sea step 5c)
var _salvage_saved: Variant = null  # the salvage logbook from the save, until the sea is built (sea step 5b)
var _chart_saved: Variant = null  # the sea chart from the save, until the sea is built (sea step 6)
var _in_sea := false
var _fantasy: FantasyWorld  # built the first time the player enters (or from the save)
var _fantasy_saved: Variant  # the fantasy part of the profile, until that world is built
var _border_busy := false  # (polish1 F1a) a border crossing is under way (the next country is being built)
var _country_card: Control = preload("res://game/country_card.gd").new()  # (polish1 F1a) the card over a border crossing
var _fantasy_exit := Vector3.ZERO
var _port_spot: Array = []  # the island's spot for the gallery's return painting: [world position, yaw] (sea step 7b-4)
var _port_paintings := {}  # "island" / "aurelind" -> world position of a return painting put up (once its painting is bought)
var _fantasy_dirty := false  # something changed in there: saved at most every 20 s
var _fantasy_saved_at := 0.0
var _hud_layer: CanvasLayer
var _in_arena := false
var _island_spawn := Vector3.ZERO
var _hub_room: HubRoom  # the safe hub every Start / Load lands in (diary/DECISIONS_HUB.md); null in test scenes without a net
var _hub_hud := HubHud.new()
var _ink := InkBlackout.new()  # the hub's travel effect
var _hub_dark := false  # the player stands in the hub: the sky's light is off, the hub's own candles light it
var _hub_tick := -1  # the last countdown second ticked
var _hub_painting := Vector3.INF
var _hub_wheat: Node3D  # (polish1 item 19) the hub's Aurelind painting: hidden until this character has been there
var _hub_course := Vector3.INF  # (polish1 item 19) the hub's hop-course painting
var _far_hidden: Array = []  # far world parts hidden while we stand in the hub
var _trophy_wait := 0.0  # seconds to the next look at whose trophies fill the cabinets
var _reward: RewardArea
var _customizer := CustomizeMenu.new()
var _progress := ProgressState.new(DataStore.load_json("res://data/progression.json"), DataStore.load_json("res://data/achievements.json"))  # level, stats, traits, achievements, card (saved in the profile)
var _card_screen := CardScreen.new()
var _cases := CaseShelf.new()  # (polish1 item 72) crates bought and not opened yet (saved "cases")
var _case_tab := CaseTab.new()  # the player card's Cases tab
var _camo_locker := CamoLocker.new(DataStore.load_json("res://data/camos.json"))  # (polish1 D5a) unboxed camos not used up yet (saved "camos")
var _camo_icons := CamoIcons.new()  # renders guns wearing their camo for icons
var _camo_chal := CamoChallenges.new(DataStore.load_json("res://data/camo_challenges.json"), _camo_locker.cfg)  # (polish1 D5a part 3) per-gun camo challenges
var _clean_kills := 0  # kills in a row without being hit (camo "streak" challenges)
var _last_gun_kill := -99.0  # when the gun in hand last killed (s, camo "multi" challenges)
var _camo_tab := CamoTab.new()  # the player card's Camos tab
var _knife_locker := KnifeLocker.new(KnifeSkin.rules())  # (polish1 D5b) owned skinned knives (saved "knives")
var _knife_tab := KnifeTab.new()  # the player card's Knives tab
var _mask_locker := MaskLocker.new(MaskModel.db())  # (polish1 D5c) owned masks + the worn one (saved "masks")
var _playtime_minute := -1  # (polish1 D5c) the minute of playtime last checked for playtime masks
var _mask_tab := MaskTab.new()  # the player card's Masks tab
var _trophies := BossTrophyKeeper.new()  # (polish1 E4) boss trophies owned + worn (saved "boss_trophies")
var _trophy_tab := BossTrophyTab.new()  # the player card's Trophies tab
var _force_knife := false  # (dev) the next crate gives a knife
var _skins_menu := SkinsMenu.new()  # (polish1 D5a part 3) a gun's skins menu (C on its card in the inventory)
var _skins_where := {}  # the gun the skins menu shows: {"holster": i} or {"slot": i}
var _opening := CaseOpening.new()  # the CS:GO-style opening screen
var _crates: Array = []  # data/gun_loot.json "vendor"
var _render_style := RenderStyle.new()
var _wallet := Wallet.new()  # casino coins (saved in the profile)
var _doubloons := Wallet.new()  # the sea's money (sea step 6; saved in the profile)
var _points_cfg: Dictionary = DataStore.load_json("res://data/points.json")
var _score := ScoreCard.new(_points_cfg)  # zombies-style points (saved in the profile) and this session's scoreboard row
var _scoreboard := Scoreboard.new()
var _inv_seen := -1  # (polish1 item 55) the inventory's `arrived` count when it was last opened (-1 = take it at start)
var _tab_down_at := -1.0  # (polish1 item 136) when a shared inventory / scoreboard key went down (-1 = not down)
const TAB_TAP_S := 0.22  # shorter than this is a tap (the scoreboard waits as long: game/scoreboard.gd HOLD_S)
var _knife_rolled := false  # this character has its knife type
var _rounds := IslandRounds.new()  # the island's endless rounds (run here when alone or hosting)
var _ammo_crates: Array = []  # (polish1 D4b) game/ammo_crate.gd, one per hold-out hut
var _treetops: Treetops  # (polish1 D4c) the treetop village: decks, ladders, rope bridges, lifts
var _mend_held := 0.0  # (polish1 D4d) seconds interact has been held at a cut rope
var _lift_ride: Dictionary = {}  # (polish1 D4c) while riding a lift: {"way", "up": bool, "t": 0..1}
var _island_nav := IslandNav.new()  # (polish1 D4a) the islands' navigation mesh: island enemies path round obstacles
var _first_look := false  # a new character is still in its first customize menu: the rounds wait
var _hurt_at := 0.0  # when the local player was last hurt (the island heals whoever is left alone for a while)
var _pack: DroppedPack  # our backpack lying where we went down on the islands (null = none); saved with the character
var _game_over := GameOverScreen.new()
var _best_round := 0  # the furthest this character ever got on the islands (saved)
var _bank_cfg: Dictionary = DataStore.load_json("res://data/bank.json")
var _bank := BankState.new(_bank_cfg)  # slots on the spawn island that are safe when we go down (saved)
var _bank_pos := Vector3.ZERO
var _run_kills := 0  # the score card's kills when this run began ...
var _run_earned := 0  # ... and the points earned since
var _down_until := 0.0  # online, lying down: when we bleed out
var _out := false  # online: bled out, waiting at the spawn for the next round
var _revive_target := 0  # online: the downed player we stand next to (0 = nobody)
var _revive_hold := 0.0  # ... and for how long we have held the key
var _land: Archipelago  # the islands: where they are, which debris is cleared (core/archipelago.gd)
var _debris: Array = []  # game/debris_pile.gd, one per bridge
var _perks: PerkState  # the perks our player carries (lost on going down)
var _perk_spots := {}  # perk id -> Vector2 (its machine, metres from the spawn island's middle)
var _perk_machines := {}  # perk id -> game/perk_machine.gd
var _island_resting := false  # (low-end pass) nobody in the party is on the island: its machines are paused (_island_rest)
var _island_check_in := 0.0
var _power: PowerState  # the switch: parts found, on or off (the whole party's)
var _power_cfg: Dictionary  # data/power.json
var _power_station := PowerStation.new()
var _part_spots: Array[Vector2] = []
var _bench_spot := Vector2.ZERO
var _box: MysteryBox  # the mystery box: where it stands, spinning, offering (the party's; the host decides)
var _box_node := MysteryBoxNode.new()
var _box_spots: Array[Vector2] = []
var _box_owner := 0  # who spun it (a peer id; 1 alone)
var _box_gun := {}  # the gun on offer
var _upgrade_cfg: Dictionary  # data/upgrade_machine.json
var _upgrade_spot := Vector2.ZERO
var _upgrade_y := 0.0  # (polish1 D4c) the Re-forge's floor height (0 = the ground; it stands on the offshore complex)
var _perk_y := {}  # (polish1 D4c) perk id -> floor height of its machine (only the ones up in the village / on the complex)
var _tops_rules: TreetopRules  # (polish1 D4c) the treetop village's rules, made with the land (its buys move things up)
var _upgrade_node := ReforgeMachine.new()  # (polish1 D4e) its own forge-press, woken by its quest
var _traps: TrapState
var _trap_cfg: Dictionary  # data/traps.json
var _trap_nodes := Traps.new()
var _weather := IslandWeather.new()  # fog, storm and red sky by round (data/island_weather.json)
var _crossing := Crossing.new()  # (sea step 11) the U-boat and the fog bank beyond Gull Rock once the island quest is done
var _crossed := false  # this player has crossed to the sea once (saved): the hub's sea painting works
var _vault_beaten := false  # the Vault (sea step 13) beaten in this player's world (saved): NEW GAME+ opens
var _cross_fog := 0.0  # seconds of the crossing's thick sea fog left
var _backdrop: MeshInstance3D = null  # the island painted behind us as we come out of the fog
var _backdrop_t := 0.0
var _home_bank: Node3D = null  # the home fog at region 1's south edge (sail back to the islands)
var _sea_painting := Vector3.INF  # the hub's sea painting
var _ng_lectern := Vector3.INF
var _ng_armed := 0.0  # a first [F] at the lectern arms NG+ for a few seconds; a second one begins it
var _builds: BuildState  # the shield and the boat: parts found, things built (data/buildables.json)
var _build_cfg: Dictionary
var _build_site := BuildSite.new()
var _build_parts: Array = []  # per thing: Array[Vector2], where its parts lie (metres from the land's middle)
var _build_benches: Array[Vector2] = []  # per thing: its bench
var _boat: BoatRules  # the buildable boat (data/boat.json): where it is, who sits in it
var _boat_node := Boat.new()
var _boat_building: Node3D = null  # (polish1 item 40) the skiff assembling itself at the slipway (game/boat_assembly.gd)
var _boat_thing := -1  # its number among the buildables
var _boat_start := Vector2.ZERO  # where it floats once built, and the way its bow points there
var _boat_start_yaw := 0.0
var _seat := -1  # our seat aboard (0 = the tiller), -1 = not aboard
var _helm_keys := Vector2.ZERO  # hosting: throttle (x) and rudder (y) of a client at the tiller
var _boat_tell := 0.0  # seconds to the next boat message (host: its state; client at the tiller: its keys)
var _boat_goal := Vector3.ZERO  # as a client: x, z and yaw the host last told, glided toward
var _ashore_until := 0.0  # as a client: until then the host's list may still name us in the seat we just left
var _trap_centres: Array[Vector2] = []
var _trap_levers: Array[Vector2] = []
var _trap_shown: Array[bool] = []
var _trap_tick := 0.0
var _wind_ready := 0.0  # (polish1) Second Wind's next burst may come from this time on
var _self_revive_at := -1.0  # alone with Second Wind: when we get back up (-1 = not lying)
var _quick_revives_used := 0  # (batch 2-3) alone: Quick Revive self-revives used this game (its machine goes after the last)
var _down_seen := {}  # (batch 2-3) peer -> state last told, so a call-out marks each change once
var _shelters := Shelters.new()  # the huts and their window boards
var _nail_at := 0.0  # as a client: when we may next ask the host to nail a board
var _last_isle := 0  # the island we last stood on (where the sea carries us back to)
var _powerups: PowerupRules  # the islands' power-ups: what an enemy leaves and which effects are running
var _power_field := PowerupField.new()  # ... and the ones lying around
var _power_id := 0  # the last one dropped here (alone or hosting)
var _blasting := false  # the nuke is killing: what dies of it leaves nothing
var _watched := 0  # online, out of the round: the teammate our camera follows (0 = nobody)
var _jackpot := 500.0  # the progressive slot pot shown (online: the LOBBY's pot, kept by the host; alone: ours, saved)
var _solo_jackpot := -1.0  # online as a client: our own saved pot, kept aside while the lobby's pot shows
var _casino_cfg: Dictionary
var _pachinko: PachinkoWall
var _pachinko_hold := 0.0
var _pachinko_held_s := 0.0  # (polish1 item 168) seconds the launch key has been held without letting go: the hot streak
var _pachinko_cfg: Dictionary  # data/pachinko.json (pocket kinds, fever, jackpot, prizes)
var _pachinko_pot := 200.0  # (polish1 item 75) this player's pachinko jackpot pot (saved in the profile)
var _prize_tickets := 0  # (polish1 item 75) pachinko prize tickets (saved in the profile)
var _prize_screen := PrizeScreen.new()
var _darts := DartsGame.new()  # (polish1 item 71) darts in the games room, set up with the club
var _pool := PoolGame.new()  # (polish1 item 71) 8-ball at the games room's tables
var _crate_sure_id := ""  # the Silver / Gold crate asked about ("Are you sure?"), bought by a second press in time
var _crate_sure_until := 0
var _field := LootField.new()  # gun drops lying in the world
var _drops_cfg: Dictionary  # data/drops.json
var _casino: Dictionary
var _coins_dirty := false
var _slot_data: Dictionary
var _slot_math: SlotMath
var _slot_screen := SlotScreen.new()
var _trade_screen := TradeScreen.new()  # online: the trade window (game/net_trade.gd tells it what to show)
var _trade_asker := ""  # somebody asked us to trade: their name ...
var _trade_ask_until := 0.0  # ... until this _time
var _trade_hold := 0.0  # how long the interact key has been held on a player
var _slot_machines: Array = []
var _slot_machine: SlotMachine
var _slot_pending: Dictionary = {}
var _games := CasinoGames.new()
var _tcg := CardTable.new()  # the card game table on the club beach (built with the club)
var _cards := CardCollection.new()  # the card game collection (saved in extra "tcg")
var _shop := CardShop.new()  # the card vending machine in the casino (built with the club)
var _tcg_mats: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/tcg/mats.json"))  # for the card game's achievement readings
var _ptables := PlayerTable.new()  # the card tables where players play each other online: the hub's two, then the club's three
var _colosseum: ColosseumRules  # tickets, tougher waves, the loot by wave (data/colosseum.json)
var _banners: ColosseumBanners  # the two rotating banner tickets on the board (data/colosseum_banners.json)
var _run_banner := {}  # the banner of this run ({} = a plain ticket): its boosts change the drops
var _board := ColosseumBoard.new()  # the ticket board at the painting
var _run_ticket := 0  # the ticket of the colosseum run we are in
var _run_mods := PackedStringArray()  # and its modifiers
var _quest := QuestState.new()  # the islands' main quest (data/zombies/quest.json + writing/quest.txt)
var _quest_things := QuestThings.new()
var _quest_text_problems := PackedStringArray()  # shown once the HUD exists
var _quest_spots := {}  # step id -> Vector2 on the land's map (use, kills and boss steps)
var _reforge := ReforgeQuest.new(DataStore.load_json("res://data/reforge_quest.json"))  # (polish1 D4e) the Re-forge's own quest
var _reforge_things := ReforgeThings.new()
var _reforge_spots := {}  # piece id -> Vector2 on the land's map
var _lens_spots: Array[Vector2] = []
var _crank_held := 0.0  # seconds our player has held the foghorn's crank
var _lamp_spots: Array[Vector3] = []  # the shoot step's lamps, world positions (their tops)
var _lamp_feet: Array[Vector2] = []  # (polish1 D4f) where their posts stand
var _quest_heights := {}  # (polish1 D4f) step id -> metres up (a use step on a deck or at the Re-forge)
var _songs := SongBook.new()  # the hidden songs (data/zombies/songs.json)
var _song_floats := SongFloats.new()
var _song_spots: Array = []  # [secret][thing] -> world position
var music_box: Node  # game/music_box.gd (made by game/main.gd, set before add_child): the jukebox, hidden songs
var music_menu: Control  # game/music_menu.gd (main's): the jukebox window
var _jukebox_open := false  # we opened music_menu from a jukebox (controls come back when it closes)
var _jukebox: Node3D  # in the club, made with its inside
var _smoke := CigaretteState.new()  # the burn of the cigarette being smoked (data/cigarette.json)
var _run_fx := {}  # what those modifiers change (core/colosseum_rules.gd `effects`), {} outside a run
var _fuse_wave := 0  # Short Fuse: the wave whose clock runs, the seconds it has left, and whether its late pack came
var _fuse_left := 0.0
var _fuse_late := false
var _still := 0.0  # Toxic Sand: seconds we have stood still
var _ring: MultiMeshInstance3D  # Closing Ring: its flames (made on the first run that has it)
var _ring_radius := 0.0
var _ring_tick := 0.0
var _torch: SpotLight3D  # Blackout: the light on our head
var _numbers := DamageNumbers.new()
var _explosives := Explosives.new()
var _bolts := ShotBolts.new()  # harpoons, flares and crossbow bolts (game/shot_bolts.gd)
var _sounds: Node3D = preload("res://game/fantasy_sounds.gd").new()  # guns, explosions and enemy attacks (data/sounds.json)
var _skill_fx := SkillEffects.new()
var _inventory_screen := InventoryScreen.new()
var _rng := RandomNumberGenerator.new()
var _loot_tables: Dictionary
var _crow_a: Node3D  # home-island crow (feed it worms to fly to the club island)
var _crow_b: Node3D  # club-island crow (flies you home for free)
var _ride_crow: Node3D  # the crow that actually flies
var _gun_side: Array[Node] = []  # the colosseum, the island, the club's shell, the crows and the lifeguard (see _rest_worlds)
var _club_parts: Array[Node] = []  # the club's inside and the casino, built on the first trip there (_build_club)
var _custom_layer: CanvasLayer  # the overlays' layer (the table games add theirs when the club is built)
var _fantasy_left_at := -1000.0  # _time when the player last left Aurelind: it sleeps a little later, once its sounds have faded
var _rest_in := 0.0  # seconds until _rest_worlds looks again
const SEA_SIDE_X := -10000.0  # scene x below this is the sea (its anchor lies at x -20000, data/sea/world.json)
var _crow_cfg: Dictionary
var _club_spawn := Vector3.ZERO
var _crow_a_pos := Vector3.ZERO
var _crow_b_pos := Vector3.ZERO
var _fed := 0
var _eat_time := 0.0  # seconds left of the eating animation
var _time := 0.0
var _flight_t := -1.0  # seconds into a flight (-1 = not flying)
var _flight_from := Vector3.ZERO
var _flight_to := Vector3.ZERO
var _flight_dest := Vector3.ZERO
var _flight_src: Node3D  # the perched crow hidden during the flight
var _flight_prev_view := false
var _flight_phase := ""  # (polish1 item 70) "rise", "cruise", "land" while carrying; "leave" = the crow flies off empty
var _flight_phase_t := 0.0
var _flight_up := 3.0  # (polish1 item 162) how high it rises on the spot: over everything round its perch ...
var _flight_high := 30.0  # ... the cruise's high points (world y), raised until the whole curve clears what lies under it ...
var _flight_step_ms: PackedFloat32Array = []  # (dev status) how long each piece of the club took to build during a rise
var _flight_down := 0.0  # ... and how far above the landing spot the cruise ends (it comes straight down from there)
var _flight_steps: Array[Callable] = []  # the club's inside still to build, a piece a frame during the rise
var _flight_cam: Camera3D  # the chase view during a flight (no clipping into the crow)
var _crow_a_land := Vector3.ZERO  # where a crow from the club lands on the home island (beside crow a, not onto it)
var _crow_b_land := Vector3.ZERO  # where the home crow lands at the club
var _lifeguard_pos := Vector3.ZERO
var _chat := ChatBox.new()
var _commands := AdminCommands.new()
var _chat_closed_at := -1.0  # engine time the chat input last closed (the same Enter must not reopen it)


func _ready() -> void:
	add_to_group("game_session")  # chase guns that pay chips (Wanted Poster, Golden Goose) find the wallet here
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	LoadClock.mark("session created")
	_build_environment()
	_smoke.setup(DataStore.load_json("res://data/cigarette.json"))
	LoadClock.mark("sky and light")
	var first_gun_side := get_child_count()
	var gates := Colosseum.build(self)
	LoadClock.mark("colosseum")
	_land = Archipelago.new(DataStore.load_json("res://data/archipelago.json"))
	_perks = PerkState.new(DataStore.load_json("res://data/perks.json"))
	_tops_rules = TreetopRules.new(DataStore.load_json("res://data/treetops.json"), _land)
	var high_yaw := {}  # perk id -> yaw, for the machines up high
	for buy: Dictionary in _tops_rules.buys:  # (polish1 D4c part 3) the best buys high: wall buys join the land's list
		if buy["kind"] == "wall":
			_land.wall_buys.append({"gun": buy["gun"], "price": buy["price"], "island": int(_tops_rules.decks[int(buy["deck"])]["island"]), "at": buy["at"], "yaw": buy["yaw"], "y": buy["y"]})
	for id: String in _perks.ids():
		_perk_spots[id] = _land.on_island(String(_perks.cfg["perks"][id]["island"]), _perks.cfg["perks"][id]["at"])
		if _land.hut_perks.has(id):  # (polish1 D4b) this perk stands inside a hold-out hut
			_perk_spots[id] = _land.hut_perks[id]["at"]
		for buy: Dictionary in _tops_rules.buys:
			if buy["kind"] == "perk" and buy["perk"] == id:
				_perk_spots[id] = buy["at"]
				_perk_y[id] = buy["y"]
				high_yaw[id] = buy["yaw"]
		if not _perk_y.has(id):
			_land.keep_clear.append(_perk_spots[id])
	_power_cfg = DataStore.load_json("res://data/power.json")
	_power = PowerState.new(_power_cfg)
	for part: Dictionary in _power_cfg["parts"]:
		_part_spots.append(_land.on_island(String(part["island"]), part["at"]))
	_bench_spot = _land.on_island(String(_power_cfg["bench"]["island"]), _power_cfg["bench"]["at"])
	_land.keep_clear.append_array(_part_spots)
	_land.keep_clear.append(_bench_spot)
	_course.setup(DataStore.load_json("res://data/course.json"))
	_course_spot = _land.on_island(String(_course.cfg["door"]["island"]), _course.cfg["door"]["at"])
	_course_door = _flat(_course_spot)
	_land.keep_clear.append(_course_spot)
	_build_cfg = DataStore.load_json("res://data/buildables.json")
	_builds = BuildState.new(_build_cfg)
	for thing: Dictionary in _build_cfg["things"]:
		var lying: Array[Vector2] = []
		for part: Dictionary in thing["parts"]:
			lying.append(_land.on_island(String(part["island"]), part["at"]))
		_build_parts.append(lying)
		_build_benches.append(_land.on_island(String(thing["bench"]["island"]), thing["bench"]["at"]))
		_land.keep_clear.append_array(lying)
	_land.keep_clear.append_array(_build_benches)
	var boat_cfg: Dictionary = DataStore.load_json("res://data/boat.json")
	_boat = BoatRules.new(boat_cfg)
	_boat_thing = _builds.index_of("boat")
	_boat_start = _land.on_island(String(boat_cfg["start"]["island"]), boat_cfg["start"]["at"])
	_boat_start_yaw = _toward_middle(_boat_start)  # that turns -Z, the bow, away from the island
	_boat.place(_boat_start, _boat_start_yaw)
	_boat_node.setup(boat_cfg)
	_quest.setup(DataStore.load_json("res://data/zombies/quest.json"), TextBook.read_files(PackedStringArray(["res://data/zombies/writing/quest.txt"])))
	for entry: Dictionary in _quest.steps():
		if entry.has("deck"):  # (polish1 D4f) up on a treetop / offshore deck: plan metres, the deck's height
			_quest_spots[String(entry["id"])] = Vector2(float(entry["at"][0]), float(entry["at"][1]))
			_quest_heights[String(entry["id"])] = float(_tops_rules.decks[_tops_rules.deck_of(String(entry["deck"]))]["y"])
		elif entry.has("at"):
			_quest_spots[String(entry["id"])] = _land.on_island(String(entry["island"]), entry["at"])
			_land.keep_clear.append(_quest_spots[String(entry["id"])])
		for lamp: Dictionary in entry.get("spots", []):
			var foot := _land.on_island(String(lamp["island"]), lamp["at"])
			_land.keep_clear.append(foot)
			_lamp_feet.append(foot)
			_lamp_spots.append(_flat(foot) + Vector3(0, float(lamp["height"]), 0))
	for piece: Dictionary in _reforge.cfg["pieces"]:  # (polish1 D4e) the Re-forge quest's lighthouse, foghorn and tide wheel
		_reforge_spots[String(piece["id"])] = _land.on_island(String(piece["island"]), piece["at"])
		_land.keep_clear.append(_reforge_spots[String(piece["id"])])
	for lens: Dictionary in _reforge.cfg["lens_spots"]:
		_lens_spots.append(_land.on_island(String(lens["island"]), lens["at"]))
	_land.keep_clear.append_array(_lens_spots)
	_reforge.reset(_rng.randi())
	var song_cfg: Dictionary = DataStore.load_json("res://data/zombies/songs.json")
	_songs.setup(song_cfg)
	for secret: Dictionary in song_cfg["secrets"]:
		var row: Array = []
		for thing: Dictionary in secret["things"]:
			var foot := _land.on_island(String(thing["island"]), thing["at"])
			_land.keep_clear.append(foot)
			row.append(_flat(foot) + Vector3(0, 0.12, 0))
		_song_spots.append(row)
	_songs.set_files(PackedStringArray(MusicLibrary.scan().map(func(s: Dictionary) -> String: return String(s["file"]))))  # song n = the n-th file of our Music folder
	var box_cfg: Dictionary = DataStore.load_json("res://data/mystery_box.json")
	_box = MysteryBox.new(box_cfg, _rng)
	for place: Dictionary in box_cfg["spots"]:
		_box_spots.append(_land.on_island(String(place["island"]), place["at"]))
	_land.keep_clear.append_array(_box_spots)
	_upgrade_cfg = DataStore.load_json("res://data/upgrade_machine.json")
	_upgrade_spot = _land.on_island(String(_upgrade_cfg["island"]), _upgrade_cfg["at"])
	var upgrade_yaw := INF
	for buy: Dictionary in _tops_rules.buys:
		if buy["kind"] == "reforge":
			_upgrade_spot = buy["at"]
			_upgrade_y = buy["y"]
			upgrade_yaw = buy["yaw"]
	if _upgrade_y == 0.0:
		_land.keep_clear.append(_upgrade_spot)
	for entry: Dictionary in _quest.steps():  # (polish1 D4f) a step at the Re-forge
		if bool(entry.get("forge", false)):
			_quest_spots[String(entry["id"])] = _upgrade_spot
			_quest_heights[String(entry["id"])] = _upgrade_y
	_trap_cfg = DataStore.load_json("res://data/traps.json")
	_traps = TrapState.new(_trap_cfg["traps"])
	for trap: Dictionary in _trap_cfg["traps"]:
		if String(trap["kind"]) == "fire":
			var pit := _land.on_island(String(trap["island"]), trap["at"])
			var inland: Vector2 = ((_land.islands[_land.island_near(pit.x, pit.y)]["at"] as Vector2) - pit).normalized()
			_trap_centres.append(pit)
			_trap_levers.append(pit + inland * (float(trap["radius"]) + 1.5))
			_land.keep_clear.append(pit)
		else:  # a coil on a hut: its lever stands inside, beside the door
			var hut: Dictionary = _land.shelters[int(trap["hut"])]
			var yaw := float(hut["yaw"])
			_trap_centres.append(hut["at"])
			_trap_levers.append((hut["at"] as Vector2) + Vector2(2.3 * cos(yaw) + 1.9 * sin(yaw), -2.3 * sin(yaw) + 1.9 * cos(yaw)))
	var island := Island.build(self, _land)
	_debris = island["debris"]
	BhopCourse.build_door(self, _course_door, _toward_middle(_course_spot))
	for id: String in _perk_spots:
		var machine := PerkMachine.new()
		machine.perk_id = id
		machine.title = _perks.name_of(id)
		machine.price = _perks.price(id)
		machine.tint = _perks.color_of(id)
		machine.position = _flat(_perk_spots[id]) + Vector3(0, float(_perk_y.get(id, 0.0)), 0)
		machine.rotation.y = float(_land.hut_perks[id]["yaw"]) if _land.hut_perks.has(id) else (float(high_yaw[id]) if high_yaw.has(id) else _toward_middle(_perk_spots[id]))
		add_child(machine)
		_perk_machines[id] = machine
	var parts: Array[Vector3] = []
	for spot: Vector2 in _part_spots:
		parts.append(_flat(spot))
	_power_station.setup(parts, _flat(_bench_spot), _toward_middle(_bench_spot))
	add_child(_power_station)
	_show_power()
	var sites: Array = []
	for thing in _builds.ids.size():
		var spots: Array[Vector3] = []
		for spot: Vector2 in _build_parts[thing]:
			spots.append(_flat(spot))
		sites.append({"id": _builds.ids[thing], "parts": spots, "bench": _flat(_build_benches[thing]), "yaw": _toward_middle(_build_benches[thing])})
	_build_site.setup(sites)
	add_child(_build_site)
	var lamp_places: Array = []  # (polish1 D4f) the things are models now, each turned to its island's middle
	for foot: Vector2 in _lamp_feet:
		lamp_places.append({"at": _flat(foot) + Vector3(0, _land.height_at(foot.x, foot.y), 0), "yaw": _face_middle(foot)})
	var quest_places := {"lamps": lamp_places}
	for id: String in ["log", "jars", "bell"]:
		if _quest_spots.has(id):
			var here: Vector2 = _quest_spots[id]
			quest_places[id] = {"at": _flat(here) + Vector3(0, _land.height_at(here.x, here.y), 0), "yaw": _face_middle(here)}
	if _quest_spots.has("spyglass"):
		var glass: Vector2 = _quest_spots["spyglass"]
		var to: Vector2 = _land.islands[_land.index_of(String(_quest.steps()[_quest_step_of("spyglass")].get("look_at", "gull")))]["at"]
		quest_places["spyglass"] = {"at": _flat(glass) + Vector3(0, float(_quest_heights.get("spyglass", 0.0)), 0), "yaw": _face_middle(glass) + PI, "look": atan2((to - glass).x, (to - glass).y)}
	if _quest_spots.has("key"):
		quest_places["key"] = _flat(_upgrade_spot) + Vector3(0, _upgrade_y, 0) + Basis(Vector3.UP, upgrade_yaw if upgrade_yaw != INF else _toward_middle(_upgrade_spot)) * Vector3(0.0, 1.3, 1.74)
	_quest_things.setup(quest_places, _on_lamp_shot)
	add_child(_quest_things)
	var reforge_places: Array = []
	for piece: Dictionary in _reforge.cfg["pieces"]:
		var id := String(piece["id"])
		var here: Vector2 = _reforge_spots[id]
		reforge_places.append({"id": id, "model": String(piece["model"]), "at": _flat(here) + Vector3(0, _land.height_at(here.x, here.y), 0), "yaw": _reforge_yaw(piece), "solid": float(piece["solid"])})  # (the foghorn crowns a hill)
	var lens_places: Array = []
	for spot: Vector2 in _lens_spots:
		lens_places.append(_flat(spot) + Vector3(0, _land.height_at(spot.x, spot.y), 0))
	_reforge_things.setup(reforge_places, lens_places)
	add_child(_reforge_things)
	_song_floats.setup(_song_spots, _on_float_shot)
	add_child(_song_floats)
	for problem: String in _quest.text_problems():  # the writers' file: say what it is missing
		push_warning(problem)
		_quest_text_problems.append(problem)
	add_child(_boat_node)
	_show_builds()
	add_child(_box_node)
	_box_node.stand(_flat(_box_spots[0]))
	_upgrade_node.title = "Re-forge"
	_upgrade_node.price = int(_upgrade_cfg["reroll"])
	_upgrade_node.tint = Color(0.75, 0.35, 0.95)
	_upgrade_node.position = _flat(_upgrade_spot) + Vector3(0, _upgrade_y, 0)
	_upgrade_node.rotation.y = upgrade_yaw if upgrade_yaw != INF else _toward_middle(_upgrade_spot)
	add_child(_upgrade_node)
	add_child(_trap_nodes)
	for i in _trap_centres.size():
		_trap_nodes.add(String(_trap_cfg["traps"][i]["kind"]), _flat(_trap_centres[i]), _flat(_trap_levers[i]), float(_trap_cfg["traps"][i]["radius"]))
		_trap_shown.append(false)
	_shelters.setup(_land.shelters, _land.cfg["windows"])
	_shelters.tore.connect(_on_board_torn)
	add_child(_shelters)
	_treetops = Treetops.new()
	_treetops.position = Island.CENTER
	_treetops.setup(DataStore.load_json("res://data/treetops.json"), _land, _tops_rules)
	add_child(_treetops)
	for crate: Dictionary in _land.ammo_crates:  # (polish1 D4b) one in every hold-out hut
		var c := AmmoCrate.new()
		c.price = int(crate["price"])
		c.position = _flat(crate["at"])
		c.rotation.y = float(crate["yaw"])
		add_child(c)
		_ammo_crates.append(c)
	for board: Dictionary in _land.wall_buys:
		var stand := WallBuy.new()
		stand.gun = String(board["gun"])
		stand.price = int(board["price"])
		stand.position = Island.CENTER + Vector3((board["at"] as Vector2).x, float(board.get("y", 0.0)), (board["at"] as Vector2).y)
		stand.rotation.y = float(board["yaw"])
		add_child(stand)
	LoadClock.mark("island")
	add_child(_crossing)
	_crossing.setup(Island.CENTER, _land.sea_level)
	_crossing.cross.connect(_on_cross)
	_painting = island["painting"]
	_painting_fantasy = island["painting_fantasy"]
	_port_spot = island["painting_port"]
	_island_spawn = island["spawn"]
	_loot_tables = DataStore.load_json("res://data/loot_tables.json")["tables"]
	_rng.randomize()
	if net != null:
		_hub_room = HubRoom.new()
		_hub_room.cfg = net.hub.cfg
		add_child(_hub_room)
		var hung: Array = _hub_room.painting_spot()
		_hub_painting = hung[0]
		_hub_wheat = Island.build_painting(self, _hub_painting, PaintingArt.wheat_texture(), float(hung[1]))  # (polish1 item 19) up once Aurelind was visited
		_hub_wheat.visible = _aurelind_seen()
		var cp: Array = net.hub.cfg.get("course_painting", [-24.6, 0.0, 90.0])  # (polish1 item 19) the hop course, there from the start
		_hub_course = _hub_room.position + Vector3(float(cp[0]), 0.0, float(cp[1]))
		Island.build_painting(self, _hub_course, PaintingArt.course_texture(), deg_to_rad(float(cp[2])))
		var ccfg: Dictionary = _crossing.cfg  # (sea step 11) the sea painting and the NEW GAME+ lectern
		_sea_painting = _hub_room.position + Vector3(float(ccfg["hub_painting"]["at"][0]), 0.0, float(ccfg["hub_painting"]["at"][1]))
		Island.build_painting(self, _sea_painting, PaintingArt.port_texture(), deg_to_rad(float(ccfg["hub_painting"]["yaw"])))
		_ng_lectern = _hub_room.position + Vector3(float(ccfg["ng_lectern"]["at"][0]), 0.0, float(ccfg["ng_lectern"]["at"][1]))
		_build_ng_lectern(_ng_lectern, deg_to_rad(float(ccfg["ng_lectern"]["yaw"])))
		LoadClock.mark("hub")
	ClubIsland.build_shell(self)  # only what is seen from afar; the inside and the casino wait for the first trip (_build_club)
	LoadClock.mark("club island shell")
	_club_spawn = ClubIsland.SPAWN
	_casino_cfg = DataStore.load_json("res://data/casino.json")
	_pachinko_cfg = DataStore.load_json("res://data/pachinko.json")
	_pachinko_pot = float(_pachinko_cfg["jackpot"]["seed"])
	_wallet = Wallet.new(int(_casino_cfg["starting_coins"]))
	_slot_data = DataStore.load_json("res://data/slots.json")
	_slot_math = SlotMath.new(_slot_data)
	_jackpot = _slot_math.jackpot_seed
	_crow_cfg = DataStore.load_json("res://data/crow.json")
	_crow_a_pos = _home_spot("crow_perch")  # (polish1 item 18) the crows stand on the shore, out of the middle
	_crow_a_land = _home_spot("crow_land")
	_crow_b_pos = ClubIsland.CENTER + Vector3(float(_crow_cfg["club_perch"][0]), 0.0, float(_crow_cfg["club_perch"][1]))
	_crow_b_land = ClubIsland.CENTER + Vector3(float(_crow_cfg["club_land"][0]), 0.0, float(_crow_cfg["club_land"][1]))
	_crow_a = _place_crow(_crow_a_pos, island["spawn"])
	_crow_b = _place_crow(_crow_b_pos, _club_spawn)
	_flight_cam = Camera3D.new()
	_flight_cam.far = 3000.0
	add_child(_flight_cam)
	var lifeguard := Lifeguard.new()
	_lifeguard_pos = _home_spot("lifeguard")  # (polish1 item 18) on the shore, fishing into the sea
	lifeguard.position = _lifeguard_pos
	add_child(lifeguard)
	lifeguard.look_at(_lifeguard_pos + (_lifeguard_pos - Island.CENTER) * Vector3(1.0, 0.0, 1.0), Vector3.UP)
	var bank_box := BankBox.new()
	_bank_pos = Island.CENTER + Vector3(float(_bank_cfg["place"][0]), 0.0, float(_bank_cfg["place"][1]))
	bank_box.position = _bank_pos
	add_child(bank_box)
	bank_box.look_at(Vector3(Island.CENTER.x, 0.0, Island.CENTER.z) + (bank_box.position - Island.CENTER) * 2.0, Vector3.UP)  # its slot faces the middle of the island
	for index in range(first_gun_side, get_child_count()):
		_gun_side.append(get_child(index))
	_ride_crow = CrowModel.build()
	_ride_crow.visible = false
	add_child(_ride_crow)
	add_child(_numbers)
	add_child(_explosives)
	add_child(_bolts)
	_sounds.set("folder", "res://assets/audio/game/")
	add_child(_sounds)
	_sounds.call("setup", DataStore.load_json("res://data/sounds.json"))
	_weather.setup(DataStore.load_json("res://data/island_weather.json"), _render_style, _sounds)
	add_child(_weather)
	_explosives.sounds = _sounds
	add_child(_skill_fx)
	LoadClock.mark("crows, lifeguard, effects")
	_build_hud()
	LoadClock.mark("hud")

	_player = Player.new()
	_player.settings = settings
	_player.position = island["spawn"]
	if _hub_room != null:  # every Start / Load lands in the hub (a joiner whose group already left goes on at once)
		_player.position = _hub_room.spawn(_hub_place())
	add_child(_player)
	LoadClock.mark("player (body, guns)")
	add_child(_photo)
	_photo.setup(_player, settings)
	_numbers.shown.connect(func(amount: float) -> void: _stats.add("damage_dealt", amount))
	_player.damaged.connect(_player_hud.flash)
	_player.died.connect(_on_player_died)
	_player.blocked.connect(_player_hud.notice.bind("Blocked!"))
	_player.damage_numbers = _numbers
	_numbers.crit_hit.connect(_player_hud.crit_mark)  # (polish1 item 52) the red X of a crit
	_player.explosives = _explosives
	_player.bolts = _bolts
	_bolts.ignore = _player.get_rid()
	_player.sounds = _sounds
	_player.skill_fx = _skill_fx
	_skill_fx.explosives = _explosives
	_skill_fx.numbers = _numbers
	_skill_fx.follow = _player
	_explosives.numbers = _numbers
	_explosives.ignore = _player.get_rid()
	_explosives.score = _score
	_player.score = _score
	_player.head_share = float(_points_cfg["headshot"]["head_share"])
	_player.head_mult = float(_points_cfg["headshot"]["damage_mult"])
	_player_hud.player = _player
	_player_hud.watch(_score)
	_scoreboard.card = _score
	_scoreboard.others = func() -> Array: return _player_hud.party
	_inventory_screen.inventory = _player.inventory
	_inventory_screen.items = _player.items
	_inventory_screen.gun_db = _player.gun_db
	_inventory_screen.changed.connect(_on_inventory_changed)
	_inventory_screen.dropped.connect(_on_gun_dropped)
	_inventory_screen.bank_upgrade.connect(_on_bank_upgrade)
	add_child(_inventory_screen_layer())
	_customizer.applied.connect(_on_look_applied)
	_customizer.cancelled.connect(_close_customizer)
	var custom_layer := CanvasLayer.new()
	_custom_layer = custom_layer
	custom_layer.layer = 6
	custom_layer.add_child(_customizer)
	_card_screen.progress = _progress
	_card_screen.report = _combat_report
	_card_screen.cards = _cards
	_card_screen.card_db = CardDb.from_files()
	_card_screen.stats = _stats
	_card_screen.changed.connect(_on_card_changed)
	_card_screen.closed.connect(_on_card_closed)
	custom_layer.add_child(_card_screen)
	_crates = DataStore.load_json("res://data/gun_loot.json")["vendor"]
	_case_tab.crates = _crates
	_case_tab.shelf = _cases
	_case_tab.gun_db = _player.gun_db
	_case_tab.open_requested.connect(_show_case)
	_card_screen.cases_tab = _case_tab
	add_child(_camo_icons)
	_camo_icons.gun_db = _player.gun_db
	_camo_tab.locker = _camo_locker
	_camo_tab.inventory = _player.inventory
	_camo_tab.gun_db = _player.gun_db
	_camo_tab.apply_requested.connect(_apply_camo)
	_knife_tab.locker = _knife_locker
	_knife_tab.gun_db = _player.gun_db
	_knife_tab.equip_requested.connect(_equip_knife)
	_card_screen.knives_tab = _knife_tab
	_mask_tab.locker = _mask_locker
	_mask_tab.wear_requested.connect(_wear_mask)
	_card_screen.masks_tab = _mask_tab
	_trophies.tab = _trophy_tab
	_trophies.player = _player
	_trophies.hud = _player_hud
	_trophies.chat = _chat
	_trophies.sounds = _sounds
	_trophies.who = func() -> String: return _profile_name
	_trophies.save = save_profile
	_trophies.look_out = func(look: Dictionary) -> void: look_changed.emit(look)
	_trophy_tab.locker = _trophies.locker
	var boss_names := {}  # read once from the fantasy data (with its writing files) the first time the tab needs one
	_trophy_tab.boss_name = func(id: String) -> String:
		if boss_names.is_empty():
			var all_foes: Dictionary = (load("res://core/fantasy_data.gd") as GDScript).call("load_all")["enemies"]["enemies"]
			for foe: String in all_foes:
				boss_names[foe] = String(all_foes[foe].get("name", foe))
		return String(boss_names.get(id, id))
	_trophy_tab.wear_requested.connect(_trophies.toggle)
	_card_screen.trophies_tab = _trophy_tab
	_skins_menu.chal = _camo_chal
	_skins_menu.watch = _inventory_screen
	_skins_menu.locker = _camo_locker
	_skins_menu.gun_db = _player.gun_db
	_skins_menu.apply_challenge.connect(_skins_apply_challenge)
	_skins_menu.apply_locker.connect(func(index: int) -> void: _apply_camo(index, _skins_where); _skins_menu.refresh())
	_skins_menu.remove_camo.connect(_skins_remove)
	_skins_menu.closed.connect(func() -> void: _inventory_screen.covered = false)
	_inventory_screen.skins_requested.connect(_open_skins)
	_card_screen.camos_tab = _camo_tab
	_trade_screen.camos = _camo_locker
	_trade_screen.knives = _knife_locker
	_trade_screen.masks = _mask_locker
	_card_screen.buy_starter = func(sid: String) -> String:  # (polish1 item 80) a starter deck bought from the binder
		var why := String(PackShop.buy("starter:" + sid, _wallet, _cards, DataStore.load_json("res://data/tcg/packs.json"), DataStore.load_json("res://data/tcg/starters.json")["starters"]))
		if why == "":
			save_profile()
		return why
	_opening.gun_db = _player.gun_db
	_opening.sounds = _sounds
	_opening.open_pressed.connect(_open_case)
	_opening.landed.connect(_case_landed)
	_opening.again.connect(_show_case)
	_opening.closed.connect(func() -> void: _case_tab.refresh())
	custom_layer.add_child(_opening)
	custom_layer.add_child(_slot_screen)
	custom_layer.add_child(_trade_screen)
	_colosseum = ColosseumRules.new(DataStore.load_json("res://data/colosseum.json"))
	_banners = ColosseumBanners.new(DataStore.load_json("res://data/colosseum_banners.json"))
	_board.rules = _colosseum
	_board.banners = _banners
	_board.gun_db = _player.gun_db
	_board.tier_name = func(tier: String) -> String: return String(_player.gun_db.tier(tier)["name"])
	_board.chosen.connect(_on_ticket_chosen)
	_board.closed.connect(_close_board)
	custom_layer.add_child(_board)
	_trade_screen.setup(_player.inventory, _player.items, _player.gun_db)
	_trade_screen.set_cards(_cards, _card_screen.card_db)
	_slot_screen.setup(_slot_data)
	custom_layer.add_child(_prize_screen)
	_prize_screen.setup(_pachinko_cfg["prizes"])
	_prize_screen.redeem.connect(_on_prize_redeem)
	_prize_screen.closed.connect(_close_prizes)
	_slot_screen.spin_requested.connect(_on_slot_spin)
	_slot_screen.closed.connect(_close_slots)
	_games.round_finished.connect(save_profile)
	_games.left.connect(save_profile)
	add_child(_games)
	_tcg.finished.connect(save_profile)
	add_child(_tcg)
	_shop.bought.connect(save_profile)
	add_child(_shop)
	_ptables.finished.connect(save_profile)
	add_child(_ptables)
	if _hub_room != null:  # the hub's two card tables are tables 0 and 1 everywhere (the club's follow when it is built)
		_ptables.setup(_wallet, {"player_tables": _hub_room.card_tables}, _custom_layer, _player, _player_hud, _cards, net.tcg)
		_ptables.graphics = settings.graphics
		_ptables.stats = _stats
		net.tcg.set_spots(_hub_room.card_tables.map(func(t: Node3D) -> Vector3: return t.global_position))
	add_child(custom_layer)
	_load_profile()
	_update_pots()

	_director = WaveDirector.new()
	_director.sounds = _sounds
	_director.setup(_player, gates)
	add_child(_director)
	_bars.source = _director
	_drops_cfg = DataStore.load_json("res://data/drops.json")
	_field.setup(_player.gun_db, _drops_cfg)
	_field.items = _player.items  # (polish1 item 66) armour drops as small models of the piece
	add_child(_field)
	_director.killed.connect(_on_enemy_killed)
	_director.wave_stats = func(stats: Dictionary, wave: int) -> Dictionary: return _colosseum.wave_stats(stats, wave, _director.run_fx)
	_director.wave_list = func(waves: Array, count: int) -> Array: return _colosseum.run_waves(waves, count, _director.run_fx)
	_rounds.director = _director
	_rounds.land = _land
	add_child(_island_nav)
	_island_nav.setup(self, _land, Island.CENTER)
	_rounds.nav = _island_nav
	_rounds.treetops = _tops_rules  # (polish1 D4d) climbers, gliders and rope-cutters go up there
	_rounds.way_cut.connect(_on_way_cut)
	_island_nav.rebuild.call_deferred()  # once everything on the islands stands
	_player.unstuck.ground_height = _island_ground  # (director: no getting stuck, as in Aurelind) under the islands' ground = back on top
	_player.floor_snap_length = 0.3  # (polish1 item 148) feet stay on the ground over the islands' hill tops
	_rounds.shelters = _shelters
	_player.perks = _perks
	_player_hud.perks = _perks
	_rounds.bodies = _island_bodies
	_rounds.rules.alive_cap = int((_rounds.config()["alive_cap"] as Dictionary).get(settings.graphics, 24))
	_rounds.round_started.connect(_on_round_started)
	_rounds.round_ended.connect(_on_round_ended)
	add_child(_rounds)
	_powerups = PowerupRules.new(DataStore.load_json("res://data/powerups.json"))
	_power_field.setup(_powerups.cfg)
	_power_field.bodies = _island_bodies
	_power_field.touched.connect(_on_power_touched)
	_power_field.expired.connect(_on_power_expired)
	add_child(_power_field)
	_rounds.one_blow = func() -> bool: return _powerups.is_on("insta_kill", _time)
	_player_hud.powerups = _powerups
	_player.damaged.connect(func() -> void: _hurt_at = _time)
	_score.earned.connect(func(amount: int) -> void: _run_earned += amount)
	_explosives.cripple = _rounds.config()["cripple"]
	_explosives.source = _director
	_bolts.source = _director
	_skill_fx.source = _director
	_commands.session = self
	add_child(_commands)
	_chat.submitted.connect(_on_chat_submitted)
	_chat.opened.connect(func() -> void: _player.controls_enabled = false)
	_chat.closed.connect(_on_chat_closed)
	if net != null:
		net.chat.line.connect(func(sender: String, text: String) -> void: _chat.add_line("%s: %s" % [sender, text]))
		net.chat.unboxed.connect(func(sender: String, text: String) -> void: _chat.add_line("%s unboxed %s" % [sender, text], Color(1.0, 0.82, 0.3)))
		net.chat.reply.connect(func(text: String) -> void: _chat.add_line(text, Color(0.75, 0.9, 1.0)))
		net.slots.host_spin = _host_slot_spin
		net.slots.host_pot = func() -> float: return _jackpot
		net.slots.pot.connect(_on_lobby_pot)
		net.slots.spun.connect(_on_slot_rolled)
		net.slots.jackpot.connect(func(sender: String, won: int) -> void: _chat.add_line("%s hit the SLOTS JACKPOT: +%d chips!" % [sender, won], Color(1.0, 0.82, 0.3)))
		net.chat.op_changed.connect(func(on: bool) -> void: _chat.add_line("The host %s commands." % ("lets you use" if on else "took away your"), Color(1.0, 0.85, 0.4)))
		net.chat.world_command = _run_world_command
		net.chat.tp_ordered.connect(func(target: Dictionary, by: String) -> void:
			_chat.add_line("%s teleports you." % by, Color(1.0, 0.85, 0.4))
			tp_to(target))
		net.trade.desk.legal = _legal_thing
		net.trade.message.connect(_on_trade_message)
		_trade_screen.offered.connect(net.trade.offer)
		_trade_screen.withdrawn.connect(net.trade.withdraw)
		_trade_screen.ready_set.connect(net.trade.set_ready)
		_trade_screen.confirmed.connect(net.trade.confirm)
		_trade_screen.cancelled.connect(net.trade.cancel)
		_trade_screen.cancelled.connect(_close_trade)  # at once, also when the host's desk is gone (it left, or a new host took over)
		net.drops.legal = _legal_gun
		net.drops.spawned.connect(_on_shared_drop)
		net.drops.removed.connect(_field.remove_shared)
		net.drops.granted.connect(_on_drop_granted)
		net.drops.refused.connect(_on_drop_refused)
		net.scores.card = _score
		net.rounds.bind(_rounds, _director, _score)
		net.rounds.on_gun_side = func() -> bool: return not _in_fantasy
		net.rounds.round_started.connect(_on_round_started)  # as a client: the host's rounds
		net.rounds.round_ended.connect(_on_round_ended)
		net.rounds.power_dropped.connect(_on_power_dropped)
		net.rounds.knife_given.connect(_on_knife_given)
		net.rounds.mask_given.connect(func(id: String) -> void: give_mask(id, "from the host's roll"))
		net.rounds.power_gone.connect(_power_field.remove)
		net.rounds.power_taken.connect(_apply_power)
		net.rounds.land = _land
		net.rounds.debris_opened.connect(_on_debris_opened)
		net.rounds.debris_billed.connect(_on_debris_billed)
		net.rounds.shelters = _shelters.rules
		net.rounds.power = _power
		net.rounds.power_near = _power_thing_at
		net.rounds.power_bits.connect(_on_power_bits)
		net.rounds.builds = _builds
		net.rounds.build_near = _build_thing_at
		net.rounds.build_bits.connect(_on_build_bits)
		net.rounds.boat_near = _near_boat
		net.rounds.quest = _quest
		net.rounds.quest_near = _quest_fits
		net.rounds.quest_asked.connect(func(_peer: int, action: String, index: int) -> void: _quest_do(action, index))
		net.rounds.quest_told.connect(_on_quest_told)
		net.rounds.reforge_near = _reforge_fits
		net.rounds.reforge_state = func() -> Dictionary: return _reforge.to_dict(_time)
		net.rounds.reforge_asked.connect(func(_peer: int, action: String) -> void: _reforge_do(action))
		net.rounds.reforge_told.connect(_on_reforge_told)
		net.rounds.painting_near = func(at: Vector3) -> bool: return at.distance_to(_painting) <= PAINTING_RANGE + 1.5
		net.rounds.run_asked.connect(func(peer: int, ticket: int, mods: PackedStringArray, banner: String) -> void:
			var run := _banner_run(ticket, mods, banner)  # never a client's word for what a banner holds
			_start_run(int(run[0]), run[1], peer, String(run[2]))
			net.rounds.tell_run(int(run[0]), run[1], peer, String(run[2])))
		net.rounds.run_started.connect(_start_run)
		net.rounds.in_run = func() -> bool: return _in_arena
		net.rounds.seat_asked.connect(_on_seat_asked)
		net.rounds.helm_input.connect(func(peer: int, throttle: float, rudder: float) -> void:
			if _boat.helm() == peer:
				_helm_keys = Vector2(throttle, rudder))
		net.rounds.boat_state.connect(_on_boat_state)
		net.rounds.crossed.connect(_cross_now)
		net.rounds.box_near = func(at: Vector3) -> bool: return _box.state != "moving" and Vector2(at.x - Island.CENTER.x, at.z - Island.CENTER.z).distance_to(_box_spots[_box.spot]) <= float(_box.cfg["reach"]) + 1.0
		net.rounds.box_asked.connect(_on_box_asked)
		net.rounds.box_state.connect(_on_box_state)
		net.rounds.trap_near = _trap_at
		net.rounds.trap_asked.connect(_start_trap)
		net.rounds.trap_started.connect(_on_trap_started)
		net.rounds.window_set.connect(_on_window_set)
		net.rounds.nail_paid.connect(_on_nail_paid)
		net.rounds.door_asked.connect(_on_door_asked)
		net.rounds.treetops = _treetops.rules  # (polish1 D4c)
		net.rounds.way_opened.connect(_on_way_opened)
		net.rounds.way_billed.connect(_on_way_billed)
		net.rounds.lift_ridden.connect(_on_lift_ridden)
		net.rounds.way_cut_told.connect(_on_way_cut_told)  # (polish1 D4d)
		net.rounds.mend_asked.connect(_mend_way)
		var downs: Dictionary = _rounds.config()["downs"]
		net.downs.reach = float(downs["reach"])
		net.downs.health_share = float(downs["health"])
		net.downs.on_island = _on_island
		net.downs.round_now = func() -> int: return _rounds.rules.number
		net.downs.revived.connect(_on_revived)
		net.downs.gave_revive.connect(_on_gave_revive)
		net.downs.party_over.connect(_on_party_over)
		net.downs.states_changed.connect(_show_downs)
		_player.down_check = _goes_down
		_player.went_down.connect(_on_went_down)
		_player.shield_broke.connect(func() -> void: _player_hud.notice("Your %s broke. Take a new one at its bench." % String(_player.shield.cfg["name"])))
		if net.is_active():
			_build_fantasy()
	if _hub_room != null:
		net.hub.reset()
		net.hub.my_pos = func() -> Vector3: return _player.global_position
		net.hub.view_changed.connect(_on_hub_view)
		net.hub.go.connect(_on_hub_go)
		_hub_hud.red_last = float(net.hub.cfg["red_last"])
		_hub_hud.names = func(peer: int) -> String: return String(net.roster.get(peer, _profile_name)) if net.can_send() else _profile_name
	apply_settings()
	_show_quest()
	for problem: String in _quest_text_problems:  # the writers' quest file is missing something: say what
		_chat.add_line(problem, Color(1.0, 0.6, 0.4))


func apply_settings() -> void:
	_player.apply_settings()
	_render_style.apply(settings.graphics, settings.shaders, settings.picks)
	for i in (RenderStyle.presets()["graphics"] as Array).size():  # (polish1 D5c) masks' mesh / texture / effects level
		if String((RenderStyle.presets()["graphics"][i] as Dictionary)["id"]) == settings.graphics:
			MaskModel.tier = i
	if _hub_dark:
		_darken_for_hub()  # before the weather reads the look's light as its base
	_weather.look_changed(settings.graphics, _island_side())
	if _in_fantasy:
		_fantasy_detail()
		_fantasy.enter(_player.global_position)
	if _in_sea:
		_sea.enter(settings.graphics)
	_overlay.visible = settings.show_debug
	_player_hud.show_speed = settings.show_debug
	_field.refilter(settings.loot_filter)  # (polish1 item 68) the loot filter
	_cross.show_style(_cross_styles.clean(settings.crosshair) if not settings.crosshair.is_empty() else _cross_styles.preset(0))


# A spot of data/archipelago.json "spots" on the islands, in the world (ground height 0 on the flat).
func _home_spot(id: String) -> Vector3:
	var at: Vector2 = _land.place_of(id)["at"]
	return Island.CENTER + Vector3(at.x, 0.0, at.y)


func _place_crow(at: Vector3, facing: Vector3) -> Node3D:
	var crow := CrowModel.build()
	add_child(crow)
	crow.position = at
	crow.look_at(Vector3(facing.x, at.y, facing.z), Vector3.UP)
	return crow


func _unhandled_input(event: InputEvent) -> void:
	if _customizer.visible or _slot_screen.visible or _games.is_open() or _tcg.is_open() or _ptables.is_open() or _shop.is_open() or _prize_screen.visible or _darts.is_open() or _pool.is_open() or _card_screen.visible or _trade_screen.visible or _board.visible or (music_menu != null and music_menu.visible) or (_fantasy != null and _fantasy.panel_open()):
		return
	if _crow_carrying():
		return
	if _chat.is_open():
		return
	if (event.is_action_pressed("chat") or event.is_action_pressed("command")) and not _inventory_screen.visible:
		if _time - _chat_closed_at > 0.15:
			_chat.open("/" if event.is_action_pressed("command") else "")
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("card") and not _inventory_screen.visible:
		_open_card()
	elif event.is_action_pressed("photo_mode") and not _inventory_screen.visible and not _photo.active:
		_photo.enter(net == null or not net.can_send())  # alone the game stands still meanwhile
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("logbook") and _in_sea and not _inventory_screen.visible:
		_sea.toggle_logbook()
	elif event.is_action_pressed("quests") and _in_sea and not _inventory_screen.visible:  # (sea step 13e) the sea quest log
		_sea.quests.toggle_log()
	elif event.is_action_pressed("tool_use") and _in_sea and not _inventory_screen.visible:
		_sea.tools.use()
	elif event.is_action_pressed("tool_next") and _in_sea and not _inventory_screen.visible:
		_sea.tools.next()
	elif event.is_action_pressed("map") and _in_sea and not _inventory_screen.visible:
		_sea.toggle_chart()
	elif event.is_action_pressed("inventory"):
		if _inventory_screen.visible or not InputSetup.tap_or_hold(settings):
			_toggle_inventory()
		else:
			_tab_down_at = _time  # (polish1 item 136) a tap opens it on release; held, the scoreboard shows instead
		get_viewport().set_input_as_handled()
	elif event.is_action_released("inventory") and _tab_down_at >= 0.0:
		if _time - _tab_down_at < TAB_TAP_S and not _inventory_screen.visible:
			_toggle_inventory()
		_tab_down_at = -1.0
	elif event.is_action_pressed("interact") and not _inventory_screen.visible:
		_interact()


# Closes the inventory if it is open (main.gd calls this on Esc). Returns true if it did.
func close_inventory() -> bool:
	if _fantasy != null and _fantasy.close_panel():
		return true
	if _opening.visible:  # (a turning reel ignores it)
		_opening.close()
		return true
	if _card_screen.visible:
		_card_screen.close()
		return true
	if _games.is_open():
		_games.request_close()
		return true
	if _tcg.is_open():
		_tcg.request_close()
	elif _ptables.is_open():
		_ptables.request_close()
		return true
	if _shop.is_open():
		_shop.close()
		return true
	if _prize_screen.visible:
		_close_prizes()
		return true
	if _darts.is_open():
		_darts.request_close()
		return true
	if _pool.is_open():
		_pool.request_close()
		return true
	if _slot_screen.visible:
		_slot_screen.close()
		return true
	if _customizer.visible:
		_close_customizer()
		return true
	if _board.visible:
		_close_board()
		return true
	if music_menu != null and music_menu.visible:
		music_menu.call("close")
		return true
	if _trade_screen.visible:  # Esc = cancel the trade
		net.trade.cancel()
		_close_trade()
		return true
	if not _inventory_screen.visible:
		return false
	_toggle_inventory()
	return true


# Another player's blackjack table action: shown on our table unless we are playing a table game ourselves.
func apply_table_event(_peer: int, op: String, args: Array) -> void:
	if _casino.is_empty() or _games.is_open():
		return
	(_casino["blackjack"] as Node3D).call("apply_remote", op, args)


func _open_card() -> void:
	_player_hud.card_unseen = false  # (polish1 item 54) the P badge's dot goes
	_card_screen.open(_card_line())
	_player.controls_enabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_card_closed() -> void:
	_player.controls_enabled = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	save_profile()


func _on_card_changed() -> void:
	_apply_progress()
	save_profile()
	card_changed.emit(_progress.to_dict())


# The small line on the card banner: from the combat record (core/stat_book.gd).
func _card_line() -> String:
	_read_achievements()
	return "Kills %s  Bosses %s  Achievements %d/%d  Played %s" % [_short(_stats.total("kills")), _short(_stats.total("boss_kills")),
		(_progress.unlocked as Array).size(), _progress.achievement_defs().size(), StatBook.duration(_stats.total("seconds_played"))]


# 950 / 12.4k / 3.1M: short enough for the card banner.
static func _short(value: float) -> String:
	if value >= 1000000.0:
		return "%.1fM" % (value / 1000000.0)
	if value >= 10000.0:
		return "%.1fk" % (value / 1000.0)
	return str(floori(value))


# Pushes stat/trait bonuses into the player and the callsign into NPC greetings.
func _apply_progress() -> void:
	_player.set_progress_bonuses(_progress.bonus("damage_pct"), _progress.bonus("speed_pct"), _progress.bonus("max_hp_pct"))
	NpcChatter.player_name = _progress.callsign if _progress.callsign != "" else _profile_name


# Awards XP for an event and bumps achievement counters; shows level-up and achievement notices (and saves when something was earned).
func _award(kind: String, counter_names: Array) -> void:
	var levels: int = _progress.add_xp(_progress.xp_reward(kind))
	for counter_name: String in counter_names:
		_progress.count(counter_name, 1)
	_progress_notices(levels)


# Command /xp: the same banner and cards as a real level-up.
func progress_notices(levels: int) -> void:
	_progress_notices(levels)


func _progress_notices(levels: int) -> void:
	var any := levels > 0
	if levels > 0:  # (polish1 item 54) a banner saying what is new on the player card; a dot on the P badge until it is opened
		var points: int = levels * _progress.points_per_level()
		var news: Array = ["+%d stat point%s to spend" % [points, "" if points == 1 else "s"]]
		for slot in _progress.trait_slot_count():
			var at := _progress.trait_unlock_level(slot)
			if at > _progress.level() - levels and at <= _progress.level():
				news.append("Trait slot %d is open" % (slot + 1))
		_player_hud.callouts.level_up(_progress.level(), news, _key("card"))
		_player_hud.card_unseen = true
	for id: String in _progress.take_unlocked():  # (polish1 item 44) a card slides in from the top, with a quiet chime
		var a: Dictionary = _progress.achievement_defs()[id]
		var gives := PackedStringArray()
		if a.has("emblem"):
			gives.append("emblem")
		if a.has("title"):
			gives.append("title \"%s\"" % _progress.title_name(String(a["title"])))
		_player_hud.callouts.achievement(String(a["name"]), String(a.get("desc", "")), _progress.emblem_def(String(a["emblem"])) if a.has("emblem") else {}, ("Unlocks " + " + ".join(gives)) if not gives.is_empty() else "")
		_sounds.call("play", "achievement_chime")
		any = true
	if any:
		_achievement_masks()
		_apply_progress()
		save_profile()
		card_changed.emit(_progress.to_dict())


func _open_customizer() -> void:
	_customizer.open(_player.appearance)
	_player.controls_enabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


# A character's first session starts in the customize menu (game/main.gd, after the loading picture).
func customize_now() -> void:
	_first_look = true
	_open_customizer()


func _close_customizer() -> void:
	_first_look = false
	_customizer.visible = false
	_player.controls_enabled = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_look_applied(look: Dictionary) -> void:
	look = look.duplicate()
	look["mask"] = _mask_locker.worn  # (polish1 D5c) the customizer does not take the mask off
	look = _trophies.dressed(look)  # (polish1 E4) nor the boss trophies
	_player.set_appearance(look)
	save_profile()
	look_changed.emit(_player.appearance)
	_close_customizer()


# (polish1 item 55) The menu icons top left for where we are: inventory and player card everywhere, the skills / quests /
# map of Aurelind, the logbook / quests / chart at sea; "new" = something waiting there.
func _menu_keys() -> Array:
	if _inv_seen < 0:
		_inv_seen = _player.inventory.arrived  # what the save brought in is not new
	var out: Array = [{"icon": "bag", "key": _key("inventory"), "new": _player.inventory.arrived > _inv_seen},
		{"icon": "sk_banner", "key": _key("card"), "new": _player_hud.card_unseen}]
	if _in_fantasy:
		out.append_array([{"icon": "pickaxe", "key": _key("skills")}, {"icon": "scroll", "key": _key("quests")}, {"icon": "map", "key": _key("map")}])
	elif _in_sea:
		out.append_array([{"icon": "book", "key": _key("logbook")}, {"icon": "scroll", "key": _key("quests")}, {"icon": "map", "key": _key("map")}])
	return out


func _toggle_inventory() -> void:
	_inv_seen = _player.inventory.arrived  # (polish1 item 55) what came in has been seen
	if _inventory_screen.visible:
		_skins_menu.close()
		_inventory_screen.close()
		_player.controls_enabled = true
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		_inventory_screen.in_hand = _player.hand_index()
		var ks := _knife_locker.carried()  # (polish1 D5b) a carried skinned knife shows as itself
		_inventory_screen.knife_name = KnifeModels.db().name_of(_player.shown_knife()) + ((" | " + String(KnifeSkin.rules().finish(String(ks["finish"])).get("name", ""))) if not ks.is_empty() else "")
		_inventory_screen.knife_id = _player.shown_knife()
		_inventory_screen.knife_key = InputSetup.label(settings, "knife")
		_inventory_screen.gun_keys.clear()
		for n in InventoryState.HOLSTERS:
			_inventory_screen.gun_keys.append(InputSetup.label(settings, "weapon_%d" % (n + 1)))
		_inventory_screen.chips = _wallet.balance  # the bottom bar
		_inventory_screen.chips_as = "gil" if _in_fantasy else "chips"  # (polish1 E5) the same money, called gil in Aurelind
		_inventory_screen.doubloons = _doubloons.balance
		_inventory_screen.points = _score.points
		_inventory_screen.look = _player.appearance  # the character in the left panel
		_inventory_screen.open()
		_player.controls_enabled = false


# The bank: the inventory window with the bank's slots beside the bag (core/bank_state.gd).
func _open_bank() -> void:
	if _inventory_screen.visible:
		return
	_inventory_screen.bank = _bank
	_inventory_screen.bank_price = _bank_price()
	_toggle_inventory()


func _bank_price() -> String:
	var cost: Dictionary = _bank.next_upgrade()
	if cost.is_empty():
		return ""
	var slots := int(_bank_cfg["per_upgrade"])
	return "%d more slots: %d points (you have %d)" % [slots, int(cost["points"]), _score.points] if cost.has("points") else "%d more slots: %d casino chips (you have %d)" % [slots, int(cost["coins"]), _wallet.balance]


# The bank's upgrade button: the first upgrades cost points, the later ones casino chips.
func _on_bank_upgrade() -> void:
	var cost: Dictionary = _bank.next_upgrade()
	if cost.is_empty():
		return
	var paid: bool = _score.spend(int(cost["points"])) if cost.has("points") else _wallet.spend(int(cost["coins"]))
	if not paid:
		_player_hud.notice("Not enough %s for more bank slots." % ("points" if cost.has("points") else "casino chips"))
		return
	_bank.upgrade()
	_inventory_screen.bank_price = _bank_price()
	_player_hud.notice("The bank now has %d slots." % _bank.capacity())
	save_profile()


# A gun thrown out of the inventory lies on the ground a step ahead until somebody picks it up or the area is left.
func _on_gun_dropped(gun: Dictionary) -> void:
	var ahead := -_player.global_transform.basis.z
	ahead.y = 0.0
	var at := _player.global_position + ahead.normalized() * 1.6
	if net != null and net.can_send():
		net.drops.drop(gun, at)  # online a dropped gun is for everyone: the host lays it down (_on_shared_drop)
	else:
		_field.spawn(gun, at)
	_player_hud.notice("Dropped %s" % GunStats.display_name(_player.gun_db, gun))


# --- online: guns players drop for each other (game/net_drops.gd) and trading (game/net_trade.gd) ---

func _on_shared_drop(id: int, gun: Dictionary, pos: Vector3) -> void:
	if not _field.has_shared(id) and _legal_gun(gun):  # a gun this machine cannot build is not shown
		_field.spawn(gun, pos, id)


func _on_drop_granted(gun: Dictionary) -> void:
	if _player.inventory.add_gun(gun):
		_player.refresh_held()
		save_profile()
		_player_hud.notice("Picked up %s" % GunStats.display_name(_player.gun_db, gun))
	else:
		_on_gun_dropped(gun)  # the bag filled up meanwhile: it goes back on the ground


func _on_drop_refused(gun: Dictionary) -> void:
	_player.inventory.add_gun(gun)
	_on_inventory_changed()
	_player_hud.notice("That gun cannot be dropped here.")


# Host: may this gun be laid down or traded? A legal roll of the game's own data, nothing a client made up.
func _legal_gun(gun: Dictionary) -> bool:
	return GunGen.validate(_player.gun_db, gun) == ""


# Host: guns and armour (director, round 5) and card game cards (a real card or leader in a real finish).
func _legal_thing(thing: Dictionary) -> bool:
	if thing.has("camo"):  # (polish1 D5a) an unboxed camo of the data, sane numbers
		return not _camo_locker.clean(thing["camo"]).is_empty()
	if thing.has("knife"):  # (polish1 D5b) a skinned knife of the data, sane numbers
		return KnifeSkin.rules().check(thing["knife"]) == ""
	if thing.has("mask"):  # (polish1 D5c) a drop mask of the data (achievement / playtime masks do not trade)
		return MaskModel.db().has(String(thing["mask"])) and MaskModel.db().tradable(String(thing["mask"]))
	if thing.has("gun"):
		return _legal_gun(thing["gun"])
	if thing.has("card"):
		return _legal_card(thing)
	var id := String(thing.get("id", ""))
	if thing.has("arm"):
		return ArmourGen.validate(_player.items, id, thing["arm"]) == ""
	return _player.items.has_item(id) and _player.items.equip_slot(id) != ""


func _free_slots() -> int:
	return _player.inventory.free_slots()


# The other player this one is looking at from close by (0 = nobody): hold the interact key on them to ask for a trade.
func _trade_target() -> int:
	if net == null or not net.can_send():
		return 0
	var eye := _player.global_position + Vector3.UP * 1.5
	var forward: Vector3 = _player.view_forward()
	var best := 0
	var best_dot := 0.9
	for id: int in net.roster:
		var body: Node3D = net.player_node(id)
		if id == net.my_id() or body == null:
			continue
		var to := body.global_position + Vector3.UP - eye
		if to.length() <= TRADE_RANGE and to.normalized().dot(forward) > best_dot:
			best_dot = to.normalized().dot(forward)
			best = id
	return best


func _hold_trade(delta: float) -> void:
	var busy: bool = _customizer.visible or _slot_screen.visible or _games.is_open() or _tcg.is_open() or _ptables.is_open() or _shop.is_open() or _prize_screen.visible or _darts.is_open() or _pool.is_open() or _inventory_screen.visible or _trade_screen.visible or _chat.is_open()
	if busy or not Input.is_action_pressed("interact") or _trade_target() == 0 or not _field.nearest(_player.global_position).is_empty():
		_trade_hold = 0.0
		return
	_trade_hold += delta
	if _trade_hold >= TRADE_HOLD:
		_trade_hold = -2.0  # asked: not again for a moment
		net.trade.ask(_trade_target())


# "/trade <name>": the same ask by name.
func _trade_by_name(who: String) -> String:
	if net == null or not net.can_send():
		return "Trading needs an online session."
	for id: int in net.roster:
		if id != net.my_id() and String(net.roster[id]).to_lower() == who.to_lower():
			net.trade.ask(id)
			return "Asked %s to trade." % net.roster[id]
	return "No player called %s." % who


# What the host's trade desk tells this player (core/trade_desk.gd).
func _on_trade_message(what: String, args: Array) -> void:
	match what:
		"asked":
			_trade_asker = String(args[1])
			_trade_ask_until = _time + 20.0
			_player_hud.notice("%s wants to trade." % _trade_asker)
		"waiting":
			_player_hud.notice("Asked %s to trade..." % args[0])
		"table":
			if not _trade_screen.is_open():
				if _inventory_screen.visible:
					_toggle_inventory()
				_player.controls_enabled = false
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			_trade_screen.in_hand = _player.hand_index()
			_trade_screen.show_table(args[0])
		"refused":
			_player_hud.notice("That cannot be traded.")
		"done":
			var partner: String = _trade_screen.partner()
			_close_trade()
			_finish_trade(args[0], args[1], partner)
		"ended":
			_trade_ask_until = 0.0
			if _trade_screen.is_open():
				_close_trade()
			if String(args[0]) != "":
				_player_hud.notice(String(args[0]))


func _close_trade() -> void:
	_trade_screen.close()
	_player.controls_enabled = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# The trade went through: what we gave leaves the bag (by the slots we named), what we got goes in.
func _legal_card(thing: Dictionary) -> bool:
	var db: RefCounted = _card_screen.card_db
	var id := String(thing.get("card", ""))
	if not CardCollection.FINISHES.has(String(thing.get("finish", ""))):
		return false
	if bool(thing.get("leader", false)):
		return (db.get("leaders") as Dictionary).has(id)
	return not db.card(id).is_empty() and String(db.card(id)["rarity"]) != "token"


func _finish_trade(gave: Array, got: Array, partner := "?") -> void:
	for ref: Variant in gave:
		if _trade_screen.offered_camos.has(int(ref)):  # (polish1 D5a) this very camo out of the locker
			var gone: Dictionary = _trade_screen.offered_camos[int(ref)]
			var mine: Array = _camo_locker.items
			for i in mine.size():
				if JSON.stringify(mine[i]) == JSON.stringify(gone):
					mine.remove_at(i)
					break
			continue
		if _trade_screen.offered_masks.has(int(ref)):  # (polish1 D5c) one copy of this mask out (a worn last copy comes off)
			if _mask_locker.remove(String(_trade_screen.offered_masks[int(ref)])) and String(_player.appearance.get("mask", "")) != _mask_locker.worn:
				_wear_mask(_mask_locker.worn)
			continue
		if _trade_screen.offered_knives.has(int(ref)):  # (polish1 D5b) this very knife out of the locker
			var gone_k: Dictionary = _trade_screen.offered_knives[int(ref)]
			for i in _knife_locker.items.size():
				if JSON.stringify(_knife_locker.items[i]) == JSON.stringify(gone_k):
					_knife_locker.remove(i)
					_player.set_knife_skin(_knife_locker.carried())
					break
			continue
		if _trade_screen.offered_cards.has(int(ref)):  # a card from the collection
			var c: Dictionary = _trade_screen.offered_cards[int(ref)]
			_cards.remove(String(c["card"]), String(c["finish"]), 1, bool(c["leader"]))
			continue
		var slot := int(ref)
		if slot < 0 or slot >= InventoryState.SIZE:
			continue
		if not _player.inventory.arm_at(slot).is_empty():  # this very rolled piece, not just any of its kind
			_player.inventory.take_slot(slot)
		elif _player.inventory.take_gun(slot).is_empty() and _player.inventory.item_id(slot) != "":
			_player.inventory.remove(_player.inventory.item_id(slot), 1)
	for thing: Variant in got:
		if not thing is Dictionary:
			continue
		var given: Dictionary = thing
		if given.has("gun") and _legal_gun(given["gun"]):
			var ours := GunGen.hand_over(_player.gun_db, given["gun"], partner)  # (polish1 item 63) W kills start again; gold+ remembers the owner
			if not _player.inventory.add_gun(ours):
				_on_gun_dropped(ours)
		elif given.has("arm") and ArmourGen.validate(_player.items, String(given.get("id", "")), given["arm"]) == "":
			var piece := {"id": String(given["id"]), "count": 1, "arm": given["arm"]}
			if not _player.inventory.add_armour(piece):
				_drop_armour(piece, _player.global_position + _player.global_basis.z * -1.0)
		elif given.has("id") and _player.items.has_item(String(given["id"])):
			_player.inventory.add(String(given["id"]), 1)
		elif given.has("mask") and _legal_thing(given):  # (polish1 D5c)
			_mask_locker.add(String(given["mask"]))
			_mask_tab.refresh()
		elif given.has("knife") and KnifeSkin.rules().check(given["knife"]) == "":  # (polish1 D5b) keeps its level and kills (locked)
			_knife_locker.add((given["knife"] as Dictionary).duplicate(true))
		elif given.has("camo") and not _camo_locker.clean(given["camo"]).is_empty():
			_camo_locker.add(_camo_locker.clean(given["camo"]))
		elif given.has("card") and _legal_card(given):
			_cards.add(String(given["card"]), String(given.get("finish", "")), 1, bool(given.get("leader", false)))
	_on_inventory_changed()
	save_profile()
	_player_hud.notice("Trade done: gave %d, got %d." % [gave.size(), got.size()])


func _on_inventory_changed() -> void:
	_player.refresh_equipment()  # first: armour's reload roll is part of the gun's numbers
	_player.refresh_held()
	if _player.inventory.holster_count != _holsters_due():  # armour with a holster was put on or taken off
		_perks_changed(false)
	_inventory_screen.in_hand = _player.hand_index()
	save_profile()


func local_player() -> Player:
	return _player


func progress() -> ProgressState:
	return _progress


func doubloons() -> Wallet:
	return _doubloons


func wallet() -> Wallet:
	return _wallet


func score() -> ScoreCard:
	return _score


func rounds() -> IslandRounds:
	return _rounds


# The fantasy world while the player is in it, else null (commands that belong to it only work inside).
func fantasy() -> Node3D:
	return _fantasy if _in_fantasy else null


# --- chat and commands ---

# Runs a line as if it had been typed into the chat (also used by tools/dev_boot.gd).
func run_chat(text: String) -> void:
	_on_chat_submitted(text)


func _on_chat_closed() -> void:
	_chat_closed_at = _time
	_player.controls_enabled = not _inventory_screen.visible


func _on_chat_submitted(text: String) -> void:
	if String(ChatCommand.parse(text).get("name", "")) == "trade":  # every player may trade: no operator right needed
		_chat.add_line(ChatCommand.clean(text), Color(0.7, 0.7, 0.7))
		_chat.add_line(_trade_by_name(" ".join(PackedStringArray(ChatCommand.parse(text)["args"]))), Color(0.75, 0.9, 1.0))
		return
	if ChatCommand.parse(text).is_empty():
		if net != null and net.is_active():
			net.chat.say(text)
		else:
			_chat.add_line("%s: %s" % [_profile_name if _profile_name != "" else "You", ChatCommand.clean(text)])
		return
	_chat.add_line(ChatCommand.clean(text), Color(0.7, 0.7, 0.7))
	if not settings.dev_commands:
		_chat.add_line("Commands are switched off (setting dev_commands).", Color(1.0, 0.6, 0.5))
		return
	var scope := _commands.scope_of(text)
	var online: bool = net != null and net.can_send()
	var parsed := ChatCommand.parse(text)
	if scope == "host":
		var who := " ".join(PackedStringArray(parsed["args"]))
		_chat.add_line(net.chat.set_op(who, String(parsed["name"]) == "op") if online else "You are not hosting a session.", Color(0.75, 0.9, 1.0))
	elif online and not net.is_host() and not net.chat.allowed:
		_chat.add_line("The host has not allowed you to use commands (/op).", Color(1.0, 0.6, 0.5))
	elif online and not net.is_host() and scope == "world":
		net.chat.send_command(text)
	else:
		for answer in _commands.run(text, _player):
			_chat.add_line(answer, Color(0.75, 0.9, 1.0))


# Host: a client who is an operator sent a command that changes the shared world.
func _run_world_command(peer: int, text: String) -> PackedStringArray:
	if _commands.scope_of(text) != "world":
		return PackedStringArray(["That command runs on your own machine."])
	var body: Node3D = net.player_node(peer)
	return _commands.run(text, body if body != null else _player)


# After a command changed the inventory or the level: rebuild what depends on them and save.
func refresh_after_command() -> void:
	_on_inventory_changed()
	_apply_progress()
	card_changed.emit(_progress.to_dict())


# Command /tp: leaves whatever painting world the player is in and goes to a named place. Returns what to tell them.
func travel(place: String) -> String:
	if place == "sea":
		if _in_arena:
			_leave_arena()
		elif _in_fantasy:
			_leave_fantasy()
		if not _in_sea:
			_enter_sea()
		return "Moved to the sea."
	if _in_sea:
		_leave_sea()
	if place == "fantasy" or (_fantasy != null and _fantasy.place_names().has(place)):
		if _in_arena:
			_leave_arena()
		if not _in_fantasy:
			_enter_fantasy()
		return "Moved to Aurelind." if place == "fantasy" else _fantasy.travel(place)
	if place in ["island", "club", "arena", "course"]:
		if _in_arena:
			_leave_arena()
		elif _in_fantasy:
			_leave_fantasy()
	match place:
		"island":
			_player.teleport(_island_spawn, 0.0)
		"club":
			_player.teleport(_club_spawn, 0.0)
		"arena":
			_enter_arena(_colosseum.ticket_count() - 1, PackedStringArray())
		"course":
			_go_to_course()
		_:
			return "Unknown place %s. Places: island, club, arena, course, sea, fantasy (inside it also: %s)." % [place, ", ".join(_fantasy.place_names()) if _fantasy != null else "its regions and towns"]
	return "Moved to %s." % place


# --- /tp, Minecraft style (game/admin_commands.gd): players by name or @s @p @r @a, places, x y z with ~ ---

# Which world a scene position lies in: the sea's side, Aurelind's, or the gun side (island, club, arena).
static func world_at(at: Vector3) -> String:
	if at.x < -10000.0:
		return "sea"
	if at.x > 10000.0:
		return "fantasy"
	return "island"


func my_world() -> String:
	return "sea" if _in_sea else ("fantasy" if _in_fantasy else "island")


# The world's own coordinates of this player (sea coordinates at sea, else the scene's) and back.
func world_coords(at: Vector3) -> Vector3:
	return _sea.local_of(at) if _in_sea and _sea != null else at


# Player ids a name or selector means: @s me, @p the nearest other (me alone), @r a random other, @a everyone.
func players_matching(sel: String) -> Array:
	var me := int(net.my_id()) if net != null and net.can_send() else 1
	var all: Array = [me]
	if net != null and net.can_send():
		for id: int in net.roster:
			if id != me:
				all.append(id)
	match sel.to_lower():
		"@s":
			return [me]
		"@a":
			return all
		"@p", "@r":
			var others := all.filter(func(id: int) -> bool: return id != me and net.player_node(id) != null)
			if others.is_empty():
				return []
			if sel.to_lower() == "@r":
				return [others[_rng.randi() % others.size()]]
			others.sort_custom(func(a: int, b: int) -> bool: return (net.player_node(a) as Node3D).global_position.distance_to(_player.global_position) < (net.player_node(b) as Node3D).global_position.distance_to(_player.global_position))
			return [others[0]]
	if sel.to_lower() == _profile_name.to_lower() or (net != null and net.can_send() and sel.to_lower() == String(net.local_name()).to_lower()):
		return [me]
	if net != null and net.can_send():
		for id: int in net.roster:
			if String(net.roster[id]).to_lower() == sel.to_lower():
				return [id]
	return []


func player_label(id: int) -> String:
	if net != null and net.can_send():
		return String(net.roster.get(id, "you" if id == int(net.my_id()) else "?"))
	return "you"


# Moves THIS player to a target (another world first if need be): {"kind": "player", "id"} or {"kind": "pos",
# "world": sea|fantasy|island, "at": that world's coordinates}.
func tp_to(target: Dictionary) -> void:
	var world := String(target.get("world", ""))
	if String(target.get("kind", "")) == "player":
		var body: Node3D = net.player_node(int(target["id"])) if net != null else null
		if body == null:
			_chat.add_line("That player is not here.", Color(1.0, 0.6, 0.5))
			return
		world = world_at(body.global_position)
	if world != my_world():
		travel("sea" if world == "sea" else ("fantasy" if world == "fantasy" else "island"))
		for i in 20:  # the other world's positions (others' bodies, its own origin) settle a few frames after arriving
			await get_tree().process_frame
	var at: Vector3
	if String(target.get("kind", "")) == "player":
		var body2: Node3D = net.player_node(int(target["id"])) if net != null else null
		if body2 == null:
			return
		at = body2.global_position + Vector3(1.2, 0.3, 0.0)  # beside him, not in him
	else:
		at = target["at"]
		if world == "sea" and _sea != null:
			at = _sea.world_of(at)
	_player.teleport(at, _player.look_yaw())


func director() -> Node3D:
	return _director


# Restores the signed profile if there is a valid one; a modified or damaged file is ignored.
func _load_profile() -> void:
	_save_key = player_name.strip_edges().substr(0, 20)
	var saved := ProfileIO.load_profile(_save_key)
	if saved.is_empty():
		_profile_name = ProfileIO.current(player_name)["name"]
		if ProfileIO.last_problem != "":
			_player_hud.notice("Your save file was modified or damaged, so it was ignored.")
	else:
		_profile_name = String(saved["name"])
		_player.inventory.from_dict(saved["inv"])
		_player.set_appearance(saved["look"])
		var extra: Dictionary = saved["extra"]
		if extra.has("coins"):
			_wallet.balance = maxi(int(extra["coins"]), 0)
			_jackpot = float(extra.get("jackpot", _jackpot))
		_doubloons.balance = maxi(int(extra.get("doubloons", 0)), 0)
		_cases.from_dict(extra.get("cases"), _crates.map(func(c: Dictionary) -> String: return String(c["id"])))
		_camo_locker.from_list(extra.get("camos"))
		_prize_tickets = maxi(int(extra.get("prize_tickets", 0)), 0)
		_pachinko_pot = maxf(float(extra.get("pachinko_pot", _pachinko_pot)), float(_pachinko_cfg["jackpot"]["seed"]))
		if _pachinko != null:
			_pachinko.set_pot(_pachinko_pot)
		_progress.from_dict(extra.get("progress", {}))
		_score.from_dict(extra.get("score"))
		_player.pools.from_dict(extra.get("ammo"))
		_best_round = maxi(int(extra.get("best_round", 0)), 0)
		_smoke.left = clampf(float(extra.get("cigarette_left", 0.0)), 0.0, _smoke.full())
		_songs.from_list(extra.get("songs"))
		_stats.from_dict(extra.get("stats"))
		_bhop_best = {}
		if extra.get("bhop_best") is Dictionary:
			for id: Variant in extra["bhop_best"]:
				if (extra["bhop_best"][id] is float or extra["bhop_best"][id] is int) and float(extra["bhop_best"][id]) > 0.0:
					_bhop_best[String(id)] = float(extra["bhop_best"][id])
		var old_best := maxf(float(extra.get("course_best", 0.0)), 0.0) if (extra.get("course_best") is float or extra.get("course_best") is int) else 0.0
		if old_best > 0.0 and not _bhop_best.has("classic_1"):
			_bhop_best["classic_1"] = old_best
		_progress.bhop = _bhop_best.duplicate()  # (polish1) the lobby sees them on the hub's boards
		_bank.from_dict(extra.get("bank"), _player.inventory)
		_cards.from_dict(extra.get("tcg"), CardDb.from_files())
		var lying: Variant = extra.get("pack")
		if lying is Dictionary and lying.get("at") is Array and (lying["at"] as Array).size() == 3 and InventoryState.bundle_size(lying) > 0:
			_place_pack(Vector3(float(lying["at"][0]), float(lying["at"][1]), float(lying["at"][2])), {"things": lying["things"]})
		if KnifeModels.db().has(String(extra.get("knife", ""))):
			_player.set_knife(String(extra["knife"]))
			_knife_rolled = true
		_knife_locker.from_dict(extra.get("knives"))  # (polish1 D5b) the skinned knives and the one carried
		_player.set_knife_skin(_knife_locker.carried())
		_knife_tab.own_knife = _player.knife
		_hook_knife_powers()
		_mask_locker.from_dict(extra.get("masks"))  # (polish1 D5c) the owned masks; the look wears the worn one
		if String(_player.appearance.get("mask", "")) != _mask_locker.worn:
			var masked: Dictionary = _player.appearance.duplicate()
			masked["mask"] = _mask_locker.worn
			_player.set_appearance(masked)
		_trophies.restore(extra.get("boss_trophies"))  # (polish1 E4) the boss trophies; the look wears the worn ones
		_fantasy_saved = extra.get("fantasy")
		_salvage_saved = extra.get("salvage")
		_chart_saved = extra.get("sea_chart")
		_fleet_saved = extra.get("sea_fleet")
		_town_saved = extra.get("sea_town")
		_dungeons_saved = extra.get("sea_dungeons")
		_tools_saved = extra.get("sea_tools")
		_town_mine_saved = extra.get("town_mine")
		_crossed = bool(extra.get("crossed", false))
		_vault_beaten = bool(extra.get("vault_beaten", false))
		_player.dread = clampi(int(extra.get("dread", 0)), 0, 9) if (extra.get("dread") is int or extra.get("dread") is float) else 0  # (sea step 10) until a port rest
		_player.refresh_equipment()
	if player_name != "":
		_profile_name = player_name.strip_edges().substr(0, 20)
	if not _knife_rolled:  # a new character (or one from before the knives): its knife type is rolled once and kept
		_knife_rolled = true
		_player.set_knife(KnifeModels.db().roll(_rng))
		_player_hud.notice("Your knife: %s" % KnifeModels.db().name_of(_player.knife))
	if _progress.callsign == "":  # the card (P) starts with the character's name instead of "Unnamed"
		_progress.set_card(_profile_name, _progress.emblem, _progress.title)
	_apply_progress()
	_apply_name_loadout()
	_player.refresh_equipment()
	if _perks != null and _player.inventory.holster_count != _holsters_due():
		_perks_changed(false)
	_player.reload_inventory()
	_inventory_screen.in_hand = _player.hand_index()


# Easter egg: some names start with extra items (data/player.json "name_loadouts"). Anyone can type the name, so these are not secret or cheat-proof.
func _apply_name_loadout() -> void:
	var loadouts: Dictionary = DataStore.load_json("res://data/player.json").get("name_loadouts", {})
	var key := _profile_name.strip_edges().to_lower()
	if not loadouts.has(key):
		return
	var loadout: Dictionary = loadouts[key]
	for entry in loadout.get("items", []):
		if _player.inventory.count_of(String(entry[0])) == 0:
			_player.inventory.add(String(entry[0]), int(entry[1]))
	var worn: Dictionary = loadout.get("equip", {})
	for slot in worn:
		var id := String(worn[slot])
		if _player.items.has_item(id) and _player.items.equip_slot(id) == slot and _player.inventory.equipment[slot].is_empty():
			_player.inventory.equipment[slot] = {"id": id, "count": 1}


func save_profile() -> void:
	if no_save:
		return
	if _player != null and _profile_name != "":
		var extra := {"coins": _wallet.balance, "doubloons": _doubloons.balance, "jackpot": _solo_jackpot if _solo_jackpot >= 0.0 else _jackpot, "progress": _progress.to_dict(), "score": _score.to_dict(), "ammo": _player.pools.to_dict(), "knife": _player.knife, "best_round": _best_round, "bank": _bank.to_dict(_player.inventory), "cigarette_left": _smoke.left, "songs": _songs.to_list(), "course_best": float(_bhop_best.get("classic_1", 0.0)), "bhop_best": _bhop_best, "stats": _stats.to_dict(), "tcg": _cards.to_dict(), "cases": _cases.to_dict(), "camos": _camo_locker.to_list(), "knives": _knife_locker.to_dict(), "masks": _mask_locker.to_dict(), "boss_trophies": _trophies.to_dict(), "prize_tickets": _prize_tickets, "pachinko_pot": _pachinko_pot}
		if _pack != null:
			extra["pack"] = {"at": [_pack.global_position.x, _pack.global_position.y, _pack.global_position.z], "things": _pack.bundle["things"]}
		if _fantasy != null:
			extra["fantasy"] = _fantasy.to_dict()
		elif _fantasy_saved != null:
			extra["fantasy"] = _fantasy_saved  # never entered this session: keep what was saved
		extra["salvage"] = _sea.salvage.book.to_dict() if _sea != null else _salvage_saved
		extra["sea_chart"] = _sea.chart.to_dict() if _sea != null else _chart_saved
		var guest: bool = net != null and net.is_active() and not net.is_host()  # a guest sails the host's fleet: his own world's stays as saved
		extra["sea_fleet"] = _sea.ships.to_list() if _sea != null and not guest else _fleet_saved
		extra["sea_town"] = _sea.town.world_dict() if _sea != null and not guest else _town_saved
		extra["sea_dungeons"] = _sea.dungeons.world_dict() if _sea != null and not guest else _dungeons_saved
		extra["sea_tools"] = _sea.tools.owned.duplicate() if _sea != null else _tools_saved
		extra["town_mine"] = _sea.town.mine_dict() if _sea != null else _town_mine_saved
		extra["dread"] = _player.dread
		extra["crossed"] = _crossed
		extra["vault_beaten"] = _vault_beaten
		ProfileIO.save(_profile_name, _player.inventory.to_dict(), _player.appearance, _save_key, extra)


# Another House Dealer's table (sea step 7b: the home port's tavern): {card_table, card_dealer, crew}. The card game
# itself (and Esc, the HUD, saving) stays the session's one.
func add_card_place(place: Dictionary) -> void:
	if _tcg.is_set_up():
		_tcg.add_place(place)
	else:
		_tcg.setup(_wallet, place, _custom_layer, _player, _player_hud, _cards)


func _exit_tree() -> void:
	save_profile()


func _inventory_screen_layer() -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = 5
	layer.add_child(_inventory_screen)
	layer.add_child(_skins_menu)  # (polish1 D5a part 3) over the inventory window
	return layer


func _near(point: Vector3, range_m: float) -> bool:
	return _player.global_position.distance_to(point) < range_m


func _near_painting() -> bool:
	return not _in_arena and not _in_fantasy and _near(_painting, PAINTING_RANGE)


func _near_painting_fantasy() -> bool:
	return not _in_arena and not _in_fantasy and (_near(_painting_fantasy, PAINTING_RANGE) or (_hub_painting.is_finite() and _aurelind_seen() and _near(_hub_painting, PAINTING_RANGE)))


# (polish1 item 19) This character has been to Aurelind (this session or saved): the hub shows its painting.
func _aurelind_seen() -> bool:
	var seen := _fantasy != null or _fantasy_saved != null
	if seen and _hub_wheat != null and not _hub_wheat.visible:
		_hub_wheat.visible = true
	return seen


func _near_fantasy_exit() -> bool:
	return _in_fantasy and _near(_fantasy_exit, PAINTING_RANGE)


# Text for the E prompt, or "" when nothing is in reach.
func _prompt() -> String:
	var key := InputSetup.label(settings, "interact")
	if _inventory_screen.visible or _customizer.visible or _card_screen.visible or _slot_screen.visible or _trade_screen.visible or _board.visible or (music_menu != null and music_menu.visible) or _games.is_open() or _tcg.is_open() or _ptables.is_open() or _shop.is_open() or _prize_screen.visible or _darts.is_open() or _pool.is_open() or _crow_carrying():
		return ""
	if _seat >= 0:
		if _seat == 0:
			return "At the tiller: %s / %s sail, %s / %s turn.  [%s] Get off" % [_key("move_forward"), _key("move_back"), _key("move_left"), _key("move_right"), key]
		return "Aboard the %s.  [%s] Get off" % [String(_boat.cfg["name"]), key]
	if _player.downed:
		if _out:
			return "Watching %s. You are back when the next round starts.  [%s] next player" % [net.roster.get(_watched, "the island"), InputSetup.label(settings, "shoot")]
		return "DOWN: a teammate can help you up (%d s)" % ceili(maxf(_down_until - _time, 0.0))
	if _revive_target != 0:
		var hold_s := float(_sea.dungeons.boss.downs_cfg()["hold"]) if _boss_here() else float(_rounds.config()["downs"]["hold"])
		return "[hold %s] Help %s up%s" % [key, net.roster.get(_revive_target, "your teammate"), "" if _revive_hold <= 0.0 else "  %d %%" % roundi(_revive_hold / hold_s * 100.0)]
	if _time < _trade_ask_until:
		return "[%s] Trade with %s  (ignore it to say no)" % [key, _trade_asker]
	if _hub_near_button():
		return "[%s] Press the big red button" % key
	if not _hub_trophy_act().is_empty():
		return "[%s] %s" % [key, String(_hub_hud.trophy.get("act_text", ""))]
	if _pack != null and _near(_pack.global_position, DroppedPack.REACH):
		return "[%s] Take your things back (%d)" % [key, InventoryState.bundle_size(_pack.bundle)]
	if _quest_use_here() != "":
		return "[%s] %s" % [key, _quest.line(_quest_use_here(), "what") if _quest.step > 0 else "Look at the book in the sand"]
	if _near_a_jukebox():
		return "[%s] The jukebox" % key
	if _boat_here():
		if _boat.aboard() >= _boat.seats.size():
			return "The %s is full." % String(_boat.cfg["name"])
		return "[%s] Climb aboard the %s%s" % [key, String(_boat.cfg["name"]), " and take the tiller" if _boat.helm() == 0 else ""]
	if _box_here():
		match _box.state:
			"idle":
				return "[%s] Mystery box (%d points)" % [key, int(_box.cfg["price"])]
			"offer":
				if _box_owner == _my_id():
					return "[%s] Take the %s" % [key, GunStats.display_name(_player.gun_db, _box_gun)]
				return "%s: for whoever spun the box" % GunStats.display_name(_player.gun_db, _box_gun)
			_:
				return "The box is spinning ..."
	if _at_upgrade() and _quest_use_here() == "":  # (polish1 D4f: forging the bell key at the Re-forge comes first)
		return _upgrade_prompt(key)
	var reforge_text := _reforge_prompt(key)
	if reforge_text != "":
		return reforge_text
	var lever := _trap_at(_player.global_position) if _island_side() else -1
	if lever >= 0:
		var trap_name := String(_trap_cfg["traps"][lever]["name"])
		if not _power.on:
			return "%s: no power" % trap_name
		if _traps.running(lever, _time):
			return "%s is running (%d s)" % [trap_name, ceili(_traps.left(lever, _time))]
		if _traps.wait(lever, _time) > 0.0:
			return "%s cools down (%d s)" % [trap_name, ceili(_traps.wait(lever, _time))]
		return "[%s] Switch on the %s (%d points)" % [key, trap_name, int(_trap_cfg["traps"][lever]["price"])]
	var perk := _perk_here()
	if perk != "":
		if not _power.on:
			return "%s: no power. The switch is built on %s from %d parts lying on %s." % [_perks.name_of(perk), _land.islands[_land.island_near(_bench_spot.x, _bench_spot.y)]["name"], _part_spots.size(), _land.islands[_land.island_near(_part_spots[0].x, _part_spots[0].y)]["name"]]
		if _perks.has(perk):
			return "%s: you carry it" % _perks.name_of(perk)
		if _quick_revive_gone(perk):
			return "%s: sold out for this run" % _perks.name_of(perk)
		if _perks.refusal(perk) == "limit":
			return "You carry %d perks already" % _perks.limit()
		return "[%s] %s (%d points): %s" % [key, _perks.name_of(perk), _perks.price(perk), _perks.desc(perk)]
	var thing := _power_thing_at(_player.global_position) if _island_side() else -1
	if thing == NetRounds.SWITCH:
		if _power.all_found():
			return "[%s] Build the switch and throw it" % key
		return "The power switch needs %d parts (%d found)." % [_part_spots.size(), _power.found_count()]
	if thing >= 0:
		return "[%s] Take the %s (part of the power switch)" % [key, _power_cfg["parts"][thing]["name"]]
	var piece := _build_thing_at(_player.global_position) if _island_side() else -1
	if piece >= 0:
		var what := BuildState.thing_of(piece)
		var built_name: String = _builds.names[what]
		if BuildState.part_of(piece) != BuildState.BENCH:
			return "[%s] Take the %s (part of the %s)" % [key, _build_cfg["things"][what]["parts"][BuildState.part_of(piece)]["name"], built_name]
		if _builds.built(what):
			return "[%s] Take a %s" % [key, built_name]
		if _builds.all_found(what):
			return "[%s] Build the %s" % [key, built_name]
		return "The %s needs %d parts (%d found)." % [built_name, _builds.part_count(what), _builds.found_count(what)]
	var window := _window_here()
	if window >= 0 and _shelters.rules.is_door(window):  # (polish1 D4b) the hut's door
		var planks: int = _shelters.rules.boards[window]
		var whole: int = _shelters.rules.full_of(window)
		if planks < whole and _shelters.rules.open[window] == 0:
			return "[hold %s] Nail the door back together (%d of %d planks)" % [key, planks, whole]
		return "[%s] %s the door" % [key, "Shut" if _shelters.rules.open[window] == 1 else "Open"] + ("" if planks >= whole else "  (hold %s after: nail planks back, %d of %d)" % [key, planks, whole])
	if window >= 0 and _shelters.rules.boards[window] < _shelters.rules.full_of(window):
		return "[hold %s] Nail a board back (%d of %d)" % [key, _shelters.rules.boards[window], _shelters.rules.full_of(window)]
	var way := _treetop_way_here()
	if way >= 0:  # (polish1 D4c) a ladder / rope bridge / lift of the treetop village
		var w: Dictionary = _treetops.rules.ways[way]
		if _treetops.rules.cut.has(way):  # (polish1 D4d) a rope-cutter cut it: mended free by holding interact
			return "[hold %s] Mend the cut %s (%d%%)" % [key, "rope bridge" if String(w["kind"]) == "bridge" else "rope ladder", roundi(_mend_held / MEND_SECONDS * 100.0)]
		var names := {"ladder": "Lower the rope ladder", "bridge": "Lay the rope bridge", "lift": "Rig the lift", "catwalk": "Build the catwalk to the platform"}
		if not _treetops.rules.is_open(way):
			return "[%s] %s (%d points)" % [key, names[String(w["kind"])], _treetops.rules.price(way)]
		if String(w["kind"]) == "lift":
			return "[%s] Ride the lift %s" % [key, "down" if _treetop_end() == 1 else "up"]
	var crate := _ammo_crate_here()
	if crate >= 0:
		return "[%s] Ammo crate: refill every gun's spare ammo (%d points)" % [key, int(_land.ammo_crates[crate]["price"])]
	var board := _wall_buy_here()
	if board >= 0:
		var body := String(_land.wall_buys[board]["gun"])
		if not _holds_body(body):
			return "[%s] Buy the %s (%d points)" % [key, _player.items.item_name(body), int(_land.wall_buys[board]["price"])]
		if _player.pools.is_full(body):
			return "%s: your ammo is full" % _player.items.item_name(body)
		return "[%s] Ammo for the %s (%d points)" % [key, _player.items.item_name(body), _land.ammo_price(board)]
	var blocked := _debris_here()
	if blocked >= 0:
		return "[%s] Clear the way to %s (%d points)" % [key, _land.far_side(blocked, _player.global_position.x - Island.CENTER.x, _player.global_position.z - Island.CENTER.z), _land.price(blocked)]
	if not _in_arena and not _in_fantasy and _near(_bank_pos, BankBox.REACH):
		return "[%s] Open the bank: what is in it is safe when you go down (%d of %d slots used)" % [key, _bank.used(), _bank.capacity()]
	if _near(_lifeguard_pos, LIFEGUARD_RANGE):
		return "[%s] Talk to the lifeguard: change your look" % key
	var drop := _field.nearest(_player.global_position)
	if not drop.is_empty():
		return "[%s] Pick up %s" % [key, _player.items.item_name(String(drop["item"])) if drop.has("item") else GunStats.display_name(_player.gun_db, drop["gun"])]
	var partner := _trade_target()
	if partner != 0:
		return "[hold %s] Trade with %s" % [key, net.roster[partner]]
	var vendor := _vendor_near()
	if not vendor.is_empty():
		return "[%s] Buy a %s (%d chips) - a random rolled gun, %s or better" % [key, vendor["name"], int(vendor["price"]), vendor["min_tier"]]
	if _slot_near() != null:
		return "[%s] Play the slot machine (free chips)" % key
	var table := _games.spot_near(_player.global_position)
	if table != "":
		return "[%s] Sit at the %s table (free chips)" % [key, table]
	if _tcg.spot_near(_player.global_position):
		return "[%s] Play You got me Lobster? against the House Dealer (a win pays chips)" % key
	if _ptables.near(_player.global_position) >= 0:
		return "[%s] %s" % [key, _ptables.prompt(_ptables.near(_player.global_position))]
	if _shop.near(_player.global_position):
		return "[%s] Card machine: packs, boxes and starter decks" % key
	if _pool.near(_player.global_position) >= 0:
		return "[%s] Play pool: 8-ball against the house (chips optional)" % key
	if _darts.near(_player.global_position) >= 0:
		return "[%s] Play darts: 501 or Around the Clock against the house (chips optional)" % key
	if _near_prizes():
		return "[%s] Prize counter: trade prize tickets for card packs and crates (%d tickets)" % [key, _prize_tickets]
	if _near_pachinko():
		var streak := PachinkoSim.streak_bonus(_pachinko_cfg, _pachinko_held_s)
		if streak > 0.0:  # (polish1 item 168)
			return "HOT STREAK: wins pay +%d %% while you keep holding [%s]" % [roundi(streak * 100.0), key]
		return "[%s] Launch a pachinko ball (%d chips, hold to keep firing: a long hold builds a HOT STREAK): fire when the marker is on the gold line" % [key, _pachinko.ball_cost()]
	var food: String = _crow_cfg["food_item"]
	var needed: int = int(_crow_cfg["worms_needed"])
	if _near(_crow_a_pos, CROW_RANGE):
		if _player.inventory.count_of(food) > 0:
			return "[%s] Feed the crow a %s (%d/%d)" % [key, _player.items.item_name(food), _fed, needed]
		return "The crow wants %s (%d/%d fed)" % [_player.items.item_name(food), _fed, needed]
	if _near(_crow_b_pos, CROW_RANGE):
		return "[%s] Ride the crow home" % key
	if _island_side() and _near(_course_door, COURSE_DOOR_REACH):
		return "[%s] The bhop server: 18 stages" % key
	if _course_exit_here():
		return "[%s] Back to the hub" % key
	if _hub_exit_here():
		return "[%s] Back to the islands" % key
	if _near_painting():
		return "[%s] The colosseum: buy a ticket for the party" % key
	if _near_fantasy_exit():
		return "[%s] Return to the island" % key
	if _port_painting_near() != "":
		return "[%s] Step into the painting: the home port" % key
	if _near_painting_fantasy():
		return "[%s] Step into the painting: the wheat fields of Aurelind" % key
	if _hub_course.is_finite() and _near(_hub_course, PAINTING_RANGE):
		return "[%s] Step into the painting: the bhop server" % key
	if _sea_painting.is_finite() and _near(_sea_painting, PAINTING_RANGE):
		return ("[%s] Step into the painting: the open sea" % key) if _sea_open() else "The open sea. Follow the U-boat from Gull Rock once to open it."
	if _ng_lectern.is_finite() and _near(_ng_lectern, 2.5):
		return _ng_prompt(key)
	if _in_fantasy:
		return _fantasy.prompt(key)
	if _in_sea:
		return _sea.prompt(key)
	if _reward != null:
		if not _reward.is_chest_open() and _near(_reward.chest_position(), REWARD_RANGE):
			return "[%s] Open the chest" % key
		if _reward.is_door_ready() and _near(_reward.door_position(), REWARD_RANGE):
			return "[%s] Return to the island" % key
	return ""


func _interact() -> void:
	if _player.downed or _revive_target != 0:
		return  # lying down, or busy helping somebody up (the key is held for that)
	if _hub_near_button():
		net.hub.press_button()
	elif not _hub_trophy_act().is_empty():
		_use_trophy_act(_hub_trophy_act())
	elif _seat >= 0:
		_leave_boat(false)
	elif _time < _trade_ask_until:
		_trade_ask_until = 0.0
		net.trade.answer(true)
	elif _quest_use_here() != "":
		_quest_try("use", 0)
	elif _near_a_jukebox():
		_open_jukebox()
	elif _boat_here():
		_board_boat()
	elif _pack != null and _near(_pack.global_position, DroppedPack.REACH):
		_take_pack()
	elif _box_here():
		_use_box()
	elif _at_upgrade():
		_upgrade(false)
	elif _reforge_piece_here() != "":
		_use_reforge_piece(_reforge_piece_here())
	elif _island_side() and _trap_at(_player.global_position) >= 0:
		_use_trap(_trap_at(_player.global_position))
	elif _perk_here() != "":
		_buy_perk(_perk_here())
	elif _island_side() and _power_thing_at(_player.global_position) >= 0:
		_use_power_thing(_power_thing_at(_player.global_position))
	elif _island_side() and _build_thing_at(_player.global_position) >= 0:
		_use_build_thing(_build_thing_at(_player.global_position))
	elif _island_side() and _near(_course_door, COURSE_DOOR_REACH):
		travel("course")
	elif _course_exit_here():
		_go_to_course()  # (polish1 item 24) the stage's start or finish pad: back to the hub
	elif _hub_exit_here():
		travel("island")
	elif _window_here() >= 0 and _shelters.rules.is_door(_window_here()) and (_shelters.rules.open[_window_here()] == 1 or _shelters.rules.boards[_window_here()] >= _shelters.rules.full_of(_window_here())):
		_toggle_door(_window_here())
	elif _treetop_way_here() >= 0 and not _treetops.rules.cut.has(_treetop_way_here()) and (not _treetops.rules.is_open(_treetop_way_here()) or String(_treetops.rules.ways[_treetop_way_here()]["kind"]) == "lift"):
		_use_treetop_way(_treetop_way_here())
	elif _ammo_crate_here() >= 0:
		_use_ammo_crate(_ammo_crate_here())
	elif _wall_buy_here() >= 0:
		_buy_from_wall(_wall_buy_here())
	elif _debris_here() >= 0:
		_buy_debris(_debris_here())
	elif not _in_arena and not _in_fantasy and _near(_bank_pos, BankBox.REACH):
		_open_bank()
	elif _near(_lifeguard_pos, LIFEGUARD_RANGE):
		_open_customizer()
	elif not _field.nearest(_player.global_position).is_empty():
		_pick_up(_field.nearest(_player.global_position))
	elif not _vendor_near().is_empty():
		_buy_crate(_vendor_near())
	elif _slot_near() != null:
		_open_slots(_slot_near())
	elif _games.spot_near(_player.global_position) != "":
		_games.open(_games.spot_near(_player.global_position))
	elif _tcg.spot_near(_player.global_position):
		_tcg.open()
	elif _ptables.near(_player.global_position) >= 0:
		_ptables.open(_ptables.near(_player.global_position))
	elif _shop.near(_player.global_position):
		_shop.open()
	elif _pool.near(_player.global_position) >= 0:
		_pool.player_name = _profile_name
		_pool.open(_pool.near(_player.global_position))
	elif _darts.near(_player.global_position) >= 0:
		_darts.player_name = _profile_name
		_darts.open(_darts.near(_player.global_position))
	elif _near_prizes():
		_open_prizes()
	elif _near_pachinko():
		_launch_pachinko()
	elif _near(_crow_a_pos, CROW_RANGE):
		_feed_crow()
	elif _near(_crow_b_pos, CROW_RANGE):
		_start_flight(_crow_b, _crow_b_pos, _crow_a_land, _island_spawn)
	elif _port_painting_near() != "":
		port_travel()
	elif _near_painting_fantasy():
		_enter_fantasy()
	elif _hub_course.is_finite() and _near(_hub_course, PAINTING_RANGE):
		travel("course")  # (polish1 item 19)
	elif _sea_painting.is_finite() and _near(_sea_painting, PAINTING_RANGE):
		if _sea_open():
			_enter_sea()
	elif _ng_lectern.is_finite() and _near(_ng_lectern, 2.5):
		_ng_use()
	elif _near_fantasy_exit():
		_leave_fantasy()
	elif _in_fantasy:
		_fantasy.interact()
	elif _in_sea and _sea.interact():
		pass
	elif _near_painting():
		_open_board()
	elif _reward != null and not _reward.is_chest_open() and _near(_reward.chest_position(), REWARD_RANGE):
		_open_chest()
	elif _reward != null and _reward.is_door_ready() and _near(_reward.door_position(), REWARD_RANGE):
		_leave_arena()


func _slot_near() -> SlotMachine:
	for m in _slot_machines:
		if _near(m.global_position, SLOT_RANGE):
			return m
	return null


func _update_pots() -> void:
	for m in _slot_machines:
		m.set_pot(_jackpot)
	_slot_screen.set_pot(_jackpot)


func _open_slots(machine: SlotMachine) -> void:
	_slot_machine = machine
	var refill: Dictionary = _casino_cfg["free_refill"]
	if _wallet.balance < int(refill["below"]):
		_wallet.balance = int(refill["to"])
		_player_hud.notice("The casino tops you up to %d free chips." % _wallet.balance)
	_player.look_at_point(machine.global_position + Vector3(0, 1.5, 0))
	_player.controls_enabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_slot_screen.open(_wallet.balance, _jackpot)
	if net != null:
		net.slots.ask_pot()


func _close_slots() -> void:
	if _slot_pending.has("asked"):  # left before the host answered: the chips come back
		_wallet.add(int(_slot_pending["cost"]))
		_slot_pending = {}
		_slot_screen.set_busy(false)
	_player.controls_enabled = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_slot_machine.set_screen("FREE PLAY  -  press F")
	save_profile()


func _on_slot_spin(bet: int) -> void:
	var cost := _slot_math.cost(bet)
	if _slot_machine.is_busy() or not _slot_pending.is_empty() or not _wallet.spend(cost):
		return
	if net != null and net.slots.is_client():  # online the host keeps the lobby's pot and rolls our spin
		var ask_id := Time.get_ticks_msec()
		_slot_pending = {"asked": bet, "cost": cost, "id": ask_id}
		_slot_screen.set_busy(true)
		_slot_screen.show_state(_wallet.balance, _jackpot, "Spinning...")
		net.slots.ask_spin(bet)
		get_tree().create_timer(5.0).timeout.connect(func() -> void:  # no answer (the host left): chips back
			if _slot_pending.has("asked") and int(_slot_pending["id"]) == ask_id:
				_on_slot_rolled([], -1, false))
		return
	var r := _host_slot_spin(bet)
	_slot_pending = {"result": {"total": r["total"], "jackpot_won": r["jackpot_won"]}}
	if net != null:
		net.slots.tell_pot(_jackpot)
		if bool(r["jackpot_won"]):
			net.slots.tell_jackpot(int(r["total"]))
	_start_reels(r["stops"], cost)


# Rolls one spin against the pot (ours alone, the lobby's as host): grows the pot by the stake, and a jackpot empties
# it back to the seed at once (so two spins can never both take it). {} when the bet is not one of the machine's.
func _host_slot_spin(bet: int) -> Dictionary:
	var allowed := false
	for b: Variant in _slot_math.bets:
		allowed = allowed or int(b) == bet
	if not allowed:
		return {}
	var grown := _slot_math.grow_pool(_jackpot, _slot_math.cost(bet))
	var stops := _slot_math.random_stops(_rng)
	var result := _slot_math.evaluate(stops, bet, grown)
	_jackpot = _slot_math.jackpot_seed if bool(result["jackpot_won"]) else grown
	_update_pots()
	return {"stops": stops, "total": int(result["total"]), "jackpot_won": bool(result["jackpot_won"])}


# Client: the host's roll of our spin.
func _on_slot_rolled(stops: Array, total: int, jackpot_won: bool) -> void:
	if not _slot_pending.has("asked"):
		return
	var cost := int(_slot_pending["cost"])
	if total < 0 or stops.size() != 3:  # refused (too quick, or the host did not know the bet): chips back
		_wallet.add(cost)
		_slot_pending = {}
		_slot_screen.set_busy(false)
		_slot_screen.show_state(_wallet.balance, _jackpot, "Try again.")
		return
	_slot_pending = {"result": {"total": total, "jackpot_won": jackpot_won}}
	var typed: Array[int] = []
	for v: Variant in stops:
		typed.append(int(v))
	_start_reels(typed, cost)


func _start_reels(stops: Array[int], cost: int) -> void:
	_slot_screen.set_busy(true)
	_slot_screen.show_state(_wallet.balance, _jackpot, "Spinning...")
	_slot_machine.set_screen("BET %d   spinning..." % cost)
	_slot_machine.spin_to(stops)


# The lobby's pot from the host (a client keeps its own saved pot aside while online).
func _on_lobby_pot(value: float) -> void:
	if net == null or not net.slots.is_client():
		return
	if _solo_jackpot < 0.0:
		_solo_jackpot = _jackpot
	_jackpot = value
	_update_pots()


func _on_slot_finished() -> void:
	if _slot_pending.is_empty():
		return
	var result: Dictionary = _slot_pending["result"]
	_slot_pending = {}
	var won := int(result["total"])
	var message := "No win this time."
	var big := false
	if won > 0:
		_wallet.add(won)
		message = "You win %d chips!" % won
	if result["jackpot_won"]:  # (the pot was emptied when the spin was rolled)
		big = true
		_progress.count("jackpots", 1)
		_progress_notices(0)
		message = "JACKPOT!  +%d chips" % won
	if won > 0:
		_slot_machine.flash_win(big)
	_slot_machine.set_screen("WIN %d" % won if won > 0 else "no win")
	_slot_screen.set_busy(false)
	_slot_screen.show_state(_wallet.balance, _jackpot, message)
	save_profile()


# Holding the interact key at the console keeps launching balls (after a short delay, then fast).
func _near_pachinko() -> bool:
	return _pachinko != null and _near(_pachinko.console_position(), PACHINKO_RANGE)


func _hold_pachinko(delta: float) -> void:
	var busy: bool = _customizer.visible or _slot_screen.visible or _games.is_open() or _tcg.is_open() or _ptables.is_open() or _shop.is_open() or _prize_screen.visible or _darts.is_open() or _pool.is_open() or _inventory_screen.visible
	if busy or not Input.is_action_pressed("interact") or not _near_pachinko():
		_pachinko_hold = 0.0
		_pachinko_held_s = 0.0
		return
	_pachinko_hold += delta
	_pachinko_held_s += delta
	if _pachinko_hold >= PACHINKO_HOLD_DELAY:
		_pachinko_hold -= PACHINKO_HOLD_EVERY
		_launch_pachinko()


func _launch_pachinko() -> void:
	var cost: int = _pachinko.ball_cost()
	if not _wallet.can_afford(cost):
		var refill: Dictionary = _casino_cfg["free_refill"]
		if _wallet.balance < int(refill["below"]):
			_wallet.balance = int(refill["to"])
			_coins_dirty = true
			_player_hud.notice("The casino tops you up to %d free chips." % _wallet.balance)
		else:
			_player_hud.notice("Not enough chips (a ball costs %d)." % cost)
		return
	if _pachinko.launch():
		_wallet.spend(cost)
		_coins_dirty = true
		_pachinko_pot += float(cost) * float(_pachinko_cfg["jackpot"]["share"])  # every ball grows the pot
		_pachinko.set_pot(_pachinko_pot)
	else:
		_player_hud.notice("The board is full, wait for balls to land.")


func _on_pachinko_landed(pocket: int, coins: int, pocket_name: String) -> void:
	var kind := _pachinko.pocket_kind(pocket)
	if coins > 0:
		coins += floori(float(coins) * PachinkoSim.streak_bonus(_pachinko_cfg, _pachinko_held_s))  # (polish1 item 168) the hot streak of a long hold
		_wallet.add(coins)
	if kind == "fever":
		var fever: Dictionary = _pachinko_cfg["fever"]
		_pachinko.start_fever(float(fever["seconds"]), int(fever["free_balls"]))
		_player_hud.notice("FEVER! %d free gold balls: land %d in the JACKPOT to win the pot" % [int(fever["free_balls"]), int(_pachinko_cfg["jackpot"]["lamps"])])
	elif kind == "ticket":
		var n := int(_pachinko_cfg["tickets_per_pocket"])
		_prize_tickets += n
		_player_hud.notice("%s: +%d chips, +%d prize ticket%s (%d)" % [pocket_name, coins, n, "" if n == 1 else "s", _prize_tickets])
	elif coins > 0:
		_player_hud.notice("%s: +%d chips" % [pocket_name, coins])
	_coins_dirty = true


# (polish1 item 75) Every jackpot lamp lit in one fever: the pot and a stack of prize tickets.
func _on_pachinko_jackpot() -> void:
	var jack: Dictionary = _pachinko_cfg["jackpot"]
	var won := int(_pachinko_pot)
	_wallet.add(won)
	_prize_tickets += int(jack["tickets"])
	_pachinko_pot = float(jack["seed"])
	_pachinko.set_pot(_pachinko_pot)
	_player_hud.notice("PACHINKO JACKPOT! +%d chips and +%d prize tickets" % [won, int(jack["tickets"])])
	_coins_dirty = true


func _near_prizes() -> bool:
	return _pachinko != null and _near(_pachinko.prize_position(), PACHINKO_RANGE)


func _open_prizes() -> void:
	_player.controls_enabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_prize_screen.open(_prize_tickets)


func _close_prizes() -> void:
	_prize_screen.visible = false
	_player.controls_enabled = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	save_profile()


func _on_prize_redeem(id: String) -> void:
	var left := PrizeBook.redeem(_pachinko_cfg["prizes"], id, _prize_tickets, _cards, _cases, DataStore.load_json("res://data/tcg/packs.json"))
	if left < 0:
		_prize_screen.show_result("Not enough tickets.", false)
		return
	_prize_tickets = left
	var prize := PrizeBook.find(_pachinko_cfg["prizes"], id)
	var where := "Collection" if String(prize["gives"]).begins_with("tcg:") else "CASES tab"
	_prize_screen.show_result("%s added (see your %s)." % [String(prize["name"]), where], true)
	_prize_screen.refresh(_prize_tickets)
	save_profile()


func _feed_crow() -> void:
	var food: String = _crow_cfg["food_item"]
	if _player.inventory.remove(food, 1) == 0:
		_player_hud.notice("Bring the crow some %s." % _player.items.item_name(food))
		return
	_fed += 1
	_eat_time = 1.2
	if _casino.is_empty():  # (polish1 item 162) the crowd's models load on worker threads before the flight builds the club
		RiggedBody.prefetch()
	_player.refresh_held()
	if _fed >= int(_crow_cfg["worms_needed"]):
		_fed = 0
		_player_hud.notice("The crow gobbles it up and spreads its wings...")
		_start_flight(_crow_a, _crow_a_pos, _crow_b_land, _club_spawn)
	else:
		_player_hud.notice("The crow gobbles the worm (%d/%d)" % [_fed, int(_crow_cfg["worms_needed"])])


# (polish1 item 70) A crow carries the player from its perch `from` to the landing spot `to` (beside, never onto, the
# crow perched over there), looked at from a chase camera: RISE on the spot (a trip to the club builds the club's inside
# a piece a frame meanwhile: no loading picture), CRUISE out over the sea and in again, LAND, the rider steps off, then
# the crow flies off empty and is back on its own perch. `dest_spawn` tells which way the trip goes.
func _start_flight(source: Node3D, from: Vector3, to: Vector3, dest_spawn: Vector3) -> void:
	if _flight_phase == "leave":  # the last crow is still flying off: it is home at once
		_flight_src.visible = true
	_flight_steps = []
	if dest_spawn == _club_spawn and _casino.is_empty():
		_flight_steps = _club_build_steps()
	_flight_t = 0.0
	_flight_phase = "rise"
	_flight_phase_t = 0.0
	_flight_from = from
	_flight_to = to
	_flight_dest = dest_spawn
	_plan_flight()
	_flight_src = source
	source.visible = false
	_ride_crow.visible = true
	_ride_crow.global_transform = source.global_transform
	_player.carried = true
	_player.controls_enabled = false
	_flight_prev_view = _player.third_person
	_player.set_third_person(true)  # (the body shows on the crow; the chase camera is what is seen)
	var eye := get_viewport().get_camera_3d()
	if eye != null:
		_flight_cam.global_transform = eye.global_transform
		_flight_cam.fov = eye.fov
	_flight_cam.current = true


# The cruise curve (cubic Bezier): out over the sea from the perch, high over the water, then in over the sea to the
# landing spot. u 0..1.
func _flight_curve(u: float) -> Vector3:
	var way := Vector3(_flight_to.x - _flight_from.x, 0.0, _flight_to.z - _flight_from.z).normalized()
	var p0 := _flight_from + Vector3(0.0, _flight_up, 0.0)
	var p3 := _flight_to + Vector3(0.0, _flight_down, 0.0)
	var p1 := p0 + way * 60.0
	p1.y = _flight_high
	var p2 := _flight_to - way * 70.0
	p2.y = lerpf(p3.y, _flight_high, 0.6)
	var v := 1.0 - u
	return p0 * v * v * v + p1 * 3.0 * v * v * u + p2 * 3.0 * v * u * u + p3 * u * u * u


# (polish1 item 162) The flight keeps `clearance` metres over trees, rocks and roofs: it rises on the spot above
# everything within 30 m of the perch, ends its cruise above everything within 30 m of the landing spot and comes
# straight down there, and its high points go up until no point of the curve passes lower than that over what is under it.
func _plan_flight() -> void:
	var clear := float(_crow_cfg.get("clearance", 4.0))
	_flight_up = maxf(3.0, _top_round(_flight_from) - _flight_from.y + clear)
	_flight_down = maxf(0.0, _top_round(_flight_to) - _flight_to.y + clear)
	_flight_high = maxf(_flight_from.y, _flight_to.y) + float(_crow_cfg["altitude"])
	for attempt in 6:
		var short := 0.0
		for i in range(1, 48):
			var p := _flight_curve(float(i) / 48.0)
			short = maxf(short, _top_at(p.x, p.z) + clear - p.y)
		if short <= 0.0:
			break
		_flight_high += short * 1.5 + 2.0


# The highest solid thing within 30 m of a spot (rings of rays).
func _top_round(at: Vector3) -> float:
	var top := _top_at(at.x, at.z)
	for ring: float in [10.0, 20.0, 30.0]:
		for k in 8:
			var a := TAU * float(k) / 8.0
			top = maxf(top, _top_at(at.x + cos(a) * ring, at.z + sin(a) * ring))
	return top


# The top of whatever solid stands at x, z (a ray straight down from high up); far below when nothing does (the sea).
func _top_at(x: float, z: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, 400.0, z), Vector3(x, -60.0, z))
	q.exclude = [_player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return (hit["position"] as Vector3).y if not hit.is_empty() else -60.0


func _fly(delta: float) -> void:
	_flight_t += delta
	_flight_phase_t += delta
	var way := Vector3(_flight_to.x - _flight_from.x, 0.0, _flight_to.z - _flight_from.z).normalized()
	match _flight_phase:
		"rise":
			if not _flight_steps.is_empty():  # one piece of the club a frame while the crow lifts off
				var t_step := Time.get_ticks_usec()
				(_flight_steps.pop_front() as Callable).call()
				_flight_step_ms.append(float(Time.get_ticks_usec() - t_step) / 1000.0)  # (dev status, polish1 item 162)
			var r := clampf(_flight_phase_t / (float(_crow_cfg["rise_seconds"]) * clampf(_flight_up / 6.0, 1.0, 3.0)), 0.0, 1.0)  # (a high rise takes longer)
			_ride_crow.global_position = _flight_from + Vector3(0.0, _flight_up * smoothstep(0.0, 1.0, r), 0.0)
			_turn_crow_toward(_ride_crow.global_position + way, delta * 2.5)
			CrowModel.pose(_ride_crow, CrowModel.FLAP, _flight_t)
			if r >= 1.0 and _flight_steps.is_empty():
				_flight_phase = "cruise"
				_flight_phase_t = 0.0
		"cruise":
			var u := smoothstep(0.0, 1.0, clampf(_flight_phase_t / float(_crow_cfg["flight_seconds"]), 0.0, 1.0))
			var pos := _flight_curve(u)
			_ride_crow.global_position = pos
			var ahead := _flight_curve(minf(u + 0.01, 1.0))
			if Vector2(ahead.x - pos.x, ahead.z - pos.z).length() > 0.05:
				_turn_crow_toward(Vector3(ahead.x, pos.y, ahead.z), delta * 6.0)
			CrowModel.pose(_ride_crow, CrowModel.FLAP, _flight_t)
			if u >= 1.0:
				_flight_phase = "land"
				_flight_phase_t = 0.0
		"land":  # (polish1 item 162) straight down from over the trees round the landing spot
			var down_s := float(_crow_cfg["land_seconds"]) * clampf(_flight_down / 4.0, 1.0, 3.0)
			var d := smoothstep(0.0, 1.0, clampf(_flight_phase_t / maxf(down_s - 0.4, 0.01), 0.0, 1.0))
			_ride_crow.global_position = _flight_to + Vector3(0.0, _flight_down * (1.0 - d), 0.0)
			CrowModel.pose(_ride_crow, CrowModel.FLAP if _flight_phase_t < (down_s - 0.4 if _flight_down > 0.0 else 0.4) else CrowModel.IDLE, _flight_t)
			if _flight_phase_t >= down_s:
				_step_off()
				return
		"leave":  # the crow, empty, flies off over the sea it came from and is back on its own perch
			var w := _flight_phase_t
			_ride_crow.global_position = _flight_to + Vector3(0.0, 1.5 * w + 0.6 * w * w, 0.0) - way * (2.0 * w * w + 6.0 * w)
			_turn_crow_toward(_ride_crow.global_position - way, delta * 3.0)
			CrowModel.pose(_ride_crow, CrowModel.FLAP, _flight_t)
			if w >= float(_crow_cfg["leave_seconds"]):
				_ride_crow.visible = false
				_flight_src.visible = true
				_flight_t = -1.0
				_flight_phase = ""
			return
	_player.global_position = _ride_crow.to_global(CrowModel.SADDLE)
	_player.look_at_point(_ride_crow.to_global(CrowModel.SADDLE + Vector3(0.0, 1.6, -20.0)))
	var want := _ride_crow.to_global(Vector3(0.0, float(_crow_cfg["cam_up"]), float(_crow_cfg["cam_back"])))
	_flight_cam.global_position = _flight_cam.global_position.lerp(want, 1.0 - exp(-3.0 * delta))
	_flight_cam.look_at(_ride_crow.to_global(Vector3(0.0, 3.0, -6.0)), Vector3.UP)


# A crow is carrying us (its flight off afterwards, empty, leaves us free).
func _crow_carrying() -> bool:
	return _flight_t >= 0.0 and _flight_phase != "leave"


func _turn_crow_toward(point: Vector3, weight: float) -> void:
	var from := _ride_crow.global_position
	if Vector2(point.x - from.x, point.z - from.z).length() < 0.01:
		return
	var aim := Transform3D(Basis.IDENTITY, from).looking_at(Vector3(point.x, from.y, point.z), Vector3.UP).basis.get_rotation_quaternion()
	var now := _ride_crow.global_basis.get_rotation_quaternion()
	_ride_crow.global_basis = Basis(now.slerp(aim, clampf(weight, 0.0, 1.0)))


# The rider steps off beside the landed crow, facing inland; our own view and controls come back, then the crow leaves.
func _step_off() -> void:
	var side := _ride_crow.global_basis.x * float(_crow_cfg["dismount"])
	_player.carried = false
	_player.teleport(Vector3(_flight_to.x + side.x, _flight_to.y + 0.1, _flight_to.z + side.z), 0.0)
	_player.look_at_point(Vector3(_flight_dest.x, _flight_dest.y + 1.6, _flight_dest.z))
	_player.set_third_person(_flight_prev_view)
	_player.use_own_camera()
	_player.controls_enabled = true
	_flight_phase = "leave"
	_flight_phase_t = 0.0


# Vendor kiosk within reach: its crate dictionary, or {}.
func _vendor_near() -> Dictionary:
	if _casino.is_empty():
		return {}
	for v: Node3D in _casino["vendors"]:
		if _near(v.global_position, VENDOR_RANGE):
			return v.crate
	return {}


func _buy_crate(crate: Dictionary) -> void:
	var price := int(crate["price"])
	if not _wallet.can_afford(price):
		_player_hud.notice("A %s costs %d chips (you have %d)." % [crate["name"], price, _wallet.balance])
		return
	if String(crate["id"]) != "bronze" and (_crate_sure_id != String(crate["id"]) or Time.get_ticks_msec() > _crate_sure_until):  # (polish1 item 72) Silver and Gold ask first
		_crate_sure_id = String(crate["id"])
		_crate_sure_until = Time.get_ticks_msec() + 4000
		_player_hud.notice("Are you sure? Press [%s] again to buy the %s for %d chips." % [InputSetup.label(settings, "interact"), crate["name"], price])
		return
	_crate_sure_id = ""
	_wallet.spend(price)  # (polish1 item 72) the crate goes to the Cases tab, opened there
	_cases.add(String(crate["id"]))
	_progress.count("vendor_buys", 1)
	_progress_notices(0)
	save_profile()
	_player_hud.notice("%s added to your cases (%d). Open it on your player card [%s] > Cases." % [crate["name"], _cases.count(String(crate["id"])), InputSetup.label(settings, "card")])


# --- crates: the Cases tab and the opening screen (polish1 item 72) ---

func _crate_def(id: String) -> Dictionary:
	for c: Dictionary in _crates:
		if String(c["id"]) == id:
			return c
	return {}


func _show_case(id: String) -> void:
	if _cases.count(id) <= 0:
		_opening.close()
		return
	_opening.show_case(_crate_def(id), _cases.count(id))


# OPEN: the crate is spent and its gun rolled and put in the bag at once (saved: quitting mid-spin loses nothing);
# the reel then shows it. The reel's other guns are rolled the same way, so it shows what the crate can give.
func _open_case(id: String) -> void:
	var crate := _crate_def(id)
	if crate.is_empty() or _free_slots() == 0:
		_player_hud.notice("Inventory full: make room first.")
		return
	if not _cases.take(id):
		return
	var band := ItemLevel.island_band()
	var roll := func() -> Dictionary: return GunGen.generate(_player.gun_db, _rng, float(crate["luck"]) * _luck_mult(), "", "", String(crate["min_tier"]), ItemLevel.roll(_rng, band.x, band.y))
	var gun: Dictionary = roll.call()
	var knife_odds := float((KnifeSkin.rules().cfg.get("drops", {}) as Dictionary).get(id, 0.0))
	if _rng.randf() < knife_odds or _force_knife:  # (polish1 D5b) the rare special item: a skinned knife takes the gun's place
		var item: Dictionary = KnifeSkin.rules().roll(_rng)
		_knife_locker.add(item)
		gun = {"knife": item}
		_force_knife = false
	else:
		_player.inventory.add_gun(gun)
		_player.refresh_held()
	var camo := _camo_locker.roll(_rng, id)  # (polish1 D5a) the second reel: a camo, its own item in the Camos tab
	_camo_locker.add(camo)
	_stats.add_to("cases_by_crate", id)  # (polish1 item 170) the Combat Report's Cases section, counted at the roll (quitting mid-spin keeps it)
	if gun.has("knife"):
		_stats.add("case_knives")
	else:
		_stats.add_to("case_gun_tiers", String(gun.get("tier", "grey")))
	_stats.add_to("case_camo_tiers", String(_camo_locker.look(String(camo.get("id", ""))).get("tier", "green")))
	save_profile()
	var reel: Array = []
	var win := 40 + _rng.randi_range(0, 4)
	for i in win + 6:
		reel.append(gun if i == win else ({"knife": {}} if _rng.randf() < 0.035 else roll.call()))  # (a gold star tile now and then, as in CS)
	var camo_reel: Array = []
	var camo_win := 44 + _rng.randi_range(0, 4)
	for i in camo_win + 8:
		camo_reel.append(camo if i == camo_win else _camo_locker.roll(_rng, id))
	_opening.left = _cases.count(id)
	_opening.spin(reel, win, camo_reel, camo_win)


func _case_landed(id: String) -> void:
	var gun := _opening.winner()
	if gun.get("knife") is Dictionary and not (gun["knife"] as Dictionary).is_empty():  # (polish1 D5b) a knife: always told to the lobby
		var item: Dictionary = gun["knife"]
		var fin: Dictionary = KnifeSkin.rules().finish(String(item["finish"]))
		var look: Dictionary = KnifeSkin.rules().pattern_look(item)
		var knife_line := "a %s | %s%s from a %s" % [KnifeModels.db().name_of(String(item["type"])), String(fin.get("name", "")), (" (" + String(look["name"]) + ")") if String(look["name"]) != "" else "", String(_crate_def(id).get("name", "crate"))]
		if net == null or not net.can_send() or net.is_host():
			_chat.add_line("%s unboxed %s!" % [_profile_name, knife_line], Color(1.0, 0.82, 0.3))
		if net != null:
			net.chat.announce_unbox(knife_line + "!")
		_knife_tab.refresh()
		_case_tab.refresh()
		_camo_tab.refresh()
		return
	var tier := String(gun.get("tier", "grey"))
	var line := "a %s from a %s" % [GunStats.display_name(_player.gun_db, gun), String(_crate_def(id).get("name", "crate"))]
	if ItemIcons.TIER_ORDER.find(tier) >= ItemIcons.TIER_ORDER.find("gold"):  # gold and up: told to the lobby
		if net == null or not net.can_send() or net.is_host():  # (a joiner hears its own line back from the host)
			_chat.add_line("%s unboxed %s!" % [_profile_name, line], Color(1.0, 0.82, 0.3))
		if net != null:
			net.chat.announce_unbox(line + "!")
	var camo := _opening.camo_winner()  # (polish1 D5a) a legendary or pony camo is told to the lobby too
	var look := _camo_locker.look(String(camo.get("id", "")))
	if not look.is_empty() and String(look["tier"]) in ["gold", "pony"]:
		var camo_line := "a %s %s camo" % [String(_player.gun_db.tier(String(look["tier"]))["name"]), String(look["name"])]
		if net == null or not net.can_send() or net.is_host():
			_chat.add_line("%s unboxed %s!" % [_profile_name, camo_line], Color(1.0, 0.82, 0.3))
		if net != null:
			net.chat.announce_unbox(camo_line + "!")
	_case_tab.refresh()
	_camo_tab.refresh()


# (polish1 D5b part 2) The knife power's needs that only the session can meet.
func _hook_knife_powers() -> void:
	if _player.knife_powers != null and not _player.knife_powers.is_connected("wants", _knife_wants):
		_player.knife_powers.connect("wants", _knife_wants)


func _knife_wants(a: Dictionary) -> void:
	var at := _player.global_position
	match String(a["do"]):
		"pull_loot":
			_field.pull(at, float(a["radius"]))
		"chips":
			_wallet.balance += int(a["chips"])
			if bool(a.get("ticket", false)):
				_prize_tickets += 1
			_player_hud.notice("Lucky Stub: +%d chips%s" % [int(a["chips"]), " and a prize ticket" if bool(a.get("ticket", false)) else ""])
		"party_ammo":
			_player.refill_pools(float(a["share"]))
			if net != null:
				net.party.send("knife_ammo", at, Vector3(float(a["share"]), float(a["reach"]), 0.0))
			_player_hud.notice("Party Ammo!")
		"marks":
			if net != null:
				net.party.send("knife_marks", at, Vector3(float(a["radius"]), float(a["seconds"]), 0.0))
		"revive_near":
			if net == null or not net.can_send():
				return
			for peer: int in net.downs.states:
				var body: Node3D = net.player_node(peer)
				if String(net.downs.states[peer]) == "down" and body != null and body.global_position.distance_to(at) <= float(a["reach"]):
					net.downs.ask_revive(peer, true)
					_player.knife_powers.get("fx").call("revive_used", Time.get_ticks_msec() / 1000.0, float(a["then_cool"]))
					_player_hud.notice("Party Revive!")
					return
		"slot":
			var sym := String(a["symbol"])
			match sym:
				"cherries":
					_player.refill_pools(0.25)
				"bells":
					_player.health.heal(float(_player.health.max_hp) * 0.25)
				"bar":
					_player.self_fx.start_shield(Time.get_ticks_msec() / 1000.0, 8.0, float(_player.health.max_hp) * 0.3)
				"777":
					if _rounds.active and (net == null or not net.can_send() or net.is_host()):
						_drop_power(_powerups.pick(_rng), at + (-_player.global_basis.z) * 2.0)
					else:  # (a joiner cannot drop a power-up: the host does that) a full refill and heal instead
						_player.refill_pools(1.0)
						_player.health.heal(float(_player.health.max_hp))
			_player_hud.callout({"cherries": "CHERRIES: AMMO", "bells": "BELLS: HEALTH", "bar": "BAR: ARMOUR", "777": "777!"}.get(sym, sym), Color(1.0, 0.82, 0.3), "coin")
		"notice":
			_player_hud.callout(String(a["text"]), Color(1.0, 0.82, 0.3), "star")


# (polish1 D5c) Alone or hosting: every player in the session has the data's chance of a mask of `source`; ours is
# kept here, the others' are sent (the host decides loot).
func _roll_masks(drop_key: String, source: String, why: String) -> void:
	var peers: Array = [0] if (net == null or not net.can_send()) else (net.roster as Dictionary).keys()
	for peer: Variant in peers:
		var id := MaskModel.db().roll_drop(drop_key, source, _rng)
		if id == "":
			continue
		if int(peer) == 0 or int(peer) == net.my_id():
			give_mask(id, why)
		else:
			net.rounds.give_mask(int(peer), id)


# (polish1 D5b) A boss died: alone or hosting, every player in the session has the boss chance of a skinned knife.
func _boss_knives() -> void:
	var odds := float((KnifeSkin.rules().cfg.get("drops", {}) as Dictionary).get("boss", 0.0))
	var peers: Array = [0] if (net == null or not net.can_send()) else (net.roster as Dictionary).keys()
	for peer: Variant in peers:
		if _rng.randf() >= odds:
			continue
		var item: Dictionary = KnifeSkin.rules().roll(_rng)
		if int(peer) == 0 or int(peer) == net.my_id():
			_on_knife_given(item)
		else:
			net.rounds.give_knife(int(peer), item)


# A skinned knife from a boss (rolled here when alone / hosting, by the host when joined): kept and told.
func _on_knife_given(item: Dictionary) -> void:
	if KnifeSkin.rules().check(item) != "" or not _knife_locker.add(item):
		return
	var fin: Dictionary = KnifeSkin.rules().finish(String(item["finish"]))
	var look: Dictionary = KnifeSkin.rules().pattern_look(item)
	var line := "a %s | %s%s from a boss" % [KnifeModels.db().name_of(String(item["type"])), String(fin.get("name", "")), (" (" + String(look["name"]) + ")") if String(look["name"]) != "" else ""]
	_player_hud.callout("KNIFE DROP!", TierStyle.color(_player.gun_db, String(fin.get("tier", "gold")), 0.0), "star")
	_chat.add_line("%s got %s!" % [_profile_name, line], Color(1.0, 0.82, 0.3))
	if net != null and net.can_send():
		net.chat.announce_unbox(line + "!")
	_knife_tab.refresh()
	save_profile()


# (polish1 D5c) The Masks tab: wear mask `id` ("" = take it off); the look goes to the lobby like any look change.
func _wear_mask(id: String) -> void:
	if not _mask_locker.wear(id):
		return
	var look: Dictionary = _player.appearance.duplicate()
	look["mask"] = id
	_player.set_appearance(look)
	look_changed.emit(_player.appearance)
	_mask_tab.refresh()
	_sounds.call("play", "upgrade_done")
	_player_hud.notice("Wearing the %s mask" % MaskModel.db().name_of(id) if id != "" else "Mask off")
	save_profile()


# (polish1 D5c) Every mask an unlocked achievement gives (the hero masks) that this player does not own yet.
func _achievement_masks() -> void:
	for mid: String in MaskModel.db().achievement_due(_progress.unlocked):
		if not _mask_locker.has(mid):
			var ach: Dictionary = _progress.achievement_defs().get(String(MaskModel.db().mask(mid).get("achievement", "")), {})
			give_mask(mid, "for %s" % String(ach.get("name", "an achievement")))


# (polish1 D5c) A mask comes to this player (boss drop, reward, trade): kept, told, and the tab redrawn.
func give_mask(id: String, why: String) -> bool:
	if not _mask_locker.add(id):
		return false
	_player_hud.callout("MASK: %s" % MaskModel.db().name_of(id).to_upper(), Color(1.0, 0.82, 0.3), "star")
	_chat.add_line("%s got the %s mask%s!" % [_profile_name, MaskModel.db().name_of(id), (" " + why) if why != "" else ""], Color(1.0, 0.82, 0.3))
	_mask_tab.refresh()
	save_profile()
	return true


# (polish1 D5b) The Knives tab: carry skinned knife `index` (-1 = the character's own rolled knife).
func _equip_knife(index: int) -> void:
	_knife_locker.equip(index)
	_player.set_knife_skin(_knife_locker.carried())
	_hook_knife_powers()
	_knife_tab.own_knife = _player.knife
	_knife_tab.refresh()
	_sounds.call("play", "upgrade_done")
	var k := _knife_locker.carried()
	_player_hud.notice("Carrying %s" % ("%s | %s" % [KnifeModels.db().name_of(String(k["type"])), String(KnifeSkin.rules().finish(String(k["finish"])).get("name", ""))] if not k.is_empty() else "your own " + KnifeModels.db().name_of(_player.knife)))
	save_profile()


# (polish1 D5a) The Camos tab: put camo `index` on a gun in a holster or the backpack (one use; replaces its old camo).
func _apply_camo(index: int, where: Dictionary) -> void:
	var gun: Dictionary = _player.inventory.holster_gun(int(where["holster"])) if where.has("holster") else _player.inventory.gun_at(int(where.get("slot", -1)))
	if gun.is_empty():
		return
	var on_gun := _camo_locker.use(index)
	if on_gun.is_empty():
		return
	gun["camo"] = on_gun
	if where.has("holster"):
		_player.inventory.set_holster_gun(int(where["holster"]), gun)
	_player.refresh_held()
	_sounds.call("play", "upgrade_done")
	_player_hud.notice("%s applied to %s" % [String(_camo_locker.look(String(on_gun["id"]))["name"]), GunStats.display_name(_player.gun_db, gun)])
	save_profile()
	_camo_tab.refresh()


# (polish1 D5a part 3) The skins menu of a rolled gun in a holster or the backpack.
func _open_skins(where: Dictionary) -> void:
	var gun := _skins_gun(where)
	if gun.is_empty():
		return
	_skins_where = where
	_inventory_screen.covered = true
	_skins_menu.open(gun)


func _skins_gun(where: Dictionary) -> Dictionary:
	return _player.inventory.holster_gun(int(where["holster"])) if where.has("holster") else _player.inventory.gun_at(int(where.get("slot", -1)))


func _skins_apply_challenge(id: String) -> void:
	var gun := _skins_gun(_skins_where)
	if gun.is_empty() or not _camo_chal.done(gun, id):
		return
	gun["camo"] = CamoChallenges.camo_for(gun, id)
	_skins_changed(gun, "%s applied" % String(_camo_locker.look(id).get("name", id)))


func _skins_remove() -> void:
	var gun := _skins_gun(_skins_where)
	if gun.is_empty() or not gun.has("camo"):
		return
	gun.erase("camo")
	_skins_changed(gun, "Camo removed")


func _skins_changed(gun: Dictionary, note: String) -> void:
	if _skins_where.has("holster"):
		_player.inventory.set_holster_gun(int(_skins_where["holster"]), gun)
	_player.refresh_held()
	_sounds.call("play", "upgrade_done")
	_player_hud.notice(note)
	save_profile()
	_skins_menu.refresh()
	_camo_tab.refresh()


func _pick_up(drop: Dictionary) -> void:
	if int(drop["shared"]) != 0:  # a gun another player may be reaching for too: the host says who gets it (_on_drop_granted)
		if _free_slots() == 0:
			_player_hud.notice("Inventory full: make room first.")
		else:
			net.drops.take(int(drop["shared"]))
		return
	if drop.has("item") and not (drop.get("arm", {}) as Dictionary).is_empty():  # a rolled armour piece
		var piece := {"id": String(drop["item"]), "count": 1, "arm": drop["arm"]}
		if not _player.inventory.add_armour(piece):
			_player_hud.notice("Inventory full: make room first.")
			return
		_field.take(drop)
		save_profile()
		_player_hud.notice("Picked up %s" % ArmourStats.display_name(_player.items, piece, String(_player.gun_db.tier(String(drop["arm"]["tier"]))["name"])))
		return
	if drop.has("item"):  # a piece of armour, or worms from an island boss
		var id := String(drop["item"])
		var count := int(drop.get("count", 1))
		var left := int(_player.inventory.add(id, count))
		if left >= count:
			_player_hud.notice("Inventory full: make room first.")
			return
		_field.take(drop)
		if left > 0:  # what did not fit stays lying
			_field.spawn_item(id, _player.items.item_name(id), Color(1.0, 0.6, 0.7), _player.global_position + _player.global_basis.z * -1.0, left)
		save_profile()
		_player_hud.notice("Picked up %s%s" % [_player.items.item_name(id), "" if count - left <= 1 else " x%d" % (count - left)])
		return
	if _player.inventory.add_gun(drop["gun"]):
		var gun: Dictionary = _field.take(drop)
		_stats.add("guns_picked_up")
		_player.refresh_held()
		save_profile()
		_player_hud.notice("Picked up %s" % GunStats.display_name(_player.gun_db, gun))
	else:
		_player_hud.notice("Inventory full: make room first.")


# An enemy died: roll its gun drops (wave luck, elite and boss floors) and drop them where it fell.
func _on_enemy_killed(where: Vector3, enemy_id: String, elite: String, wave: int) -> void:
	if is_instance_valid(_director.last_killed) and _director.last_killed.has_meta("boss_fight"):
		return  # (sea step 10) a super boss: every player in its arena gets its XP and loot (game/sea_boss.gd ended -> boss_kill_xp)
	_player.on_enemy_killed(elite, enemy_id)
	var lucky := _rng.randf() < _perks.num("double_kill_chance", 0.0)  # Lucky Strike: this kill pays double
	if lucky:
		_score.mult *= 2
	var by_gun := String(_score.blow) != "melee" and String(_score.blow) != "other" and _player.hand_index() >= 0  # (read before kill() resets nothing: the blow is still ours)
	var by_knife := String(_score.blow) == "melee"
	if String(_score.blow) != "other":  # our kill (online somebody else's is "other"): the record
		_count_kill(enemy_id, elite, String(_score.blow))
	var paid := _score.kill()  # paid by how the blow landed (the player sets `blow` around its hits); nothing in Aurelind
	var in_hand_gun: Dictionary = _player.inventory.holster_gun(_player.hand_index()) if by_gun else {}
	if by_gun and paid > 0 and GunGen.count_kill(in_hand_gun):
		_player.refresh_wkills()  # W kills: the gun in hand counts it
		_stats.best("wkills_best", float(in_hand_gun["wkills"]))
	if by_gun and paid > 0 and not in_hand_gun.is_empty():
		_camo_kill(in_hand_gun, where, elite, enemy_id)
	if by_knife and paid > 0 and _player.knife_powers != null:  # (polish1 D5b part 2) the knife's power answers the kill
		_hook_knife_powers()
		_player.knife_powers.call("on_kill", where)
	if enemy_id.begins_with("boss") and (net == null or not net.can_send() or net.is_host()):  # (polish1 D5b) the host rolls each player a knife from a boss
		_boss_knives()
		_roll_masks("boss", "boss", "from a boss")  # (polish1 D5c) and a boss mask
	elif elite != "" and (net == null or not net.can_send() or net.is_host()):
		_roll_masks("elite", "elite", "from an elite")
	if by_knife and paid > 0:  # (polish1 D5b) the carried skinned knife counts it: its level comes from these
		var up := _knife_locker.count_kill()
		if up > 0:
			var fin: Dictionary = KnifeSkin.rules().finish(String(_knife_locker.carried()["finish"]))
			_player_hud.callout("%s  LEVEL %d" % [String(fin.get("name", "KNIFE")).to_upper(), up], TierStyle.color(_player.gun_db, String(fin.get("tier", "gold")), 0.0), "star")
			_player.set_knife_skin(_knife_locker.carried())  # (its damage grows with the level)
			save_profile()
	if lucky:
		_score.mult = maxi(_score.mult >> 1, 1)
	if paid > 0 and _player.hand_index() >= 0 and _rng.randf() < _perks.num("ammo_chance", 0.0):  # Scavenger: rounds for the gun in hand
		var in_hand: String = _player.inventory.holster_body(_player.hand_index())
		if in_hand != "":
			_player.pools.give(in_hand, ceili(float(_player.pools.size_of(in_hand)) * _perks.num("ammo_share", 0.0)))
	var kill_counters: Array = ["kills"]
	var xp_kind := "kill"
	if elite != "":
		kill_counters.append("elite_kills")
		xp_kind = "elite"
	if enemy_id == "boss" or enemy_id.begins_with("boss_"):
		kill_counters.append("boss_kills")
		xp_kind = "boss"
	var island_kill: bool = is_instance_valid(_director.last_killed) and _director.last_killed.has_meta("island")
	var arena_kill: bool = is_instance_valid(_director.last_killed) and _director.last_killed.has_meta("arena")  # one of a run's waves (ours, or the host's shown here)
	var sea_kill: bool = is_instance_valid(_director.last_killed) and _director.last_killed.has_meta("sea")  # a pirate crewman: his plunder is on deck (game/sea_crews.gd), no drops
	var guns: Array = []  # the fantasy world has its own drops; the island's enemies drop no guns
	if arena_kill or (_in_arena and not island_kill):
		if _in_arena:  # every player in the run rolls his own loot for every death he sees (a host who is not in the run: none)
			guns = _colosseum_drops(where, enemy_id, elite != "", wave)
	elif not _in_fantasy and not island_kill and not sea_kill:
		guns = DropRules.roll_drops(_player.gun_db, _drops_cfg, _rng, enemy_id, elite != "", wave, _luck_mult(), ItemLevel.for_wave(wave))
	if not enemy_id.begins_with("boss") and not sea_kill and DropRules.pony_roll(_drops_cfg, _rng):  # the one gun any trash anywhere can leave (a weak pony: the island's level)
		guns.append(GunGen.generate(_player.gun_db, _rng, 0.0, "", "pony", "", ItemLevel.for_round(_rounds.rules.number) if island_kill else ItemLevel.for_wave(wave)))
	if island_kill and _quest_host() and _reforge.turning(_time):  # (polish1 D4e) the tide wheel's ritual: kills near it while it turns
		var counted := _reforge.killed_at(Vector2(where.x - Island.CENTER.x, where.z - Island.CENTER.z), _reforge_spots["tide_wheel"], _time)
		if counted == "done":
			_reforge_announce("tide_wheel", false)
		elif counted == "kill" and net != null:
			net.rounds.tell_reforge(_reforge.to_dict(_time), "kill")
	if island_kill and _quest_host():  # the main quest: its boss, or a kill by the brine jars
		if _director.last_killed.has_meta("quest_boss") and _quest.boss_killed():
			_quest_advance()
		elif _quest.kind() == "kills" and Vector2(where.x - Island.CENTER.x, where.z - Island.CENTER.z).distance_to(_quest_spots[String(_quest.current()["id"])]) <= float(_quest.current()["radius"]):
			if _quest.killed_near():
				_quest_advance()
			else:
				_show_quest()
				if net != null:
					net.rounds.tell_quest(_quest.to_dict(), -1)
	if island_kill and enemy_id.begins_with("boss"):  # worms (data/island_rounds.json boss.drops): every machine that sees the boss die drops its player's own
		var row := 0
		for item_id: String in _rounds.rules.boss_drops():
			row += 1
			_field.spawn_item(item_id, _player.items.item_name(item_id), Color(1.0, 0.6, 0.7), where + Vector3(-0.8 * float(row), 0.0, 0.5), int(_rounds.rules.boss_drops()[item_id]))
	if island_kill and _rounds.active and (enemy_id.begins_with("boss") or not _blasting):  # alone or hosting: maybe a power-up, always from a boss
		var power := _powerups.roll_drop(_rng, enemy_id.begins_with("boss"), _perks.num("power_drop_mult", 1.0))
		if power != "":
			_drop_power(power, where)
	for i in guns.size():
		var gun: Dictionary = guns[i]
		_field.spawn(gun, where + Vector3(0.6 * float(i), 0.0, 0.0))
		var tier := String(gun["tier"])
		if tier == "rainbow" or tier == "pony":
			_player_hud.notice("%s DROP!" % String(_player.gun_db.tier(tier)["name"]).to_upper())
			kill_counters.append("rare_drops")
			_stats.add("rare_drops")
	_award(xp_kind, kill_counters)


# A kill in the colosseum: the guns it leaves by the wave's loot (core/colosseum_rules.gd); armour and the last
# boss's treasure are dropped here as well.
func _colosseum_drops(where: Vector3, enemy_id: String, elite: bool, wave: int) -> Array:
	var forced: bool = is_instance_valid(_director.last_killed) and _director.last_killed.has_meta("forced_elite")  # All Elite's trait is not an elite's drop
	var kind := "boss" if enemy_id.begins_with("boss") else ("elite" if (elite and not forced) else "trash")
	if _run_fx.has("death_blast_radius"):  # Bad Blood: it blows up where it fell
		_explosives.show_flash(where, float(_run_fx["death_blast_radius"]))
		if _player.global_position.distance_to(where) <= float(_run_fx["death_blast_radius"]):
			_player.struck_from = where
			_player.take_damage(float(_run_fx["death_blast_damage"]), "fire")
	var loot := _luck_mult() * _colosseum.loot_mult(_run_mods) * float(_banners.boost(_run_banner, "luck"))
	var guns: Array = []
	for tier: String in _colosseum.kill_tiers(_rng, wave, kind, loot, float(_banners.boost(_run_banner, "pony"))):
		var pick := _banners.gun_pick(_run_banner, _rng)  # a banner's maker / gun for most of them
		guns.append(GunGen.generate(_player.gun_db, _rng, 0.0, pick[1], tier, "", ItemLevel.for_wave(wave), pick[0]))
	var things: Array[String] = []
	if _colosseum.armour_drops(_rng, kind, loot * float(_banners.boost(_run_banner, "armour"))):  # a rolled piece (sea step 1f): the wave's tier band and item level
		var pieces := _player.items.armour_drops()
		var piece := pieces[_rng.randi_range(0, pieces.size() - 1)]
		var rare := "%s+%s" % [piece, String(_colosseum.cfg["loot"]["armour"]["slot_trait"])]
		var base := rare if (_colosseum.armour_has_slot(_rng) and _player.items.has_item(rare)) else piece
		var tier := GunGen.pick_tier(_player.gun_db, _rng, 0.0, _colosseum.band_tier(wave))
		_drop_armour(ArmourGen.generate(_player.items, _rng, tier, ItemLevel.for_wave(wave), base), where + Vector3(0.7, 0.0, 0.0))
	var treasure := _colosseum.treasure(_rng, wave, kind, loot * float(_banners.boost(_run_banner, "treasure")))
	if treasure != "":
		things.append(treasure)
		_player_hud.callout(_player.items.item_name(treasure), Color(1.0, 0.85, 0.3))
	for i in things.size():
		var tint: Array = _player.items.stats(things[i]).get("color", [0.8, 0.8, 0.82])
		_field.spawn_item(things[i], _player.items.item_name(things[i]), Color(tint[0], tint[1], tint[2]), where + Vector3(0.0, 0.0, 0.7 * float(i + 1)))
	return guns


# Lays a rolled armour piece on the ground: its name in its tier's colour.
func _drop_armour(stack: Dictionary, where: Vector3) -> void:
	var arm: Dictionary = stack["arm"]
	var tier := String(arm["tier"])
	_field.spawn_item(String(stack["id"]), ArmourStats.display_name(_player.items, stack, String(_player.gun_db.tier(tier)["name"])), TierStyle.color(_player.gun_db, tier, 0.0), where, 1, arm)


# Gun luck multiplier from Fortune points and the Lucky Find trait.
func _luck_mult() -> float:
	return 1.0 + (_progress.bonus("luck_pct") + (float(_player.knife_powers.call("luck_pct")) if _player.knife_powers != null else 0.0)) / 100.0  # (+ Loot Chaser)


func _open_chest() -> void:
	_reward.open_chest()
	_award("chest", ["chests"])
	_stats.add("chests")
	var found: Array[String] = []
	var lost := false
	for drop in LootRoll.roll(_loot_tables["arena_chest"], _rng):
		var left: int = _player.inventory.add(drop["id"], drop["count"])
		lost = lost or left > 0
		found.append("%s x%d" % [_player.items.item_name(drop["id"]), drop["count"] - left])
	var chest := _colosseum.chest_tiers(int(_colosseum.ticket(_run_ticket)["waves"]), _run_mods)  # by the ticket: one tier above its last wave
	for _more in int(_banners.boost(_run_banner, "chest_guns", 0)):  # a banner's fuller chest
		chest.append(chest[0])
	for tier: String in chest:
		var pick := _banners.gun_pick(_run_banner, _rng)
		var gun := GunGen.generate(_player.gun_db, _rng, 0.0, pick[1], tier, "", ItemLevel.for_wave(int(_colosseum.ticket(_run_ticket)["waves"])), pick[0])
		if _player.inventory.add_gun(gun):
			found.append(GunStats.display_name(_player.gun_db, gun))
		else:
			lost = true
	var waves := int(_colosseum.ticket(_run_ticket)["waves"])
	var smokes := _smoke.chest_count(waves, int(_colosseum.ticket(_colosseum.ticket_count() - 1)["waves"]))
	if smokes > 0:
		var left_over: int = _player.inventory.add(String(_smoke.cfg["item"]), smokes)
		lost = lost or left_over > 0
		if left_over < smokes:
			found.append("%s x%d" % [_player.items.item_name(String(_smoke.cfg["item"])), smokes - left_over])
	var chest_mask := MaskModel.db().roll_drop("chest", "loot", _rng)  # (polish1 D5c) a world-loot mask now and then
	if chest_mask != "" and give_mask(chest_mask, "from a chest"):
		found.append("the %s mask" % MaskModel.db().name_of(chest_mask))
	_player.refresh_held()
	save_profile()
	_player_hud.notice("Found: " + ", ".join(found) + ("  (inventory full, some was left behind)" if lost else ""))


# --- the colosseum: a run is bought at the painting (game/colosseum_board.gd), core/colosseum_rules.gd decides ---

func _open_board() -> void:
	_board.open(_score.points)
	_player.controls_enabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _close_board() -> void:
	_board.close()
	_player.controls_enabled = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# "Go in" on the board: the buyer pays and the whole party goes. Online the host sends everybody. banner = the id of
# a rotating banner ticket ("" = a plain one).
func _on_ticket_chosen(ticket: int, mods: PackedStringArray, banner: String = "") -> void:
	var run := _banner_run(ticket, mods, banner)
	ticket = int(run[0])
	mods = run[1]
	banner = String(run[2])
	var price := int(_colosseum.ticket(ticket)["price"])
	if not _score.can_afford(price):
		_player_hud.notice("That ticket costs %d points (you have %d)." % [price, _score.points])
		return
	_close_board()
	if net != null and net.rounds.is_client():
		net.rounds.ask_run(ticket, mods, banner)
		return
	_start_run(ticket, mods, _my_id(), banner)
	if net != null:
		net.rounds.tell_run(ticket, mods, _my_id(), banner)


# A banner run as [ticket, modifiers, banner id]: the banner's ticket length and its modifiers on top of the ticked
# ones. A banner no longer on the board (or unknown) is a plain run of the ticket asked for.
func _banner_run(ticket: int, mods: PackedStringArray, banner: String) -> Array:
	var entry := _banners.find(banner) if banner != "" and _banners.is_live(banner, Time.get_unix_time_from_system()) else {}
	if entry.is_empty():
		return [ticket, mods, ""]
	for i in _colosseum.ticket_count():
		if int(_colosseum.ticket(i)["waves"]) == int(entry["waves"]):
			ticket = i
	return [ticket, _banners.run_mods(entry, mods), banner]


# The party goes into the colosseum: whoever bought the ticket pays; everybody on the islands and on his feet goes.
func _start_run(ticket: int, mods: PackedStringArray, buyer: int, banner: String = "") -> void:
	if ticket < 0 or ticket >= _colosseum.ticket_count():
		return
	_run_banner = _banners.find(banner)
	var entry: Dictionary = _colosseum.ticket(ticket)
	if buyer == _my_id():
		_score.spend(int(entry["price"]))
		save_profile()
	run_note = "arena %s, aurelind %s, down %s, flying %s, on the islands %s" % [_in_arena, _in_fantasy, _player.downed, _crow_carrying(), _on_island(_player.global_position)]
	if _in_arena or _in_fantasy or _player.downed or _crow_carrying() or not _on_island(_player.global_position):
		if net != null and net.can_send() and net.is_host() and not _director.running():  # the run is the host's, also when the host stays out of it
			_run_ticket = ticket
			_run_mods = mods
			_director.run_fx = _colosseum.effects(mods)
			_director.shared_run = true
			_director.start(int(entry["waves"]))
		return  # not there to go along
	if _seat >= 0:
		_leave_boat(true)
	if _board.visible:
		_close_board()
	_stats.add("colosseum_runs")
	_enter_arena(ticket, mods)
	_player_hud.notice("%s: %d waves%s" % [String(_run_banner.get("title", entry["name"])), int(entry["waves"]), "" if buyer == _my_id() else " (%s bought the ticket)" % String(net.roster.get(buyer, "a teammate"))])


# Into the arena for a run of that ticket. Dying there sends you back to the island with nothing lost.
func _enter_arena(ticket: int, mods: PackedStringArray) -> void:
	_run_ticket = ticket
	_run_mods = mods
	_in_arena = true
	_player.pools.fill_all()  # every colosseum run starts with full pools
	_set_run_fx(_colosseum.effects(mods))
	var place := 0  # online the party stands side by side, not inside each other
	if net != null and net.can_send():
		var ids: Array = net.roster.keys()
		ids.sort()
		place = maxi(ids.find(_my_id()), 0)
	_player.teleport(ARENA_SPAWN + Vector3(float(place % 3 - 1) * 2.2, 0.0, float(floori(float(place) / 3.0)) * 2.2), 0.0)
	if net != null and net.rounds.is_client():
		_director.follow_run(int(_colosseum.ticket(ticket)["waves"]))  # online the run is the host's: its waves are shown here
	elif not (_director.running() and _director.shared_run):  # (a host already running the party's run just joins it)
		_director.shared_run = net != null and net.can_send()
		_director.start(int(_colosseum.ticket(ticket)["waves"]))
	_player_hud.play_fade()


# A run's modifiers take hold (or, with {}, let go): on us, on the HUD, on the arena's light and air. Enemies and
# waves read `_run_fx` through the wave director.
func _set_run_fx(fx: Dictionary) -> void:
	var had_look := _run_fx.has("fog") or _run_fx.has("blackout")
	_run_fx = fx
	_director.run_fx = fx
	_player.set_run_fx(fx)
	_player_hud.blind = fx.has("blind")
	_bars.visible = not fx.has("hide_bars")
	_fuse_wave = 0
	_still = 0.0
	if fx.has("ammo_start"):  # Dry Mags: part of every pool stays outside
		for body: String in _player.pools.bodies():
			_player.pools.take(body, floori(float(_player.pools.left(body)) * (1.0 - float(fx["ammo_start"]))))
	if had_look or fx.has("fog") or fx.has("blackout"):
		apply_settings()  # sky, fog and sun as the look has them (and the islands' weather lets go of them)
	if fx.has("fog"):
		_render_style.env.fog_enabled = true
		_render_style.env.fog_density = float(fx["fog"])
		_render_style.env.fog_light_color = Color(0.04, 0.04, 0.05) if fx.has("blackout") else Color(0.62, 0.6, 0.55)
		_render_style.env.fog_sky_affect = 1.0
		_render_style.env.fog_aerial_perspective = 0.0
	if fx.has("blackout"):
		_render_style.sun.light_energy *= 0.03
		_render_style.env.ambient_light_energy *= 0.08
		_render_style.env.background_energy_multiplier = 0.03
		if _torch == null:
			_torch = SpotLight3D.new()
			_torch.spot_range = 26.0
			_torch.spot_angle = 34.0
			_torch.light_energy = 6.0
			_torch.shadow_enabled = false
			_player.hand_parent().add_child(_torch)
	elif _render_style.env.background_energy_multiplier != 1.0:
		_render_style.env.background_energy_multiplier = 1.0
	if _torch != null:
		_torch.visible = fx.has("blackout")
	if _ring != null:
		_ring.visible = false
	_ring_radius = 0.0


# Every frame of a run with modifiers: the ones that need a clock (Short Fuse, Toxic Sand, Closing Ring).
# --- the colosseum run online: the host's wave director runs it for everybody (game/net_rounds.gd shows it) ---

const RUN_REACH := 90.0  # metres from the arena's middle (the world's origin) that count as being in the run
const RUN_EMPTY_SECONDS := 4.0
var _run_retarget := 0.0
var _run_empty := 0.0


# The bodies in the colosseum: ours while we are in the run, and the others' standing in the arena.
func _run_bodies() -> Array:
	var out: Array = []
	if _in_arena and not _player.downed and _player.health.hp > 0.0:
		out.append(_player)
	if net != null and net.can_send():
		for body: Node3D in net.target_nodes():
			if Vector2(body.global_position.x, body.global_position.z).length() < RUN_REACH:
				out.append(body)
	return out


# Hosting a run: every wave enemy goes after the nearest body in the arena; nobody left in it ends the run.
func _host_run(delta: float) -> void:
	if not _director.running() or not _director.shared_run or not _director.follow.is_empty() or net == null or not net.can_send() or not net.is_host():
		_run_empty = 0.0
		return
	_run_retarget -= delta
	if _run_retarget > 0.0:
		return
	_run_retarget = 0.5
	var bodies := _run_bodies()
	if bodies.is_empty():
		_run_empty += 0.5
		if _run_empty >= RUN_EMPTY_SECONDS and not _in_arena:
			_director.reset()  # everybody died or went home: the run is over
		return
	_run_empty = 0.0
	for enemy: Variant in (_director.enemy_list() as Array):
		if not is_instance_valid(enemy) or not (enemy as Node).has_meta("arena") or bool((enemy as Node).get("puppet")):
			continue
		var best: Node3D = bodies[0]
		for body: Node3D in bodies:
			if body.global_position.distance_squared_to((enemy as Node3D).global_position) < best.global_position.distance_squared_to((enemy as Node3D).global_position):
				best = body
		(enemy as Node3D).call("set_target", best)


func _run_modifiers(delta: float) -> void:
	var wave := _director.wave_number()
	if _run_fx.has("wave_seconds") and wave > 0 and _director.follow.is_empty():  # (online the host's machine sends the late pack in)
		if wave != _fuse_wave:
			_fuse_wave = wave
			_fuse_left = float(_run_fx["wave_seconds"])
			_fuse_late = false
		elif _director.enemies_left() > 0 and not _fuse_late:
			_fuse_left -= delta
			if _fuse_left <= 0.0:  # too slow: elites more, of whatever this wave is made of
				_fuse_late = true
				var pack: Array[String] = []
				var kinds: Array = (_director.enemy_list() as Array).filter(func(e: Variant) -> bool: return is_instance_valid(e) and not String((e as Node).get("enemy_id")).begins_with("boss"))
				for i in int(_run_fx.get("late_pack", 0)):
					pack.append(String((kinds[i % kinds.size()] as Node).get("enemy_id")) if not kinds.is_empty() else "chaser")
				_director.send_in(pack)
				_player_hud.notice("Too slow: %d more come in." % pack.size())
	if _run_fx.has("still_seconds"):
		_still = _still + delta if Vector2(_player.velocity.x, _player.velocity.z).length() < 0.5 else 0.0
		if _still >= float(_run_fx["still_seconds"]):
			_still -= 1.0  # and again every second we keep standing
			_player.status.apply(String(_run_fx["still_element"]), 0.0)
			_player_hud.notice("The sand poisons you: keep moving.")
	if _run_fx.has("ring_start") and wave > 0:
		var last := maxi(_director.wave_count() - 1, 1)
		var radius := lerpf(float(_run_fx["ring_start"]), float(_run_fx["ring_end"]), clampf(float(wave - 1) / float(last), 0.0, 1.0))
		if not is_equal_approx(radius, _ring_radius):
			_ring_radius = radius
			_show_ring(radius)
		_ring_tick += delta
		if _ring_tick >= 0.5:
			if Vector2(_player.global_position.x, _player.global_position.z).length() > radius:
				_player.take_damage(float(_run_fx["ring_dps"]) * _ring_tick, "fire")
			_ring_tick = 0.0


# The ring of fire at that radius round the arena's middle: 64 flame cones in one MultiMesh.
func _show_ring(radius: float) -> void:
	if _ring == null:
		var flame := CylinderMesh.new()
		flame.top_radius = 0.0
		flame.bottom_radius = 0.35
		flame.height = 1.6
		flame.radial_segments = 6
		flame.rings = 1
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color = Color(1.0, 0.5, 0.12)
		flame.material = glow
		var flames := MultiMesh.new()
		flames.transform_format = MultiMesh.TRANSFORM_3D
		flames.mesh = flame
		flames.instance_count = 64
		_ring = MultiMeshInstance3D.new()
		_ring.multimesh = flames
		_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_ring)
	for i in 64:
		var angle := TAU * float(i) / 64.0
		_ring.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(cos(angle) * radius, 0.8, sin(angle) * radius)))
	_ring.visible = true


func _on_player_died() -> void:
	_progress.count("deaths", 1)
	_stats.add("deaths")
	_progress_notices(0)
	if _in_arena:
		_leave_arena()
	elif _in_fantasy:
		_player.teleport(_fantasy.haven_world(), 0.0)  # you wake up in the nearest town
		_fantasy.enter(_player.global_position)
		_player_hud.play_fade()
	elif _in_sea and _sea != null:  # (sea step 10, LOCKED death rule) at sea: you wake at the home port, gear kept
		_sea.dungeons.reset_indoor()
		_player.teleport(_sea.spawn_world(_party_slot()), 0.0)
		_player_hud.notice("You wake at the home port.")
	else:
		if (net == null or not net.can_send()) and _rounds.rules.number > 0:  # alone, going down ends the run
			_score.downs += 1
			_end_run(_rounds.rules.number, _player.died_at, true)
		elif _out:  # online, nobody came: everything carried stays where we lay, and we wait for the next round
			_drop_pack(_player.died_at)
			save_profile()
		_player.teleport(_island_spawn, 0.0)
		_player.downed = _out  # out = untouchable and unseen until the next round starts, watching the others
		if _out:
			_watch_next()


# --- sea step 12: a new host after the old one left ---

# A boss fight that began again after the host left: whoever lay downed or out in it is up again.
func boss_reset_after_migration() -> void:
	if _boss_down or _out:
		boss_over(false)


# --- sea step 11: THE CROSSING (LOCKED: fog-bank handoff, every winning run, sailing back starts a fresh run, NG+) ---

func _run_crossing(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var deciding: bool = not (net != null and net.rounds.is_client())
	if _quest.done() and not _crossing.active:  # (the quest done while we were elsewhere, or loaded done: the U-boat waits)
		_crossing.start()
	_crossing.step(delta, Vector2(_boat.x, _boat.z), deciding and _builds.built(_boat_thing), cam.global_position if cam != null else _player.global_position, _weather)
	if _ng_armed > 0.0:
		_ng_armed -= delta
	if not _in_sea or _sea == null:
		return
	var ccfg: Dictionary = _crossing.cfg
	var back: Dictionary = ccfg["back"]
	var here: Vector3 = _sea.local_of(_player.global_position)
	var to_bank := Vector2(here.x - float(back["at"][0]), here.z - float(back["at"][1])).length()
	var near_bank := clampf(1.0 - (to_bank - float(back["radius"])) / 160.0, 0.0, 1.0)
	_cross_fog = maxf(_cross_fog - delta, 0.0)
	var arrive := _cross_fog / maxf(float(ccfg["sea_fog_s"]), 0.1)
	_sea.look.crossing_fog = 1.0 + (float(ccfg["sea_fog_mult"]) - 1.0) * maxf(arrive, near_bank * near_bank)
	if _backdrop != null and is_instance_valid(_backdrop):
		_backdrop_t -= delta
		var fade := clampf(_backdrop_t / float(ccfg["backdrop"]["fade_s"]), 0.0, 1.0)
		(_backdrop.material_override as StandardMaterial3D).albedo_color.a = fade * 0.85
		if _backdrop_t <= 0.0:
			_backdrop.queue_free()
			_backdrop = null
	if _sea.ships.ship_aboard() != null and to_bank <= float(back["radius"]) and _sea.dungeons.where == "":
		_sail_back()


# The hub's sea painting opens for a player who crossed once, and for any guest (LOCKED batch 4: joiners who have not
# crossed can join the host's sea world; sea step 12d).
func _sea_open() -> bool:
	return _crossed or (net != null and net.can_send() and not net.is_host())


# The host (or a lone player) saw the boat stay in the fog bank: everyone's run is won, those aboard cross.
func _on_cross() -> void:
	var seats := PackedInt32Array(_boat.seats)
	if net != null and net.can_send():
		net.rounds.tell_crossing(seats)
	_cross_now(seats)


func _cross_now(aboard: PackedInt32Array) -> void:
	var me_aboard := aboard.has(_my_id())
	_crossing.stop()
	_player_hud.callout("RUN WON", Color(1.0, 0.85, 0.45))
	_player_hud.notice(String(_crossing.cfg["notice_won"]))
	_stats.add("island_wins")
	if _rounds.active:
		_rounds.stop()
	_clear_powers()
	_close_debris()  # the run's island state is set back (boat, quest, builds): the next run starts fresh
	if not me_aboard:
		save_profile()
		return
	_crossed = true
	_player_hud.notice(String(_crossing.cfg["notice_cross"]))
	_cross_to_sea()


# Out of the fog in the sea world: on the deck of the fleet's first ship, laid at the crossing's arrival (the host
# lays her; a client waits for her to be there), the sea thick with fog that thins, the island painted behind.
func _cross_to_sea() -> void:
	_enter_sea()
	var ccfg: Dictionary = _crossing.cfg
	var arr: Dictionary = ccfg["arrive"]
	var at := Vector2(float(arr["at"][0]), float(arr["at"][1]))
	var toward := Vector2(float(arr["toward"][0]), float(arr["toward"][1])) - at
	var ships: Array = _sea.ships.ships
	if ships.is_empty():
		_player_hud.notice("No ship in the fleet to come out on: you are at the home port.")
		save_profile()
		return
	var ship: Node3D = ships[clampi(int(arr["ship"]), 0, ships.size() - 1)]
	if not (net != null and net.rounds.is_client()):
		var st: Dictionary = ship.get("state")
		st["x"] = at.x
		st["z"] = at.y
		st["yaw"] = atan2(-toward.x, -toward.y)
		st["speed"] = 0.0
		st["anchored"] = true
	_cross_fog = float(ccfg["sea_fog_s"])
	_show_backdrop(ccfg["backdrop"], at)
	await get_tree().create_timer(0.6 if not (net != null and net.rounds.is_client()) else 2.0).timeout  # (a client: the host's ship states first)
	if not _in_sea:
		return
	var slot := _party_slot()
	_player.teleport(ship.call("deck_spot", [-1.2 + 0.8 * float(slot % 4), -1.0 - 1.2 * float(floori(float(slot) / 4.0))], 0.4), float(ship.get("state")["yaw"]))
	_player_hud.play_fade()
	save_profile()


func _show_backdrop(b: Dictionary, arrive: Vector2) -> void:
	if _backdrop != null and is_instance_valid(_backdrop):
		_backdrop.queue_free()
	_backdrop = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(float(b["size"][0]), float(b["size"][1]))
	_backdrop.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = PaintingArt.island_texture()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1, 1, 1, 0.85)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_fog = false
	_backdrop.material_override = mat
	_backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sea.add_to_sea(_backdrop)
	var spot := Vector3(float(b["at"][0]), float(b["y"]), float(b["at"][1]))
	_backdrop.position = spot
	var face := Vector2(arrive.x - spot.x, arrive.y - spot.z)
	_backdrop.rotation.y = atan2(face.x, face.y)  # (a quad faces +z: turned toward where we come out)
	_backdrop_t = float(b["fade_s"])


# The home fog at region 1's south edge: built with the sea (seen from afar).
func _build_home_bank() -> void:
	if _home_bank != null or _sea == null:
		return
	var back: Dictionary = _crossing.cfg["back"]
	_home_bank = FogBank.new()
	_sea.add_to_sea(_home_bank)
	_home_bank.call("build", float(back["radius"]) * 1.4, 12, 40.0, Color(0.86, 0.9, 0.93, 1.0))
	_home_bank.position = Vector3(float(back["at"][0]), 0.0, float(back["at"][1]))


# Sailed into the home fog: out on Wreck Cay's shore, where a fresh island run begins (LOCKED). The ship stays at sea.
func _sail_back() -> void:
	var back: Dictionary = _crossing.cfg["back"]
	_leave_sea()
	var cay: Vector2 = _land.islands[_land.index_of("wreck")]["at"]
	var spot := cay + Vector2(float(back["land_at"][0]), float(back["land_at"][1]))
	_player.teleport(Island.CENTER + Vector3(spot.x, _land.height_at(spot.x, spot.y) + 1.0, spot.y), 0.0)
	_player_hud.notice(String(back["notice"]))


# NEW GAME+ at the hub's lectern (LOCKED: opens after the Vault; the host's world; each NG+ adds item levels to sea
# enemies and loot and luck to sea loot; everything is kept).
func _ng_prompt(key: String) -> String:
	if not _vault_beaten:
		return "NEW GAME+ %d: opens once the Vault is beaten" % (Threat.ng + 1)
	if net != null and net.can_send() and not net.is_host():
		return "NEW GAME+ belongs to the host's world (now NG+ %d)" % Threat.ng
	if _ng_armed > 0.0:
		return "[%s] Again to begin NEW GAME+ %d" % [key, Threat.ng + 1]
	return "[%s] NEW GAME+ %d: sea enemies and loot +%d levels, better loot; you keep everything" % [key, Threat.ng + 1, int(Threat.ng_cfg()["item_levels"])]


func _ng_use() -> void:
	if not _vault_beaten or (net != null and net.can_send() and not net.is_host()):
		return
	if _ng_armed <= 0.0:
		_ng_armed = 4.0
		return
	_ng_armed = 0.0
	Threat.ng += 1
	if _sea == null:  # (the sea not built this session: its saved world carries the count)
		var saved: Dictionary = _dungeons_saved if _dungeons_saved is Dictionary else {}
		saved["_ng"] = Threat.ng
		_dungeons_saved = saved
	_player_hud.callout("NEW GAME+ %d" % Threat.ng, Color(1.0, 0.6, 0.3))
	save_profile()


func _build_ng_lectern(at: Vector3, yaw: float) -> void:
	var stand := Node3D.new()
	stand.position = at
	stand.rotation.y = yaw
	add_child(stand)
	var post := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.6, 1.1, 0.5)
	post.mesh = box
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.3, 0.2, 0.12)
	post.material_override = wood
	post.position = Vector3(0, 0.55, 0)
	stand.add_child(post)
	var top := MeshInstance3D.new()
	var slab := BoxMesh.new()
	slab.size = Vector3(0.8, 0.06, 0.6)
	top.mesh = slab
	top.material_override = wood
	top.position = Vector3(0, 1.15, 0)
	top.rotation.x = -0.3
	stand.add_child(top)
	var word := Label3D.new()
	word.text = "NEW GAME+"
	word.font_size = 40
	word.pixel_size = 0.006
	word.modulate = Color(1.0, 0.7, 0.35)
	word.outline_size = 8
	word.position = Vector3(0, 1.6, 0)
	word.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	stand.add_child(word)


# --- sea step 10: downed in a super boss fight (game/sea_boss.gd keeps the fight's downs on the host) ---

var _boss_down := false  # we went down in a boss fight (its downs, not the islands')


# In a super boss fight that is going on, in its arena (or lying in it).
func _boss_here() -> bool:
	return _in_sea and _sea != null and (_sea.dungeons.boss.fighting_here() or _boss_down)


# Out of the boss fight: the camera goes to a teammate still standing in the arena (none: we look on from where we lie).
func _boss_watch_next() -> void:
	if net == null or not net.can_send():
		return
	var ids: Array = []
	var arena := String(_sea.dungeons.where)
	for id: int in net.roster:
		var body: Node3D = net.player_node(id)
		if id != net.my_id() and body != null and _sea.dungeons.boss.state_of(id) == "up" and _sea.dungeons.dungeon_at(_sea.local_of(body.global_position)) == arena:
			ids.append(id)
	ids.sort()
	if ids.is_empty():
		_watched = 0
		_player.watch(null)
		return
	_watched = ids[(ids.find(_watched) + 1) % ids.size()]
	_player.watch(net.player_node(_watched))


# A super boss we fought in its arena fell (whoever struck the last blow): its kill XP and counters for us.
func boss_kill_xp() -> void:
	_award("boss", ["kills", "boss_kills"])


# The boss fight ended for us (game/sea_boss.gd ended): won = up again where we lie; wiped = everyone in the arena
# wakes at the home port (a stack of Dread for a death we had not paid yet).
func boss_over(wiped: bool) -> void:
	var was_out := _out
	var lying := _player.downed
	_boss_down = false
	_out = false
	_player.watch(null)
	if lying:
		_player.revive(1.0 if wiped else 0.5)
	if wiped:
		if not was_out:
			_player.add_dread()
		_sea.dungeons.reset_indoor()
		_player.teleport(_sea.spawn_world(_party_slot()), 0.0)
		_player_hud.play_fade()
		_player_hud.notice("The party fell. You wake at the home port (Dread %d: rest at the tavern to clear it)." % _player.dread)
	save_profile()


# --- online: down, helped up, out (game/net_downs.gd keeps the party's states on the host) ---

# Asked by the player the moment its health runs out: true = lie down and wait for a teammate instead of dying.
func _goes_down() -> bool:
	if _boss_here():  # (sea step 10) in a super boss fight a teammate can help us up, alone or not
		return true
	if _in_arena or _in_fantasy or not _on_island(_player.global_position) or _island_round() <= 0:
		return false
	return (net != null and net.can_send()) or _quick_revive_left()  # online; or alone with a Quick Revive self-revive left


# (polish1, director's option 3) Second Wind: low on health, a burst of speed and some health back, now and then.
func _second_wind_check() -> void:
	if not _perks.has("second_wind") or _player.downed or _time < _wind_ready or _player.health.hp <= 0.0:
		return
	if _player.health.hp / _player.health.max_hp >= _perks.num("burst_below", 0.3):
		return
	_wind_ready = _time + _perks.num("burst_cooldown", 45.0)
	_player.health.heal(_player.health.max_hp * _perks.num("burst_heal", 0.25))
	_player.second_wind(_perks.num("burst_seconds", 4.0))
	_player_hud.callout("SECOND WIND", Color(0.5, 0.83, 1.0), "feather")


# (batch 2-3) Alone with Quick Revive and a self-revive of this game still left.
func _quick_revive_left() -> bool:
	return _perks.has("quick_revive") and _quick_revives_used < int(_perks.cfg["perks"]["quick_revive"].get("self_revives", 3))


func _island_round() -> int:
	return net.rounds.round_number if net != null and net.rounds.is_client() else _rounds.rules.number


func _on_went_down() -> void:
	_score.downs += 1
	_stats.add("downs")
	if _boss_here():  # (sea step 10) the boss fight keeps its own downs (the host decides)
		_down_until = _time + float(_sea.dungeons.boss.downs_cfg()["seconds"])
		_boss_down = true
		_sea.dungeons.boss.report("down")
		_player_hud.notice("You are down: a teammate can help you up")
		return
	if net == null or not net.can_send():  # alone: Quick Revive (three a game) gets us up in a moment
		_quick_revives_used += 1
		var left := int(_perks.cfg["perks"]["quick_revive"].get("self_revives", 3)) - _quick_revives_used
		_self_revive_at = _time + float(_perks.cfg["perks"]["quick_revive"].get("self_revive_seconds", 3.0))
		_player_hud.callout("DOWN! QUICK REVIVE: %s" % ("%d LEFT" % left if left > 0 else "THE LAST ONE"), DOWN_RED, "cross")
		if left <= 0 and _perk_machines.has("quick_revive"):
			(_perk_machines["quick_revive"] as Node3D).visible = false  # COD-style: after the last self-revive the machine is gone
		_down_until = INF
		_lose_perks()
		return
	var hold_on := float(_perks.cfg["perks"]["quick_revive"].get("down_time_mult", 1.0)) if _perks.has("quick_revive") else 1.0  # (batch 2-3) Quick Revive online: hold on longer
	_lose_perks()
	_down_until = _time + float(_rounds.config()["downs"]["seconds"]) * hold_on
	net.downs.report("down")


# Nobody helped in time.
func _bleed_out() -> void:
	if _boss_down:  # (sea step 10) out of the boss fight: lying there till it ends, and a stack of Dread
		_out = true
		_sea.dungeons.boss.report("out")
		_player.add_dread()
		_player_hud.notice("Nobody came. You are out of this fight (Dread %d)." % _player.dread)
		_boss_watch_next()
		return
	_out = true
	net.downs.report("out")
	_player.finish_off()  # -> _on_player_died: the backpack is left and we watch the others
	_player_hud.notice("Nobody came. You are out until the next round.")


# Out of the round: the camera goes to the next teammate who is still standing on the islands (to nobody when there
# is none: then we look out from the spawn).
func _watch_next() -> void:
	var ids: Array = []
	for id: int in net.roster:
		var body: Node3D = net.player_node(id)
		if id != net.my_id() and body != null and net.downs.state_of(id) == "up" and _on_island(body.global_position):
			ids.append(id)
	ids.sort()
	if ids.is_empty():
		_watched = 0
		_player.watch(null)
		return
	var at := ids.find(_watched)
	_watched = ids[(at + 1) % ids.size()]
	_player.watch(net.player_node(_watched))


func _on_revived(share: float) -> void:
	if _player.downed and not _out:
		_boss_down = false
		_player.revive(share)
		_hurt_at = _time
		_player_hud.notice("You are back on your feet.")


func _on_gave_revive() -> void:
	_score.revives += 1
	_stats.add("revives")
	_player_hud.notice("You helped a teammate up.")


# The host ended the run for the whole party: nobody on the islands was left standing.
func _on_party_over(reached: int) -> void:
	var was_there := _player.downed or _out or (not _in_arena and not _in_fantasy and _on_island(_player.global_position))
	var lying := _player.downed and not _out
	var at := _player.global_position
	if _player.downed:
		_player.revive(1.0)
	_out = false
	_player.watch(null)
	if lying:
		_player.teleport(_island_spawn, 0.0)
	if was_there:
		_end_run(reached, at, lying)
	else:
		_player_hud.notice("The party's run on the islands ended in round %d." % reached)
		if _rounds.active:
			_rounds.stop()
		_clear_powers()
		_close_debris()


# Other players lying down are shown lying down; those who are out are not shown at all until they are back.
func _show_downs() -> void:
	for id: int in net.roster:  # (batch 2-3) a styled call-out for everyone when somebody goes down, is helped up or bleeds out
		var now: String = net.downs.state_of(id)
		var was := String(_down_seen.get(id, "up"))
		if now != was:
			var who := "YOU" if id == net.my_id() else String(net.roster[id]).to_upper()
			match now:
				"down":
					_player_hud.callout("%s %s DOWN" % [who, "ARE" if id == net.my_id() else "IS"], DOWN_RED, "cross")
				"out":
					_player_hud.callout("%s BLED OUT" % who, Color(0.6, 0.6, 0.62), "skull")
				_:
					if was == "down":
						_player_hud.callout("%s %s BACK UP" % [who, "ARE" if id == net.my_id() else "IS"], Color(0.45, 0.9, 0.5), "heart")
			_down_seen[id] = now
	for id: int in net.roster:
		var body: Node3D = net.player_node(id)
		if id != net.my_id() and body != null and body.has_method("set_down"):
			body.call("set_down", net.downs.state_of(id) == "down")
			body.visible = net.downs.state_of(id) != "out"
	if _out and (_watched == 0 or net.downs.state_of(_watched) != "up"):
		_watch_next()  # whoever we were watching went down too


# Standing by a downed teammate and holding the interact key helps them up (the host has the last word).
func _hold_revive(delta: float) -> void:
	_revive_target = 0
	if _player.downed:
		_revive_hold = 0.0
		return
	var boss := _boss_here()
	for id: int in (_sea.dungeons.boss.down_peers() if boss else net.downs.states.keys()):
		var body: Node3D = net.player_node(id)
		var lying: bool = _sea.dungeons.boss.state_of(id) == "down" if boss else net.downs.state_of(id) == "down"
		if id != net.my_id() and lying and body != null and _near(body.global_position, float(_sea.dungeons.boss.downs_cfg()["reach"]) if boss else net.downs.reach):
			_revive_target = id
			break
	if _revive_target == 0 or not Input.is_action_pressed("interact"):
		_revive_hold = 0.0
		return
	_revive_hold += delta
	var hold := float(_sea.dungeons.boss.downs_cfg()["hold"]) if boss else float(_rounds.config()["downs"]["hold"])
	if _revive_hold >= hold * _perks.num("revive_mult", 1.0):
		_revive_hold = 0.0
		if boss:
			_sea.dungeons.boss.ask_revive(_revive_target)
		else:
			net.downs.ask_revive(_revive_target)


# (batch 2-3) Downed teammates for the HUD's markers (seen through walls, held at the screen edge when off it): where
# each lies, the name, and how far our own help has got (0..1).
func _downed_marks() -> Array:
	var out: Array = []
	if net == null or not net.can_send():
		return out
	var boss := _boss_here()
	var hold := (float(_sea.dungeons.boss.downs_cfg()["hold"]) if boss else float(_rounds.config()["downs"]["hold"])) * _perks.num("revive_mult", 1.0)
	for id: int in (_sea.dungeons.boss.down_peers() if boss else net.downs.states.keys()):
		var lying: bool = _sea.dungeons.boss.state_of(id) == "down" if boss else net.downs.state_of(id) == "down"
		var body: Node3D = net.player_node(id)
		if id == net.my_id() or not lying or body == null:
			continue
		out.append({"at": body.global_position + Vector3(0.0, 0.7, 0.0), "name": String(net.roster.get(id, "")), "progress": clampf(_revive_hold / maxf(hold, 0.01), 0.0, 1.0) if id == _revive_target else 0.0})
	return out


# --- the island's rounds (game/island_rounds.gd runs them; core/round_rules.gd decides) ---

func _on_island(at: Vector3) -> bool:
	return _land.within(at.x - Island.CENTER.x, at.z - Island.CENTER.z)


# (low-end pass, director 2026-11-30) While nobody in the party stands on the island, its machines stop their
# per-frame work (perk machines, the rounds, the mystery box, the forge-press, power-ups lying about) and start again
# when someone comes back. Every machine decides for itself from where the players' bodies stand. The wave director
# and the loot field keep running: Aurelind uses them too.
func _island_rest(delta: float) -> void:
	_island_check_in -= delta
	if _island_check_in > 0.0 or _player == null:
		return
	_island_check_in = 0.5
	var anyone := _on_island(_player.global_position)
	if not anyone and net != null:
		for body: Node3D in net.target_nodes():
			if _on_island(body.global_position):
				anyone = true
				break
	if anyone != _island_resting:
		return
	_island_resting = not anyone
	var mode := Node.PROCESS_MODE_DISABLED if _island_resting else Node.PROCESS_MODE_INHERIT
	for machine: Node in _perk_machines.values():
		machine.process_mode = mode
	for node: Node in [_rounds, _box_node, _upgrade_node, _power_field]:
		node.process_mode = mode


# The players standing on the island: us and, when hosting, the others. Nobody = the rounds wait.
func _island_bodies() -> Array:
	var out: Array = []
	if _on_island(_player.global_position) and not _player.carried and not _first_look and not _player.downed:
		out.append(_player)
	if net != null and net.can_send() and net.is_host():
		for body: Node3D in net.target_nodes():
			if _on_island(body.global_position) and not (body.has_method("is_down") and bool(body.call("is_down"))):
				out.append(body)
	return out


# The run on the islands is over for us: the game-over screen, the character's best round, and everything carried
# stays behind in a backpack where we went down. The island starts again at round 1.
func _end_run(reached: int, at: Vector3, drop: bool) -> void:
	var record := reached > _best_round
	_best_round = maxi(_best_round, reached)
	_stats.add("island_games_over")
	_game_over.show_run(reached, _best_round, record, PackedStringArray(["Kills %d        Points earned %d" % [_score.kills - _run_kills, _run_earned], "Everything you carried lies in a backpack where you went down." if (drop or _pack != null) else "You were still standing: you keep what you carry."]))
	if drop:
		_drop_pack(at)
	if _rounds.active:
		_rounds.stop()
	_clear_powers()
	_close_debris()
	if _island_side():
		_player.teleport(_island_spawn, 0.0)  # nobody is left behind a way that just closed
	save_profile()


# Everything carried (ready guns and the whole bag; what is worn stays) is left in a backpack at `at`. A backpack
# still lying somewhere from last time is lost with all that is in it. A pistol goes into the empty hand.
func _drop_pack(at: Vector3) -> void:
	var bundle: Dictionary = _player.inventory.take_all()
	if _pack != null:
		_pack.queue_free()
		_pack = null
		_player_hud.notice("The backpack you left before is gone for good.")
	if InventoryState.bundle_size(bundle) > 0:
		var lies := _land.wash_up(at.x - Island.CENTER.x, at.z - Island.CENTER.z)  # went down in the water: it washes up on the sand
		if not _bridged(_land.island_near(lies.x, lies.z)):  # on an island only the boat reaches: the boat is gone with the run, so it washes up at the slipway
			lies = _land.wash_up(_build_benches[_boat_thing].x, _build_benches[_boat_thing].y)
		_place_pack(Island.CENTER + lies, bundle)
	for entry in DataStore.load_json("res://data/player.json")["starting_items"]:
		_player.inventory.add(String(entry[0]), int(entry[1]))
	_player.refresh_held()
	_player.refresh_equipment()
	_inventory_screen.in_hand = _player.hand_index()


# True when a bridge or sandbar goes to this island (the spawn island counts): it can be walked to.
func _bridged(island: int) -> bool:
	if island == 0:
		return true
	for way: Dictionary in _land.bridges:
		if int(way["from"]) == island or int(way["to"]) == island:
			return true
	return false


func _place_pack(at: Vector3, bundle: Dictionary) -> void:
	_pack = DroppedPack.new()
	_pack.bundle = bundle
	add_child(_pack)
	_pack.global_position = at


# Back at the backpack: what fits goes back to where it belongs (guns into free holsters first), the rest waits.
func _take_pack() -> void:
	var rest: Dictionary = _player.inventory.put_all(_pack.bundle)
	if InventoryState.bundle_size(rest) == 0:
		_pack.queue_free()
		_pack = null
		_player_hud.notice("You have your things back.")
	else:
		_pack.bundle = rest
		_player_hud.notice("%d things found no room and stay in the backpack." % InventoryState.bundle_size(rest))
	_on_inventory_changed()


func _on_round_started(number: int, kind: String) -> void:
	if _out:  # online: whoever bled out appears again when the next round starts
		_out = false
		_player.watch(null)
		_player.revive(1.0)
		_player.teleport(_island_spawn, 0.0)
		_player_hud.play_fade()
		net.downs.report("up")
		_player_hud.notice("You are back in.")
	_powerups.new_round()
	_shelters.rules.new_round()
	if number == 1:
		_player.pools.fill_all()  # a run starts with full pools
		_run_kills = _score.kills
		_run_earned = 0
	match kind:
		"boss":  # (polish1 item 51) the round in red chalk toward the top
			_player_hud.callouts.round_call(number, "something big is wading in")
			_sounds.call("play", "sting_boss")
		"special":
			_player_hud.callouts.round_call(number, "the sea is crawling")
			_sounds.call("play", "sting_special")
		_:
			_player_hud.callouts.round_call(number, "")
			_sounds.call("play", "sting_round")


func _on_round_ended(number: int, kind: String) -> void:
	var parting := String(_powerups.cfg.get("special_round_end", ""))
	if kind == "special" and _rounds.active and _powerups.has(parting):  # the last one of a special round leaves this
		_drop_power(parting, _director.last_killed.global_position if is_instance_valid(_director.last_killed) else _island_spawn)
	_player_hud.callouts.round_done(number)
	if _island_side():
		_stats.add("island_rounds")
	_sounds.call("play", "sting_round_end")
	save_profile()


# --- wall buys (data/archipelago.json wall_buys; game/wall_buy.gd is the board) ---

# The wall buy our player stands at, -1 = none.
func _wall_buy_here() -> int:
	if _in_arena or _in_fantasy or not _on_island(_player.global_position):
		return -1
	return _land.wall_buy_near(_player.global_position.x - Island.CENTER.x, _player.global_position.z - Island.CENTER.z, WallBuy.REACH, _player.global_position.y - Island.CENTER.y)


# True when one of our ready guns is of this body (plain or looted).
func _holds_body(body: String) -> bool:
	for i in _player.inventory.holster_count:
		if _player.inventory.holster_body(i) == body:
			return true
	return false


# Interact at a wall buy: the plain gun with a full pool, or (holding that kind already) its pool refilled for less.
# A bought gun takes a free ready slot, else the place of the gun in hand, which goes into the backpack.
func _buy_from_wall(index: int) -> void:
	var body := String(_land.wall_buys[index]["gun"])
	var owned := _holds_body(body)
	var cost: int = _land.ammo_price(index) if owned else int(_land.wall_buys[index]["price"])
	if owned and _player.pools.is_full(body):
		return
	if not _score.can_afford(cost):
		_player_hud.notice("That costs %d points (you have %d)." % [cost, _score.points])
		return
	if not owned:
		var holster: int = _player.inventory.free_holster()
		if holster < 0:
			holster = maxi(_player.hand_index(), 0)  # knife out: the first gun makes room
			if not _player.inventory.stow_holster(holster):
				_player_hud.notice("Your backpack is full: make room for the gun in your hand first.")
				return
		_player.inventory.add(body, 1)
		_player.pools.fill(body)
		_player.refresh_held()  # it loads itself from the pool ...
		_player.pools.fill(body)  # ... and the pool is full on top of that
		_player.select_hand(holster)
		_inventory_screen.in_hand = _player.hand_index()
		_player_hud.notice("%s bought." % _player.items.item_name(body))
	else:
		_player.pools.fill(body)
		_player_hud.notice("%s: ammo refilled." % _player.items.item_name(body))
	_score.spend(cost)
	_stats.add("wall_buys")
	_sounds.call("play", "wall_buy")
	save_profile()


# --- the ways between the islands (core/archipelago.gd knows which debris is cleared; game/debris_pile.gd shows it) ---

# The closed debris our player stands at, -1 = none.
func _debris_here() -> int:
	if _in_arena or _in_fantasy or not _on_island(_player.global_position):
		return -1
	return _land.debris_near(_player.global_position.x - Island.CENTER.x, _player.global_position.z - Island.CENTER.z)


# Pays for a debris and clears it for everybody. Online the host decides (it checks we stand there) and bills us.
func _buy_debris(index: int) -> void:
	if not _score.can_afford(_land.price(index)):
		_player_hud.notice("Clearing this costs %d points (you have %d)." % [_land.price(index), _score.points])
		return
	if net != null and net.rounds.is_client():
		net.rounds.ask_debris(index)
		return
	_score.spend(_land.price(index))
	_stats.add("debris_cleared")
	_open_debris(index, true)
	if net != null:
		net.rounds.tell_debris(index)


# The islands' ground under a world spot, -INF away from the islands (the unstuck's "under the land" test).
func _island_ground(x: float, z: float) -> float:
	var lx := x - Island.CENTER.x
	var lz := z - Island.CENTER.z
	return _land.height_at(lx, lz) if _land.within(lx, lz) else -INF


func _open_debris(index: int, show_it: bool) -> void:
	if _land.open(index):
		(_debris[index] as Node).call("set_open", true, show_it)
		get_tree().create_timer(0.2).timeout.connect(_island_nav.rebuild)  # the way is open for the enemies too
		if show_it and _island_side():
			_sounds.call("play", "debris_clear")
			_player_hud.notice("The way to %s and back is clear." % _land.islands[int(_land.bridges[index]["to"])]["name"])


# As a client: the host cleared one (ours or somebody else's), or tells us what is open as we arrive.
func _on_debris_opened(index: int, show_it: bool) -> void:
	if index >= 0 and index < _debris.size():
		_open_debris(index, show_it)


# As a client: the host cleared the one we asked for; this is its price.
func _on_debris_billed(index: int) -> void:
	if index >= 0 and index < _debris.size():
		_score.spend(_land.price(index))


# Game over: every way is blocked again and every window is whole.
func _close_debris() -> void:
	_land.close_all()
	if _treetops != null:  # (polish1 D4c) the village's ladders roll up, its bridges come down again
		_treetops.rules.close_all()
		for i in _treetops.rules.ways.size():
			_treetops.show_way(i)
	for pile: Variant in _debris:
		(pile as Node).call("set_open", false)
	get_tree().create_timer(0.2).timeout.connect(_island_nav.rebuild)
	_shelters.rules.board_all()
	_shelters.refresh()
	_power.reset()
	_show_power()
	_box.reset(_rng)
	_box_gun = {}
	_box_node.stand(_flat(_box_spots[0]))
	_traps.reset()
	_lose_perks()
	_wind_ready = 0.0
	_self_revive_at = -1.0
	_quick_revives_used = 0
	if _perk_machines.has("quick_revive"):
		(_perk_machines["quick_revive"] as Node3D).visible = true
	_builds.reset()
	_quest.reset()
	_reforge.reset(_rng.randi() if _quest_host() else _reforge.lens_at)  # (a client keeps the host's lens spot until told)
	_crank_held = 0.0
	_show_reforge()
	if net != null and _quest_host():
		net.rounds.tell_reforge(_reforge.to_dict(_time), "")
	_show_quest()
	if _seat >= 0:
		_put_ashore()
	_boat.empty()
	_boat.place(_boat_start, _boat_start_yaw)
	_show_builds()
	_player.shield.drop()
	_player.refresh_held()


# --- perks and the power switch (core/perk_state.gd, core/power_state.gd decide) ---

# A spot of the land as a world position on flat ground, and the way something standing there faces the middle of
# its island.
func _flat(spot: Vector2) -> Vector3:
	return Island.CENTER + Vector3(spot.x, 0.0, spot.y)


func _toward_middle(spot: Vector2) -> float:
	var off: Vector2 = spot - (_land.islands[_land.island_near(spot.x, spot.y)]["at"] as Vector2)
	return atan2(-off.x, -off.y)


# The perk whose machine our player stands at, "" = none.
# (batch 2-3) Alone, after the last of Quick Revive's self-revives its machine is gone for the rest of the game.
func _quick_revive_gone(id: String) -> bool:
	return id == "quick_revive" and (net == null or not net.can_send()) and _quick_revives_used >= int(_perks.cfg["perks"]["quick_revive"].get("self_revives", 3))


func _perk_here() -> String:
	if not _island_side():
		return ""
	var at := Vector2(_player.global_position.x - Island.CENTER.x, _player.global_position.z - Island.CENTER.z)
	for id: String in _perk_spots:
		if at.distance_to(_perk_spots[id]) <= float(_perks.cfg["reach"]) and absf(_player.global_position.y - Island.CENTER.y - float(_perk_y.get(id, 0.0))) < 1.6:
			return id
	return ""


func _buy_perk(id: String) -> void:
	if not _power.on or _perks.refusal(id) != "" or _quick_revive_gone(id):
		return
	if not _score.spend(_perks.price(id)):
		_player_hud.notice("%s costs %d points (you have %d)." % [_perks.name_of(id), _perks.price(id), _score.points])
		return
	_perks.add(id)
	_stats.add("perks_bought")
	_perks_changed(true)
	_sounds.call("play", "perk_buy")
	_player_hud.notice("%s: %s" % [_perks.name_of(id), _perks.desc(id)])


# How many ready gun slots we should have: two, one more with the Third Holster perk, one more with a piece of armour
# that has a holster (several such pieces still give one).
func _holsters_due() -> int:
	return 2 + int(_perks.num("extra_holsters", 0.0)) + (1 if (_player.armor["abilities"] as Array).has("extra_holster") else 0)


# The perks carried changed: everything that reads their numbers follows.
func _perks_changed(heal: bool) -> void:
	_player.pools.bonus_pct = _perks.num("pool_bonus_pct", 0.0)
	var homeless: Array = _player.inventory.set_holster_count(_holsters_due())
	if not homeless.is_empty():  # the extra ready gun found no room in the bag: it lies in a backpack at our feet
		var things: Array = []
		for stack: Dictionary in homeless:
			things.append(_player.inventory.stack_to_saved(stack))
		if _pack != null:
			(_pack.bundle["things"] as Array).append_array(things)
		else:
			_place_pack(_player.global_position, {"things": things})
		_player_hud.notice("No room for the gun of your extra slot: it lies in a backpack.")
	if _player.hand_index() >= _player.inventory.holster_count:
		_player.select_hand(0)
	_player.perks_changed(heal)
	_inventory_screen.in_hand = _player.hand_index()


# Going down or game over: every perk is gone.
func _lose_perks() -> void:
	if _perks.owned.is_empty():
		return
	_perks.clear()
	_perks_changed(false)
	_player_hud.notice("Your perks are gone.")


# What of the power switch lies at a world spot: a part's number, NetRounds.SWITCH at the workbench, -1 = nothing
# (parts already found and a switch already thrown do not count).
func _power_thing_at(at: Vector3) -> int:
	var spot := Vector2(at.x - Island.CENTER.x, at.z - Island.CENTER.z)
	var reach := float(_power_cfg["reach"])
	for i in _part_spots.size():
		if not _power.found[i] and spot.distance_to(_part_spots[i]) <= reach:
			return i
	return NetRounds.SWITCH if (not _power.on and spot.distance_to(_bench_spot) <= reach + 0.6) else -1


# Interact at a part or at the workbench. Online the host does it for the whole party.
func _use_power_thing(thing: int) -> void:
	if thing == NetRounds.SWITCH and not _power.all_found():
		return
	if net != null and net.rounds.is_client():
		net.rounds.ask_power(thing)
		return
	if _power.switch_on() if thing == NetRounds.SWITCH else _power.take(thing):
		_power_changed(thing)
		if net != null:
			net.rounds.tell_power_state(_power.to_bits())


# The power's state as the host says it (as a client; on the host after a client's ask).
func _on_power_bits(bits: int) -> void:
	var was_on := _power.on
	var had := _power.found_count()
	_power.set_bits(bits)
	_power_changed(NetRounds.SWITCH if (_power.on and not was_on) else (0 if _power.found_count() > had else -1))


# Shows the new state; `what` = what just happened (a part's number, SWITCH = it went on, -1 = nothing to tell).
func _power_changed(what: int) -> void:
	_show_power()
	if _power.on and _quest_host() and _quest.power_is_on(true):
		_quest_advance()
	if what < 0 or not _island_side():
		return
	if what == NetRounds.SWITCH:
		_sounds.call("play", "power_on")
		_player_hud.callout("Power on", Color(0.5, 0.95, 1.0))
	else:
		_sounds.call("play", "part_take")
		_player_hud.notice("Power switch: %d of %d parts found." % [_power.found_count(), _part_spots.size()])


# --- buildables: the shield and the boat (core/build_state.gd decides, game/build_site.gd shows) ---

# What of the buildables lies at a world spot, as BuildState.code_of(thing, part): a part not yet found, or a thing's
# bench (while there is something to do there: build it, or take a shield from it). -1 = nothing.
func _build_thing_at(at: Vector3) -> int:
	var spot := Vector2(at.x - Island.CENTER.x, at.z - Island.CENTER.z)
	var reach := float(_build_cfg["reach"])
	for thing in _builds.ids.size():
		var lying: Array = _build_parts[thing]
		for part in lying.size():
			if not _builds.found(thing)[part] and spot.distance_to(lying[part]) <= reach:
				return BuildState.code_of(thing, part)
		if spot.distance_to(_build_benches[thing]) <= reach + 0.6 and (not _builds.built(thing) or (_builds.ids[thing] == "shield" and not _player.shield.owned)):
			return BuildState.code_of(thing, BuildState.BENCH)
	return -1


# Interact at a part or a bench. Finding and building is for the whole party (online the host does it); taking a
# shield from the bench of a built one is each player's own.
func _use_build_thing(code: int) -> void:
	var thing := BuildState.thing_of(code)
	if BuildState.part_of(code) == BuildState.BENCH:
		if _builds.built(thing):
			if _builds.ids[thing] == "shield" and _player.shield.give():
				_sounds.call("play", "part_take")
				_player.refresh_held()
				_player_hud.notice("%s: on your back it stops hits from behind. [%s] holds it up: it stops hits from ahead and [%s] bashes." % [_builds.names[thing], _key("shield"), _key("shoot")])
			return
		if not _builds.all_found(thing):
			return
	if net != null and net.rounds.is_client():
		net.rounds.ask_build(code)
		return
	if _builds.apply(code):
		_builds_changed(code)
		if net != null:
			net.rounds.tell_build_state(_builds.to_bits())


# The buildables' state as the host says it (as a client; on the host after a client's ask).
func _on_build_bits(bits: int) -> void:
	var before := _builds.to_bits()
	_builds.set_bits(bits)
	var fresh := bits & ~before  # what is new: tell about the first new thing
	var at := 0
	var told := -1
	for thing in _builds.ids.size():
		for part in _builds.part_count(thing):
			if told < 0 and (fresh >> at) & 1 == 1:
				told = BuildState.code_of(thing, part)
			at += 1
		if (fresh >> at) & 1 == 1:
			told = BuildState.code_of(thing, BuildState.BENCH)
		at += 1
	_builds_changed(told)


# Shows the new state; `code` = what just happened (a part found, a thing built; -1 = nothing to tell).
func _builds_changed(code: int) -> void:
	_show_builds()
	for thing in _builds.ids.size():
		if _builds.built(thing) and _quest_host() and _quest.built(_builds.ids[thing]):
			_quest_advance()
	if code < 0 or not _island_side():
		return
	var thing := BuildState.thing_of(code)
	if BuildState.part_of(code) == BuildState.BENCH and thing == _boat_thing:  # (polish1 item 40) the skiff builds itself, piece by piece
		_assemble_boat()
	elif BuildState.part_of(code) == BuildState.BENCH:
		_sounds.call("play", "build_done")
		_player_hud.callout("%s built" % _builds.names[thing], Color(1.0, 0.85, 0.45))
	else:
		_sounds.call("play", "part_take")
		_player_hud.notice("%s: %d of %d parts found." % [_builds.names[thing], _builds.found_count(thing), _builds.part_count(thing)])


func _show_builds() -> void:
	for thing in _builds.ids.size():
		_build_site.show_state(thing, _builds.found(thing), _builds.built(thing))
	_boat_node.visible = _builds.built(_boat_thing) and _boat_building == null
	if _boat_node.visible:
		_boat_node.show_at(Island.CENTER + Vector3(_boat.x, _land.sea_level, _boat.z), _boat.yaw, _time)


# (polish1 item 40) The skiff's pieces fly onto the slipway one after another; the banner when it stands finished.
func _assemble_boat() -> void:
	if _boat_building != null:
		return
	var build := BoatAssembly.new()
	build.at = Island.CENTER + Vector3(_boat.x, _land.sea_level, _boat.z)
	build.yaw = _boat.yaw
	build.sounds = _sounds
	_boat_building = build
	build.finished.connect(func() -> void:
		_boat_building = null
		_show_builds()
		_player_hud.callout("THE %s IS BUILT" % String(_builds.names[_boat_thing]).to_upper(), Color(1.0, 0.85, 0.45), "sail"))
	add_child(build)
	_show_builds()


# --- the boat (core/boat_rules.gd decides; alone or hosting we sail it, a client shows what the host says) ---

# The boat in one line, and the sand nearest to it (test scripts).
func boat_note() -> String:
	var shore := _land.wash_up(_boat.x, _boat.z)
	return "built %s at %.1f %.1f yaw %.0f speed %.2f aground %s depth %.2f seats %s our seat %d carried %s | shore %.1f m away on %s" % [str(_builds.built(_boat_thing)), _boat.x, _boat.z, rad_to_deg(_boat.yaw), _boat.speed, str(_boat.aground), _water_depth(_boat.x, _boat.z), str(_boat.seats), _seat, str(_player.carried),
		Vector2(shore.x - _boat.x, shore.z - _boat.z).length(), String(_land.islands[_land.island_near(_boat.x, _boat.z)]["name"])]


func boat_shore() -> Vector3:
	return Island.CENTER + _land.wash_up(_boat.x, _boat.z) + Vector3(0.0, 0.1, 0.0)


# Metres of water at a spot of the land's map: 0 on land, under a bridge and beyond the islands' waters.
func _water_depth(x: float, z: float) -> float:
	if not _land.within(x, z) or _land.deck_at(x, z) >= 0:
		return 0.0
	return _land.sea_level - _land.height_at(x, z)


# True when a world spot is near enough to the built boat to climb aboard (the host asks this about a client).
func _near_boat(at: Vector3) -> bool:
	return _builds.built(_boat_thing) and Vector2(at.x - Island.CENTER.x - _boat.x, at.z - Island.CENTER.z - _boat.z).length() <= float(_boat.cfg["board_reach"])


func _boat_here() -> bool:
	return _seat < 0 and _island_side() and not _player.carried and _near_boat(_player.global_position)


# Interact beside the boat: the first free seat (the tiller first). Online the host seats us.
func _board_boat() -> void:
	if net != null and net.rounds.is_client():
		net.rounds.ask_seat(true)
	elif _boat.sit(_my_id()) < 0:
		_player_hud.notice("The %s is full." % String(_boat.cfg["name"]))
	else:
		_boat_tell = 0.0


# Interact aboard: off onto the nearest sand, when the boat lies close enough to it.
func _leave_boat(anyhow: bool) -> void:
	var shore := _land.wash_up(_boat.x, _boat.z)
	if not anyhow and Vector2(shore.x - _boat.x, shore.z - _boat.z).length() > float(_boat.cfg["land_reach"]):
		_player_hud.notice("Too far from the shore to get off.")
		return
	if net != null and net.rounds.is_client():
		net.rounds.ask_seat(false)
		_ashore_until = _time + 0.8
	_boat.leave(_my_id())
	_boat_tell = 0.0
	_put_ashore()


# We are no longer aboard: onto the sand nearest the boat.
func _put_ashore() -> void:
	_seat = -1
	_player.carried = false
	var shore := _land.wash_up(_boat.x, _boat.z)
	_player.teleport(Island.CENTER + shore + Vector3(0.0, 0.1, 0.0), _player.look_yaw())


# Hosting: a client wants a seat (the host checked that it stands by the boat) or gives its seat up.
func _on_seat_asked(peer: int, aboard: bool) -> void:
	if not _builds.built(_boat_thing):
		return
	if aboard:
		_boat.sit(peer)
	else:
		_boat.leave(peer)
	_boat_tell = 0.0


# As a client: the boat as the host runs it. A big jump (it was just built, or put back) is taken at once.
func _on_boat_state(x: float, z: float, yaw: float, speed: float, seats: PackedInt32Array) -> void:
	_boat_goal = Vector3(x, z, yaw)
	_boat.speed = speed
	if Vector2(x - _boat.x, z - _boat.z).length() > 15.0:
		_boat.place(Vector2(x, z), yaw)
		_boat.speed = speed
	for seat in mini(seats.size(), _boat.seats.size()):
		_boat.seats[seat] = 0 if (seats[seat] == _my_id() and _time < _ashore_until) else seats[seat]


# Every frame while the boat is built: sail it (alone or hosting) or follow the host, show it, and keep whoever of
# us is aboard in his seat. A helmsman's keys are the move keys.
func _run_boat(delta: float) -> void:
	if not _builds.built(_boat_thing):
		return
	var me := _my_id()
	var steering := _boat.helm() == me and _player.controls_enabled and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var keys := Vector2(Input.get_axis("move_back", "move_forward"), Input.get_axis("move_left", "move_right")) if steering else Vector2.ZERO
	_boat_tell -= delta
	if net != null and net.rounds.is_client():
		var glide := minf(delta * 8.0, 1.0)
		_boat.x = lerpf(_boat.x, _boat_goal.x, glide)
		_boat.z = lerpf(_boat.z, _boat_goal.y, glide)
		_boat.yaw = lerp_angle(_boat.yaw, _boat_goal.z, glide)
		if _boat.helm() == me and _boat_tell <= 0.0:
			_boat_tell = 0.05
			net.rounds.send_helm(keys.x, keys.y)
	else:
		if _boat.helm() != me:
			keys = _helm_keys if _boat.helm() != 0 else Vector2.ZERO
		var was_aground := _boat.aground
		_boat.step(keys.x, keys.y, delta, _water_depth)
		if _boat.aground and not was_aground and _boat.seat_of(me) >= 0:
			_player_hud.notice("Aground.")
		if net != null and net.can_send() and _boat_tell <= 0.0:
			_boat_tell = 0.1 if (_boat.aboard() > 0 or absf(_boat.speed) > 0.05) else 1.0
			for seat in _boat.seats.size():  # somebody who left the game does not keep a seat
				if _boat.seats[seat] != 0 and _boat.seats[seat] != me and not net.roster.has(_boat.seats[seat]):
					_boat.leave(_boat.seats[seat])
			net.rounds.tell_boat(_boat.x, _boat.z, _boat.yaw, _boat.speed, PackedInt32Array(_boat.seats))
	_boat_node.show_at(Island.CENTER + Vector3(_boat.x, _land.sea_level, _boat.z), _boat.yaw, _time)
	var was := _seat
	_seat = _boat.seat_of(me)
	if _seat < 0:
		if was >= 0:
			_put_ashore()  # the host took our seat away
		return
	if _player.downed or _in_arena or _in_fantasy:
		_leave_boat(true)
		return
	var place := _boat.seat_place(_seat)
	_player.carried = true
	_player.global_position = Island.CENTER + Vector3(place.x, _land.sea_level + place.y, place.z)


# Admin command: a thing built without its parts ("" = all of them); the shield is also put on the typist's back.
func cheat_build(id: String) -> String:
	if net != null and net.rounds.is_client():
		return "Only the host can do that."
	if id != "" and _builds.index_of(id) < 0:
		return "Buildables: %s" % ", ".join(PackedStringArray(_builds.ids))
	for thing in _builds.ids.size():
		if id == "" or _builds.ids[thing] == id:
			for part in _builds.part_count(thing):
				_builds.take(thing, part)
			if _builds.build(thing):
				_builds_changed(BuildState.code_of(thing, BuildState.BENCH))
	if net != null:
		net.rounds.tell_build_state(_builds.to_bits())
	if (id == "" or id == "shield") and _player.shield.give():
		_player.refresh_held()
	return "Built: %s." % (id if id != "" else ", ".join(PackedStringArray(_builds.ids)))


# Admin commands: the power on without the parts; a perk (or all of them) for nothing.
func cheat_power() -> String:
	if net != null and net.rounds.is_client():
		return "Only the host can do that."
	for i in _part_spots.size():
		_power.take(i)
	_power.switch_on()
	_power_changed(NetRounds.SWITCH)
	if net != null:
		net.rounds.tell_power_state(_power.to_bits())
	return "The power is on."


func cheat_perk(id: String) -> String:
	if id != "all" and not _perks.known(id):
		return "Perks: %s" % ", ".join(PackedStringArray(_perks.ids()))
	for perk: String in (_perks.ids() if id == "all" else [id]):
		_perks.add(perk, true)
	_perks_changed(true)
	return "You carry: %s." % ", ".join(PackedStringArray(_perks.owned))


func _show_power() -> void:
	_power_station.show_state(_power.found, _power.on)
	for id: String in _perk_machines:
		(_perk_machines[id] as Node).call("set_powered", _power.on)
	if _upgrade_node.is_inside_tree():
		_upgrade_node.set_powered(_power.on)
	_show_reforge()


# --- the mystery box, the upgrade machine and the traps ---

# Who we are among the players (1 when playing alone).
func _my_id() -> int:
	return net.my_id() if net != null and net.can_send() else 1


func _box_here() -> bool:
	if not _island_side() or _box.state == "moving":
		return false
	return Vector2(_player.global_position.x - Island.CENTER.x, _player.global_position.z - Island.CENTER.z).distance_to(_box_spots[_box.spot]) <= float(_box.cfg["reach"])


# Interact at the box: a spin, or the gun it offers us. Online the host does it.
func _use_box() -> void:
	var action := 0 if _box.state == "idle" else (1 if _box.state == "offer" and _box_owner == _my_id() else -1)
	if action < 0:
		return
	if action == 0 and not _score.can_afford(int(_box.cfg["price"])):
		_player_hud.notice("A spin costs %d points (you have %d)." % [int(_box.cfg["price"]), _score.points])
		return
	if action == 0:
		_stats.add("box_spins")
	if net != null and net.rounds.is_client():
		net.rounds.ask_box(action)
	else:
		_on_box_asked(_my_id(), action)


# Alone or hosting: somebody at the box spins it (0) or takes the gun that is theirs (1).
func _on_box_asked(peer: int, action: int) -> void:
	if action == 0 and _box.spin(_time):
		_box_owner = peer
		_box_gun = {}
		_box_changed("idle", false)
	elif action == 1 and _box.state == "offer" and peer == _box_owner:
		_box.take(_time, _rng)
		_box_changed("offer", true)


# The box does something new: show it, pay or take what is ours, tell the others. `before` = what it did until now.
func _box_changed(before: String, took: bool) -> void:
	var mine := _box_owner == _my_id()
	match _box.state:
		"spinning":
			_box_node.spin()
			if mine:
				_score.spend(int(_box.cfg["price"]))
			if _box_here():
				_sounds.call("play", "box_spin")
		"offer":
			_box_node.offer(String(_box_gun.get("body", "pistol_basic")))
		"moving":
			_box_node.fly_to(_flat(_box_spots[_box.spot]), float(_box.cfg["move_seconds"]))
			if _island_side():
				_sounds.call("play", "box_gull")
				_player_hud.notice("A seagull carries the box off to %s." % _land.islands[_land.island_near(_box_spots[_box.spot].x, _box_spots[_box.spot].y)]["name"])
		_:
			_box_node.stand(_flat(_box_spots[_box.spot]))
	if took and mine and before == "offer" and not _box_gun.is_empty():
		_keep_gun(_box_gun)
	if net != null:
		net.rounds.tell_box(_box.state, _box.spot, _box_owner, _box_gun, took)


# As a client: what the host's box does now.
func _on_box_state(state: String, spot: int, holder: int, gun: Dictionary, took: bool) -> void:
	var before := _box.state
	var offered := _box_gun
	_box.mirror(state, spot)
	_box_owner = holder
	if state == "offer" and GunGen.validate(_player.gun_db, gun) == "":
		_box_gun = gun
	if took:
		_box_gun = offered
	_box_changed(before, took)
	if state != "offer":
		_box_gun = {}


# A rolled gun becomes ours: into a free ready slot, else in place of the gun in hand (which goes to the backpack),
# else onto the ground at our feet.
func _keep_gun(gun: Dictionary) -> void:
	var holster: int = _player.inventory.free_holster()
	if holster < 0:
		holster = maxi(_player.hand_index(), 0)
		if not _player.inventory.stow_holster(holster):
			_field.spawn(gun, _player.global_position)
			_player_hud.notice("Your backpack is full: the gun lies at your feet.")
			return
	_player.inventory.add_gun(gun)
	_player.refresh_held()
	_player.select_hand(holster)
	_inventory_screen.in_hand = _player.hand_index()
	_player_hud.notice("%s" % GunStats.display_name(_player.gun_db, gun))
	save_profile()


func _at_upgrade() -> bool:
	return _island_side() and Vector2(_player.global_position.x - Island.CENTER.x, _player.global_position.z - Island.CENTER.z).distance_to(_upgrade_spot) <= float(_upgrade_cfg["reach"]) and absf(_player.global_position.y - Island.CENTER.y - _upgrade_y) < 1.6


# What the upgrade machine can do with the gun in hand: {"why": text} when nothing, else "reroll" (points, -1 = not
# for this gun), "up" (points, -1 = no higher tier) and "to" (the higher tier's id).
func _upgrade_offer() -> Dictionary:
	if not _reforge.awake():  # (polish1 D4e) its quest wakes it
		return {"why": String(_reforge.cfg["lines"]["cold"]) % _reforge.missing_names()}
	if not _power.on:
		return {"why": "The upgrade machine has no power."}
	var hand := _player.hand_index()
	var body: String = _player.inventory.holster_body(hand) if hand >= 0 else ""
	if body == "":
		return {"why": "Upgrade machine: hold the gun you want worked on."}
	var gun: Dictionary = _player.inventory.holster_gun(hand)
	var db: RefCounted = _player.gun_db
	if gun.is_empty():
		return {"reroll": -1, "up": int(_upgrade_cfg["plain_to_first"]), "to": String(db.tiers[0]["id"])}
	if gun.has("unique"):
		return {"why": "Hand-made guns cannot be rolled anew."}
	var tier: int = db.tier_index(String(gun["tier"]))
	var higher: bool = tier < int(db.tier_index(String(_upgrade_cfg["top_tier"])))
	return {"reroll": int(_upgrade_cfg["reroll"]), "up": int(_upgrade_cfg["tier_up"]) * (tier + 1) if higher else -1, "to": String(db.tiers[tier + 1]["id"]) if higher else ""}


func _upgrade_prompt(key: String) -> String:
	var offer := _upgrade_offer()
	if offer.has("why"):
		return String(offer["why"])
	var parts := PackedStringArray()
	if int(offer["reroll"]) >= 0:
		parts.append("[%s] Roll it anew, same tier (%d points)" % [key, int(offer["reroll"])])
	if int(offer["up"]) >= 0:
		parts.append("[%s] Make it %s and roll it anew (%d points)" % [key if int(offer["reroll"]) < 0 else InputSetup.label(settings, "reload"), _player.gun_db.tier(String(offer["to"]))["name"], int(offer["up"])])
	return "    ".join(parts)


# The machine works on the gun in hand: `up` = one tier higher, else the same tier; everything else is rolled anew.
func _upgrade(up: bool) -> void:
	var offer := _upgrade_offer()
	if offer.has("why"):
		return
	if int(offer["reroll"]) < 0:
		up = true  # a plain gun can only become a rolled one
	var cost := int(offer["up"]) if up else int(offer["reroll"])
	if cost < 0:
		return
	if not _score.spend(cost):
		_player_hud.notice("That costs %d points (you have %d)." % [cost, _score.points])
		return
	var hand := _player.hand_index()
	var old: Dictionary = _player.inventory.holster_gun(hand)
	var level := maxi(ItemLevel.of(old), ItemLevel.for_round(_rounds.rules.number))  # never a lower item level than it had
	var made := GunGen.keep_wkills(old, GunGen.generate(_player.gun_db, _rng, 0.0, _player.inventory.holster_body(hand), String(offer["to"]) if up else String(old["tier"]), "", level))  # a W kills counter stays with it
	_player.inventory.set_holster_gun(hand, made)
	_stats.add("upgrades")
	_player.refresh_held()
	_sounds.call("play", "upgrade_done")
	_sounds.call("play", "reforge_strike")
	_upgrade_node.strike()
	_player_hud.notice("%s" % GunStats.display_name(_player.gun_db, made))
	save_profile()


# The trap whose lever stands at a world spot, -1 = none.
func _trap_at(at: Vector3) -> int:
	var spot := Vector2(at.x - Island.CENTER.x, at.z - Island.CENTER.z)
	for i in _trap_levers.size():
		if spot.distance_to(_trap_levers[i]) <= float(_trap_cfg["reach"]):
			return i
	return -1


func _use_trap(trap: int) -> void:
	if not _power.on or _traps.wait(trap, _time) > 0.0:
		return
	if not _score.can_afford(int(_trap_cfg["traps"][trap]["price"])):
		_player_hud.notice("That costs %d points (you have %d)." % [int(_trap_cfg["traps"][trap]["price"]), _score.points])
		return
	if net != null and net.rounds.is_client():
		net.rounds.ask_trap(trap)
	else:
		_start_trap(_my_id(), trap)


# Alone or hosting: `peer` switches a trap on (it pays when that is us).
func _start_trap(peer: int, trap: int) -> void:
	if not _power.on or not _traps.start(trap, _time):
		return
	if peer == _my_id():
		_score.spend(int(_trap_cfg["traps"][trap]["price"]))
	if net != null:
		net.rounds.tell_trap(trap, peer)


# As a client: the host says a trap runs.
func _on_trap_started(trap: int, by: int) -> void:
	if trap >= 0 and trap < _trap_levers.size() and _traps.start(trap, _time) and by == _my_id():
		_score.spend(int(_trap_cfg["traps"][trap]["price"]))


# Every frame: the box's clock (where the rounds run), the upgrade machine's second key, and the traps: shown
# running or not, hurting enemies where the rounds run and our own player in a fire.
func _run_machines(delta: float) -> void:
	if _rounds.active:
		var before := _box.state
		var happened := _box.update(_time, _rng)
		if happened == "offer":
			_box_gun = GunGen.generate(_player.gun_db, _rng, _box.luck(_rounds.rules.number), "", "", String(_box.cfg["min_tier"]), ItemLevel.for_round(_rounds.rules.number))
		if happened != "":
			_box_changed(before, false)
	if _at_upgrade() and Input.is_action_just_pressed("reload") and not _inventory_screen.visible:
		_upgrade(true)
	_trap_tick -= delta
	var tick := _trap_tick <= 0.0
	if tick:
		_trap_tick = float(_trap_cfg["tick"])
	for i in _trap_centres.size():
		var on := _traps.running(i, _time)
		if on != _trap_shown[i]:
			_trap_shown[i] = on
			_trap_nodes.show_running(i, on)
			if on and _near(_flat(_trap_centres[i]), 40.0):
				_sounds.call("play", "trap_zap" if String(_trap_cfg["traps"][i]["kind"]) == "electric" else "trap_fire")
		if not on or not tick:
			continue
		var trap: Dictionary = _trap_cfg["traps"][i]
		var fire := String(trap["kind"]) == "fire"
		var radius := float(trap["radius"])
		if fire and _island_side() and Vector2(_player.global_position.x - Island.CENTER.x, _player.global_position.z - Island.CENTER.z).distance_to(_trap_centres[i]) <= radius:
			_player.take_damage(float(_trap_cfg["fire"]["player_damage"]), "fire")
		if not _rounds.active:
			continue
		var blow := String(_score.blow)
		_score.blow = "other"  # a trap's kills pay nobody
		for enemy: Variant in _director.enemy_list().duplicate():
			if not is_instance_valid(enemy) or not (enemy as Node).has_meta("island"):
				continue
			var at := Vector2((enemy as Node3D).global_position.x - Island.CENTER.x, (enemy as Node3D).global_position.z - Island.CENTER.z)
			if at.distance_to(_trap_centres[i]) > radius:
				continue
			if fire:
				(enemy as Node).call("apply_burn", float(_trap_cfg["fire"]["burn_dps"]), float(_trap_cfg["fire"]["burn_seconds"]))
			elif _shelters.rules.hut_of(at.x, at.y) != int(trap["hut"]):  # the coil spares what is already inside
				var boss := String((enemy as Node).get("enemy_id")).begins_with("boss")
				(enemy as Node).call("on_hit", float((enemy as Node).get("health").max_hp) * float(_trap_cfg["electric"]["boss_share" if boss else "trash_share"]))
		_score.blow = blow


# --- shelter windows (core/shelter_rules.gd decides; game/shelters.gd shows the boards) ---

# The window our player can reach, -1 = none.
func _window_here() -> int:
	if _in_arena or _in_fantasy or not _on_island(_player.global_position):
		return -1
	return _shelters.rules.window_near(_player.global_position.x - Island.CENTER.x, _player.global_position.z - Island.CENTER.z)


# Interact held at a window that misses boards: one goes back every repair_seconds. Online the host nails it.
func _hold_nailing() -> void:
	var window := _window_here()
	if window < 0 or _player.downed or not Input.is_action_pressed("interact") or _shelters.rules.boards[window] >= _shelters.rules.full_of(window):
		return
	if _shelters.rules.is_door(window) and _shelters.rules.open[window] == 1:
		return  # (an open door is shut with a press first)
	var now := Time.get_ticks_msec() / 1000.0  # the clock the rounds use for the boards
	if net != null and net.rounds.is_client():
		if now >= _nail_at:
			_nail_at = now + float(_land.cfg["windows"]["repair_seconds"])
			net.rounds.ask_nail(window)
		return
	var paid: int = _shelters.rules.nail(window, now)
	if paid < 0:
		return
	_shelters.refresh()
	_sounds.call("play", "board_fix")
	_score.give(paid * _score.mult)
	if net != null:
		net.rounds.tell_window(window, _shelters.rules.encoded(window))


# Where the rounds run: an enemy tore a board off.
func _on_board_torn(window: int) -> void:
	if _near(_shelters.window_spot(window), 30.0):
		_sounds.call("play", "board_tear")
	if net != null:
		net.rounds.tell_window(window, _shelters.rules.encoded(window))


# (polish1 D4b) A press at a hut's door: shut it / open it. Online the host decides and tells everyone.
func _toggle_door(entry: int) -> void:
	if net != null and net.rounds.is_client():
		net.rounds.ask_door(entry)
		return
	if _shelters.rules.toggle_door(entry):
		_shelters.refresh()
		_sounds.call("play", "board_fix")
		if net != null:
			net.rounds.tell_window(entry, _shelters.rules.encoded(entry))


# The host: a client wants this door shut or opened (net_rounds checked it stands there).
func _on_door_asked(entry: int) -> void:
	if _shelters.rules.toggle_door(entry):
		_shelters.refresh()
		net.rounds.tell_window(entry, _shelters.rules.encoded(entry))


# (polish1 D4c) The treetop way whose end our player stands at, -1 = none.
func _treetop_way_here() -> int:
	if _treetops == null or _in_arena or _in_fantasy or not _lift_ride.is_empty() or not _on_island(_player.global_position):
		return -1
	var p := _player.global_position - Island.CENTER
	return _treetops.rules.way_near(p.x, p.y, p.z)


# Which end of the way here we stand at (0 = the low one).
func _treetop_end() -> int:
	var p := _player.global_position - Island.CENTER
	return _treetops.rules.end_at(_treetop_way_here(), p.x, p.y, p.z)


# Interact at a treetop way: buy it (online the host decides and bills us), or ride an open lift.
func _use_treetop_way(way: int) -> void:
	if _treetops.rules.is_open(way):
		if String(_treetops.rules.ways[way]["kind"]) == "lift":
			_lift_ride = {"way": way, "up": _treetop_end() == 0, "t": 0.0}
			_player.carried = true
			_sounds.call("play", "board_fix")
			if net != null:
				net.rounds.tell_lift(way, bool(_lift_ride["up"]))
		return
	var cost := _treetops.rules.price(way)
	if not _score.can_afford(cost):
		_player_hud.notice("That costs %d points (you have %d)." % [cost, _score.points])
		return
	if net != null and net.rounds.is_client():
		net.rounds.ask_way(way)
		return
	_score.spend(cost)
	_open_way(way, true)
	if net != null:
		net.rounds.tell_way(way)


func _open_way(way: int, show_it: bool) -> void:
	if _treetops.rules.cut.has(way):  # (polish1 D4d) the host mended it
		_treetops.rules.mend(way)
		_treetops.show_way(way)
		_after_way_change()
		return
	if _treetops.rules.open(way):
		_treetops.show_way(way)
		_after_way_change()
		if show_it and _island_side():
			_sounds.call("play", "wall_buy")


# As a client: the host opened a way (ours or somebody's), or tells us what is open as we arrive.
func _on_way_opened(way: int, show_it: bool) -> void:
	if _treetops != null and way >= 0 and way < _treetops.rules.ways.size():
		_open_way(way, show_it)


func _on_way_billed(way: int) -> void:
	if _treetops != null and way >= 0 and way < _treetops.rules.ways.size():
		_score.spend(_treetops.rules.price(way))


# Somebody else rides a lift: its basket goes along on this machine too (looks only).
func _on_lift_ridden(way: int, up: bool) -> void:
	if _treetops == null or way < 0 or way >= _treetops.rules.ways.size():
		return
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void: _treetops.set_basket(way, t), 0.0 if up else 1.0, 1.0 if up else 0.0, float(_treetops.rules.cfg["lift_seconds"]))
	tw.tween_callback(func() -> void: _treetops.set_basket(way, 0.0))


# (polish1 D4d) Where the rounds run: a rope-cutter cut a rope bridge or ladder. It drops for everybody.
func _on_way_cut(way: int) -> void:
	if _treetops.rules.cut_way(way):
		_treetops.show_way(way)
		_after_way_change()
		if _island_side():
			_sounds.call("play", "board_tear")
			_player_hud.notice("A rope-cutter cut the %s! Hold %s at it to mend it." % ["rope bridge" if String(_treetops.rules.ways[way]["kind"]) == "bridge" else "rope ladder", _key("interact")])
		if net != null:
			net.rounds.tell_cut(way)


# As a client: the host says a way was cut.
func _on_way_cut_told(way: int) -> void:
	if _treetops != null and way >= 0 and way < _treetops.rules.ways.size() and _treetops.rules.cut_way(way):
		_treetops.show_way(way)
		_player_hud.notice("A rope-cutter cut a %s!" % ("rope bridge" if String(_treetops.rules.ways[way]["kind"]) == "bridge" else "rope ladder"))


# Holding interact at a cut rope mends it (free); online the host checks we stand there and mends it for all.
func _hold_mending(delta: float) -> void:
	var way := _treetop_way_here()
	if way < 0 or not _treetops.rules.cut.has(way) or _player.downed or not Input.is_action_pressed("interact"):
		_mend_held = 0.0
		return
	_mend_held += delta
	if _mend_held < MEND_SECONDS:
		return
	_mend_held = 0.0
	if net != null and net.rounds.is_client():
		net.rounds.ask_mend(way)
		return
	_mend_way(way)


func _mend_way(way: int) -> void:
	if _treetops.rules.mend(way):
		_treetops.show_way(way)
		_after_way_change()
		_sounds.call("play", "board_fix")
		if net != null:
			net.rounds.tell_way(way)


# A bridge or catwalk came or went: the enemies' navigation mesh follows (in the background).
func _after_way_change() -> void:
	if _island_nav != null:
		get_tree().create_timer(0.2).timeout.connect(_island_nav.rebuild)


# Every frame: ladders of the village climb (Source style, like the bhop course's), a lift ride carries the rider.
func _run_treetops(delta: float) -> void:
	if _treetops == null:
		return
	if not _lift_ride.is_empty():
		var way := int(_lift_ride["way"])
		var w: Dictionary = _treetops.rules.ways[way]
		_lift_ride["t"] = minf(float(_lift_ride["t"]) + delta / float(_treetops.rules.cfg["lift_seconds"]), 1.0)
		var t := float(_lift_ride["t"]) if bool(_lift_ride["up"]) else 1.0 - float(_lift_ride["t"])
		var smooth := t * t * (3.0 - 2.0 * t)
		_treetops.set_basket(way, smooth)
		var foot: Vector3 = w["foot"]
		var top: Vector3 = w["top"]
		_player.global_position = Island.CENTER + foot.lerp(top, smooth) + Vector3(0, 0.12, 0)
		if float(_lift_ride["t"]) >= 1.0:
			var stand: Vector3 = w["ends"][1 if bool(_lift_ride["up"]) else 0]
			_player.carried = false
			_player.teleport(Island.CENTER + stand + Vector3(0, 0.1, 0), _player.rotation.y)
			_treetops.set_basket(way, 0.0)
			_lift_ride = {}
		return
	if _on_course:
		return
	var p := _player.global_position - Island.CENTER
	_player.ladder = _island_side() and _treetops.rules.on_ladder(p.x, p.y, p.z)
	_player.ladder_top = _treetops.rules.ladder_top(p.x, p.y, p.z) + Island.CENTER.y if _player.ladder else INF
	if _island_side():
		_hold_mending(delta)


# (polish1 D4b) The ammo crate our player stands at, -1 = none.
func _ammo_crate_here() -> int:
	if _in_arena or _in_fantasy or not _on_island(_player.global_position):
		return -1
	for i in _ammo_crates.size():
		if _near((_ammo_crates[i] as Node3D).global_position, 2.0):
			return i
	return -1


func _use_ammo_crate(index: int) -> void:
	var price := int(_land.ammo_crates[index]["price"])
	var all_full := true
	for body: String in _player.pools.bodies():
		all_full = all_full and _player.pools.is_full(body)
	if all_full:
		_player_hud.notice("Every gun's spare ammo is already full.")
		return
	if not _score.can_afford(price):
		_player_hud.notice("The ammo crate costs %d points (you have %d)." % [price, _score.points])
		return
	_score.spend(price)
	_player.pools.fill_all()
	(_ammo_crates[index] as Node).call("pop")
	_sounds.call("play", "wall_buy")
	_player_hud.notice("Spare ammo refilled for every gun.")


# The host says what a window has now (as a client; on the host after a client nailed a board).
func _on_window_set(window: int, boards: int) -> void:
	if window < 0 or window >= _shelters.rules.boards.size():
		return
	var before: int = _shelters.rules.boards[window]
	_shelters.rules.set_boards(window, boards)
	_shelters.refresh()
	if _shelters.rules.boards[window] != before and _near(_shelters.window_spot(window), 30.0):
		_sounds.call("play", "board_fix" if _shelters.rules.boards[window] > before else "board_tear")


func _on_nail_paid(points: int) -> void:
	_score.give(points * _score.mult)
	_stats.add("boards_nailed")


# Nobody swims: a player wading deeper than data wade_depth is carried back to the island last stood on.
func _mind_the_sea() -> void:
	var at := _player.global_position - Island.CENTER
	if _land.on_land(at.x, at.z):
		_last_isle = _land.island_near(at.x, at.z)
	elif _land.deck_at(at.x, at.z) < 0 and at.y < _land.sea_level - float(_land.cfg["wade_depth"]) and not _player.carried and _flight_t < 0.0:
		_player.teleport(Island.CENTER + _land.wash_up(at.x, at.z, _last_isle) + Vector3(0, 0.1, 0), 0.0)
		_player_hud.play_fade()
		_player_hud.notice("The current carries you back to the shore.")


# --- power-ups (core/powerup_rules.gd decides; game/powerup_field.gd shows the ones lying around) ---

# A power-up appears where an enemy fell. Only the machine that runs the rounds does this; it tells the others.
func _drop_power(kind: String, where: Vector3) -> void:
	var at := Island.CENTER + _land.wash_up(where.x - Island.CENTER.x, where.z - Island.CENTER.z)  # it fell in the water: the power-up washes up on the sand
	_power_id += 1
	_power_field.drop(_power_id, kind, at)
	if _island_side():
		_sounds.call("play", "powerup_drop")
	if net != null:
		net.rounds.tell_power_drop(_power_id, kind, at)


# As a client: the host says one lies there.
func _on_power_dropped(id: int, kind: String, at: Vector3) -> void:
	if _powerups.has(kind):
		_power_field.drop(id, kind, at)
		if _island_side():
			_sounds.call("play", "powerup_drop")


# Alone or hosting: a player walked into one. The whole party has it.
func _on_power_touched(id: int, kind: String) -> void:
	if net != null:
		net.rounds.tell_power_gone(id)
		net.rounds.tell_power(kind)
	_apply_power(kind)


func _on_power_expired(id: int) -> void:
	if net != null:
		net.rounds.tell_power_gone(id)


# Somebody of the party took `kind`: what that does on this machine. The clocks run everywhere (the host's decides
# what one blow kills); the rest is only for a player who is on the islands.
func _apply_power(kind: String) -> void:
	if not _powerups.has(kind):
		return
	var entry: Dictionary = _powerups.cfg["kinds"][kind]
	_powerups.start(kind, _time, _perks.num("power_time_mult", 1.0))
	if _island_side():
		_stats.add_to("powerups", kind)
	if kind == "carpenter":
		_shelters.rules.board_all()
		_shelters.refresh()
	if kind == "nuke" and _rounds.active:
		var before := String(_score.blow)
		_score.blow = "other"  # nobody is paid for what the blast kills ...
		_blasting = true  # ... and none of it leaves a power-up (a boss it finishes still does)
		_rounds.blast(float(entry["boss_share"]))
		_blasting = false
		_score.blow = before
	if not _island_side():
		return
	_player_hud.callout(_powerups.name_of(kind), _powerups.color_of(kind), _powerups.icon_of(kind))
	_sounds.call("play", "powerup_nuke" if kind == "nuke" else "powerup_grab")
	match kind:
		"max_ammo":
			_player.pools.fill_all()
			_player.refill_magazines()  # (polish1 item 152) the magazines too (filled from the pools ...)
			_player.pools.fill_all()  # (... which are then topped up again)
		"nuke":
			_player_hud.flash_white()
			_score.give(int(entry["points"]) * _powerups.points_mult(_time))
		"carpenter":
			_score.give(int(entry["points"]) * _powerups.points_mult(_time))
		"perk":
			var got := _perks.give_random(_rng)
			if got != "":
				_perks_changed(true)
				_player_hud.notice("%s: %s" % [_perks.name_of(got), _perks.desc(got)])


# The run is over: no power-up lies around or runs any more.
func _clear_powers() -> void:
	_powerups.reset()
	_power_field.clear()


# --- the main quest (core/quest_state.gd decides; texts in data/zombies/writing/quest.txt) ---

# Alone or hosting: this machine decides the quest. A client tells the host and shows what it hears back.
func _quest_host() -> bool:
	return net == null or not net.rounds.is_client()


# The use step whose spot our player stands at ("" = none).
func _quest_use_here() -> String:
	if not _island_side() or _quest.kind() != "use":
		return ""
	var id := String(_quest.current()["id"])
	return id if _quest_at_use(_player.global_position, id, float(_quest.cfg["reach"])) else ""


# (polish1 D4f) Stands at a use step's spot: its height too (a deck, the Re-forge: no use through a floor); at the
# Re-forge only once it is awake with the power on; the Re-forge's body is bigger, so its reach is too.
func _quest_at_use(at: Vector3, id: String, reach: float) -> bool:
	var spot := Vector2(at.x - Island.CENTER.x, at.z - Island.CENTER.z)
	var forge := bool(_quest.current().get("forge", false))
	if forge and not (_reforge.awake() and _power.on):
		return false
	var height := float(_quest_heights.get(id, _land.height_at(spot.x, spot.y)))
	return spot.distance_to(_quest_spots[id]) <= reach + (float(_upgrade_cfg["reach"]) - reach if forge else 0.0) and absf(at.y - Island.CENTER.y - height) < 2.2


# The yaw that turns a model's front (+Z) toward the middle of the island a spot is on.
func _face_middle(spot: Vector2) -> float:
	var middle: Vector2 = _land.islands[_land.island_near(spot.x, spot.y)]["at"]
	return atan2((middle - spot).x, (middle - spot).y)


# Host: does that spot fit a client's claim? (use: at the step's spot; lamp: within a long shot of it)
func _quest_fits(at: Vector3, action: String, index: int) -> bool:
	var spot := Vector2(at.x - Island.CENTER.x, at.z - Island.CENTER.z)
	if action == "use" and _quest.kind() == "use":
		return _quest_at_use(at, String(_quest.current()["id"]), float(_quest.cfg["reach"]) + 1.5) and spot.is_finite()
	if action == "lamp" and index >= 0 and index < _lamp_spots.size():
		return at.distance_to(_lamp_spots[index]) <= 120.0
	return false


# Something we did for the quest: decide it (alone / host) or ask the host.
func _quest_try(action: String, index: int) -> void:
	if _quest_host():
		_quest_do(action, index)
	else:
		net.rounds.ask_quest(action, index)


func _quest_do(action: String, index: int) -> void:
	match action:
		"use":
			if _quest.kind() == "use" and _quest.used(String(_quest.current()["id"])):
				_quest_advance()
		"lamp":
			if _quest.lamp_out(index):
				_quest_advance()
			else:
				_show_quest()
				if net != null:
					net.rounds.tell_quest(_quest.to_dict(), -1)


func _on_lamp_shot(index: int) -> void:
	if _island_side() and _quest.kind() == "shoot" and not _quest.shot[index]:
		_sounds.call("play", "secret_clink")
		_quest_try("lamp", index)


# Host: the step is done. Everybody hears of it.
func _quest_advance() -> void:
	var finished := _quest.step
	_quest.advance()
	_on_quest_told(_quest.to_dict(), finished)
	if net != null:
		net.rounds.tell_quest(_quest.to_dict(), finished)
	if _quest.power_is_on(_power.on) or _quest.reforge_awake(_reforge.awake()):  # (polish1 D4f) already true when it comes: passed at once
		_quest_advance()


# The quest as it now is; `news` = the step just finished (its done line, then the next step's lines), -1 = none.
func _on_quest_told(state: Dictionary, news: int) -> void:
	var was := _quest.step
	_quest.from_dict(state)
	_show_quest()
	if news < 0 or news >= _quest.steps().size() or not _island_side():
		return
	var old_id := String(_quest.steps()[news]["id"])
	_sounds.call("play", "quest_step")
	_quest_things.play(old_id)  # (polish1 D4f) its thing moves: pages flip, the spyglass turns, the bell swings
	match old_id:
		"key":
			_upgrade_node.strike()
			_sounds.call("play", "reforge_strike")
			get_tree().create_timer(0.7).timeout.connect(func() -> void: _upgrade_node.strike())
		"bell":
			_sounds.call("play", "bell_toll")
		"spyglass", "log":
			_sounds.call("play", "book_page" if old_id == "log" else "secret_clink")
	if news == 0:
		_player_hud.callout(_quest.quest_line("name"), Color(0.55, 0.85, 1.0))
	_player_hud.notice(_quest.line(old_id, "done"))
	if _quest.done():
		_quest_reward()
		return
	if was != _quest.step:
		var next := String(_quest.current()["id"])
		for said: String in _quest.says(next):
			var who := _quest.line(next, "who")
			_chat.add_line(said if who == "" else "%s: %s" % [who, said], Color(0.6, 0.85, 1.0))


# The quest is done: every player on the islands gets the reward on his own machine.
func _quest_reward() -> void:
	var reward: Dictionary = _quest.cfg.get("reward", {})
	_chat.add_line(_quest.quest_line("finished"), Color(1.0, 0.85, 0.45))
	_player_hud.callout(_quest.quest_line("name"), Color(1.0, 0.85, 0.45))
	_crossing.start()  # (sea step 11) the U-boat surfaces beyond Gull Rock: follow it in the boat
	_chat.add_line(String(_crossing.cfg["notice_start"]), Color(0.6, 0.85, 1.0))
	_score.give(int(reward.get("points", 0)))
	_stats.add("main_quests")
	var which := String(reward.get("unique", ""))
	if which == "any":
		var ids: Array = _player.gun_db.world_uniques()  # not a sea boss's own guns
		which = String(ids[_rng.randi_range(0, ids.size() - 1)]) if not ids.is_empty() else ""
	if which != "":
		var gun := GunGen.unique(_player.gun_db, which)
		if not gun.is_empty():
			_field.spawn(gun, _player.global_position + Vector3(0, 0, -1.2))
			_player_hud.notice("%s  %s" % [_quest.quest_line("reward"), GunStats.display_name(_player.gun_db, gun)])
	save_profile()


# --- (polish1 D4e) the Re-forge's quest: core/reforge_quest.gd decides, game/reforge_things.gd shows ---

# The piece's model looks at the island's middle ("in"), away from it ("out") or at a yaw in degrees (its front = +Z).
func _reforge_yaw(piece: Dictionary) -> float:
	var face: Variant = piece.get("face", "in")
	if face is float or face is int:
		return deg_to_rad(float(face))
	var middle: Vector2 = _land.islands[_land.index_of(String(piece["island"]))]["at"]
	var here: Vector2 = _reforge_spots[String(piece["id"])]
	var look := (middle - here) * (1.0 if String(face) == "in" else -1.0)
	return atan2(look.x, look.y)


# How near a piece counts as at it: its body plus the reach.
func _reforge_reach(id: String) -> float:
	return float(_reforge.piece(id).get("solid", 1.0)) + float(_reforge.cfg["reach"])


func _reforge_near(at: Vector3, spot: Vector2, reach: float) -> bool:
	var p := at - Island.CENTER
	return Vector2(p.x, p.z).distance_to(spot) <= reach and absf(p.y - _land.height_at(spot.x, spot.y)) < 3.0


# What of the quest our player stands at: "lens" (the lens lying there), a piece's id, "" = nothing.
func _reforge_piece_here() -> String:
	if not _island_side() or _seat >= 0:
		return ""
	if not _reforge.lens_found and _reforge_near(_player.global_position, _lens_spots[_reforge.lens_at], float(_reforge.cfg["reach"])):
		return "lens"
	for id: String in _reforge_spots:
		if _reforge_near(_player.global_position, _reforge_spots[id], _reforge_reach(id)):
			return id
	return ""


# Host: does a client's claim fit where it stands?
func _reforge_fits(at: Vector3, action: String) -> bool:
	if action == "lens":
		return _reforge_near(at, _lens_spots[_reforge.lens_at], float(_reforge.cfg["reach"]) + 1.5)
	var id := "tide_wheel" if action == "wheel" else action
	return _reforge_spots.has(id) and _reforge_near(at, _reforge_spots[id], _reforge_reach(id) + 1.5)


func _named(id: String) -> String:
	var said := String(_reforge.piece(id)["name"])
	return said.substr(0, 1).to_upper() + said.substr(1)


func _reforge_prompt(key: String) -> String:
	var lines: Dictionary = _reforge.cfg["lines"]
	if _island_side() and _reforge.turning(_time) and _reforge_near(_player.global_position, _reforge_spots["tide_wheel"], float(_reforge.piece("tide_wheel")["radius"]) + 6.0):
		return String(lines["ritual"]) % [_named("tide_wheel"), _reforge.kills, int(_reforge.piece("tide_wheel")["kills"]), ceili(_reforge.turning_until - _time)]
	var id := _reforge_piece_here()
	if id == "":
		return ""
	if id == "lens":
		return "[%s] Take the brass lens" % key
	var called := String(_reforge.piece(id)["name"])
	if _reforge.done.has(id):
		return String(lines["done"]) % _named(id)
	if not _power.on:
		return String(lines["no_power"]) % _named(id)
	match String(_reforge.piece(id)["kind"]):
		"lens":
			return ("[%s] " % key + String(lines["lens_fit"]) % called) if _reforge.lens_found else String(lines["lens_needed"]) % _named(id)
		"hold":
			return "[hold %s] %s (%d%%)" % [key, String(lines["crank"]) % called, roundi(_crank_held / float(_reforge.piece(id)["hold_seconds"]) * 100.0)]
		"ritual":
			return "[%s] %s" % [key, String(lines["turn"]) % called]
	return ""


# Interact at a piece or the lens (the foghorn is held instead: _run_reforge).
func _use_reforge_piece(id: String) -> void:
	if id == "lens":
		_reforge_try("lens")
	elif _power.on and not _reforge.done.has(id):
		match String(_reforge.piece(id)["kind"]):
			"lens":
				if _reforge.lens_found:
					_reforge_try(id)
			"ritual":
				if not _reforge.turning(_time):
					_reforge_try("wheel")


func _reforge_try(action: String) -> void:
	if _quest_host():
		_reforge_do(action)
	else:
		net.rounds.ask_reforge(action)


# Host: a player did something for the quest.
func _reforge_do(action: String) -> void:
	var was_awake := _reforge.awake()
	match action:
		"lens":
			if _reforge.find_lens():
				_reforge_announce("lens", was_awake)
		"lighthouse", "foghorn":
			if _reforge.power(action, _power.on):
				_reforge_announce(action, was_awake)
		"wheel":
			if _reforge.start_turning(_time, _power.on):
				_reforge_announce("turning", was_awake)


# Host: show what happened here and tell everybody.
func _reforge_announce(news: String, was_awake: bool) -> void:
	_reforge_news(news, was_awake)
	if net != null:
		net.rounds.tell_reforge(_reforge.to_dict(_time), news)


# A client: the quest as the host has it.
func _on_reforge_told(state: Dictionary, news: String) -> void:
	var was_awake := _reforge.awake()
	_reforge.from_dict(state, _time)
	_reforge_news(news, was_awake)


# Shows the new state; `news`: "lens", a piece's id (just powered), "turning", "stopped", "kill" or "".
func _reforge_news(news: String, was_awake: bool) -> void:
	_show_reforge()
	if news == "" or news == "kill" or not _island_side():
		return
	var lines: Dictionary = _reforge.cfg["lines"]
	match news:
		"lens":
			_sounds.call("play", "part_take")
			_player_hud.notice(String(lines["lens_found"]))
		"turning":
			_sounds.call("play", "quest_step")
			_player_hud.notice(String(lines["ritual"]) % [_named("tide_wheel"), 0, int(_reforge.piece("tide_wheel")["kills"]), int(_reforge.piece("tide_wheel")["seconds"])])
		"stopped":
			_player_hud.notice(String(lines["ritual_failed"]) % _named("tide_wheel"))
		_:
			_sounds.call("play", "foghorn_blast" if news == "foghorn" else "power_on")
			_player_hud.notice(String(lines["piece_done"]) % [_named(news), _reforge.done_count()])
	if _reforge.awake() and not was_awake:
		_sounds.call("play", "reforge_wake")
		_player_hud.callout(String(lines["awake"]), Color(0.85, 0.55, 1.0))
		if _quest_host() and _quest.reforge_awake(true):  # (polish1 D4f) the main quest waited for it
			_quest_advance()


func _show_reforge() -> void:
	if _reforge_things.is_inside_tree():
		_reforge_things.show_state(_reforge.done, _reforge.lens_at, _reforge.lens_found, _reforge.turning(_time), _crank_held > 0.0, _power.on)
	if _upgrade_node.is_inside_tree():
		_upgrade_node.set_awake(_reforge.awake())


# Every frame: holding interact at the foghorn cranks it; the host stops a tide wheel whose time ran out.
func _run_reforge(delta: float) -> void:
	if _quest_host() and _reforge.stopped(_time):
		_reforge_announce("stopped", _reforge.awake())
	var cranking := _island_side() and not _player.downed and Input.is_action_pressed("interact") and _power.on and not _reforge.done.has("foghorn") and _reforge_piece_here() == "foghorn"
	var was := _crank_held > 0.0
	_crank_held = _crank_held + delta if cranking else 0.0
	if was != (_crank_held > 0.0):
		_show_reforge()
	if _crank_held >= float(_reforge.piece("foghorn")["hold_seconds"]):
		_crank_held = 0.0
		_show_reforge()
		_reforge_try("foghorn")


# Every frame: the boss step sends its enemy once somebody of the party stands near its spot (host).
func _run_quest() -> void:
	if _quest.kind() != "boss" or _quest.boss_out or not _quest_host() or not _rounds.active:
		return
	var id := String(_quest.current()["id"])
	var spot: Vector2 = _quest_spots[id]
	for body: Node3D in _island_bodies():
		if Vector2(body.global_position.x - Island.CENTER.x, body.global_position.z - Island.CENTER.z).distance_to(spot) < 14.0:
			_quest.boss_out = true
			_rounds.send_at(String(_quest.current()["enemy"]), _flat(spot) + Vector3(0, 0.2, 0), maxi(_island_round(), 1) + int(_quest.current().get("rounds_ahead", 0)))
			for said: String in _quest.says(id):
				var who := _quest.line(id, "who")
				_chat.add_line(said if who == "" else "%s: %s" % [who, said], Color(1.0, 0.5, 0.45))
			if net != null:
				net.rounds.tell_quest(_quest.to_dict(), -1)
			return


# The tracker line at the top left and the quest's things (jars, lamps). Hidden until the first step is done.
func _show_quest() -> void:
	var fill := 0.0
	if _quest.kind() == "kills":
		fill = float(_quest.count) / float(_quest.current()["count"])
	elif _quest.step > _quest_step_of("jars"):
		fill = 1.0
	var lamps: Array = _quest.shot if _quest.kind() == "shoot" else ([true, true, true] if _quest.step > _quest_step_of("lamps") else [])
	var finished := {}
	for i in mini(_quest.step, _quest.steps().size()):
		finished[String(_quest.steps()[i]["id"])] = true
	_quest_things.show_state(fill, lamps, _quest.kind() == "shoot", finished, finished.has("key") and not finished.has("bell"))
	if _quest.step <= 0 or _quest.done():
		_player_hud.quest_text = ""
		return
	var id := String(_quest.current()["id"])
	var extra := ""
	if _quest.kind() == "kills":
		extra = "  (%d / %d)" % [_quest.count, int(_quest.current()["count"])]
	elif _quest.kind() == "shoot":
		extra = "  (%d / %d)" % [_quest.shot.count(true), _quest.shot.size()]
	_player_hud.quest_text = "%s: %s%s\n%s" % [_quest.quest_line("name"), _quest.line(id, "what"), extra, _quest.line(id, "where")]


func _quest_step_of(id: String) -> int:
	for i in _quest.steps().size():
		if String(_quest.steps()[i]["id"]) == id:
			return i
	return 99


# --- the hidden songs (core/song_book.gd decides; data/zombies/songs.json; the files in its folder) ---

func _on_float_shot(secret: int, thing: int) -> void:
	if _songs.is_shot(secret, thing):
		return
	_sounds.call("play", "secret_clink")
	if not _songs.shoot(secret, thing):
		_song_floats.show_shot(secret, thing, true)
		return
	_song_floats.show_secret(secret, false)
	_stats.add("songs_found")
	save_profile()
	_play_song(secret)


# Plays secret n's song (or says that its file is missing).
func _play_song(secret: int) -> void:
	var song := _songs.song(secret)
	if song.is_empty():
		_player_hud.notice("Hidden song %d found! (No song for it yet: put mp3 / ogg / wav files into your Music folder: main menu, music note.)" % (secret + 1))
		return
	if music_box == null or not bool(music_box.call("play_file", String(song["file"]))):
		_player_hud.notice("Hidden song %d: %s could not be read." % [secret + 1, String(song["file"])])
		return
	var artist := String(song["artist"])
	_player_hud.callout(String(song["title"]) if artist == "" else "%s - %s" % [artist, String(song["title"])], Color(0.65, 1.0, 0.75))


# A jukebox (the club's, the hub's trophy room): the jukebox window (game/music_menu.gd; online the host's songs).
# The club's jukebox or the hub trophy room's.
func _near_a_jukebox() -> bool:
	if _jukebox != null and _near(_jukebox.global_position, Jukebox.REACH):
		return true
	return _hub_room != null and _in_hub() and _near(_hub_room.trophies.jukebox.global_position, Jukebox.REACH)


func _open_jukebox() -> void:
	if music_menu == null:
		return
	if not music_menu.is_connected("closed", _close_jukebox):
		music_menu.connect("closed", _close_jukebox)
	_jukebox_open = true
	music_menu.call("open")
	_player.controls_enabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _close_jukebox() -> void:
	if not _jukebox_open:
		return
	_jukebox_open = false
	_player.controls_enabled = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# --- the cigarette (core/cigarette_state.gd decides; data/cigarette.json) ---

# Every frame: a worn cigarette burns while we are on the gun side (the islands, the colosseum; not the club, the
# casino or Aurelind); when it is done it turns into a butt in the mouth. The HUD shows what is left.
# --- the BHOP SERVER (polish1 items 24-26): a hub with 18 stages (data/bhop_server.json, core/bhop_stages.gd lays
# them out, game/bhop_course.gd builds them); core/course_rules.gd runs the stage you are on (clock, checkpoints,
# falls, the finish); best times per stage ---

# To the hub (from the islands, the hub painting, a stage's start or finish pad).
func _go_to_course() -> void:
	if _server.is_empty():
		_server = DataStore.load_json("res://data/bhop_server.json")
	if _hub_root == null:
		_hub_root = BhopCourse.build_hub(self, _server)
		_show_bests()
		if net != null:
			net.roster_changed.connect(func(_r: Dictionary) -> void: _show_bests())  # a teammate's new record or a new face
	_stage = -1
	_edgebugs_on(false)
	_player.ladder = false
	_player.teleport(_hub_root.position + Vector3(0, 0.1, 8.0), 0.0)


# Into a stage through its portal on the hub.
func _enter_stage(i: int) -> void:
	var cfg := BhopStages.course(_server, i, DataStore.load_json("res://data/course.json"))
	_course.setup(cfg)
	if not _stage_roots.has(i):
		_stage_roots[i] = BhopCourse.build(self, _course)
	_course_root = _stage_roots[i]
	_stage = i
	_edgebugs_on(String(_server["stages"][i]["recipe"]["kind"]) == "edgebug")
	_player.move.surf = String(_server["stages"][i]["recipe"]["kind"]) == "surf"  # (bug update) surf servers' air control
	_player.move.surf_air = float(_server.get("surf_air_accelerate", 150.0))
	_course.best = float(_bhop_best.get(_stage_id(), 0.0))
	_put_on_course(_course.start_index())
	_player_hud.notice("%s  %s" % [_stage_title(i), ("  your best %s" % CourseRules.clock(_course.best)) if _course.best > 0.0 else ""])


# (polish1 edgebugs) Edgebugs and hard landings live on the edgebug stages only (data/bhop_server.json edgebug, units/s).
func _edgebugs_on(on: bool) -> void:
	var eb: Dictionary = _server.get("edgebug", {})
	var unit := float(DataStore.load_json("res://data/movement.json")["unit_m"])
	_hard_landing = float(eb.get("hard_landing", 580.0)) * unit if on else INF
	_player.edgebug_cfg = {"min_fall": float(eb.get("min_fall", 300.0)) * unit, "push": float(eb.get("push", 40.0)) * unit,
		"edge": float(_server["stages"][_stage]["recipe"].get("edge", 0.707))} if on else {}
	_last_bug = float(_player.edgebug_at)


func _stage_id() -> String:
	return String(_server["stages"][_stage]["id"]) if _stage >= 0 else ""


func _stage_title(i: int) -> String:
	var st: Dictionary = _server["stages"][i]
	var type_name := ""
	for t: Dictionary in _server["types"]:
		if String(t["id"]) == String(st["type"]):
			type_name = String(t["name"])
	return "%s %d: %s" % [type_name, int(st["tier"]), String(st["name"])]


func _put_on_course(index: int) -> void:
	var spot := _course.stand_on(index)
	_player.teleport(_course_root.position + (spot["at"] as Vector3) + Vector3(0, 0.1, 0), float(spot["yaw"]))


# On a stage's start or finish pad (interact = back to the hub).
func _course_exit_here() -> bool:
	if not _on_course or _stage < 0 or not _player.is_on_floor() or _course_root == null:
		return false
	var local := _player.global_position - _course_root.position
	var under := _course.pad_at(local.x, local.z, local.y)
	return under >= 0 and (under in [_course.start_index(), _course.finish_index()] or String((_course.pads[under] as Dictionary).get("kind", "")) == "checkpoint")  # (polish1 item 141) checkpoints too


# At the hub's arch back to the islands.
func _hub_exit_here() -> bool:
	return _on_course and _stage < 0 and _hub_root != null and _near(_hub_root.position + (_hub_root.get_meta("exit") as Vector3), COURSE_DOOR_REACH)


# The portal labels (stage, tier stars, the lobby's record and yours) and the BEST TIMES board in the middle of the
# hub: everyone in the lobby with their character's times (sent with the player card, net_session cards "bhop").
func _show_bests() -> void:
	if _hub_root == null:
		return
	var people: Array = [[_my_name(), _bhop_best]]  # [name, {stage id: seconds}]
	if net != null and net.can_send():
		for peer: Variant in net.roster:
			if int(peer) != int(net.my_id()):
				people.append([String(net.roster[peer]), (net.cards.get(peer, {}) as Dictionary).get("bhop", {})])
	var labels: Dictionary = _hub_root.get_meta("labels")
	var lines := PackedStringArray(["BEST TIMES IN THIS LOBBY"])
	for t: Dictionary in _server["types"]:
		var row := PackedStringArray()
		for i in (_server["stages"] as Array).size():
			var st: Dictionary = _server["stages"][i]
			if String(st["type"]) != String(t["id"]):
				continue
			var id := String(st["id"])
			var top := 0.0
			var holder := ""
			for who: Array in people:
				var t_who := float((who[1] as Dictionary).get(id, 0.0))
				if t_who > 0.0 and (top <= 0.0 or t_who < top):
					top = t_who
					holder = String(who[0])
			var mine := float(_bhop_best.get(id, 0.0))
			row.append(("%s %s" % [CourseRules.clock(top), holder]) if top > 0.0 else "--")
			if labels.has(i):
				(labels[i] as Label3D).text = "%s\n%s\n%s\n%s" % [String(st["name"]), "*".repeat(int(st["tier"])), ("record %s  %s" % [CourseRules.clock(top), holder]) if top > 0.0 else "no time yet", ("yours " + CourseRules.clock(mine)) if mine > 0.0 else ""]
		lines.append("%s   %s" % [String(t["name"]), "  |  ".join(row)])
	(_hub_root.get_meta("board") as Label3D).text = "\n".join(lines)


func _my_name() -> String:
	return String(net.roster.get(net.my_id(), _profile_name)) if net != null and net.can_send() else _profile_name


# Every frame: on the server (everybody moves the same there), the hub's portals, the stage's clock, falls,
# checkpoints, the finish, ladders; and the gun side's sea kept under the camera.
func _run_course(delta: float) -> void:
	_follow_ocean()
	var hub_at := _hub_root.position if _hub_root != null else Vector3(0, -10000, 0)
	var off := _player.global_position - hub_at
	var here := _hub_root != null and Vector2(off.x, off.z).length() < float(_server.get("ring", 300.0)) + 260.0 and off.y > -160.0
	if here != _on_course:
		_on_course = here
		_player.even_ground = here
		_player.floor_snap_length = 0.1 if here else 0.3  # (polish1 item 148) the islands keep the feet on the ground over hill tops; the course keeps Source's short snap
		_player.ladder = false
		_player_hud.course_text = ""
		_haze(here)
		if not here:
			_stage = -1
			_edgebugs_on(false)
			_player.move.surf = false
	if not here:
		return
	if _stage < 0:  # the hub: walk onto a portal
		_player_hud.course_text = "BHOP SERVER   walk onto a portal to run its stage   knife out is fastest"
		if _player.is_on_floor():
			for portal: Array in _hub_root.get_meta("portals"):
				var spot := _hub_root.position + (portal[1] as Vector3)
				if Vector2(_player.global_position.x - spot.x, _player.global_position.z - spot.z).length() < 0.95 and absf(_player.global_position.y - spot.y) < 1.0:
					_enter_stage(int(portal[0]))
					return
		return
	var local := _player.global_position - _course_root.position
	var ladder := false
	var ladder_top := INF
	for box: AABB in _course_root.get_meta("ladders", []):
		if box.has_point(local):
			ladder = true
			ladder_top = box.end.y - 0.8 + _course_root.position.y  # (the box reaches 0.8 over the tower's top)
	_player.ladder = ladder
	_player.ladder_top = ladder_top
	var on_floor := _player.is_on_floor()
	var hard := false
	if not _player.edgebug_cfg.is_empty():
		if float(_player.edgebug_at) != _last_bug:
			_last_bug = float(_player.edgebug_at)
			_player_hud.callout("EDGEBUG", Color(1.0, 0.55, 0.8))
			_sounds.call("play", "course_checkpoint")
		hard = on_floor and not _was_floor and _course.state == CourseRules.RUNNING and _player.landing_speed() > _hard_landing
		if hard:
			_player_hud.notice("Too hard a landing: clip a pillar's top edge on the way down (edgebug)")
	_was_floor = on_floor
	var under := _course.pad_at(local.x, local.z, local.y) if on_floor and not hard else -1
	var fallen := hard or local.y < _course.lowest() - float(_course.cfg.get("fall_below", 3.0))
	match _course.update(delta, under, fallen):
		"fell":
			_put_on_course(_course.checkpoint)
		"restart":
			_put_on_course(_course.start_index())
		"start":
			_sounds.call("play", "course_go")
		"checkpoint":
			_sounds.call("play", "course_checkpoint")
			_player_hud.notice("Checkpoint  %s" % CourseRules.clock(_course.time))
		"finish":
			_stats.add("course_runs")
			_sounds.call("play", "course_finish")
			_player_hud.callout("Finished  %s" % CourseRules.clock(_course.last), Color(0.95, 0.8, 0.35))
		"record":
			_stats.add("course_runs")
			_sounds.call("play", "course_finish")
			_player_hud.callout("New best  %s" % CourseRules.clock(_course.best), Color(1.0, 0.85, 0.3))
			_bhop_best[_stage_id()] = _course.best
			_progress.bhop = _bhop_best.duplicate()
			card_changed.emit(_progress.to_dict())  # the other players' boards
			_show_bests()
			save_profile()
	var best := ("   best %s" % CourseRules.clock(_course.best)) if _course.best > 0.0 else ""
	var title := _stage_title(_stage)
	match _course.state:
		CourseRules.READY:
			_player_hud.course_text = "%s   leave the start pad to start the clock   [%s] on the pad: back to the hub%s" % [title, InputSetup.label(settings, "interact"), best]
		CourseRules.RUNNING:
			_player_hud.course_text = "%s   %s%s" % [title, CourseRules.clock(_course.time), best]
		_:
			_player_hud.course_text = "%s   finished in %s%s   [%s] here: back to the hub, or walk back to the start" % [title, CourseRules.clock(_course.last), best, InputSetup.label(settings, "interact")]


# (polish1 item 25) The one sea of the gun side follows the camera over the islands, the club and the server (not
# into the colosseum or the hub hall, which stand away from it), so the sea never ends in view.
func _follow_ocean() -> void:
	if _ocean == null:
		_ocean = find_child("Ocean", true, false) as Node3D
		if _ocean == null:
			return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var at := cam.global_position
	var outside := at.x > 100.0 and at.x < 2400.0 and absf(at.z) < 1200.0
	_ocean.visible = outside
	if outside:
		_ocean.global_position = Vector3(snappedf(at.x, 8.0), _ocean.global_position.y, snappedf(at.z, 8.0))


# On the server, high up: a haze toward the horizon's colour so the sea fades into the sky instead of ending.
func _haze(on: bool) -> void:
	if on == _course_fog:
		return
	_course_fog = on
	if not on:
		apply_settings()
		return
	_render_style.env.fog_enabled = true
	_render_style.env.fog_density = 0.0016
	_render_style.env.fog_light_color = Color(0.5, 0.66, 0.84)
	_render_style.env.fog_sky_affect = 0.0


# --- the record of everything (core/stat_book.gd; shown by game/combat_report.gd on the card) ---

# One of our kills: by what, of what, where.
# (polish1 D5a part 3) A kill made with the rolled gun in hand counts on its open camo challenges; a camo earned by it
# is called out (in its tier colour) and saved.
func _camo_kill(gun: Dictionary, where: Vector3, elite: String, enemy_id: String) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	_clean_kills += 1
	var health: RefCounted = _player.health
	var kill := {"head": String(_score.blow) == "headshot", "elite": elite != "", "boss": enemy_id.begins_with("boss"),
		"dist": where.distance_to(_player.global_position), "aim": _player.aim_held, "air": not _player.is_on_floor(),
		"health": float(health.get("hp")) / maxf(float(health.get("max_hp")), 1.0), "since": now - _last_gun_kill, "streak": _clean_kills,
		"place": "arena" if _in_arena else ("sea" if _in_sea else ("" if _in_fantasy else "island"))}
	_last_gun_kill = now
	var earned := _camo_chal.count(gun, kill)
	if earned.is_empty():
		return
	for id: String in earned:
		var look := _camo_locker.look(id)
		_player_hud.callout("CAMO UNLOCKED: %s" % String(look.get("name", id)).to_upper(), TierStyle.color(_player.gun_db, String(look.get("tier", "green")), 0.0), "star")
	save_profile()


func _count_kill(enemy_id: String, elite: String, blow: String) -> void:
	_stats.add("kills")
	_stats.add_to("kills_by_enemy", enemy_id)
	if enemy_id.ends_with("_phantom"):  # (polish1 E4) a boss's echo counts as that boss too (its achievement, the record)
		_stats.add_to("kills_by_enemy", enemy_id.trim_suffix("_phantom"))
	var weapon := "other"
	if blow == "melee":
		weapon = "knife:" + _player.knife
	elif _player.hand_index() >= 0:
		weapon = "gun:" + _player.inventory.holster_body(_player.hand_index())
	elif _in_fantasy:
		weapon = "staff"
	_stats.add_to("kills_by_weapon", weapon)
	if blow == "headshot":
		_stats.add("headshots")
	if elite != "":
		_stats.add("elite_kills")
	if enemy_id.begins_with("boss"):
		_stats.add("boss_kills")


# Every frame: time played, distance travelled, top speed, the colosseum's waves cleared.
func _run_stats(delta: float) -> void:
	_stats.tick(delta)
	if _player.shots_fired > 0 or _player.hurt_total > 0.0:  # what the player counted since the last frame
		if _player.hurt_total > 0.0:
			_clean_kills = 0  # (camo "streak" challenges) hit: the run of clean kills starts again
		_stats.add("shots_fired", float(_player.shots_fired))
		_stats.add("shots_hit", float(_player.shots_hit))
		_stats.add("damage_taken", _player.hurt_total)
		_player.shots_fired = 0
		_player.shots_hit = 0
		_player.hurt_total = 0.0
	var here := _player.global_position
	if _stat_from.is_finite() and not _player.carried and not _crow_carrying():
		var step := Vector2(here.x - _stat_from.x, here.z - _stat_from.z).length()
		if step < 3.0:  # (a teleport is not a walk)
			_stats.add("metres", step)
	_stat_from = here
	_stats.best("top_speed", float(_player.speed_units()))
	var wave := _director.wave_number() if _in_arena else 0
	if wave > _last_wave and _last_wave > 0:
		_stats.add("colosseum_waves", float(wave - _last_wave))  # (the last wave of a won run is counted with the win)
	_last_wave = wave
	_ach_wait -= delta
	if _ach_wait <= 0.0:
		_ach_wait = 2.0
		_read_achievements()


# Stat achievements (data/achievements.json "stat"): reads every key from the record and unlocks what reached its goal.
func _read_achievements() -> void:
	var extra := {"best_round": _best_round, "course_best": float(_bhop_best.get("classic_1", 0.0))}
	if _fantasy != null:
		extra["quests_done"] = (_fantasy.quests.done as Array).size()
		var levels: Dictionary = _fantasy.skills.levels()
		var sum := 0
		for id: String in levels:
			extra["skill:" + id] = int(levels[id])
			sum += int(levels[id])
		extra["skill_total"] = sum
	extra.merge(TcgStats.readings(_cards, _card_screen.card_db, _tcg_mats), true)  # the card game's collection readings
	var values := {}
	for key: String in _progress.stat_keys():
		values[key] = AchievementReader.read(key, _stats, extra)
	_progress.read_stats(values)
	_progress_notices(0)


# The card's Combat Report: the record, with the names it needs.
func _combat_report() -> Dictionary:
	var knives := KnifeModels.db()
	var ctx := {
		"gun_name": func(body: String) -> String: return String(_player.gun_db.bodies[body]["name"]) if _player.gun_db.bodies.has(body) else body.capitalize(),
		"knife_name": func(kind: String) -> String: return String(knives.name_of(kind)),
		"item_name": func(id: String) -> String: return String(_fantasy.bag.item_name(id)) if _fantasy != null else id.replace("_", " ").capitalize(),
		"skill_name": func(id: String) -> String: return String(_fantasy.skills.skill_name(id)) if _fantasy != null else id.capitalize(),
		"enemy_name": func(id: String) -> String: return _enemy_name(id),
		"leader_name": func(id: String) -> String: return String(((_card_screen.card_db.get("leaders") as Dictionary).get(id, {}) as Dictionary).get("name", id.capitalize())),
		"tcg_record": _cards.record if _cards != null else {},
		"best_round": _best_round,
		"course_best": float(_bhop_best.get("classic_1", 0.0)),
		"quests_done": (_fantasy.quests.done as Array).size() if _fantasy != null else 0,
		"level": _progress.level(),
		"crate_name": func(id: String) -> String: return String(_crate_def(id).get("name", id.capitalize())),
		"tiers": ItemIcons.TIER_ORDER.map(func(t: String) -> Array: return [t, String(_player.gun_db.tier(t).get("name", t.capitalize()))]),
	}
	var report := CombatReport.build(_stats, ctx)
	report["look"] = _player.appearance
	return report


func _enemy_name(id: String) -> String:
	var named: Dictionary = DataStore.load_json("res://data/combat_report.json").get("enemy_names", {})
	return String(named.get(id, id.replace("_", " ").capitalize()))


func _run_cigarette(delta: float) -> void:
	var worn: Dictionary = _player.inventory.equipment.get("mouth", {})
	if worn.is_empty() or String(worn["id"]) != String(_smoke.cfg["item"]):
		_player_hud.cigarette = -1.0
		return
	_smoke.light()  # one burnt out before: this is a fresh one
	if _smoke.tick(delta, _in_arena or _island_side()):
		_player.inventory.equipment["mouth"] = {"id": String(_smoke.cfg["burnt"]), "count": 1}
		_player.refresh_equipment()
		_player_hud.notice("Your cigarette burnt out. Reward chests in the colosseum hold fresh ones.")
		_stats.add("cigarettes")
		save_profile()
	_player_hud.cigarette = _smoke.share()
	_player_hud.cigarette_warn = _smoke.warning()


# The islands' weather follows the round (game/island_weather.gd); a boss round's red sky only while it is fought.
func _run_weather(delta: float) -> void:
	var here := _island_side()
	var watching: bool = net != null and net.rounds.is_client()
	var fought: bool = net.rounds.fighting if watching else _rounds.rules.fighting()
	var kind: String = net.rounds.round_kind if watching else _rounds.rules.kind
	var spot := _player.global_position - Island.CENTER
	_weather.update(delta, here, _island_round(), kind if fought else "normal", here and _shelters.rules.hut_of(spot.x, spot.z) >= 0)


# The weather on screen in one line (test scripts).
func weather_note() -> String:
	return _weather.describe()


# True while our player is on the islands (not in the colosseum, Aurelind or the club).
func _island_side() -> bool:
	return not _in_arena and not _in_fantasy and _on_island(_player.global_position)


# Admin command: a power-up a few steps in front of `near` ("" = any). Returns what to tell the typist.
func drop_power(kind: String, near: Node3D) -> String:
	if not _rounds.active:
		return "Only the host drops power-ups."
	var which := kind if kind != "" else _powerups.pick(_rng)
	if not _powerups.has(which):
		return "Power-ups: %s" % ", ".join(PackedStringArray(_powerups.kinds()))
	var forward := Basis(Vector3.UP, float(near.call("look_yaw"))) * Vector3.FORWARD if near.has_method("look_yaw") else -near.global_transform.basis.z
	_drop_power(which, near.global_position + forward * 4.0)
	return "Dropped %s." % _powerups.name_of(which)


# The third painting: the fantasy world Aurelind (game/fantasy_world.gd), a streamed open land with its own magic,
# skills and quests.
# The sea world (sea step 4; the crossing from Gull Rock comes in step 11): built on the first trip.
func _enter_sea() -> void:
	if loading != null:
		loading.call("begin", 3)
	_build_sea()
	_in_sea = true
	_rest_worlds()
	_player.teleport(_sea.spawn_world(_party_slot()), 0.0)
	apply_settings()  # the look, then the sea takes the sky, light and fog over
	if loading != null:
		loading.call("finish")
	_player_hud.play_fade()


# This player's place in the party (0 when alone or the lowest id): arrivals use it to stand apart.
func _party_slot() -> int:
	if net == null or not net.can_send():
		return 0
	var ids: Array = net.roster.keys()
	ids.sort()
	return maxi(0, ids.find(net.my_id()))


# Builds the sea once (the first trip, or on the host when another player sails there: the host runs the fleet).
func _build_sea() -> void:
	if _sea == null:
		_sea = SeaWorld.new()
		add_child(_sea)
		_sea.setup(_player, _render_style)
		_sea.notice.connect(_player_hud.notice)
		_sea.salvage.load_book(_salvage_saved)
		_sea.ships.foes.set_game(_director, _score)  # pirate crews, sharks, the wyrm are the director's enemies (shots, kill pay, grenades)
		_sea.dungeons.boss.director = _director  # (sea step 10) the super bosses too
		_sea.dungeons.boss.card = _score
		_build_home_bank()  # (sea step 11) the home fog at region 1's south edge: sail into it to go back to the islands
		var boss_bar := BossBar.new()
		boss_bar.fight = _sea.dungeons.boss
		boss_bar.player = _player
		_player_hud.add_child(boss_bar)
		_sea.chart.from_dict(_chart_saved)
		_sea.ships.from_list(_fleet_saved)
		_sea.town.load_world(_town_saved)
		_sea.dungeons.load_world(_dungeons_saved)
		_sea.tools.load_owned(_tools_saved)
		_sea.town.load_mine(_town_mine_saved)
		_sea.set("others", func() -> Array: return net.other_positions() if net != null and net.can_send() else [])
		_sea.visible = false
		if net != null:
			net.space = _sea  # positions out at sea travel as shared ones (floating origin)
			_sea.origin_shifted.connect(net.shift_ghosts)
	_build_fantasy()  # the skills are shared (Sailing at the helm): the fantasy world keeps them
	_sea.set("skills", _fantasy)
	if not _fantasy.ship_built.is_connected(_sea.ships.build):
		_fantasy.ship_built.connect(_sea.ships.build)
	if not _fantasy.ship_part_made.is_connected(_sea.ships.fit_part):
		_fantasy.ship_part_made.connect(_sea.ships.fit_part)


func _leave_sea() -> void:
	_sea.leave()
	_in_sea = false
	if _backdrop != null and is_instance_valid(_backdrop):  # (sea step 11: the crossing's painted island goes with us)
		_backdrop.queue_free()
		_backdrop = null
	_rest_worlds()
	apply_settings()
	_player.teleport(_island_spawn, 0.0)
	_player_hud.play_fade()


func sea() -> Node3D:
	return _sea


# --- the home port's gallery (sea step 7b-4; locked: bought paintings are portals to the colosseum, the island and
# Aurelind; players and gear pass, ore and bars do not; director: each place gets a return painting of the port) ---

# The paintings this player's crew owns: the sea town's (the host's world, kept up to date online), else the saved one.
func paintings_bought() -> Array:
	if _sea != null:
		return _sea.town.gallery.bought
	var saved: Variant = _town_saved.get("paintings", []) if _town_saved is Dictionary else []
	return saved if saved is Array else []


# Through a gallery painting: refused with ore or bars in the bag; else to the place, behind the fade.
func gallery_travel(id: String) -> String:
	var cfg: Dictionary = _sea.town.rules.cfg.get("paintings", {})
	if _fantasy != null:
		for item: String in _fantasy.bag.all_ids():
			for ending: String in cfg.get("blocked", []):
				if item.ends_with(ending) and _fantasy.bag.count(item) > 0:
					return "Ore and metal bars can't pass through a painting: leave them in the storehouse"
	var to := String(cfg.get(id, {}).get("to", id))
	_sea.town.close()
	_leave_sea()
	if to == "aurelind":
		_enter_fantasy()
	elif to == "arena":  # before the colosseum painting, where the party buys its runs
		var way := Vector3(_island_spawn.x - _painting.x, 0.0, _island_spawn.z - _painting.z).normalized()
		_player.teleport(_painting + way * 5.0 + Vector3(0.0, 0.5, 0.0), 0.0)
		_player.look_at_point(_painting + Vector3(0.0, 2.0, 0.0))
	save_profile()
	return "Through the painting: %s" % String(cfg.get(id, {}).get("name", id))


# Through a return painting of the port: to the sea, before that place's painting in the gallery.
func port_travel() -> void:
	var from := "aurelind" if _in_fantasy else ("island" if paintings_bought().has("island") else "arena")
	if _in_fantasy:
		_leave_fantasy()
	_enter_sea()
	_sea.town.arrive = from
	save_profile()


# Puts up the return paintings whose gallery paintings are bought (checked every second).
func _hang_port_paintings() -> void:
	var bought := paintings_bought()
	if not _port_paintings.has("island") and (bought.has("arena") or bought.has("island")) and not _port_spot.is_empty():
		_port_paintings["island"] = _port_spot[0]
		Island.build_painting(self, _port_spot[0], PaintingArt.port_texture(), float(_port_spot[1]))
	if not _port_paintings.has("aurelind") and bought.has("aurelind") and _fantasy != null:
		var at := _fantasy_exit + Vector3(-7.0, 0.0, 0.0)
		_port_paintings["aurelind"] = at
		Island.build_painting(self, at, PaintingArt.port_texture())


func _port_painting_near() -> String:
	for where: String in _port_paintings:
		if (where == "aurelind") == _in_fantasy and not _in_sea and not _in_arena and _near(_port_paintings[where], PAINTING_RANGE):
			return where
	return ""


func _enter_fantasy() -> void:
	LoadClock.mark("(play until the fantasy world was entered)")
	if loading != null:
		loading.call("begin", 10 if _fantasy == null else 5)
	_build_fantasy()
	LoadClock.mark("fantasy: world built")
	_in_fantasy = true
	_rest_worlds()
	_player.unstuck.ground_height = _fantasy.drawn_height  # (polish1 items 110 / 159) inside a hill = back on top (the ground as drawn, not the smooth rule)
	_player.floor_max_angle = deg_to_rad(52.0)  # (polish1 item 105) small hills are walked up; only real cliffs stop you
	_player.floor_snap_length = 0.4
	_player.teleport(_fantasy.spawn_world(), 0.0)
	_player.look_at_point(_fantasy.farm_world() + Vector3(0.0, 3.0, 0.0))  # you arrive facing the farmhouse
	apply_settings()  # switches to the painted look and loads the land around the player
	LoadClock.mark("fantasy: look applied, land around the player")
	if loading != null:
		loading.call("finish")
	_player_hud.play_fade()


# Builds the fantasy world once. Online this happens as soon as the session starts, because the host runs its
# creatures and keeps the party's quests even while standing somewhere else.
func _build_fantasy() -> void:
	if _fantasy != null:
		return
	_fantasy = FantasyWorld.new()
	add_child(_fantasy)
	var country := "amberfield"  # (polish1 F1a) the country the save stood in (an older save starts over in Amberfield)
	if _fantasy_saved is Dictionary and int((_fantasy_saved as Dictionary).get("v", 0)) == FantasyWorld.SAVE_VERSION:
		country = String((_fantasy_saved as Dictionary).get("country", country))
	if not FileAccess.file_exists("res://data/fantasy/countries/%s.json" % country):
		country = "amberfield"
	_fantasy.setup(_player, _director, _render_style, _hud_layer, _numbers, settings, country)
	_fantasy.from_dict(_fantasy_saved)
	_fantasy.cross.connect(_cross_country)
	_fantasy.notice.connect(_player_hud.notice)
	_fantasy.fade.connect(_player_hud.play_fade)
	_fantasy.said.connect(func(text: String, color: Color) -> void: _chat.add_line(text, color))
	_fantasy.changed.connect(func() -> void: _fantasy_dirty = true)
	_fantasy.spell_cast.connect(func(spell_name: String, mix: String) -> void:
		_stats.add("spells_cast")
		_stats.add_to("spells", spell_name)
		_stats.add_to("spell_mixes", mix))
	_fantasy.worked.connect(func(skill: String, item: String, count: int, made: bool) -> void:
		_stats.add_to("skill_actions", skill)
		_stats.add_to("made" if made else "gathered", item, float(count)))
	_fantasy.spell_uses = func(group: String, id: String) -> float: return _stats.count_in(group, id)
	_fantasy.gil = func() -> int: return _wallet.balance  # (polish1 E5) the chips, called gil in Aurelind: coach fares
	_fantasy.pay_gil = func(n: int) -> bool:
		if not _wallet.spend(n):
			return false
		save_profile()
		return true
	_fantasy.trophy_gift = _trophies.on_boss  # (polish1 E4) a boss kill's trophies (game/boss_trophy_keeper.gd)
	_fantasy_exit = _fantasy.exit_world()
	Island.build_painting(self, _fantasy_exit, PaintingArt.island_texture())
	if net != null and net.is_active():
		net.fantasy.bind(_fantasy, _director)
		net.fantasy.on_cross = _do_cross


# (polish1 F1a) A player asked to go over a border: online the host takes the whole party, alone it just happens.
func _cross_country(to: String, crossing: String) -> void:
	if _border_busy:
		return
	if net != null and net.is_active():
		net.fantasy.ask_cross(to, crossing)
	else:
		_do_cross(to, crossing)


# Builds the next country behind the loading card and stands this player at the crossing's far end (at the
# country's heart when `crossing` is ""). One country is simulated at a time: the old one is put away first.
func _do_cross(to: String, crossing: String) -> void:
	if _border_busy or _fantasy == null:
		return
	_border_busy = true
	LoadClock.mark("(play until a border was crossed)")  # the crossing's own load times start here
	var was_inside := _in_fantasy
	if loading != null:
		loading.call("begin", 6)
	var old: Dictionary = _fantasy.data.get("old_world", _fantasy.data["world"])
	var look := {}
	for region: Dictionary in old.get("regions", []):
		if String(region["id"]) == to:
			look = region
	var band: Dictionary = CountryWorld.load_country(to)
	if _country_card.get_parent() == null:
		_hud_layer.add_child(_country_card)
	_country_card.call("show_for", to, CountryWorld.country_name(to, old), String(band.get("levels", "")), String(look.get("blurb", "")))
	await get_tree().process_frame  # the card is on screen before the slow building starts
	await get_tree().process_frame
	var saved := _fantasy.to_dict()
	saved["country"] = to
	_fantasy_saved = saved
	if net != null and net.is_active():
		net.fantasy.unbind()
	if was_inside:
		_fantasy.leave()
		_director.reset()
	_in_fantasy = false  # in between countries nothing asks the old world
	_fantasy.queue_free()
	_fantasy = null
	await get_tree().process_frame
	_build_fantasy()
	_fantasy_dirty = true
	if was_inside:
		_in_fantasy = true
		_player.unstuck.ground_height = _fantasy.drawn_height
		_player.teleport(_fantasy.arrival_world(crossing, _party_slot()), 0.0)
		apply_settings()
		_fantasy.enter(_player.global_position)
	if loading != null:
		loading.call("finish")
	_country_card.call("done")
	save_profile()
	_border_busy = false


func _leave_fantasy() -> void:
	_fantasy.leave()
	_director.reset()
	_in_fantasy = false
	_player.unstuck.ground_height = _island_ground
	_player.floor_max_angle = deg_to_rad(45.0)
	_player.floor_snap_length = 0.3  # (polish1 item 148) feet stay on the ground over the islands' hill tops
	_fantasy_left_at = _time
	_rest_worlds()
	apply_settings()
	save_profile()
	_player.teleport(_island_spawn, 0.0)
	_player_hud.play_fade()


# ONLY THE WORLDS IN USE RUN (round 5). The gun side (colosseum, island, club shell) and Aurelind lie 20 km apart, yet
# each kept its ~1500-2000 nodes running while the player was in the other (0.6 ms a frame in Aurelind, 2.7 ms on the
# island). Asleep = not processed and out of the physics world; nothing is freed. A world is in use while the player
# is in it; on the HOST also while any other player is, because the host runs the shared boss and the party's fantasy
# world for them. A joining machine runs nothing for others. The club's inside runs only while the player is near it.
# Called every second and at once when the player changes world.
func _rest_worlds() -> void:
	_rest_in = 1.0
	_hang_port_paintings()
	_player.allies_close = 0  # gun trait Pack Hunter: teammates within 15 m
	if net != null and net.can_send():
		for spot: Vector3 in net.other_positions():
			if spot.distance_to(_player.global_position) <= PACK_RANGE:
				_player.allies_close += 1
	_score.paused = _in_fantasy or _in_sea  # the points game is the gun side's
	_player_hud.show_points = not _in_fantasy and not _in_sea
	if _player.knife_stowed != _in_fantasy:  # in Aurelind the hand without a gun holds the staff, not the knife
		_player.knife_stowed = _in_fantasy
		_player.refresh_held()
	var gun_side := not _in_fantasy and not _in_sea
	var aurelind := _in_fantasy or _time - _fantasy_left_at < 3.0
	if net != null and net.is_active() and net.is_host():
		for spot: Vector3 in net.other_positions():
			if spot.x > FantasyWorld.OFFSET.x * 0.5:
				aurelind = true
			else:
				gun_side = true
	for part in _gun_side:
		part.process_mode = Node.PROCESS_MODE_INHERIT if gun_side else Node.PROCESS_MODE_DISABLED
	if _fantasy != null:
		_fantasy.process_mode = Node.PROCESS_MODE_INHERIT if aurelind else Node.PROCESS_MODE_DISABLED
		_fantasy.visible = aurelind  # asleep = not drawn either (built for its skills at sea, it drew ~160k triangles there)
	var sea_others := false  # the host runs the sea's fleet while any other player is out there
	if net != null and net.is_active() and net.is_host():
		for spot: Vector3 in net.other_positions():
			if spot.x < SEA_SIDE_X:
				sea_others = true
	if sea_others and _sea == null:
		_build_sea()
	if _sea != null:
		_sea.set("someone_else_here", sea_others)
		_sea.process_mode = Node.PROCESS_MODE_INHERIT if _in_sea or sea_others else Node.PROCESS_MODE_DISABLED
	var at_club := _player.global_position.distance_to(ClubIsland.CENTER) < CLUB_NEAR
	if at_club and _casino.is_empty():
		_build_club()
	for part in _club_parts:
		part.process_mode = Node.PROCESS_MODE_INHERIT if at_club else Node.PROCESS_MODE_DISABLED


# The club's inside, its people and the casino exist only from the player's first trip there (crow ride or /tp club);
# until then the island shows its shell (ClubIsland.build_shell). Costs about a second, under the loading picture.
func _build_club() -> void:
	if loading != null:
		loading.call("begin", 2)
	for step: Callable in _club_build_steps():
		step.call()
	if loading != null:
		loading.call("finish")


# (polish1 item 70) The club's inside as pieces to call one after the other: all at once under the loading picture
# (_build_club: /tp club, coming near) or one a frame while a crow takes off for the club (no loading picture).
func _club_build_steps() -> Array[Callable]:
	var first := get_child_count()
	var steps := ClubIsland.inside_steps(self)
	var built := {}  # (polish1 item 162) the casino a piece a step too; _casino is set once it is all there
	steps.append_array(CasinoRoom.build_steps(self, ClubIsland.CENTER, built))
	steps.append(func() -> void: _casino = built; _club_setup(first))
	steps.append(_club_setup_pool)
	steps.append(_club_setup_games)
	steps.append(_club_setup_rest)
	return steps


func _club_setup(first: int) -> void:
	for index in range(first, get_child_count()):
		_club_parts.append(get_child(index))
	_pachinko = _casino["pachinko"]
	_pachinko.ball_landed.connect(_on_pachinko_landed)
	_pachinko.jackpot_won.connect(_on_pachinko_jackpot)
	add_child(_darts)
	_darts.setup(_wallet, _player, _player_hud, _custom_layer, _sounds, _rng, ClubIsland.CENTER)
	_darts.finished.connect(save_profile)


func _club_setup_pool() -> void:
	add_child(_pool)
	_pool.setup(_wallet, _player, _player_hud, _custom_layer, _sounds, _rng, ClubIsland.CENTER)
	_pool.finished.connect(save_profile)
	if net != null:
		_pool.set_link(net.pool, func() -> int: return net.my_id())
	if net != null:
		_darts.set_link(net.darts, func() -> int: return net.my_id())
	if net != null:
		net.slots.ask_pot()  # the lobby's slot pot on the machines
	_pachinko.set_pot(_pachinko_pot)
	_slot_machines = _casino["slots"]
	for m in _slot_machines:
		m.finished.connect(_on_slot_finished)


func _club_setup_games() -> void:
	_games.setup(_wallet, _casino_cfg, _casino, _custom_layer, _player, _player_hud, _rng)
	if net != null:
		_games.set_poker_link(net.poker)
	if _tcg.is_set_up():  # the home port's tavern table came first (sea step 7b)
		_tcg.add_place(_casino)
	else:
		_tcg.setup(_wallet, _casino, _custom_layer, _player, _player_hud, _cards)
	_tcg.graphics = settings.graphics
	_tcg.stats = _stats
	if _ptables.is_set_up():
		_ptables.add_tables(_casino.get("player_tables", []))
	else:
		_ptables.setup(_wallet, _casino, _custom_layer, _player, _player_hud, _cards, net.tcg if net != null else null)
	_ptables.graphics = settings.graphics
	_ptables.stats = _stats
	if net != null:  # the host's book learns where the player tables stand (walking away from one mid-match loses it)
		var spots: Array = []
		if _hub_room != null:
			for t: Node3D in _hub_room.card_tables:
				spots.append(t.global_position)
		for t: Node3D in _casino.get("player_tables", []):
			spots.append(t.global_position)
		net.tcg.set_spots(spots)


func _club_setup_rest() -> void:
	RiggedBody.release_prefetch()
	_shop.setup(_wallet, _cards, _casino, _custom_layer, _player)
	(_casino["blackjack"] as Node3D).connect("changed", func(op: String, args: Array) -> void: table_event.emit(op, args))
	_jukebox = Jukebox.new()
	_jukebox.position = ClubIsland.CENTER + JUKEBOX_AT
	_jukebox.rotation.y = JUKEBOX_YAW
	add_child(_jukebox)
	_club_parts.append(_jukebox)
	LoadClock.mark("club inside and casino")


# How much of the land is kept around the player, by graphics tier (data/graphics.json "fantasy").
func _fantasy_detail() -> void:
	var tier: Dictionary = RenderStyle.presets()["graphics"][0]
	for entry: Dictionary in RenderStyle.presets()["graphics"]:
		if String(entry["id"]) == settings.graphics:
			tier = entry
	var detail: Dictionary = tier.get("fantasy", {})
	_fantasy.set_detail(detail)


func _leave_arena() -> void:
	_field.clear()
	var run_fx := _director.run_fx
	_set_run_fx({})
	if _reward != null:
		_reward.queue_free()
	_reward = null
	_in_arena = false
	if _director.shared_run and _director.follow.is_empty() and not _run_bodies().is_empty():
		_director.run_fx = run_fx  # hosting a run the others are still in: it goes on (game over for it comes when nobody is left)
	else:
		_director.reset()
	_player.teleport(_island_spawn, 0.0)
	_player_hud.play_fade()


func _process(delta: float) -> void:
	_time += delta
	_island_rest(delta)
	if _flight_t >= 0.0:
		_fly(delta)
	if _eat_time > 0.0:
		_eat_time -= delta
		CrowModel.pose(_crow_a, CrowModel.EAT, _time)
	else:
		CrowModel.pose(_crow_a, CrowModel.IDLE, _time)
	CrowModel.pose(_crow_b, CrowModel.IDLE, _time + 1.7)
	_hold_pachinko(delta)
	if net != null and net.can_send():
		_hold_trade(delta)
		_hold_revive(delta)
		if _player.downed and not _out and _time >= _down_until:
			_bleed_out()
		if _out and Input.is_action_just_pressed("shoot") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_watch_next()
	_rest_in -= delta
	if _rest_in <= 0.0:
		_rest_worlds()
	if _fantasy_dirty and _time - _fantasy_saved_at > 20.0:
		_fantasy_dirty = false
		_fantasy_saved_at = _time
		save_profile()
	_power_field.deciding = _rounds.active
	_run_machines(delta)
	_run_hub()
	_run_weather(delta)
	_run_boat(delta)
	_run_crossing(delta)
	_run_cigarette(delta)
	_run_course(delta)
	_run_stats(delta)
	_run_quest()
	_run_reforge(delta)
	if _in_arena and not _run_fx.is_empty():
		_run_modifiers(delta)
	_host_run(delta)
	_second_wind_check()
	if _self_revive_at >= 0.0 and _time >= _self_revive_at:
		_self_revive_at = -1.0
		_player.revive(1.0)
		_player_hud.callout("BACK ON YOUR FEET", Color(0.45, 0.9, 0.5), "heart")
	if _island_side():
		_mind_the_sea()
		_hold_nailing()
	_run_treetops(delta)
	_score.mult = _powerups.points_mult(_time) if _island_side() else 1
	_player_hud.power_now = _time
	var regen: Dictionary = _rounds.config()["regen"]  # the classic way: left alone for a moment, you get your breath back
	if not _in_arena and not _in_fantasy and _time - _hurt_at >= float(regen["delay"]) and _player.health.hp > 0.0 and _player.health.hp < _player.health.max_hp:
		_player.health.heal(float(regen["per_second"]) * delta)
	_player_hud.prompt_text = _prompt()
	_player_hud.downed_marks = _downed_marks()
	_player_hud.coins = _wallet.balance if _pachinko != null and _near(_pachinko.global_position, 30.0) else -1
	if _coins_dirty and (_pachinko == null or _pachinko.balls_in_play() == 0):
		_coins_dirty = false
		save_profile()
	if _in_arena and _reward == null and _director.is_cleared():
		_reward = RewardArea.new()  # the run is won: the chest, then the door back to the island
		add_child(_reward)
		_stats.add("colosseum_won")
		_stats.add("colosseum_waves")
		_stats.best("colosseum_longest", float(_director.wave_count()))
		_player_hud.callout("Colosseum cleared", Color(1.0, 0.85, 0.4))
	var scope: float = _player.sight_amount()
	_scope.kind = _player.sight_kind()
	_scope.amount = scope
	_cross.visible = scope < ScopeOverlay.SHOW_FROM and not _run_fx.has("blind")
	if settings.show_debug:
		_overlay.push_frame(delta)
	_hud_timer += delta
	if _hud_timer < HUD_REFRESH:
		return
	_hud_timer = 0.0
	var fps := Performance.get_monitor(Performance.TIME_FPS)
	var draws := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var mem_mb := Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	_hud.visible = not (_tcg.is_open() or (_ptables != null and _ptables.is_open()) or _darts.is_open() or _pool.is_open())  # (polish1 item 86) not under the card table's badges
	_hud.text = "fps %d  frame %.1f ms  draws %d  mem %.0f MB\n%s move, %s jump, %s sprint, %s shoot, %s reload, %s aim, %s/%s guns, %s knife, %s inventory (hold: scoreboard), %s player card, %s view, Esc menu" % [
		fps, 1000.0 / maxf(fps, 1.0), draws, mem_mb, _moves(), _key("jump"), _key("sprint"), _key("shoot"),
		_key("reload"), _key("aim"), _key("weapon_1"), _key("weapon_2"), _key("knife"), _key("inventory"), _key("card"), _key("toggle_view")]
	_player_hud.wave_text = _director.status_text()
	_player_hud.boss_ratio = _director.boss_ratio()
	_player_hud.menu_keys = _menu_keys()
	_progress.played = int(_stats.total("seconds_played"))  # (polish1 item 135) saved and sent with the card
	if floori(_progress.played / 60.0) != _playtime_minute:  # (polish1 D5c) once a minute: a playtime mask earned?
		_playtime_minute = floori(_progress.played / 60.0)
		for pid: String in MaskModel.db().playtime_due(_progress.played):
			if not _mask_locker.has(pid):
				give_mask(pid, "for %d hours played" % int(MaskModel.db().mask(pid).get("hours", 0)))
		_achievement_masks()  # (also gives the masks of achievements unlocked before they had one)
	var on_island := not _in_arena and not _in_fantasy and _on_island(_player.global_position)
	var watching: bool = net != null and net.rounds.is_client()  # the host runs the rounds: we show what it tells us
	var island_round: int = net.rounds.round_number if watching else _rounds.rules.number
	var island_fight: bool = net.rounds.fighting if watching else _rounds.rules.fighting()
	_player_hud.round_number = _director.wave_number() if _in_arena else (island_round if on_island else 0)
	_player_hud.round_of = _director.wave_count() if _in_arena else 0
	_player_hud.enemies_left = _director.enemies_left() if _in_arena else ((net.rounds.round_left if watching else _rounds.left()) if on_island and island_fight else -1)
	_player_hud.party = net.scores.others() if net != null and net.can_send() else []
	_scoreboard.my_name = _profile_name
	_scoreboard.code = net.session_id if net != null and net.is_active() else ""
	_scoreboard.title = "" if _player_hud.round_number <= 0 else ("Wave %d / %d" % [_director.wave_number(), _director.wave_count()] if _in_arena else "Round %d" % _player_hud.round_number)
	_player_hud.level = _progress.level()
	_player_hud.xp_ratio = 1.0 if _progress.xp_for_level() == 0 else float(_progress.xp_into_level()) / float(_progress.xp_for_level())
	if settings.show_debug:
		_overlay.fps = fps
		_overlay.draws = draws
		_overlay.mem_mb = mem_mb
		_overlay.process_ms = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		_overlay.physics_ms = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		_overlay.nodes = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
		_overlay.enemies = _director.enemy_count()
		_overlay.projectiles = _director.projectile_count()
		_overlay.on_floor = _player.is_on_floor()


func _key(action: String) -> String:
	return InputSetup.label(settings, action)


# THE SAFE HUB (diary/DECISIONS_HUB.md). Who is in it, on the stage and ready is decided by game/net_hub.gd (the host
# online); here: our F key, the dark and the candles, nothing hurts, the countdown's tick and the button's clunk, and
# leaving through the ink when the host says go.
func _in_hub() -> bool:
	return _hub_room != null and not _in_arena and not _in_fantasy and net.hub.inside(_player.global_position)


# Who fills the trophy cabinets, in cabinet order: everyone in the session (our own trophies from our progress, the
# others' from their cards).
func _trophy_owners() -> Array:
	var mine := {}
	for id: String in _progress.unlocked:
		mine[id] = String(_progress.dates.get(id, ""))
	if not net.can_send():
		return [{"owner": 1, "name": _profile_name, "trophies": mine, "played": _progress.played, "shelves": _progress.shelves}]
	var out: Array = []
	var ids: Array = net.roster.keys()
	ids.sort()
	for peer: int in ids:
		var card: Dictionary = net.cards.get(peer, {})
		out.append({"owner": peer, "name": String(net.roster[peer]), "trophies": mine if peer == net.my_id() else card.get("trophies", {}), "played": _progress.played if peer == net.my_id() else int(card.get("played", 0)), "shelves": _progress.shelves if peer == net.my_id() else card.get("shelves", {})})
	return out.slice(0, 6)


# (polish1 item 16) What F does at the trophy (or shelf button) we look at in our own cabinet; {} for nothing.
func _hub_trophy_act() -> Dictionary:
	if _hub_room == null or not _in_hub() or _hub_hud == null:
		return {}
	return _hub_hud.trophy.get("act", {})


# Pin / unpin, switch a podium spot or turn a shelf: saved and sent with the card so others see the cabinet as we set it.
func _use_trophy_act(act: Dictionary) -> void:
	var have := {}
	for id: String in _progress.unlocked:
		have[id] = true
	var data: Dictionary = _hub_room.trophies.data()
	match String(act.get("do", "")):
		"pin", "unpin":
			_progress.shelves = TrophyShelves.toggle_pin(_progress.shelves, String(act["id"]), have)
		"podium":
			_progress.shelves = TrophyShelves.cycle_podium(_progress.shelves, int(act["spot"]), data, have)
		"shelf":
			_progress.shelves = TrophyShelves.cycle_shelf(_progress.shelves, int(act["shelf"]), data, have)
	_trophy_wait = 0.0
	_hub_hud.trophy = {}
	save_profile()
	card_changed.emit(_progress.to_dict())


func _hub_place() -> int:
	if not net.can_send():
		return 0
	var ids: Array = net.roster.keys()
	ids.sort()
	return maxi(ids.find(net.my_id()), 0)


func _hub_near_button() -> bool:
	if not _in_hub() or bool(net.hub.view.get("button", false)):
		return false
	var p: Array = net.hub.cfg["pedestal"]
	var at := _hub_room.position + Vector3(float(p[0]), 0.0, float(p[1]))
	return Vector2(_player.global_position.x - at.x, _player.global_position.z - at.z).length() <= float(net.hub.cfg["button_reach"]) - 0.2


func _run_hub() -> void:
	if _hub_room == null:
		return
	var here := _in_hub()
	_player.safe = here
	if here != _hub_dark:
		_hub_dark = here
		apply_settings()
		_sounds.call("set_region", "hub" if here else "")
		_show_far_world(not here)
	_hub_hud.visible = here and not _ink.playing()
	_trophy_wait -= get_process_delta_time()
	if here and _trophy_wait <= 0.0:
		_trophy_wait = 1.0
		_hub_room.trophies.show_owners(_trophy_owners())
	var eye := get_viewport().get_camera_3d()
	_hub_hud.trophy = _hub_room.trophies.look(eye.global_position, -eye.global_basis.z, net.my_id() if net.can_send() else 1) if here and eye != null else {}
	_hub_hud.key = _key("interact")
	_hub_hud.me = net.hub.me()
	net.hub.hold(here and _player.controls_enabled and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_action_pressed("interact"))


func _on_hub_view(v: Dictionary) -> void:
	_hub_hud.show_view(v)
	if not _in_hub():
		return
	if bool(v.get("button", false)) and not _hub_room.is_pressed():
		_hub_room.press()
		_sounds.call("play", "hub_button")
	if not bool(v.get("open", true)):  # the group already went (we joined late, or missed the word): follow it
		_on_hub_go()
		return
	var second := ceili(float(v.get("left", 0.0)))
	if not bool(v.get("button", false)) and int(v.get("total", 0)) > 0 and float(v.get("left", 0.0)) <= _hub_hud.red_last and second != _hub_tick and second > 0:
		_hub_tick = second
		_sounds.call("play", "hub_tick")


func _on_hub_go() -> void:
	if _in_hub() and not _ink.playing():
		_ink.play(func() -> void:
			if _in_hub():
				_player.teleport(_island_spawn, 0.0))


# /hub (operators): back to the hub, and a new ready-up there without a countdown.
func back_to_hub() -> String:
	if _hub_room == null:
		return "There is no hub here."
	if _in_arena:
		_leave_arena()
	elif _in_fantasy:
		_leave_fantasy()
	_player.teleport(_hub_room.spawn(_hub_place()), 0.0)
	net.hub.reopen()
	return "Back in the hub. Everyone here: hold %s on the stage to go." % _key("interact")


# Inside the hub nothing of the islands, the colosseum or the club can be seen (walls all round), yet they lie within
# the camera's reach: hide them while we stand in the hub (drawing only; what runs is decided by _rest_worlds).
func _show_far_world(shown: bool) -> void:
	if shown:  # only what we hid comes back (some parts are hidden on purpose)
		for thing: Node3D in _far_hidden:
			if is_instance_valid(thing):
				thing.visible = true
		_far_hidden.clear()
		return
	for part: Node in _gun_side + _club_parts:
		var thing := part as Node3D
		if thing == null or not thing.visible or thing is DirectionalLight3D or thing.global_position.distance_to(_hub_room.position) < 400.0:
			continue
		thing.visible = false
		_far_hidden.append(thing)


# In the hub only its own candles and the moon window light the room: no sky, no sun, a little dark fog that the
# endless stair fades into.
func _darken_for_hub() -> void:
	var env := _render_style.env
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.008, 0.008, 0.012)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.24, 0.21, 0.24)
	env.ambient_light_energy = 1.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	env.fog_enabled = true
	env.fog_density = 0.03
	env.fog_light_color = Color(0.02, 0.02, 0.03)
	env.fog_sky_affect = 1.0
	env.fog_aerial_perspective = 0.0
	_render_style.sun.light_energy = 0.0


func _moves() -> String:
	return _key("move_forward") + _key("move_left") + _key("move_back") + _key("move_right")


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.7, 0.85)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.6, 0.6)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = false
	add_child(sun)
	_render_style.env = env
	_render_style.sun = sun
	add_child(_render_style)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	_hud_layer = layer
	layer.add_child(_bars)
	layer.add_child(_scope)
	layer.add_child(_player_hud)
	_hud.position = Vector2(12, 8)
	layer.add_child(_hud)
	_cross_styles.setup(DataStore.load_json("res://data/crosshairs.json"))
	_cross.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_cross)
	layer.add_child(_overlay)
	layer.add_child(_scoreboard)
	layer.add_child(_game_over)
	layer.add_child(_chat)
	_hub_hud.visible = false
	layer.add_child(_hub_hud)
	layer.add_child(_ink)
	add_child(layer)
