class_name CareerHub
extends PanelContainer
## The career's main screen: your gym, living (docs/03 §14.9, D562; the hub of §10.3, D303 and docs/06 §6.13, D433 until
## then): what a career comes back to between fights.
##
## The gym in 3D (GymView) fills the screen with everyone training in it and a tag over each thing. Over it: along the
## top who he is, his records and the date, and a thin menu (his division, rankings, promotions, history, D432, your gym's
## floor plan, the Coach's Notebook, save and quit); down the left this week (what it holds, what the last one did, the week
## plan, Run this week, Advance, Go to camp once he's booked, Turn pro and Ask for a step up when he can); along the bottom
## the calendar of coming weeks (CalendarIcon).
##
## Clicking a tag, a man or a room moves the camera in and opens its panel on the right: the noticeboard has the fight
## offers as posters (FightPoster), the booked fight counting down and your stable's fights; him, his card with About and
## Stats; the TV, the news from his division; the trophy shelf, his fights; your desk, the gym's money and the ways into
## the gym's page; a room, what it does; another man, who he is. Close, Esc or a click on the floor goes back out.
## Running a week plays a few seconds of it (GymView.pass_weeks), skipped by a click or a key.

signal week_pressed
signal advance_pressed
signal title_pressed
signal camp_pressed
signal accept_pressed(offer_id: String)
signal decline_pressed(offer_id: String)
signal turn_pro_pressed
## The Coach's Notebook button (D316): every tip he's seen, to read again.
signal notebook_pressed
## The division list (D352): the men in his division this week.
signal division_pressed
signal promotions_pressed
## The rankings page (D355): each promotion's table in his division and its last moves.
signal rankings_pressed
## Asking the promotion a step up for a fight (D357, Climb.ask).
signal ask_pressed
## The history page (D358): each belt's champions in his division and the legends.
signal history_pressed
## The Your gym tab (D442): the gym's page with its floor plan.
signal gym_pressed
## A way into the gym's page from the gym (D562): on this tab (GymPage.ROOMS and so on), with this room picked ("" none).
signal gym_page_pressed(tab: String, room: String)
## A stable man's fight this week (D445): play it on the fight screen, sim it, or turn it down; and his offers (D450):
## take one or turn one down.
signal stable_play_pressed(id: String)
signal stable_sim_pressed(id: String)
signal stable_turn_down_pressed(id: String)
signal stable_take_pressed(id: String, index: int)
signal stable_decline_pressed(id: String, index: int)

## Around his division (D353, news_text): at most NEWS_MAX lines; a winner who had under UPSET_CHANCE is an upset; a man
## averaging NEWS_BEST or more is one of the best.
const NEWS_MAX: int = 4
## A man he's fought in this many weeks is on his division's list even once one of them has moved division (D359).
const MET_LATELY_WEEKS: int = 26
const UPSET_CHANCE: float = 0.35
## A fight between two ranked men, one of them in his table's top NEWS_TOP_RANK, is a bit more news (D355).
const NEWS_TOP_RANK: int = 5
const NEWS_BEST: float = 58.0

const BACKGROUND := Color(0.06, 0.07, 0.09)
const CARD := Color("#1b1f26")
const TILE := Color("#232830")
const NOW := Color("#2f3640")
const RED_CORNER := Color("#ff6b6b")
const TEXT := Color("#e9ecef")
const DIM := Color("#8a8f98")
const GOOD := Color("#69db7c")
const BAD := Color("#ff8787")
const WARN := Color("#fcc419")
## Flaws he only finds out about when they first matter (docs/11 §4.3, D90): not on his card until then.
const DISCOVERED_FLAWS: Array[String] = ["bleeder", "hard_cut"]
## The result letters on his fights list.
const RESULT_MARKS := { "win": ["W", GOOD], "loss": ["L", BAD], "draw": ["D", WARN], "no_contest": ["NC", DIM] }
## How many of his fights the list shows (newest first).
const FIGHTS_SHOWN: int = 12
## How an offer's kind reads (Matchmaker.DIFFICULTIES).
const DIFFICULTY_TEXT := { "easier": "a bit easier", "even": "about even", "harder": "a bit harder",
	"tournament": "his first round" }
## Why the Coach's pick is the one to take, by lesson (D316, Tutorial.LESSONS).
const LESSON_TEXT: Array[String] = [
	"a good first fight: a bit easier than him, to learn the calls on",
	"a kicker: the fight to learn Catch the kick! on",
	"a man about his level, with every call open",
]
## Medal colours on his card and fights list (D315).
const MEDAL_COLOURS := { "gold": Color("#ffd43b"), "silver": Color("#ced4da"), "bronze": Color("#e8a26a") }
## This week's card down the left, and the panel on the right for what's picked (the noticeboard's wider with two or more
## posters up), in px (D562).
const WEEK_WIDTH: float = 380.0
const PANEL_WIDTH: float = 560.0
const BOARD_WIDTH: float = 1010.0
## The panels (D562): each thing in the gym that opens one, "room" for any room and "man" for anyone else.
const BOARD := "board"
const DESK := "desk"
const TV := "tv"
const TROPHIES := "trophies"
const DOOR := "door"
const HIM := "him"
const ROOM := "room"
const MAN := "man"
const TEAL := DashboardLook.TEAL
const STABLE_COLOUR := Color("#fcc419")
const COACH_COLOUR := Color("#74a9e0")
## A badge by a news line or a fight on his list (px).
const LINE_BADGE := Vector2(24.0, 24.0)
## Notes over one spot after a week goes by, at most (D562).
const NOTES_MOST: int = 3
## The booked fight's poster's key among the offers' (D433).
const BOOKED_POSTER := "booked"
## The attribute groups an offer's scouting grades show.
const SCOUTED_GROUPS: Array[String] = ["Striking", "Wrestling", "Grappling", "Physical"]

var career: Career

## The gym behind it all, and what's picked in it (one of its spots, "" for nothing) with its panel's name.
var view: GymView
var picked: String = ""
var panel_open: String = ""
var _panel: PanelContainer
var _panel_title: Label
var _pages: Dictionary = {}
var _desk_text: RichTextLabel
var _room_text: RichTextLabel
var _room_button: Button
var _man_face: FighterPortrait
var _man_text: RichTextLabel
var _man_button: Button
var _spacer: Control
var _top: HBoxContainer
var _tabs: HBoxContainer
var _who: Label
var _line: Label
var _date: Label
## His portrait (D430), with the hurt badge (the body figure) in its corner when he's hurt.
var _portrait: FighterPortrait
var _figure: BodyDamageFigure
var _card_text: RichTextLabel
var _bars: StatBars
var _week_text: RichTextLabel
## Your stable's offers and this week's fights (StableFightsBox, D445, D450), under his own.
var stable_box: StableFightsBox
var _plan: OptionButton
var _plan_ids: Array[String] = []
var _week: Button
var _advance: Button
var _camp: Button
var _pro: Button
var _ask: Button
## The division he turns pro in (D351): his natural one or one either side.
var _pro_division: OptionButton
var _pro_division_ids: Array[String] = []
## The offers' posters, or the booked fight's (D433), by offer id ("booked" for the booked fight).
var _offers: HFlowContainer
var _posters: Dictionary = {}
var _offer_ids: Array[String] = []
var _next_heading: Label
var _news_heading: Label
var _news: VBoxContainer
var _news_lines: Array[String] = []
var _fights: VBoxContainer
var _fight_lines: Array[String] = []
var _calendar_lines: Array[String] = []
var _plan_row: HBoxContainer
var _about_tab: Button
var gym_tab: Button
## The reports the hub was last shown with, for refresh().
var _reports: Array = []
## Who's in the gym (GymCast.people) and the last weeks already played.
var _cast: Array = []
var _passed: Array = []
var _stats_tab: Button
var _about_scroll: ScrollContainer
var _stats_scroll: ScrollContainer
var _calendar: HBoxContainer
var _scrolls: Array[ScrollContainer] = []
var _notebook: Button
var _division: Button
var _promotions: Button
var _rankings: Button
var _history: Button
var _groups: Dictionary = {}
var _gift_names: Dictionary = {}
var _flaw_names: Dictionary = {}


func _init() -> void:
	_groups = _enum("stats")
	_gift_names = _enum("gifts")
	_flaw_names = _enum("flaws")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	view = GymView.new()
	view.picked.connect(pick)
	add_child(view)
	add_child(_shade())
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(column)

	_top = HBoxContainer.new()
	_top.add_theme_constant_override("separation", 24)
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_top)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", 0)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.add_child(names)
	_who = Label.new()
	DisplayFont.apply(_who, 46)
	_who.add_theme_color_override("font_color", RED_CORNER)
	names.add_child(_who)
	_line = FightNightCard._label(17, DIM)
	names.add_child(_line)
	_date = Label.new()
	DisplayFont.apply(_date, 30)
	_date.add_theme_color_override("font_color", TEXT)
	_date.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_top.add_child(_date)

	# The thin menu (D562, Kyle's pick "Things in the gym, plus a small menu"): the same pages the things open.
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 4)
	_tabs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_tabs)
	gym_tab = _tab(_tabs, "Floor plan", "Your gym from above: build and upgrade its rooms, hire coaches, sign fighters")
	gym_tab.pressed.connect(func() -> void: _tab_back(gym_tab); gym_pressed.emit())
	_division = _tab(_tabs, "His division", "The men in his division this week")
	_division.pressed.connect(func() -> void: _tab_back(_division); division_pressed.emit())
	_rankings = _tab(_tabs, "Rankings", "Each promotion's rankings in his division, and who moved and why")
	_rankings.pressed.connect(func() -> void: _tab_back(_rankings); rankings_pressed.emit())
	_promotions = _tab(_tabs, "Promotions", "The world's promotions, their next cards and their last results")
	_promotions.pressed.connect(func() -> void: _tab_back(_promotions); promotions_pressed.emit())
	_history = _tab(_tabs, "History", "Every promotion's champions in his division, and the legends")
	_history.pressed.connect(func() -> void: _tab_back(_history); history_pressed.emit())
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tabs.add_child(gap)
	_notebook = _tab(_tabs, "Coach's Notebook", "Every tip you've seen, to read again")
	_notebook.pressed.connect(func() -> void: _tab_back(_notebook); notebook_pressed.emit())
	var title: Button = _tab(_tabs, "Save and quit", "Saves his career and goes to the title")
	title.pressed.connect(func() -> void: _tab_back(title); title_pressed.emit())

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 16)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(body)
	_build_pages()
	_build_week(body)
	_spacer = Control.new()  # Where the gym shows through.
	_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_spacer)
	body.add_child(_panel)

	_calendar = HBoxContainer.new()
	_calendar.add_theme_constant_override("separation", 8)
	_calendar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_calendar)


## Dark behind the names and the menu along the top, whatever the camera's looking at.
func _shade() -> TextureRect:
	var shade := TextureRect.new()
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.set_color(0, Color(BACKGROUND, 0.94))
	fade.gradient.set_color(1, Color(BACKGROUND, 0.0))
	fade.gradient.add_point(0.6, Color(BACKGROUND, 0.8))
	fade.fill_to = Vector2(0.0, 1.0)
	fade.width = 4
	shade.texture = fade
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.custom_minimum_size.y = 190.0
	shade.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return shade


## This week down the left: what it holds, then the buttons that move it on, which stay put.
func _build_week(body: Control) -> void:
	var card := _card(Vector2(WEEK_WIDTH, 0.0), 18)
	body.add_child(card)
	var box: VBoxContainer = card.get_child(0)
	box.add_child(_heading("This week"))
	_week_text = _rich()
	_week_text.add_theme_font_size_override("normal_font_size", 16)
	box.add_child(_scroll(_week_text))
	_camp = CampPlanner._button(box, "Go to camp", func() -> void: camp_pressed.emit())
	CampPlanner.style_fight_button(_camp, 24)
	_camp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_plan_row = HBoxContainer.new()
	_plan_row.add_theme_constant_override("separation", 10)
	box.add_child(_plan_row)
	var plan_label := FightNightCard._label(16, DIM)
	plan_label.text = "His plan"
	_plan_row.add_child(plan_label)
	_plan = OptionButton.new()
	_plan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_plan.clip_text = true
	_plan.tooltip_text = "What he trains each week between fights"
	for id: String in TrainingLibrary.shared().plan_ids():
		_plan_ids.append(id)
		_plan.add_item(String(TrainingLibrary.shared().plan(id).get("name", id)))
	_plan.item_selected.connect(func(i: int) -> void: pick_plan(_plan_ids[i]))
	_plan_row.add_child(_plan)
	_week = CampPlanner._button(box, "Run this week", func() -> void: week_pressed.emit())
	CampPlanner.style_fight_button(_week, 28)
	_advance = CampPlanner._button(box, "Skip ahead", func() -> void: advance_pressed.emit())
	_advance.tooltip_text = "Runs weeks on his plan until he's hurt or healed, cleared to fight, worn down, has a birthday, school breaks up or starts again, or offers come in (up to %d weeks)" % Career.ADVANCE_MAX_WEEKS
	_ask = CampPlanner._button(box, "Ask for a step up", func() -> void: ask_pressed.emit())
	_ask.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pro_division = OptionButton.new()
	_pro_division.clip_text = true
	_pro_division.tooltip_text = "The division he turns pro in and stays in: his natural one, or one either side of it"
	box.add_child(_pro_division)
	_pro = CampPlanner._button(box, "Turn pro", func() -> void: turn_pro_pressed.emit())
	_pro.tooltip_text = "From now his fights count on his pro record, under pro rules, for a purse"


## The panel on the right and a page in it for each thing (D562).
func _build_pages() -> void:
	_panel = _card(Vector2(PANEL_WIDTH, 0.0), 18)
	_panel.visible = false
	var box: VBoxContainer = _panel.get_child(0)
	var head := HBoxContainer.new()
	box.add_child(head)
	_panel_title = _heading("")
	DisplayFont.apply(_panel_title, 26)
	_panel_title.add_theme_color_override("font_color", TEXT)
	_panel_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel_title.clip_text = true
	head.add_child(_panel_title)
	var close := CampPlanner._button(head, "Close", close_panel)
	close.tooltip_text = "Back to the whole gym (Esc)"
	for id: String in [HIM, BOARD, TV, TROPHIES, DESK, ROOM, MAN]:
		var page := VBoxContainer.new()
		page.add_theme_constant_override("separation", 10)
		page.size_flags_vertical = Control.SIZE_EXPAND_FILL
		page.visible = false
		box.add_child(page)
		_pages[id] = page

	# Him: his card, with About and Stats on tabs (D433).
	var card_tabs := HBoxContainer.new()
	card_tabs.add_theme_constant_override("separation", 4)
	_pages[HIM].add_child(card_tabs)
	var group := ButtonGroup.new()
	_about_tab = _small_tab(card_tabs, "About", group)
	_stats_tab = _small_tab(card_tabs, "Stats", group)
	_about_tab.set_pressed_no_signal(true)
	_about_tab.pressed.connect(func() -> void: show_card_tab(false))
	_stats_tab.pressed.connect(func() -> void: show_card_tab(true))
	var fighter_row := HBoxContainer.new()
	fighter_row.add_theme_constant_override("separation", 12)
	_about_scroll = _scroll(fighter_row)
	_pages[HIM].add_child(_about_scroll)
	_portrait = FighterPortrait.new(FighterPortrait.BUST, 0, 12.0)  # A small spot: head and chest (Kyle, D430).
	_portrait.custom_minimum_size = Vector2(150.0, 190.0)
	_portrait.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	fighter_row.add_child(_portrait)
	_figure = _portrait.badge
	_card_text = _rich()
	_card_text.add_theme_font_size_override("normal_font_size", 16)
	_card_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fighter_row.add_child(_card_text)
	_bars = StatBars.new()
	_stats_scroll = _scroll(_bars)
	_stats_scroll.visible = false
	_pages[HIM].add_child(_stats_scroll)

	# The noticeboard: the next fight (offers as posters, or the booked fight counting down) and your stable's.
	_next_heading = _heading("The next fight")
	_pages[BOARD].add_child(_next_heading)
	var middle := VBoxContainer.new()
	middle.add_theme_constant_override("separation", 12)
	_offers = HFlowContainer.new()
	_offers.add_theme_constant_override("h_separation", 12)
	_offers.add_theme_constant_override("v_separation", 12)
	middle.add_child(_offers)
	stable_box = StableFightsBox.new()
	stable_box.play_pressed.connect(func(id: String) -> void: stable_play_pressed.emit(id))
	stable_box.sim_pressed.connect(func(id: String) -> void: stable_sim_pressed.emit(id))
	stable_box.turn_down_pressed.connect(func(id: String) -> void: stable_turn_down_pressed.emit(id))
	stable_box.take_pressed.connect(func(id: String, i: int) -> void: stable_take_pressed.emit(id, i))
	stable_box.decline_pressed.connect(func(id: String, i: int) -> void: stable_decline_pressed.emit(id, i))
	middle.add_child(stable_box)
	_pages[BOARD].add_child(_scroll(middle))

	# The TV: the news from his division, each line with its promotion's badge (D433).
	_news_heading = _heading("Around the division")
	_pages[TV].add_child(_news_heading)
	_news = VBoxContainer.new()
	_news.add_theme_constant_override("separation", 8)
	_pages[TV].add_child(_scroll(_news))
	_ways(_pages[TV], [["Rankings", func() -> void: rankings_pressed.emit()], ["His division", func() -> void: division_pressed.emit()],
		["Promotions", func() -> void: promotions_pressed.emit()]])

	# The trophy shelf: his fights, and the champions before him.
	_pages[TROPHIES].add_child(_heading("His fights"))
	_fights = VBoxContainer.new()
	_fights.add_theme_constant_override("separation", 6)
	_pages[TROPHIES].add_child(_scroll(_fights))
	_ways(_pages[TROPHIES], [["Champions and legends", func() -> void: history_pressed.emit()]])

	# Your desk: the money, and the ways into the gym's page.
	_desk_text = _rich()
	_pages[DESK].add_child(_desk_text)
	_ways(_pages[DESK], [["Build a room", func() -> void: gym_page_pressed.emit(GymPage.ROOMS, "")], ["Coaches", func() -> void: gym_page_pressed.emit(GymPage.COACHES, "")]])
	_ways(_pages[DESK], [["Who trains here", func() -> void: gym_page_pressed.emit(GymPage.FIGHTERS, "")], ["Your stable", func() -> void: gym_page_pressed.emit(GymPage.STABLE, "")]])

	# A room, and anyone else in the gym.
	_room_text = _rich()
	_pages[ROOM].add_child(_room_text)
	_room_button = CampPlanner._button(_pages[ROOM], "Upgrade it", func() -> void: gym_page_pressed.emit(GymPage.ROOMS, picked))
	CampPlanner.style_fight_button(_room_button, 22)
	_man_face = FighterPortrait.new(FighterPortrait.BUST, 1, 12.0)
	_man_face.custom_minimum_size = Vector2(190.0, 230.0)
	_man_face.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_pages[MAN].add_child(_man_face)
	_man_text = _rich()
	_pages[MAN].add_child(_man_text)
	_man_button = CampPlanner._button(_pages[MAN], "Your stable", func() -> void: gym_page_pressed.emit(String(_man_button.get_meta("tab", GymPage.STABLE)), ""))


## A row of buttons along a panel's foot: each [words, what it does].
func _ways(page: Control, ways: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	page.add_child(row)
	for way: Array in ways:
		CampPlanner._button(row, way[0], way[1]).size_flags_horizontal = Control.SIZE_EXPAND_FILL


## Shows the career. `reports`: what the last Run this week or Advance did (Career.run_week()'s reports, oldest first).
func show_career(p_career: Career, reports: Array = []) -> void:
	career = p_career
	_reports = reports
	gym_tab.visible = not career.gym.is_empty()
	var nick: String = String(career.about.get("nickname", ""))
	_who.text = career.fighter_name().to_upper() + (" '%s'" % nick.to_upper() if nick != "" else "")
	var records: String = "Amateur %s" % career.record_text(false)
	if career.pro:
		records += " · Pro %s" % career.record_text(true)
	_line.text = "Age %d · %s · coached by %s" % [career.age(), records, coach_text(career)]
	_date.text = "%s\nWEEK %d" % [career.date_text(), career.week - career.start_week + 1]
	var night: Dictionary = career.trainee.fight_night()
	_portrait.show_fighter(career.profile())
	_portrait.set_hurt(night.hurt)
	_card_text.text = fighter_card_text(career, _gift_names, _flaw_names)
	_bars.show_rows(stat_rows(career.trainee, _groups))
	_week_text.text = week_text(career, reports, false)
	_desk_text.text = (gym_text(career) if not career.gym.is_empty() else "You've no gym of your own yet.") + "\n\nHis savings: $%d" % career.money
	_plan.select(maxi(_plan_ids.find(career.week_plan), 0))
	var booked: bool = not career.booked.is_empty()
	_week.visible = not booked
	_advance.visible = not booked
	_plan.disabled = booked
	_plan_row.visible = not booked  # His camp plans his weeks once he's booked.
	_camp.visible = booked
	if booked:
		var left: int = career.camp_weeks_left()
		_camp.text = "Go to camp: %d week%s to fight night" % [left, "" if left == 1 else "s"]
	_next_heading.text = ("FIGHT OFFERS · TAKE ONE OR LET THEM GO" if career.offers.size() > 1 else "A FIGHT OFFER") if not career.offers.is_empty() \
		else ("HIS NEXT FIGHT" if booked else "THE NEXT FIGHT")
	_pro.visible = Matchmaker.can_turn_pro(career)
	_pro_division.visible = _pro.visible
	_ask.visible = Climb.can_ask(career)
	if _ask.visible:
		var up: Dictionary = Climb.up(career.world())
		_ask.text = "Ask the %s for a step up" % String(up.short)
		_ask.tooltip_text = "A yes is a tryout on the %s's card: win it and they sign him. About %d%% at his ranking; a no means waiting 3 months to ask again" % [
			String(up.name), roundi(Climb.ask_chance(career.world()) * 100.0)]
	_pro_division_ids.clear()
	_pro_division.clear()
	if _pro.visible:
		var home: String = career.natural_division()
		for id: String in Weight.debut_choices(career.fighter.get("frame", {})):
			_pro_division_ids.append(id)
			var why: String = "his natural division" if id == home else ("a bigger cut" if Weight.ids().find(id) < Weight.ids().find(home) else "heavier than his natural one")
			_pro_division.add_item("%s: %s" % [Weight.label(id), why])
		_pro_division.select(_pro_division_ids.find(home))
	_show_offers()
	stable_box.show_career(career)
	_show_news(news_items(career, maxi(1, reports.size())))
	_show_fights()
	_show_calendar(career.calendar())
	for scroll in _scrolls:
		scroll.scroll_vertical = 0
	_cast = GymCast.people(career, LivingGym.places(career.gym))
	view.show_career(career, gym_tags(career, _cast), _cast)
	if reports != _passed and not reports.is_empty():
		_passed = reports
		close_panel()
		view.pass_weeks(reports.size(), week_notes(career, reports))
	else:
		if reports.is_empty():
			view.stop()
		if panel_open != "":
			_fill(picked)


## Opens the panel for a thing in the gym (a tag's id: BOARD, DESK, a room's id, a man's id), moving the camera in on it;
## "" closes what's open. The door goes to the coaches looking for work.
func pick(id: String) -> void:
	if career == null or view.passing > 0.0:
		return
	if id == DOOR:
		gym_page_pressed.emit(GymPage.COACHES, "")
		return
	var page: String = panel_for(id)
	if page == "" or (page == ROOM and career.gym.is_empty()):
		close_panel()
		return
	picked = id
	panel_open = page
	for name_of: String in _pages:
		_pages[name_of].visible = name_of == page
	_fill(id)
	_panel.visible = true
	view.clear_notes()
	_aim()


## Shuts the panel and goes back to the whole gym.
func close_panel() -> void:
	picked = ""
	panel_open = ""
	_panel.visible = false
	_aim()


## Which panel a thing opens ("" for none).
func panel_for(id: String) -> String:
	if id in [BOARD, DESK, TV, TROPHIES]:
		return id
	if id == Career.FIGHTER_ID:
		return HIM
	if id == GymCast.YOU:
		return DESK
	if Gym.rooms().has(id):
		return ROOM
	return MAN if _cast.any(func(p: Dictionary) -> bool: return String(p.id) == id) else ""


## The panel's title and the words that depend on what's picked.
func _fill(id: String) -> void:
	_panel.custom_minimum_size.x = BOARD_WIDTH if panel_open == BOARD and _posters.size() > 1 else PANEL_WIDTH
	match panel_open:
		HIM: _panel_title.text = career.fighter_name().to_upper()
		BOARD: _panel_title.text = "THE NOTICEBOARD"
		TV: _panel_title.text = "ON THE TV"
		TROPHIES: _panel_title.text = "THE TROPHY SHELF"
		DESK:
			_panel_title.text = "YOUR DESK"
		ROOM:
			_panel_title.text = String(Gym.room(id).get("name", id)).to_upper()
			_room_text.text = GymPage.room_text(career, id)
			_room_button.text = "Upgrade it or tear it down"
		MAN:
			for p: Dictionary in _cast:
				if String(p.id) == id:
					_panel_title.text = String(p.name).to_upper()
					_man_face.show_fighter(p.profile)
					_man_text.text = man_text(career, p)
					var tab: String = { "coach": GymPage.COACHES, "stable": GymPage.STABLE }.get(String(p.kind), GymPage.FIGHTERS)
					_man_button.set_meta("tab", tab)
					_man_button.text = { GymPage.COACHES: "Your coaches", GymPage.STABLE: "Your stable", GymPage.FIGHTERS: "Who trains here" }[tab]


## Points the camera at what's picked, inside the part of the screen the cards leave clear.
func _aim() -> void:
	var full: Vector2 = size.max(Vector2.ONE)
	var left: float = 20.0 + WEEK_WIDTH + 16.0
	var right: float = 20.0 + (_panel.custom_minimum_size.x + 16.0 if _panel.visible else 0.0)
	var top: float = 20.0 + _top.get_combined_minimum_size().y + _tabs.get_combined_minimum_size().y + 24.0
	var bottom: float = 20.0 + _calendar.get_combined_minimum_size().y + 12.0
	view.look_at(picked, Rect2(Vector2(left, top) / full, Vector2(maxf(80.0, full.x - left - right), maxf(80.0, full.y - top - bottom)) / full))


## A tag for each thing in the gym (GymView.show_career): the board with the offers waiting, the desk with the money, the TV,
## the shelf, the door, each room with its level or its weeks to go, and everyone in it.
static func gym_tags(c: Career, cast: Array) -> Array:
	var out: Array = []
	var stable_waiting: int = Stable.offered(c.gym).size() + Stable.due(c.gym, c.week).size()
	var waiting: int = c.offers.size() + stable_waiting
	var board: String = "Nothing up yet"
	if not c.offers.is_empty():
		board = "A fight offer" if c.offers.size() == 1 else "Fight offers"
	elif stable_waiting > 0:
		board = "Your stable's fights"
	elif not c.booked.is_empty():
		var left: int = c.camp_weeks_left()
		board = "He fights in %d week%s" % [left, "" if left == 1 else "s"] if left > 0 else "Fight night this week"
	out.append({ "id": BOARD, "text": "Noticeboard", "sub": board, "badge": waiting, "colour": RED_CORNER if waiting > 0 else TEAL })
	for p: Dictionary in cast:
		match String(p.kind):
			"him": out.append({ "id": p.id, "text": p.name, "sub": "Hurt" if c.trainee.injured_days > 0 else "", "colour": RED_CORNER })
			"stable":
				var unhappy: bool = int(Stable.entry(c.gym, String(p.id)).get("unhappy", 0)) > 0
				out.append({ "id": p.id, "text": p.name, "sub": "Unhappy" if unhappy else "", "colour": BAD if unhappy else STABLE_COLOUR, "size": "small", "quiet": not unhappy })
			"coach": out.append({ "id": p.id, "text": p.name, "sub": "Coach", "colour": COACH_COLOUR, "size": "small", "quiet": true })
			"you": out.append({ "id": DESK, "text": "Your desk", "sub": "$%d" % c.gym_money, "colour": BAD if c.gym_money < 0 else TEAL })
			_: out.append({ "id": p.id, "text": p.name, "colour": DIM, "size": "small", "quiet": true })
	out.append({ "id": TV, "text": "News and rankings", "colour": TEAL, "size": "small" })
	out.append({ "id": TROPHIES, "text": "His fights", "sub": c.record_text(c.pro), "colour": TEAL, "size": "small" })
	if not c.gym.is_empty():
		out.append({ "id": DOOR, "text": "Hire a coach", "colour": TEAL, "size": "small" })
		var building: Dictionary = c.gym.get("building", {})
		for id: String in Gym.spots(c.gym):
			var words: Dictionary = { "id": id, "text": String(Gym.room(id).get("name", id)), "colour": DIM, "size": "small" }
			if String(building.get("room", "")) == id:
				var weeks: int = maxi(1, int(building.get("done", c.week)) - c.week)
				words.sub = "%s: %d week%s" % ["Tearing out" if int(building.get("level", 1)) == 0 else "Building", weeks, "" if weeks == 1 else "s"]
				words.colour = STABLE_COLOUR
			else:
				var level: int = Gym.level(c.gym, id)
				words.text += " " + "●".repeat(level) + "○".repeat(Gym.ROOM_LEVELS - level)
			out.append(words)
	return out


## Who a man in the gym is, for his panel: a coach, a lad or a man in your stable.
static func man_text(c: Career, p: Dictionary) -> String:
	if String(p.kind) == "coach":
		for coach: Dictionary in Staff.coaches(c.gym):
			if "coach_" + String(coach.get("role", "")) == String(p.id):
				return CoachesView.coach_text(coach, true)
	if String(p.kind) == "stable":
		return StableView.fighter_text(c.gym, Stable.entry(c.gym, String(p.id)), c.week)
	for lad: Dictionary in Lads.lads(c.gym):
		if String(lad.get("id", "")) == String(p.id):
			return LadsView.lad_text(lad, Matchmaker.average_stat(c.profile().get("stats", {})), c.week)
	return String(p.name)


## What the weeks did, to come up over the gym where it happened (GymView.pass_weeks): [spot, words, colour]. What he
## learned over him, the rent and the rest over your desk, offers at the board, a room over itself; at most NOTES_MOST a spot.
static func week_notes(c: Career, reports: Array) -> Array:
	var out: Array = []
	var gains: Dictionary = {}
	for report: Dictionary in reports:
		for id: String in report.get("gains", {}):
			gains[id] = float(gains.get(id, 0.0)) + float(report.gains[id])
	var learned: Array = gains.keys().filter(func(id: Variant) -> bool: return float(gains[id]) >= 0.05)
	learned.sort_custom(func(a: Variant, b: Variant) -> bool: return float(gains[a]) > float(gains[b]))
	for id: Variant in learned.slice(0, NOTES_MOST):
		out.append([Career.FIGHTER_ID, "%s +%.1f" % [TrainingCamp.STAT_NAMES.get(id, id), float(gains[id])], GOOD])
	var count: Dictionary = {}
	for report: Dictionary in reports:
		var month: Dictionary = report.get("gym_month", {}) if report.get("gym_month") is Dictionary else {}
		if not month.is_empty():
			out.append([DESK, "Rent paid", WARN])
		for event: Dictionary in report.get("events", []):
			var kind: String = String(event.get("kind", ""))
			var spot: String = DESK
			if kind in [Career.HURT, Career.HEALED, Career.CLEARED, Career.WORN_DOWN, Career.BIRTHDAY, Career.STORY]:
				spot = Career.FIGHTER_ID
			elif kind in [Career.OFFERS, Career.STABLE_OFFERS, Career.STABLE_FIGHT_NIGHT, Career.STABLE_FOUGHT]:
				spot = BOARD
			elif kind == Career.ROOM_DONE:
				spot = String(event.get("room", DESK))
			elif kind in [Career.LAD_IN, Career.LAD_LEFT]:
				spot = DOOR
			if spot != Career.FIGHTER_ID and int(count.get(spot, 0)) >= NOTES_MOST:
				continue
			count[spot] = int(count.get(spot, 0)) + 1
			out.append([spot, Career.event_text(event), BAD if kind in [Career.HURT, Career.WORN_DOWN, Career.GYM_BEHIND] else TEXT])
	return out


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _calendar != null:
		_aim()


## A key skips a week going by; Esc shuts the panel.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo:
		return
	if view.passing > 0.0:
		view.skip()
		get_viewport().set_input_as_handled()
	elif panel_open != "" and event.is_action("ui_cancel"):
		close_panel()
		get_viewport().set_input_as_handled()


## Shows the career again as it was last shown (after the gym's page changed it, D442).
func refresh() -> void:
	if career != null:
		show_career(career, _reports)


## His card's About (false) or Stats (true) tab.
func show_card_tab(stats: bool) -> void:
	_about_scroll.visible = not stats
	_stats_scroll.visible = stats
	_about_tab.set_pressed_no_signal(not stats)
	_stats_tab.set_pressed_no_signal(stats)


## Sets the week plan he runs between fights (a data/week_plans id).
func pick_plan(id: String) -> void:
	if career == null or not id in _plan_ids:
		return
	career.week_plan = id
	_plan.select(_plan_ids.find(id))
	_week_text.text = week_text(career, [], false)


## Who coaches him, for the top bar: "Sam Reed (Tactician)", or the name alone for a career saved before D311.
static func coach_text(c: Career) -> String:
	var specialty: String = Coach.specialty_name(c.coach_specialty)
	return c.coach_name + (" (%s)" % specialty if specialty != "" else "")


## The fighter card's text: background and hometown, stance and frame, gifts and flaws he knows of, scouted potential.
static func fighter_card_text(c: Career, gift_names: Dictionary = {}, flaw_names: Dictionary = {}) -> String:
	var p: Dictionary = c.fighter
	var lines: Array[String] = []
	var bg_id: String = String(c.about.get("background", ""))
	var bg_name: String = String(BackgroundLibrary.shared().get_background(bg_id).name) if BackgroundLibrary.shared().has(bg_id) else ""
	if bg_name != "":
		var second: String = String(c.childhood.get("second", ""))
		if second != "" and BackgroundLibrary.shared().has(second):
			bg_name += ", with a bit of %s" % String(BackgroundLibrary.shared().get_background(second).name).to_lower()
		lines.append("[b]%s[/b]" % bg_name)
	var town: String = ", ".join([c.about.get("hometown", ""), c.about.get("country", "")].filter(func(s: String) -> bool: return s != ""))
	if town != "":
		lines.append("From %s" % town)
	if not c.gym.is_empty():
		lines.append("Trains at your gym, %s (%s)" % [String(c.gym.get("name", "")), Gym.kind_line(c.gym)])
	var medals: String = medals_text(c)
	if medals != "":
		lines.append(medals)
	var frame: Dictionary = p.get("frame", {})
	lines.append("%s · %d cm, reach %d cm · %s build" % [String(p.get("stance", "orthodox")).capitalize(), int(frame.get("height_cm", 0)),
		int(frame.get("reach_cm", 0)), String(frame.get("build", "average"))])
	lines.append(weight_text(c))
	var ranked: String = his_rank_text(c)
	if ranked != "":
		lines.append(ranked)
	var ladder: String = Climb.ladder_text(c)
	if ladder != "":
		lines.append("[color=%s]Ladder:[/color] %s" % [DIM.to_html(false), ladder])
	lines.append("")
	lines.append("[color=%s]Feels:[/color] %s" % [DIM.to_html(false), feel_text(c.trainee)])
	lines.append("[color=%s]Style:[/color] %s" % [DIM.to_html(false), style_text(c.trainee.style)])
	var gifts: Array[String] = []
	for g: Variant in p.get("gifts", []):
		gifts.append(String(gift_names.get(g, g)))
	var flaws: Array[String] = []
	for f: Variant in p.get("flaws", []):
		if not String(f) in DISCOVERED_FLAWS:
			flaws.append(String(flaw_names.get(f, f)))
	lines.append("[color=%s]Gifts:[/color] %s" % [GOOD.to_html(false), ", ".join(gifts) if not gifts.is_empty() else "none that show yet"])
	lines.append("[color=%s]Flaws:[/color] %s" % [BAD.to_html(false), ", ".join(flaws) if not flaws.is_empty() else "none that show yet"])
	var scouted: Array[int] = Ageing.scouted_range(c.trainee.potential, c.career_seed)
	lines.append("[color=%s]Potential:[/color] %d–%d (scouted)" % [DIM.to_html(false), scouted[0], scouted[1]])
	if bg_name != "":
		lines.append("")
		lines.append("[i]%s[/i]" % String(BackgroundLibrary.shared().get_background(bg_id).hook))
	for person: Variant in c.childhood.get("people", []):
		if person is Dictionary:
			lines.append(Childhood.person_text(person))
	var told: Array[String] = Story.shared().story_lines(c)
	if not told.is_empty():
		lines.append("")
		lines.append("[b]His story so far[/b]")
		lines.append_array(told)  # What you did as his coach between his amateur fights (D546).
	if c.coach_specialty != "":
		lines.append("[color=%s]Your specialty:[/color] %s. %s" % [DIM.to_html(false), Coach.specialty_name(c.coach_specialty),
			Coach.specialty_does(c.coach_specialty)])
	return "\n".join(lines)


## Every stat as a StatBars row, in its group.
static func stat_rows(trainee: TrainingCamp, groups: Dictionary) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for group in CampPlanner.GROUPS:
		rows.append({ "group": group })
		for id: String in TrainingCamp.STAT_NAMES:
			if String(groups.get(id, "")) == group:
				var now: float = trainee.stat(id)
				rows.append({ "name": TrainingCamp.STAT_NAMES[id], "value": now, "grade": TrainingCamp.grade(now) })
	return rows


## How he feels: fresh, a little tired or worn down, and hurt if he is.
static func feel_text(trainee: TrainingCamp) -> String:
	var out: String = TrainingCamp.freshness(trainee.fatigue)
	if trainee.injured_days > 0:
		out += ", hurt (%s, %d days to heal)" % [Injuries.name_of(trainee.injury, trainee.injury_area).to_lower(), trainee.injured_days]
	return out


## His tournament medals (D315) as his card shows them: "Medals: gold, Leeds Amateur Open 2027 · bronze, …", newest
## first. "" when he has none.
static func medals_text(c: Career) -> String:
	if c.medals.is_empty():
		return ""
	var bits: Array[String] = []
	for i in range(c.medals.size() - 1, -1, -1):
		var m: Dictionary = c.medals[i]
		bits.append("[color=%s]%s[/color], %s" % [(MEDAL_COLOURS.get(String(m.medal), WARN) as Color).to_html(false), String(m.medal), String(m.name)])
	return "Medals: " + " · ".join(bits)


## The style he's leaning toward (D88: a hint past ±30) and any named style traits, or "no clear style yet".
static func style_text(style: StyleLeanings) -> String:
	var bits: Array[String] = []
	for leaning in StyleLeanings.LEANINGS:
		var hint: String = style.hint(leaning)
		if hint != "":
			bits.append(hint)
	bits.append_array(style.traits())
	return ", ".join(bits) if not bits.is_empty() else "no clear style yet"


## An offer as its card reads: who, what style and how he compares, where from, the scouts' read, the grades, the date,
## camp and rules, and the money.
static func offer_text(c: Career, o: Dictionary, groups: Dictionary = {}) -> String:
	var p: Dictionary = o.get("profile", {})
	var about: Dictionary = o.get("about", {})
	var style_id: String = String(o.get("style", ""))
	var style: Dictionary = StyleLibrary.shared().get_style(style_id) if StyleLibrary.shared().has(style_id) else {}
	var lines: Array[String] = []
	var t: Dictionary = o.get("tournament", {}) if o.get("tournament") is Dictionary else {}
	if not t.is_empty():
		var size: int = int(t.get("size", 4))
		lines.append("[color=%s][b]One-day tournament: %d men[/b][/color], up to %d fights on the day, a medal for the top %d." % [
			GOOD.to_html(false), size, Tournament.rounds(size), 4 if size > Tournament.SIZES[0] else 2])
		lines.append("First up, in the %s:" % Tournament.stage_name(size, 0).to_lower())
	if String(o.get("title", "")) != "":
		var w: World = c.world()
		var what: String = { "defence": "Title defence", "vacant": "For the vacant title", "shot": "Title shot" }.get(String(o.get("title_how", "")), "Title fight")
		lines.append("[color=%s][b]%s:[/b][/color] %s, 5 rounds, double pay" % [WARN.to_html(false), what, Titles.title_name(w, String(o.title))])
	var step_to: Dictionary = Promotions.by_id(c.world(), String(o.get("to", ""))) if c.pro else {}
	if String(o.get("step", "")) == Climb.CALL_UP and not step_to.is_empty():
		lines.append("[color=%s][b]Call-up:[/b][/color] the %s want to sign him. Take this fight and his fights are theirs from now%s; turn it down and he stays." % [
			GOOD.to_html(false), String(step_to.name), ", and his belt goes vacant" if Titles.held_by(c.world(), Career.FIGHTER_ID) != "" else ""])
	elif String(o.get("step", "")) == Climb.TRYOUT and not step_to.is_empty():
		lines.append("[color=%s][b]Tryout:[/b][/color] a fight on the %s's card. Win it and they sign him; lose it and he's back where he was." % [
			GOOD.to_html(false), String(step_to.name)])
	if String(o.get("eliminator", "")) != "":
		lines.append("[color=%s][b]Title eliminator:[/b][/color] win it and he's next in line for %s" % [WARN.to_html(false), Titles.title_name(c.world(), String(o.eliminator))])
	if int(o.get("lesson", 0)) > 0:
		lines.append("[color=%s][b]Coach's pick[/b][/color] · %s" % [GOOD.to_html(false), LESSON_TEXT[clampi(int(o.lesson) - 1, 0, LESSON_TEXT.size() - 1)]])
	var nick: String = String(about.get("nickname", ""))
	var record: String = String(about.get("record", ""))
	lines.append("[b]%s[/b]%s%s" % [String(p.get("name", "")), (" '%s'" % nick) if nick != "" else "",
		(" · %s %s" % [record, "pro" if bool(o.get("pro", false)) else "amateur"]) if record != "" else ""])
	lines.append("[color=%s]%s · %s[/color]" % [WARN.to_html(false), String(style.get("name", style_id)), DIFFICULTY_TEXT.get(String(o.get("difficulty", "")), "")])
	var ranked: String = opponent_rank_text(c, String(p.get("id", "")))
	if ranked != "":
		lines.append(ranked)
	if bool(o.get("former_mate", false)):  # He used to train at your gym (D444).
		lines.append("[color=%s][b]He used to train at %s[/b][/color]" % [WARN.to_html(false), String(c.gym.get("name", "your gym"))])
	var card: String = Matchmaker.card_text(o.get("card", {}) if o.get("card") is Dictionary else {})
	if card != "":
		lines.append("On %s" % card)
	var frame: Dictionary = p.get("frame", {})
	lines.append("From %s, %s · age %d · %d cm · %s · %s" % [String(about.get("hometown", "")), String(about.get("country", "")), int(p.get("age", 0)),
		int(frame.get("height_cm", 0)), Weight.kg_text(Weight.walk_kg(frame, float(p.get("age", 0)) + 0.5)), String(p.get("stance", "orthodox"))])
	if String(o.get("division", "")) != "":
		lines.append("A %s bout" % Weight.name_of(String(o.division)).to_lower())
	var scouting: Dictionary = style.get("scouting", {})
	if scouting.has("summary"):
		lines.append("[i]%s[/i]" % String(scouting.summary))
	var plan: Variant = style.get("gameplan", {})
	if plan is Dictionary and not plan.is_empty():
		lines.append("[color=%s]%s[/color]" % [WARN.to_html(false), GameplanPicker.expect_text(plan)])
	var pid: String = String(p.get("id", ""))  # Grades as ranges until he's scouted (D401).
	lines.append("[color=%s]Scouted:[/color] %s" % [DIM.to_html(false), Scouting.grades_text(p.get("stats", {}), groups,
		SCOUTED_GROUPS, Scouting.knowledge(c, pid), Scouting.seed_for(c, pid))])
	var fight_week: int = int(o.get("week", c.week))
	lines.append("Fight night %s · a %d-week camp · %s" % [c.date_text(5, fight_week), fight_week - c.week + 1, rules_name(String(o.get("ruleset", "")))])
	if not t.is_empty():
		lines.append("[color=%s]Win and he goes on that night against harder men who've had fights of their own; what each fight does to him carries into the next.[/color]" % DIM.to_html(false))
	lines.append(purse_text(o.get("purse", {})))
	if int(o.get("expires", c.week)) == c.week:
		lines.append("[color=%s]Last week to answer.[/color]" % BAD.to_html(false))
	return "\n".join(lines)


## The offer's man in the rankings (D355): "Ranked #4 in the ICF's lightweight rankings" ("" when he isn't).
static func opponent_rank_text(c: Career, id: String) -> String:
	if not c.pro or id == "":
		return ""
	var w: World = c.world()
	var r: int = Rankings.rank_of(w, id)
	var m: Dictionary = w.man(id)
	var p: Dictionary = Promotions.of(w, m)
	var belt: String = Titles.held_by(w, id)
	if belt != "":
		return "[color=%s]Champion[/color]: holds %s" % [WARN.to_html(false), Titles.title_name(w, belt)]
	var former: String = History.former_tag(w, id)
	if r <= 0 or p.is_empty():
		return ("[color=%s]A %s[/color]" % [WARN.to_html(false), former]) if former != "" else ""
	return "[color=%s]Ranked #%d[/color] in the %s's %s rankings%s" % [GOOD.to_html(false), r, String(p.short),
		Weight.name_of(String(m.get("division", ""))).to_lower(), (" · a " + former) if former != "" else ""]


## Grades by attribute group for a profile's stats, e.g. "Striking B · Wrestling C · Grappling D · Physical C".
static func scouted_grades(stats: Dictionary, groups: Dictionary) -> String:
	var bits: Array[String] = []
	for group in SCOUTED_GROUPS:
		var total: float = 0.0
		var n: int = 0
		for id: String in groups:
			if String(groups[id]) == group:
				total += float(stats.get(id, FighterState.DEFAULT_STAT))
				n += 1
		if n > 0:
			bits.append("%s %s" % [group, TrainingCamp.grade(total / n)])
	return " · ".join(bits)


## A ruleset's name, e.g. "Teen amateur MMA (16–17)".
static func rules_name(ruleset_id: String) -> String:
	if ruleset_id == "":
		return ""
	var r: Ruleset = Ruleset.load_id(ruleset_id)
	return r.name if r != null else ruleset_id


static func purse_text(purse: Dictionary) -> String:
	if purse.is_empty():
		return "Amateur: no purse"
	return "$%d to show, $%d more to win" % [int(purse.get("show", 0)), int(purse.get("win", 0))]


func _show_offers() -> void:
	# Posters are kept while their offer stays up (each has two portraits to build), and made for new ones (D433).
	var want: Array[String] = []
	for o: Dictionary in career.offers:
		want.append(String(o.id))
	if not career.booked.is_empty():
		want.append(BOOKED_POSTER)
	for id: String in _posters.keys():
		if not id in want:
			var gone: FightPoster = _posters[id]
			_offers.remove_child(gone)
			gone.queue_free()
			_posters.erase(id)
	_offer_ids.clear()
	for o: Dictionary in career.offers:
		var id: String = String(o.id)
		_offer_ids.append(id)
		var poster: FightPoster = _posters.get(id)
		if poster == null:
			poster = FightPoster.new()
			poster.take_pressed.connect(func() -> void: accept_pressed.emit(id))
			poster.turn_down_pressed.connect(func() -> void: decline_pressed.emit(id))
			_offers.add_child(poster)
			_posters[id] = poster
		poster.show_offer(career, o, _groups)
	if not career.booked.is_empty():
		var poster: FightPoster = _posters.get(BOOKED_POSTER)
		if poster == null:
			poster = FightPoster.new()
			_offers.add_child(poster)
			_posters[BOOKED_POSTER] = poster
		poster.show_booked(career)
	_offers.visible = not _posters.is_empty()


## The news down the right (D433), each line with its promotion's badge.
func _show_news(items: Array) -> void:
	_news_heading.text = "AROUND THE %s" % Weight.name_of(career.division_now()).to_upper()
	_news_lines.clear()
	for child in _news.get_children():
		_news.remove_child(child)
		child.queue_free()
	if items.is_empty():
		_news.add_child(_line_row(career.world(), "", "[color=%s]Nothing new from his division this week.[/color]" % DIM.to_html(false)))
		return
	for item: Array in items:
		_news_lines.append(String(item[0]))
		_news.add_child(_line_row(career.world(), String(item[1]), String(item[0])))


## His fights down the right (D433), each with its promotion's badge.
func _show_fights() -> void:
	_fight_lines.clear()
	for child in _fights.get_children():
		_fights.remove_child(child)
		child.queue_free()
	var items: Array = fight_lines(career)
	if items.is_empty():
		_fights.add_child(_line_row(career.world(), "", fights_text(career)))
		_fight_lines.append(fights_text(career))
		return
	for item: Array in items:
		_fight_lines.append(String(item[0]))
		_fights.add_child(_line_row(career.world(), String(item[1]), String(item[0])))


## A line with a promotion's badge before it (a blank space when there's no promotion).
func _line_row(w: World, promotion: String, bbcode: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var p: Dictionary = Promotions.by_id(w, promotion) if promotion != "" else {}
	var spot := Control.new()
	spot.custom_minimum_size = LINE_BADGE
	row.add_child(spot)
	if not p.is_empty():
		var size: Vector2 = Vector2(LINE_BADGE.x * (1.5 if PromotionBadge.shape_of(p) == PromotionBadge.PLATE else 1.0), LINE_BADGE.y)
		spot.custom_minimum_size = size
		var badge := PromotionBadge.new(size)
		badge.show_promotion(w, p)
		spot.add_child(badge)
	spot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var label := _rich()
	label.add_theme_font_size_override("normal_font_size", 15)
	label.add_theme_font_size_override("bold_font_size", 15)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.text = bbcode
	row.add_child(label)
	return row


## The poster for an offer, or "booked" for the booked fight (null when it isn't up).
func poster(id: String) -> FightPoster:
	return _posters.get(id)


## The ids of the offers on screen, top to bottom.
func offer_ids() -> Array[String]:
	return _offer_ids.duplicate()


## For tests: presses an offer's Take the fight, Turn it down, Go to camp or Turn pro, as a click would.
func press_notebook() -> void:
	_notebook.pressed.emit()


func press_division() -> void:
	_division.pressed.emit()


func press_promotions() -> void:
	_promotions.pressed.emit()


func press_rankings() -> void:
	_rankings.pressed.emit()


func press_history() -> void:
	_history.pressed.emit()


## His place in the rankings for his card (D355): "Ranked #4 in the ICF's lightweight rankings", or that he isn't yet
## ("" while he's an amateur).
static func his_rank_text(c: Career) -> String:
	if not c.pro:
		return ""
	var w: World = c.world()
	var belt: String = Titles.held_by(w, Career.FIGHTER_ID)
	if belt != "":
		return "[color=%s][b]Champion:[/b][/color] %s, %d defence%s" % [WARN.to_html(false), Titles.title_name(w, belt).trim_prefix("the "),
			int(Titles.belt(w, belt).defences), "" if int(Titles.belt(w, belt).defences) == 1 else "s"]
	var r: int = Rankings.rank_of(w, Career.FIGHTER_ID)
	var p: Dictionary = Promotions.by_id(w, String(w.him.get("promotion", "")))
	if r > 0 and not p.is_empty():
		var k: String = Rankings.key(String(p.id), String(w.him.division))
		var next: String = ", next in line for the title" if String(Titles.belt(w, k).get("next", "")) == Career.FIGHTER_ID else ""
		return "[color=%s]Ranked #%d[/color] in the %s's %s rankings%s" % [GOOD.to_html(false), r, String(p.short),
			Weight.name_of(String(w.him.division)).to_lower(), next]
	return "[color=%s]Not ranked yet: a fight on a promotion's card puts him in its rankings[/color]" % DIM.to_html(false)


## His hometown's legend (D358): "The IML's best ever: Lewis Ward 'the Hammer', from Leeds, 3 reigns as welterweight
## champion (2016–2021), 2 defences; retired 2024." ("" when there's none, or for a career saved before D358 with none).
static func home_legend_text(c: Career) -> String:
	var w: World = c.world()
	if w.reigns.is_empty():
		return ""  # No history yet (a career saved before D358): nobody to look back on.
	var id: String = History.home_legend(w)
	if id == "":
		return ""
	var m: Dictionary = w.man(id)
	var home: Dictionary = Promotions.home(w)
	var reigns: Array = History.reigns_of(w, id).filter(func(r: Array) -> bool: return String(r[0]).get_slice(":", 0) == String(home.id))
	var defences: int = 0
	var first: int = 1 << 30
	var last: int = -(1 << 30)
	var divisions: Dictionary = {}
	for r: Array in reigns:
		defences += int(r[3])
		first = mini(first, int(r[1]))
		last = maxi(last, int(r[2]) if int(r[2]) >= 0 else c.week)
		divisions[Weight.name_of(String(r[0]).get_slice(":", 1)).to_lower()] = true
	var nick: String = String(m.get("nickname", ""))
	var now: String = "retired %d" % c.year_of(int(m.retired)) if not World.active(m) else "still fighting"
	return "[color=%s]The %s's best ever:[/color] %s%s, from %s, %s %s champion (%d–%d), %d defence%s; %s." % [WARN.to_html(false),
		String(home.short), String(m.get("name", "")), (" '%s'" % nick) if nick != "" else "", String(m.get("hometown", "")),
		("%d reigns as" % reigns.size()) if reigns.size() > 1 else "the", " and ".join(divisions.keys()),
		c.year_of(first), c.year_of(last), defences, "" if defences == 1 else "s", now]


## The history page's title (D358).
static func history_title(c: Career) -> String:
	return "History · %s" % Weight.name_of(c.division_now())


## The history page (D358): his hometown's legend, then every promotion's champions in his division, biggest first,
## newest first (when, defences, how it ended), then the world's legends in every division.
static func history_text(c: Career) -> String:
	var w: World = c.world()
	var division: String = c.division_now()
	var parts: Array[String] = []
	var legend: String = home_legend_text(c)
	if legend != "":
		parts.append(legend)
	var ordered: Array = w.promotions.duplicate()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.rank) < int(b.rank) if int(a.rank) != int(b.rank) else String(a.id) < String(b.id))
	for p: Dictionary in ordered:
		var k: String = Rankings.key(String(p.id), division)
		var lines: Array[String] = ["[color=%s][b]%s %s champions[/b][/color]" % [WARN.to_html(false), String(p.name), Weight.name_of(division).to_lower()]]
		for r: Array in History.line_of(w, k):
			lines.append(_reign_line(c, w, String(r[0]), r))
		if lines.size() == 1:
			lines.append("[color=%s]Nobody's held it yet.[/color]" % DIM.to_html(false))
		parts.append("
".join(lines))
	var legends: Array = History.legends(w)
	var lines: Array[String] = ["[color=%s][b]LEGENDS[/b][/color] · the world organisation's champions, and anyone who defended a belt %d times" % [
		WARN.to_html(false), History.LEGEND_DEFENCES]]
	for id: String in legends.slice(0, History.LEGENDS_SHOWN):
		var m: Dictionary = w.man(id)
		var name: String = c.fighter_name() if id == Career.FIGHTER_ID else String(m.get("name", ""))
		var belts: Array[String] = []
		for r: Array in History.reigns_of(w, id):
			belts.append("%s %s%s" % [String(Promotions.by_id(w, String(r[0]).get_slice(":", 0)).get("short", "")),
				Weight.name_of(String(r[0]).get_slice(":", 1)).to_lower(), (" (%d)" % int(r[3])) if int(r[3]) > 0 else ""])
		var record: String = c.record_text(true) if id == Career.FIGHTER_ID else World.record_text(m)
		var status: String = "still fighting" if id == Career.FIGHTER_ID or World.active(m) else "retired %d" % c.year_of(int(m.retired))
		lines.append("[b]%s[/b] · %s · %s · %s
[color=%s]%s[/color]" % [name, String(m.get("country", c.about.get("country", ""))), record, status,
			DIM.to_html(false), ", ".join(belts)])
	if legends.is_empty():
		lines.append("[color=%s]None yet.[/color]" % DIM.to_html(false))
	parts.append("
".join(lines))
	return "

".join(parts)


## One reign on a belt's line: "2019–2022 Lewis Ward (England) · 4 defences · lost it" (or "since 2026 …").
static func _reign_line(c: Career, w: World, id: String, r: Array) -> String:
	var name: String = c.fighter_name() if id == Career.FIGHTER_ID else String(w.man(id).get("name", ""))
	var country: String = String(c.about.get("country", "")) if id == Career.FIGHTER_ID else String(w.man(id).get("country", ""))
	var won: int = c.year_of(int(r[1]))
	var lost: int = c.year_of(int(r[2]))
	var when: String = ("since %d" % won) if int(r[2]) < 0 else (str(won) if lost == won else "%d–%d" % [won, lost])
	var how: String = { "lost": "lost it", "retired": "retired", "stripped": "stripped", "called up": "called up", "left": "moved on", "missed weight": "stripped for missing weight" }.get(String(r[4]), "")
	var defences: int = int(r[3])
	return "%s %s (%s) · %d defence%s%s" % [when, name, country, defences, "" if defences == 1 else "s", (" · " + how) if how != "" else ""]


## The rankings page's title (D355): "Lightweight rankings".
static func rankings_title(c: Career) -> String:
	return "%s rankings" % Weight.name_of(c.division_now())


## The rankings page (D355): each promotion's table in his division, biggest promotion first (#1 first: name, record,
## where he's from, him picked out), then its last moves and why: the men who fought, came on or went off (the shuffles
## on others' results counted, not listed).
static func rankings_text(c: Career) -> String:
	var w: World = c.world()
	var division: String = c.division_now()
	var ordered: Array = w.promotions.duplicate()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.rank) < int(b.rank) if int(a.rank) != int(b.rank) else String(a.id) < String(b.id))
	var parts: Array[String] = []
	var his: String = his_rank_text(c)
	if his != "":
		parts.append(his)
	for p: Dictionary in ordered:
		var ids: Array = Rankings.table(w, String(p.id), division)
		var lines: Array[String] = ["[color=%s][b]%s[/b] (%s) · top %d[/color]" % [WARN.to_html(false), String(p.name), String(p.short),
			Rankings.size_for(p)]]
		lines.append(champion_line(c, w, Rankings.key(String(p.id), division)))
		if ids.is_empty():
			lines.append("[color=%s]Nobody ranked yet.[/color]" % DIM.to_html(false))
		for i in ids.size():
			var id: String = String(ids[i])
			if id == Career.FIGHTER_ID:
				lines.append("[color=%s][b]%d. %s[/b] (%s) · you[/color]" % [GOOD.to_html(false), i + 1, c.fighter_name(), c.record_text(true)])
				continue
			var m: Dictionary = w.man(id)
			var former: String = History.former_tag(w, id)
			lines.append("%d. %s (%s) · %s%s" % [i + 1, String(m.get("name", "")), World.record_text(m), String(m.get("country", "")),
				(" · [color=%s]%s[/color]" % [WARN.to_html(false), former]) if former != "" else ""])
		var note: Dictionary = w.ranking_moves.get(Rankings.key(String(p.id), division), {})
		if not (note.get("moves", []) as Array).is_empty():
			var week: int = int(note.week)
			var when: String = c.short_date(week, 5)
			if Promotions.has_card(p, week):
				when = "%s, %s" % [String(Promotions.card(w, p, week).short), when]
			var said: Array[String] = []
			var shuffled: int = 0
			for mv: Dictionary in note.moves:
				if String(mv.why).begins_with("others'"):
					shuffled += 1
					continue
				said.append(move_text(w, mv, c))
			if shuffled > 0:
				said.append("%d more moved on others' results" % shuffled)
			lines.append("[color=%s]Moves after %s:[/color]\n%s" % [DIM.to_html(false), when, "\n".join(said)])
		parts.append("\n".join(lines))
	return "\n\n".join(parts)


## A belt's line on the rankings page (D356): "Champion: Tom Hill (12-2-0), since Mar 2027, 2 defences" (him picked
## out), or that it's vacant.
static func champion_line(c: Career, w: World, k: String) -> String:
	var b: Dictionary = Titles.belt(w, k)
	var id: String = String(b.get("champion", ""))
	if id == "":
		return "[color=%s]Champion: vacant[/color]" % DIM.to_html(false)
	var name: String = c.fighter_name() if id == Career.FIGHTER_ID else String(w.man(id).get("name", ""))
	var record: String = c.record_text(true) if id == Career.FIGHTER_ID else World.record_text(w.man(id))
	var ymd: Array[int] = Career.civil_from_days(c.first_monday + int(b.won) * Career.DAYS_PER_WEEK)  # Before week 0 too.
	var when: String = "%s %d" % [Career.MONTHS[clampi(ymd[1] - 1, 0, 11)], ymd[0]]
	var defences: int = int(b.defences)
	return "[color=%s][b]Champion: %s[/b] (%s), since %s, %d defence%s%s[/color]" % [(GOOD if id == Career.FIGHTER_ID else WARN).to_html(false),
		name, record, when, defences, "" if defences == 1 else "s", " · you" if id == Career.FIGHTER_ID else ""]


## One ranking move: "Up 4 to #3, Obinna Eze: beat #6 Ryan Baker on the cards", "Into the top 15 at #7", "Out (was
## #15)".
static func move_text(w: World, mv: Dictionary, c: Career = null) -> String:
	var name: String = c.fighter_name() if c != null and String(mv.id) == Career.FIGHTER_ID else Rankings.name_of(w, String(mv.id))
	var from: int = int(mv.from)
	var to: int = int(mv.to)
	var what: String
	if to == 0:
		what = "[color=%s]Out[/color] (was #%d)" % [BAD.to_html(false), from]
	elif from == 0:
		what = "[color=%s]In at #%d[/color]" % [GOOD.to_html(false), to]
	elif to < from:
		what = "[color=%s]Up %d to #%d[/color]" % [GOOD.to_html(false), from - to, to]
	else:
		what = "[color=%s]Down %d to #%d[/color]" % [BAD.to_html(false), to - from, to]
	return "%s, %s: %s" % [what, name, String(mv.why)]


## The promotions page (D354): each promotion, biggest first: its name, kind, home city and venue, what it pays, its
## next cards, and its last card's results in his division.
static func promotions_text(c: Career) -> String:
	var w: World = c.world()
	var division: String = c.division_now()
	var parts: Array[String] = []
	var ordered: Array = w.promotions.duplicate()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.rank) < int(b.rank) if int(a.rank) != int(b.rank) else String(a.id) < String(b.id))
	for p: Dictionary in ordered:
		var men: int = 0
		var his: int = 0
		for m: Dictionary in w.men.values():
			if World.active(m) and String(m.get("promotion", "")) == String(p.id):
				men += 1
				his += 1 if World.division_of(m, c.week) == division else 0
		var lines: Array[String] = []
		lines.append("[color=%s][b]%s[/b] (%s)[/color]" % [WARN.to_html(false), String(p.name), String(p.short)])
		lines.append("%s · from %s, %s · the %s, %s seats" % [String(p.kind), String(p.city),
			NameLibrary.shared().country_name(String(p.country)), String(p.venue), _thousands(int(p.capacity))])
		lines.append("[color=%s]Pays $%s to show and $%s more to win · %d men, %d at %s · a card every %d weeks[/color]" % [
			DIM.to_html(false), _thousands(int(p.show)), _thousands(int(p.win)), men, his, Weight.name_of(division).to_lower(), int(p.every)])
		var next: Array[String] = []
		for week: int in Promotions.card_weeks(p, c.week, c.week + 12).slice(0, 2):
			var card: Dictionary = Promotions.card(w, p, week)
			var mine: String = ""
			if not c.booked.is_empty() and int(c.booked.get("week", -1)) == week and String(c.booked.get("card", {}).get("promotion", "")) == String(p.id):
				mine = " · [color=%s]his fight[/color]" % GOOD.to_html(false)
			next.append("%s, %s (%s)%s" % [String(card.short), c.short_date(week, 5), String(card.city), mine])
		if not next.is_empty():
			lines.append("Next: " + "; ".join(next))
		if String(p.id) == String(Promotions.home(w).get("id", "")):
			var legend: String = home_legend_text(c)
			if legend != "":
				lines.append(legend)
		var last: Array[String] = []
		var last_week: int = -1
		var last_card: String = ""
		for r: Dictionary in w.results:
			if String(r.get("kind", "fight")) == "fight" and String(r.get("promotion", "")) == String(p.id) and String(r.division) == division \
					and int(r.week) >= last_week:
				if int(r.week) > last_week:
					last.clear()
				last_week = int(r.week)
				last_card = String(r.get("card", ""))
				last.append(_result_line(w, r))
		if not last.is_empty():
			lines.append("[color=%s]Last %s card, %s:[/color] %s" % [DIM.to_html(false), Weight.name_of(division).to_lower(), last_card, " ".join(last)])
		parts.append("\n".join(lines))
	return "\n\n".join(parts) if not parts.is_empty() else "[color=%s]No promotions yet.[/color]" % DIM.to_html(false)


## One fight's result: "Ryan Clarke beat Harry Hall by knockout in round 1." (draws too).
static func _result_line(w: World, r: Dictionary) -> String:
	var a: Dictionary = w.man(String(r.a))
	var b: Dictionary = w.man(String(r.b))
	if String(r.winner) == "draw":
		return "%s and %s fought to a draw." % [String(a.get("name", "")), String(b.get("name", ""))]
	var winner: Dictionary = a if String(r.winner) == "a" else b
	var loser: Dictionary = b if String(r.winner) == "a" else a
	return "%s beat %s %s." % [String(winner.get("name", "")), String(loser.get("name", "")), _how(String(r.method), int(r.round))]


static func _thousands(n: int) -> String:
	var digits: String = str(absi(n))
	var out: String = ""
	while digits.length() > 3:
		out = "," + digits.substr(digits.length() - 3) + out
		digits = digits.substr(0, digits.length() - 3)
	return ("-" if n < 0 else "") + digits + out


## The division list's title (D352): "Lightweight · 103 men".
static func division_title(c: Career) -> String:
	var id: String = c.division_now()
	return "%s · %d men" % [Weight.name_of(id), c.world().in_division(id, c.week).size()]


## The division list (D352): every man in his division this week, the ones he can be offered (amateurs while he's
## one, pros once he's pro) first, each part best first by what the scouts make of him, one line each: name and
## nickname, age, where he's from, his level, record and style, and how it went if he's fought him.
static func division_text(c: Career) -> String:
	var w: World = c.world()
	var men: Array[Dictionary] = division_men(c)
	var met: Dictionary = {}
	for f: Dictionary in c.fights:
		met[String(f.get("opponent", ""))] = String(f.get("result", ""))
	var parts: Array[String] = []
	for pros: bool in ([true, false] if c.pro else [false, true]):
		var lines: Array[String] = []
		for m: Dictionary in men:
			if bool(m.pro) == pros:
				lines.append(_division_line(c, w, m, met))
		if not lines.is_empty():
			parts.append("[color=%s][b]%s (%d)[/b][/color]\n%s" % [WARN.to_html(false), "PROS" if pros else "AMATEURS", lines.size(), "\n".join(lines)])
	return "\n\n".join(parts) if not parts.is_empty() else "[color=%s]Nobody yet.[/color]" % DIM.to_html(false)


## The men on his division's list this week (D352), best first by what the scouts make of him: everyone in his
## division, and a man he's fought lately though one of them has since grown into the next division (D359).
static func division_men(c: Career) -> Array[Dictionary]:
	var w: World = c.world()
	var men: Array[Dictionary] = w.in_division(c.division_now(), c.week)
	# A man he's fought lately stays on his list though one of them has grown into the next division since (D359).
	var listed: Dictionary = {}
	for m: Dictionary in men:
		listed[String(m.id)] = true
	for f: Dictionary in c.fights:
		var o: Dictionary = w.man(String(f.get("opponent", "")))
		if not o.is_empty() and World.active(o) and not listed.has(String(o.id)) \
				and int(o.get("met_week", -1)) >= c.week - MET_LATELY_WEEKS:
			men.append(o)
			listed[String(o.id)] = true
	men.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var x: float = w.average(a)
		var y: float = w.average(b)
		return x > y if x != y else String(a.name) < String(b.name))
	return men


static func _division_line(c: Career, w: World, m: Dictionary, met: Dictionary) -> String:
	var style_id: String = String(m.style)
	var style_name: String = String(StyleLibrary.shared().get_style(style_id).get("name", style_id)) if StyleLibrary.shared().has(style_id) else style_id
	var nick: String = String(m.get("nickname", ""))
	var line: String = "[b]%s[/b]%s · %d · %s, %s" % [String(m.name), (" '%s'" % nick) if nick != "" else "",
		int(floor(World.age_of(m, c.week))), String(m.hometown), String(m.country)]
	var now_in: String = World.division_of(m, c.week)
	if now_in != c.division_now():
		line += " · now %s" % Weight.name_of(now_in).to_lower()
	var promotion: Dictionary = Promotions.of(w, m)
	line += "\n[color=%s]%s%s · %s · %s · grade %s[/color]" % [DIM.to_html(false), World.level_name(m),
		(" · %s%s" % [("champion, " if Titles.held_by(w, String(m.id)) != "" else (Rankings.rank_text(w, String(m.id)) + " ") if Rankings.rank_of(w, String(m.id)) > 0 else ""), String(promotion.short)])
			if not promotion.is_empty() else "", World.record_text(m), style_name, TrainingCamp.grade(w.average(m))]
	var former: String = History.former_tag(w, String(m.id))
	if former != "":
		line += " · [color=%s]%s[/color]" % [WARN.to_html(false), former]
	if met.has(String(m.id)):
		var result: String = String(met[String(m.id)])
		line += " · [color=%s]you %s[/color]" % [(GOOD if result == "win" else BAD if result == "loss" else WARN).to_html(false),
			{ "win": "beat him", "loss": "lost to him", "draw": "drew with him" }.get(result, "fought him")]
	return line


func press_accept(offer_id: String) -> void:
	if offer_id in _offer_ids:
		accept_pressed.emit(offer_id)


func press_decline(offer_id: String) -> void:
	if offer_id in _offer_ids:
		decline_pressed.emit(offer_id)


func press_camp() -> void:
	if _camp.visible:
		_camp.pressed.emit()


## For tests: Ask for a step up, as a click would (D357).
func press_ask() -> void:
	if _ask.visible:
		_ask.pressed.emit()


func can_ask() -> bool:
	return _ask.visible


func press_turn_pro() -> void:
	if _pro.visible:
		_pro.pressed.emit()


func can_turn_pro() -> bool:
	return _pro.visible


## The division picked beside Turn pro ("" when it isn't showing).
func pro_division() -> String:
	var at: int = _pro_division.selected
	return _pro_division_ids[at] if _pro.visible and at >= 0 and at < _pro_division_ids.size() else ""


## For tests: the divisions beside Turn pro, and picking one, as a click would.
func pro_divisions() -> Array[String]:
	return _pro_division_ids.duplicate()


func pick_pro_division(id: String) -> void:
	var at: int = _pro_division_ids.find(id)
	if at >= 0:
		_pro_division.select(at)


## His weight line (D351): what he walks around at, the division he fights at, and, while he's growing, the one he's
## growing into. "Walks around at 66.1 kg · fights at Featherweight (65.8 kg, 145 lb) · growing into Lightweight by 21".
static func weight_text(c: Career) -> String:
	var now: String = c.division_now()
	var line: String = "Walks around at %s · fights at %s" % [Weight.kg_text(c.weight_kg()), Weight.label(now)]
	if c.division != "":
		return line + " since his pro debut"
	var home: String = c.natural_division()
	if c.trainee.age_years < Weight.GROWN_AT and home != now:
		line += " · growing into %s by %d" % [Weight.name_of(home), int(Weight.GROWN_AT)]
	return line


## What the week holds (an offer, a booked fight, hurt, suspended, free), his plan, and what the last Run this week or
## Skip ahead did. `full`: with the gym's money, his savings and the news too, which the screen has on the desk and the TV.
static func week_text(c: Career, reports: Array = [], full: bool = true) -> String:
	var lines: Array[String] = []
	if not c.offers.is_empty():
		lines.append("[color=%s]%d fight offer%s waiting: take one, or let them go.[/color]" % [WARN.to_html(false), c.offers.size(), "" if c.offers.size() == 1 else "s"])
	if not c.booked.is_empty():
		var who: Dictionary = c.booked_opponent()
		var on: String = String(c.booked.get("card", {}).get("name", "")) if c.booked.get("card") is Dictionary else ""
		if c.tournament_stage() >= 0:
			var size: int = int(c.booked.tournament.size)
			var stage: String = Tournament.stage_name(size, c.tournament_stage()).to_lower()
			if c.tournament_stage() > 0:
				lines.append("[color=%s]Booked:[/color] the %s of the %s, vs %s, today. Go to camp to fight it, or pull out from there." % [
					RED_CORNER.to_html(false), stage, on, String(who.get("name", ""))])
			else:
				lines.append("[color=%s]Booked:[/color] the %s, a one-day tournament for %d, %s (%s). First up, in the %s: %s. His camp runs from Go to camp." % [
					RED_CORNER.to_html(false), on, size, c.date_text(5, int(c.booked.get("week", c.week))),
					rules_name(String(c.booked.get("ruleset", ""))), stage, String(who.get("name", ""))])
		else:
			lines.append("[color=%s]Booked:[/color] vs %s, %s%s (%s). His camp runs from Go to camp." % [RED_CORNER.to_html(false),
				String(who.get("name", "")), c.date_text(5, int(c.booked.get("week", c.week))), (" on " + on) if on != "" else "",
				rules_name(String(c.booked.get("ruleset", "")))])
	if c.trainee.injured_days > 0:
		var fx: String = Injuries.effects_text(c.trainee.injury)
		lines.append("[color=%s]%s: %d days to heal%s.[/color]" % [BAD.to_html(false), Injuries.name_of(c.trainee.injury, c.trainee.injury_area),
			c.trainee.injured_days, (" (" + fx + " until then)") if fx != "" else ""])
	if c.suspended_days > 0:
		lines.append(("Suspended: %d days until he can fight." if c.suspended() else "A week off after his fight: free again in %d days.") % c.suspended_days)
	var belt: String = Titles.held_by(c.world(), Career.FIGHTER_ID) if c.pro else ""
	if c.offers.is_empty() and c.booked.is_empty() and belt != "":
		var due: int = int(Titles.belt(c.world(), belt).last) + Titles.DEFENCE_WEEKS
		lines.append("The champion: he fights only to defend %s, due from %s." % [Titles.title_name(c.world(), belt), c.date_text(5, maxi(due, c.week))])
	elif c.offers.is_empty() and c.booked.is_empty() and c.trainee.injured_days == 0 and c.suspended_days == 0:
		if not c.pro and c.age() < Matchmaker.PRO_AGE and c.next_offers_week - c.week > Matchmaker.GAP_MAX:
			lines.append("No fight for a while: the next show's not for a couple of months. Use the time to build him.")  # D545.
		else:
			lines.append("Free to fight: offers come in every few weeks.")
	if c.booked.is_empty():
		lines.append("This week: the %s plan." % String(TrainingLibrary.shared().plan(c.week_plan).get("name", c.week_plan)).to_lower())
	if c.pro and c.record_text(true) == "0-0-0":
		var legend: String = home_legend_text(c)
		if legend != "":
			lines.append(legend)
	var answer: String = Climb.answer_text(c)
	if answer != "":
		lines.append(answer)
	var school: String = School.week_line(c)
	if school != "":
		lines.append(school)
	var advice: Dictionary = Matchmaker.pro_advice(c)
	if not advice.is_empty():
		var colour: Color = GOOD if String(advice.word) in [Matchmaker.PRO_WISE, Matchmaker.PRO_LATE] else (WARN if String(advice.word) == Matchmaker.PRO_RISKY else DIM)
		lines.append("[color=%s]%s[/color]" % [colour.to_html(false), String(advice.text)])
	if full:
		var gym: String = gym_text(c)
		if gym != "":
			lines.append(gym)
		lines.append("His savings: $%d" % c.money)
	elif c.gym_money < 0:
		lines.append("[color=%s]The gym's behind on the rent: $%d. It's all on your desk.[/color]" % [BAD.to_html(false), c.gym_money])
	if not c.camp_news.is_empty():  # What the camp's weeks brought (D541).
		var said: Array = c.camp_news.map(func(e: Dictionary) -> String: return "%s (%s)" % [Career.event_text(e), c.short_date(int(e.get("week", c.week)))])
		lines.append("")
		lines.append("[color=%s]During his camp:[/color] [color=%s]%s.[/color]" % [DIM.to_html(false), WARN.to_html(false), ". ".join(said)])
	if not reports.is_empty():
		lines.append("")
		lines.append(last_text(c, reports))
	var news: String = news_text(c, maxi(1, reports.size())) if full else ""
	if news != "":
		lines.append("")
		lines.append(news)
	return "\n".join(lines)


## Around his division (D353): the notable things from the world's last `weeks` weeks in his division, at most
## NEWS_MAX: men he's fought first, then upsets (the winner had under UPSET_CHANCE beforehand), first-round finishes,
## the best men, and men of his kind; and men he's fought turning pro or retiring.
static func news_text(c: Career, weeks: int = 1) -> String:
	var items: Array = news_items(c, weeks)
	if items.is_empty():
		return ""
	var out: Array[String] = ["[color=%s]AROUND THE %s[/color]" % [DIM.to_html(false), Weight.name_of(c.division_now()).to_upper()]]
	for item: Array in items:
		out.append(String(item[0]))
	return "\n".join(out)


## The news (news_text) as [line, promotion id ("" for none)], best first, at most NEWS_MAX: the hub shows each with its
## promotion's badge (D433).
static func news_items(c: Career, weeks: int = 1) -> Array:
	var w: World = c.world()
	var division: String = c.division_now()
	var met: Dictionary = {}
	for f: Dictionary in c.fights:
		met[String(f.get("opponent", ""))] = String(f.get("result", ""))
	var scored: Array = []
	var new_top: Dictionary = {}  # A man a fight made a table's #1 (D355): said on that fight's line.
	for r: Dictionary in w.results:
		if String(r.get("kind", "")) == "ranked" and int(r.get("to", 0)) == 1 and String(r.get("why", "")).begins_with("beat ") \
				and String(r.id) != Career.FIGHTER_ID and int(r.get("week", -1)) >= c.week - weeks:
			new_top[String(r.id)] = int(r.week)
	var tagged: int = 0  # Each line said about a result is tagged with that result's promotion.
	var promotion: String = ""
	for r: Dictionary in w.results:
		for i in range(tagged, scored.size()):
			(scored[i] as Array).append(promotion)
		tagged = scored.size()
		promotion = String(r.get("promotion", r.get("to", "")))
		if int(r.get("week", -1)) < c.week - weeks or String(r.get("division", "")) != division:
			continue
		var kind: String = String(r.get("kind", "fight"))
		if kind == "moved" and String(r.id) == Career.FIGHTER_ID:
			var his_to: Dictionary = Promotions.by_id(w, String(r.get("to", "")))
			var his_from: Dictionary = Promotions.by_id(w, String(r.get("from", "")))
			if bool(r.get("up", false)):
				scored.append([9.0, "%s has signed with the %s%s." % [c.fighter_name(), String(his_to.get("name", "")),
					" after winning his tryout" if String(r.get("how", "")) == Climb.TRYOUT else ""]])
			else:
				scored.append([9.0, "The %s have let %s go: back to the %s." % [String(his_from.get("name", "")), c.fighter_name(),
					String(his_to.get("name", ""))]])
			continue
		if kind == "moved":
			var mm: Dictionary = w.man(String(r.id))
			var to: Dictionary = Promotions.by_id(w, String(r.get("to", "")))
			var moved_score: float = (4.0 if met.has(String(r.id)) else 0.0) + (1.0 if bool(r.get("up", false)) else 0.0) \
				+ (1.0 if c.pro else 0.0) + (1.0 if not to.is_empty() and int(to.rank) == Promotions.MAJOR else 0.0)
			if moved_score >= 2.0 and not to.is_empty():
				var said_move: String = "has been called up to the %s" % String(to.name) if bool(r.get("up", false)) \
					else "has been let go to the %s" % String(to.name)
				scored.append([moved_score, "%s%s %s." % [String(mm.get("name", "")),
					(", " + _met_words(String(met[String(r.id)])) + ",") if met.has(String(r.id)) else "", said_move]])
			continue
		if kind == "title":
			var said: Array = _title_news(c, w, r, met)
			if not said.is_empty():
				scored.append(said)
			continue
		if kind == "ranked":
			if new_top.get(String(r.id), -1) == int(r.week):
				continue
			var ranked: Array = _ranked_news(c, w, r, met)
			if not ranked.is_empty():
				scored.append(ranked)
			continue
		if kind != "fight":
			if met.has(String(r.id)):
				var m: Dictionary = w.man(String(r.id))
				var said: String = "has turned pro" if kind == "pro" else "has retired"
				scored.append([5.0, "%s, %s, %s." % [String(m.get("name", "")), _met_words(String(met[String(r.id)])), said]])
			continue
		var a: Dictionary = w.man(String(r.a))
		var b: Dictionary = w.man(String(r.b))
		var a_won: bool = String(r.winner) == "a"
		var winner: Dictionary = a if a_won else b
		var loser: Dictionary = b if a_won else a
		var score: float = 0.0
		var upset: bool = String(r.winner) != "draw" and (float(r.chance) if a_won else 1.0 - float(r.chance)) < UPSET_CHANCE
		if met.has(String(a.id)) or met.has(String(b.id)):
			score += 4.0
		if upset:
			score += 2.0
		if String(r.method) != "decision" and int(r.round) == 1:
			score += 1.0
		if maxf(w.average(a), w.average(b)) >= NEWS_BEST:
			score += 1.0
		var ranks: Array = r.get("ranks", [0, 0]) if r.get("ranks") is Array else [0, 0]
		if int(ranks[0]) > 0 and int(ranks[1]) > 0 and mini(int(ranks[0]), int(ranks[1])) <= NEWS_TOP_RANK:
			score += 1.0
		if bool(r.get("pro", false)) == c.pro:
			score += 1.0
		var top: bool = String(r.winner) != "draw" and new_top.get(String(winner.id), -1) == int(r.week)
		if top:
			score += 2.0
		var belt: String = String(r.get("title", ""))
		if belt != "":
			score += 3.0 + (1.0 if belt.begins_with("org_0") else 0.0)
			top = false
		var eliminator: String = String(r.get("eliminator", ""))
		if eliminator != "":
			score += 2.0 + (1.0 if eliminator.begins_with("org_0") else 0.0)
			top = false
		if score < 2.0:
			continue
		var named: Dictionary = {}
		for i in 2:
			var m: Dictionary = [a, b][i]
			var former: String = History.former_tag(w, String(m.id))
			named[String(m.id)] = ("#%d " % int(ranks[i]) if int(ranks[i]) > 0 else "") + String(m.name) + ((" (%s)" % former) if former != "" else "")
		var line: String
		if String(r.winner) == "draw":
			line = "%s and %s fought to a draw." % [named[String(a.id)], named[String(b.id)]]
		else:
			line = "%s beat %s %s%s%s%s." % [named[String(winner.id)], named[String(loser.id)], _how(String(r.method), int(r.round)),
				(" at " + String(r.card)) if String(r.get("card", "")) != "" else "", " (an upset)" if upset else "",
				(" and is the %s's new #1" % String(Promotions.by_id(w, String(r.get("promotion", ""))).get("short", ""))) if top else ""]
			if belt != "" and String(r.get("title_how", "")) in ["won", "defended"]:
				line = line.trim_suffix(".") + (" to win %s." if String(r.get("title_how", "")) == "won" else " to keep %s.") % Titles.title_name(w, belt)
			elif eliminator != "":
				line = line.trim_suffix(".") + " in an eliminator and is next in line for %s." % Titles.title_name(w, eliminator)
		for m: Dictionary in [a, b]:
			if met.has(String(m.id)):
				line += " %s %s." % [String(m.name).get_slice(" ", 0), _met_words(String(met[String(m.id)]), true)]
		scored.append([score, line])
	for i in range(tagged, scored.size()):
		(scored[i] as Array).append(promotion)
	scored.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) > float(y[0]))
	var out: Array = []
	for i in mini(NEWS_MAX, scored.size()):
		out.append([String(scored[i][1]), String(scored[i][2]) if (scored[i] as Array).size() > 2 else ""])
	return out


## A belt's news (D356, a "title" result): his own title won always; a belt gone vacant (retired, called up, stripped,
## left), more so in a bigger promotion or when he's fought the man. [score, line], [] when it's not worth saying.
static func _title_news(c: Career, w: World, r: Dictionary, met: Dictionary) -> Array:
	var k: String = Rankings.key(String(r.get("promotion", "")), String(r.get("division", "")))
	var id: String = String(r.get("id", ""))
	var name: String = c.fighter_name() if id == Career.FIGHTER_ID else String(w.man(id).get("name", ""))
	var how: String = String(r.get("how", ""))
	if how == "won":
		if id == Career.FIGHTER_ID:
			return [8.0, "%s has won %s!" % [name, Titles.title_name(w, k)]]
		return []  # The world's title wins are on their fights' lines.
	var why: String = { "retired": "%s has retired", "called up": "%s has been called up", "stripped": "%s has been stripped of it after a year without a defence",
		"left": "%s has moved on", "missed weight": "%s was stripped at the scale for missing weight" }.get(how, "%s has gone") % name
	var score: float = 2.0 + (1.0 if k.begins_with("org_0") else 0.0) + (4.0 if met.has(id) else 0.0) + (4.0 if id == Career.FIGHTER_ID else 0.0)
	return [score, "%s is vacant: %s." % [Titles.title_name(w, k).capitalize().substr(0, 1) + Titles.title_name(w, k).substr(1), why]]


## A ranking move as news (D355): his own moves always ([score, line]); a new #1, more so in a bigger promotion or when
## he's fought the man. [] when it's not worth saying.
static func _ranked_news(c: Career, w: World, r: Dictionary, met: Dictionary) -> Array:
	var p: Dictionary = Promotions.by_id(w, String(r.get("promotion", "")))
	if p.is_empty():
		return []
	var id: String = String(r.id)
	var from: int = int(r.get("from", 0))
	var to: int = int(r.get("to", 0))
	if id == Career.FIGHTER_ID:
		var said: String
		if to == 0:
			said = "is out of the %s's rankings" % String(p.short)
		elif from == 0:
			said = "is into the %s's rankings at #%d" % [String(p.short), to]
		else:
			said = "is %s to #%d in the %s's rankings" % ["up" if to < from else "down", to, String(p.short)]
		return [6.0, "%s %s: %s." % [c.fighter_name(), said, String(r.why)]]
	if to != 1:
		return []
	var score: float = 2.0 + (1.0 if int(p.rank) == Promotions.MAJOR else 0.0) + (4.0 if met.has(id) else 0.0) + (1.0 if c.pro else 0.0)
	var m: Dictionary = w.man(id)
	return [score, "%s%s is the new #1 in the %s: %s." % [String(m.get("name", "")),
		(", " + _met_words(String(met[id])) + ",") if met.has(id) else "", String(p.name), String(r.why)]]


static func _how(method: String, round_number: int) -> String:
	match method:
		"ko":
			return "by knockout in round %d" % round_number
		"submission":
			return "by submission in round %d" % round_number
	return "on the judges' cards"


static func _met_words(result: String, after_name: bool = false) -> String:
	var words: String = { "win": "who you beat", "loss": "who beat you", "draw": "who you drew with" }.get(result, "who you fought")
	return ("is the man " + words) if after_name else words


## Your gym's money (D441): "Your gym: $620 · 16 members at $40 a month · rent $540 · +$100 a month", the money in
## red when it's behind on the rent. "" with no gym (a career before D313).
static func gym_text(c: Career) -> String:
	if c.gym.is_empty():
		return ""
	var net: int = Gym.month_net(c.gym)
	var money: String = "$%d" % c.gym_money
	if c.gym_money < 0:
		money = "[color=%s]$%d, behind on the rent[/color]" % [WARN.to_html(false), c.gym_money]
	var out: String = "Your gym: %s · %s · %s%d a month" % [money, Gym.money_line(c.gym), "+$" if net >= 0 else "−$", absi(net)]
	out += "\nThe gym's name: [b]%s[/b] · %s" % [GymRepute.level_name(GymRepute.level(c.gym)), GymRepute.line(c.gym).get_slice(" · ", 1)]  # D446.
	var building: Dictionary = c.gym.get("building", {})
	if not building.is_empty():  # A room being built (D442).
		var left: int = maxi(1, int(building.get("done", c.week)) - c.week)
		out += "\n%s the %s: %d week%s to go" % ["Tearing out" if int(building.level) == 0 else "Building", String(Gym.room(String(building.room)).get("name", "")).to_lower(),
			left, "" if left == 1 else "s"]
	var staff: Array = Staff.coaches(c.gym)
	if not staff.is_empty():  # The coaches you've hired (D443).
		out += "\n%s · $%d a week in wages" % [coaches_line(staff), Staff.wages(c.gym)]
	var lads: Array = Lads.lads(c.gym)
	if not lads.is_empty():  # The gym's other lads (D444).
		out += "\n%d other lad%s train%s here · best sparring partner: %s" % [lads.size(), "" if lads.size() == 1 else "s",
			"s" if lads.size() == 1 else "", best_partner_text(c)]
	var stable: Array = Stable.fighters(c.gym)
	if not stable.is_empty():  # Your stable (D445).
		out += "\n" + stable_line(c)
	return out


## "Your stable: Jake Moss, Tom Reid · 3 of 4 places" (D445), with any man who's unhappy marked.
static func stable_line(c: Career) -> String:
	var names: Array[String] = []
	for e: Dictionary in Stable.fighters(c.gym):
		var who: String = String(e.get("name", ""))
		if int(e.get("unhappy", 0)) > 0:
			who = "[color=%s]%s (unhappy)[/color]" % [WARN.to_html(false), who]
		names.append(who)
	return "Your stable: %s · %d of %d places" % [", ".join(PackedStringArray(names)), names.size() + 1, Stable.places(c.gym)]


## "Jake Moss (about even)": the gym's best lad or stable man and how he compares with him (D444, D445).
static func best_partner_text(c: Career) -> String:
	var his: float = Matchmaker.average_stat(c.profile().get("stats", {}))
	var best: Dictionary = {}
	for lad: Dictionary in Lads.lads(c.gym) + Stable.fighters(c.gym):
		if best.is_empty() or float(lad.get("avg", 0.0)) > float(best.get("avg", 0.0)):
			best = lad
	if best.is_empty():
		return "nobody"
	return "%s (%s)" % [String(best.get("name", "")), Lads.compare_text(best, his).to_lower()]


## "Coached by Joe Hart (striking) and Ann Lee (nutritionist)": the gym's coaches by name and what they do.
static func coaches_line(staff: Array) -> String:
	var names: Array[String] = []
	for coach: Dictionary in staff:
		var role: String = Staff.role_words(String(coach.get("role", ""))).replace(" coach", "")
		names.append("%s (%s)" % [String(coach.get("name", "")), role])
	if names.size() == 1:
		return "Coaching with you: " + names[0]
	return "Coaching with you: %s and %s" % [", ".join(PackedStringArray(names.slice(0, names.size() - 1))), names[-1]]


## A month of the gym as it turned (Gym.month): "The gym's month: dues $640, rent $540 (+$100), 16 members (+1)."
static func month_text(month: Dictionary) -> String:
	var net: int = int(month.get("net", 0))
	var joined: int = int(month.get("joined", 0))
	return "The gym's month: dues $%d, rent $%d (%s%d), %d members%s." % [int(month.get("dues", 0)), int(month.get("rent", 0)),
		"+$" if net >= 0 else "−$", absi(net), int(month.get("members", 0)),
		" (%s%d)" % ["+" if joined > 0 else "−", absi(joined)] if joined != 0 else ""]


## What the last Run this week or Advance did: how many weeks, the biggest gains and what happened.
static func last_text(c: Career, reports: Array) -> String:
	var gains: Dictionary = {}
	var events: Array[String] = []
	for report: Dictionary in reports:
		for id: String in report.get("gains", {}):
			gains[id] = float(gains.get(id, 0.0)) + float(report.gains[id])
		for event: Dictionary in report.get("events", []):
			events.append("%s (%s)" % [Career.event_text(event), c.short_date(int(report.get("week", 0)))])
	var head: String = "Last week" if reports.size() == 1 else "The last %d weeks" % reports.size()
	var out: String = "[color=%s]%s:[/color] %s" % [DIM.to_html(false), head, _gains_line(gains)]
	for report: Dictionary in reports:
		var month: Dictionary = report.get("gym_month", {}) if report.get("gym_month") is Dictionary else {}
		if not month.is_empty():
			out += ("" if out.ends_with(".") else ".") + " " + month_text(month)
	if not events.is_empty():
		out += "\n[color=%s]%s.[/color]" % [WARN.to_html(false), ". ".join(events)]
	return out


static func _gains_line(gains: Dictionary) -> String:
	var ids: Array = gains.keys().filter(func(id: Variant) -> bool: return float(gains[id]) >= 0.05)
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return float(gains[a]) > float(gains[b]))
	if ids.is_empty():
		return "a quiet week."
	var bits: Array[String] = []
	for id: Variant in ids.slice(0, 4):
		bits.append("%s +%.1f" % [TrainingCamp.STAT_NAMES.get(id, id), float(gains[id])])
	return ", ".join(bits)


## His fights, newest first: the result, who, how and when, and the date.
static func fights_text(c: Career) -> String:
	if c.fights.is_empty():
		return "[color=%s]No fights yet.[/color]" % DIM.to_html(false)
	var lines: Array[String] = []
	for item: Array in fight_lines(c):
		lines.append(String(item[0]))
	return "\n".join(lines)


## His fights list (fights_text) as [two lines, promotion id ("" for none)], newest first, at most FIGHTS_SHOWN: the hub
## shows each with its promotion's badge (D433).
static func fight_lines(c: Career) -> Array:
	var out: Array = []
	var shown: int = 0
	for i in range(c.fights.size() - 1, -1, -1):
		if shown >= FIGHTS_SHOWN:
			break
		shown += 1
		var f: Dictionary = c.fights[i]
		var mark: Array = RESULT_MARKS.get(String(f.get("result", "")), ["?", DIM])
		var opponent: String = String(c.opponents.get(String(f.get("opponent", "")), {}).get("name", f.get("opponent", "")))
		var how: String = String(f.get("method", ""))
		if f.has("round"):
			how += (", " if how != "" else "") + "R%d" % int(f.round)
		var first: String = "[color=%s][b]%s[/b][/color] vs %s%s" % [(mark[1] as Color).to_html(false), mark[0], opponent, (" · " + how) if how != "" else ""]
		var on: String = String(f.get("card", {}).get("name", "")) if f.get("card") is Dictionary else ""
		if f.get("tournament") is Dictionary:
			on += ", %s" % Tournament.stage_name(int(f.tournament.size), int(f.tournament.stage)).to_lower()
			if String(f.get("medal", "")) != "":
				on += " · [color=%s]%s[/color]" % [(MEDAL_COLOURS.get(String(f.medal), WARN) as Color).to_html(false), String(f.medal)]
		if String(f.get("title", "")) != "":
			on += " · [color=%s]title fight[/color]" % WARN.to_html(false)
		if String(f.get("eliminator", "")) != "":
			on += " · [color=%s]title eliminator[/color]" % WARN.to_html(false)
		if String(f.get("step", "")) == Climb.TRYOUT:
			on += " · [color=%s]tryout[/color]" % GOOD.to_html(false)
		match String(f.get("moved", "")):
			"up":
				on += " · [color=%s]signed up[/color]" % GOOD.to_html(false)
			"down":
				on += " · [color=%s]let go[/color]" % BAD.to_html(false)
		var second: String = "[color=%s]%s · %s%s[/color]" % [DIM.to_html(false), c.date_text(5, int(f.get("week", 0))), "pro" if bool(f.get("pro", false)) else "amateur",
			(" · " + on) if on != "" else ""]
		out.append([first + "\n" + second, String(f.get("card", {}).get("promotion", "")) if f.get("card") is Dictionary else ""])
	return out


func _show_calendar(weeks: Array[Dictionary]) -> void:
	_calendar_lines.clear()
	for child in _calendar.get_children():
		_calendar.remove_child(child)
		child.queue_free()
	for i in weeks.size():
		var entry: Dictionary = weeks[i]
		_calendar_lines.append(calendar_tile_text(entry, i == 0))
		var tile := PanelContainer.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.custom_minimum_size.y = 76.0
		var style: StyleBoxFlat = FightHud._panel_style(NOW if i == 0 else TILE)
		style.set_content_margin_all(10)
		var fight: bool = (entry.events as Array).any(func(e: Dictionary) -> bool: return String(e.kind) == Career.FIGHT_NIGHT)
		if fight:
			style.border_color = CalendarIcon.colour_of(Career.FIGHT_NIGHT)
			style.set_border_width_all(2)
		tile.add_theme_stylebox_override("panel", style)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 4)
		tile.add_child(box)
		var date := FightNightCard._label(15, TEXT if i == 0 else DIM)
		DisplayFont.apply(date, 18)
		date.text = ("THIS WEEK" if i == 0 else "W/C " + String(entry.date).to_upper())
		box.add_child(date)
		for event: Dictionary in entry.events:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)
			var icon := CalendarIcon.new(String(event.kind))
			icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			row.add_child(icon)
			var words := FightNightCard._label(14, CalendarIcon.colour_of(String(event.kind)).lightened(0.15))
			words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			words.text = Career.event_text(event)
			row.add_child(words)
			box.add_child(row)
		_calendar.add_child(tile)


## One calendar week: its Monday ("This week" for the first), then what happens in it.
static func calendar_tile_text(entry: Dictionary, now: bool) -> String:
	var lines: Array[String] = ["[b]%s[/b]" % ("This week" if now else "w/c " + String(entry.date))]
	for event: Dictionary in entry.events:
		var colour: Color = GOOD if String(event.kind) in [Career.HEALED, Career.CLEARED] else (RED_CORNER if String(event.kind) == Career.FIGHT_NIGHT else WARN)
		lines.append("[color=%s]%s[/color]" % [colour.to_html(false), Career.event_text(event)])
	return "\n".join(lines)


func text() -> String:
	var tiles: Array[String] = []
	for line: String in _calendar_lines:
		tiles.append(_plain(line))
	var offer_cards: Array[String] = []
	for id: String in _offer_ids:
		offer_cards.append((_posters[id] as FightPoster).details.get_parsed_text())
	var news: Array[String] = []
	for line: String in _news_lines:
		news.append(_plain(line))
	var fights: Array[String] = []
	for line: String in _fight_lines:
		fights.append(_plain(line))
	return "%s\n%s\n%s\n%s\n%s\n%s\n%s\n%s\n%s\n%s\n%s\n%s" % [_who.text, _line.text, _date.text, _card_text.get_parsed_text(), _week_text.get_parsed_text(), _desk_text.get_parsed_text(),
		"\n".join(news), "\n".join(offer_cards), "\n".join(stable_box.lines), _camp.text if _camp.visible else "", "\n".join(fights), " | ".join(tiles)]


## BBCode with its tags taken out.
static func _plain(bbcode: String) -> String:
	var re := RegEx.create_from_string("\\[[^\\]]*\\]")
	return re.sub(bbcode, "", true)


## For tests: the scrolling parts, top to bottom of each card left to right (the fighter, his stats, this week's news
## and offers, his fights; D340).
func scrolls() -> Array[ScrollContainer]:
	return _scrolls.duplicate()


func focus_first() -> void:
	FightHud.focus_later(_camp if _camp.visible else _week)


func press_week() -> void:
	_week.pressed.emit()


func press_advance() -> void:
	_advance.pressed.emit()


func _rich() -> RichTextLabel:
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	label.add_theme_font_size_override("normal_font_size", 18)
	label.add_theme_color_override("default_color", TEXT)
	return label


## Wraps a card's long part so it scrolls inside the card (mouse wheel or drag) instead of pushing the hub past the bottom
## of the screen (D340). The card's buttons and headings sit outside it and stay put.
func _scroll(content: Control) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	_scrolls.append(scroll)
	return scroll


## A tab on the hub's tab bar (D433).
func _tab(parent: Control, label: String, tip: String) -> Button:
	var b := Button.new()
	b.text = label
	b.tooltip_text = tip
	b.toggle_mode = true
	DisplayFont.apply(b, 22)
	b.custom_minimum_size = Vector2(0.0, 42.0)
	parent.add_child(b)
	return b


## A world tab opens its page over the hub and springs back: the hub stays the tab that's down.
func _tab_back(b: Button) -> void:
	b.set_pressed_no_signal(false)


func _small_tab(parent: Control, label: String, group: ButtonGroup) -> Button:
	var b := Button.new()
	b.text = label
	b.toggle_mode = true
	b.button_group = group
	b.add_theme_font_size_override("font_size", 15)
	parent.add_child(b)
	return b


func _card(min_size: Vector2, padding: int = 22) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = min_size
	var style: StyleBoxFlat = FightHud._panel_style(Color(DashboardLook.GLASS, 0.93))
	style.set_content_margin_all(padding)
	card.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	card.add_child(box)
	return card


func _heading(text_in: String) -> Label:
	var label := FightNightCard._label(20, DIM)
	DisplayFont.apply(label, 20)
	label.text = text_in.to_upper()
	return label


static func _enum(id: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/enums/%s.json" % id))
	return parsed.get("values", {}) if parsed is Dictionary else {}
