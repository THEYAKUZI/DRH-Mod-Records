package mods.ultimate_records;

import brain.clock.GameClock;
import facade.DBFacade;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.text.TextFormatAlign;

/**
 * The tables of the nine Ultimate Rampage maps (A-Z) by the eight heroes. THIS WEEK: the floors the game's
 * server counts for the week, and what they gave. BEST EVER: the deepest ones. COMPARE is drawn from the
 * same pieces, and shares the heroes and maps chosen.
 */
class RecTables {
	/** The views of THIS WEEK and COMPARE: every floor, the board as before, then one per goal (index - 2). */
	static var VIEWS:Array<String> = ["NEW", "ORIGINAL", "CHEST", "GEMS", "TROPHY", "MAX"];

	public static inline final FULL = 0;

	public static inline final PREV = 1;

	/** The cells' style of BEST EVER's ORIGINAL view: as PREV, without the chest. */
	public static inline final BEST = -1;

	/** The cells' style of BEST EVER's NEW view: the number alone, the last floor in yellow. */
	static inline final EVER = -3;

	/** One hero or map chosen: the others' floors, left out and not drawn. */
	public static inline final HIDDEN = -2;

	/** THIS WEEK's ALL column, between the maps and the heroes. */
	static inline final ALL_COLUMN = 56.0;

	/** Where the hero header starts, under the view buttons; the table under it. */
	static inline final HEADER_TOP = 106.0;

	static inline final HEADER = 62.0;

	public static inline final MAP_COLUMN = 168.0;

	/** The small square beside a map's name on THIS WEEK, COMPARE and BEST EVER. */
	static inline final ROW_PICTURE = 22.0;

	var ui:RecUi;

	var facade:DBFacade;

	var store:RecStore;

	var prefs:RecPrefs;

	/** Draws the tab shown again, after a choice changed it. */
	var redraw:Void->Void;

	/** The same for every table, as they share what is picked. */
	var redrawAll:Void->Void;

	/** The heroes and the maps whose floors show alone, as RecPicks lists them. */
	var pickedHeroes:Array<Int> = [];

	var pickedMaps:Array<Int> = [];

	/** Room before the heroes' columns for the ALL square; none in the views as before. */
	var allColumn:Float = 0;

	public function new(ui:RecUi, facade:DBFacade, store:RecStore, prefs:RecPrefs, redraw:Void->Void, redrawAll:Void->Void) {
		this.ui = ui;
		this.facade = facade;
		this.store = store;
		this.prefs = prefs;
		this.redraw = redraw;
		this.redrawAll = redrawAll;
	}

	/** This week's floors, as the game's server keeps them for each hero, in the view chosen. */
	public function week(top:Float):Void {
		var view = viewOf(prefs.view);
		viewButtons(top, view, function(v:Int) {
			prefs.view = v;
			prefs.save();
			redraw();
		});
		var all = weekly();
		// The heroes and maps not chosen are left out of the grid, its counts and the summary.
		var floors = view == PREV ? all : masked(all);
		// A goal's view counts that goal, the others the legendary chests.
		var need = view == FULL || view == PREV ? -1 : view - 2;
		var goal = need >= 0 ? need : 0;
		summary(top + 100, floors, view, MAP_COLUMN - 36);
		grid(top, floors, view, need, view != PREV);
		locked(top, floors);
		footer(gridBottom(top), goal == 0 ? "LEGENDARY" : RecData.GOAL_NAMES[goal], goalCounts(floors, goal), goal, view != PREV);
		var low = RecUi.CY + RecUi.H / 2;
		var line = "LEGENDARY CHESTS AND GEMS: ONCE PER WEEK PER HERO AND MAP, CLAIMABLE AGAIN WITH EACH NEW ASCENSION IN THE SAME WEEK.";
		if (view != PREV && !played(all))
			line = "NO ULTIMATE RAMPAGE FLOOR THIS WEEK YET";
		else if (need >= 0)
			line = RecData.GOAL_NAMES[need] + " THIS WEEK: A CHECK WHERE GOT, THE FLOOR WHERE STILL TO GET (FLOOR " + RecData.GOALS[need]
				+ " GIVES IT). COUNTS: HEROES PER MAP, MAPS PER HERO.";
		note(low - 58, line, weekLeft());
		rewards(low - 34);
	}

	static function played(floors:Array<Array<Int>>):Bool {
		for (column in floors)
			for (floor in column)
				if (floor > 0)
					return true;
		return false;
	}

	/**
	 * The deepest floor ever: this mod's records, and this week's from the server. NEW: as THIS WEEK's, with
	 * heroes and maps to choose. ORIGINAL: the row's deepest in gold, as before.
	 */
	public function ever(top:Float):Void {
		var original = prefs.best == 1;
		ui.pair(["NEW", "ORIGINAL"], top + 44, prefs.best, function(v:Int) {
			prefs.best = v;
			prefs.save();
			redraw();
		});
		var floors = weekly();
		for (h in 0...floors.length)
			for (m in 0...RecData.MAPS.length) {
				var mine = store.bestFloor(RecData.HERO_IDS[h], RecData.MAPS[m]);
				// A hero the account has not got stays out (-1), as on THIS WEEK, so the summary counts only its heroes.
				if (mine > floors[h][m] && floors[h][m] >= 0)
					floors[h][m] = mine;
			}
		if (!original)
			floors = masked(floors);
		// The bottom row, each hero's deepest among what shows; at the top left, how many reached the last floor.
		var deepest:Array<String> = [];
		var cells = 0;
		var maxed = 0;
		for (column in floors) {
			var most = -1;
			for (floor in column) {
				if (floor > most)
					most = floor;
				if (floor >= 0)
					cells++;
				if (floor >= RecData.MAX_FLOOR)
					maxed++;
			}
			deepest.push(most < 0 ? "" : most > 0 ? "" + most : "-");
		}
		var reach = ui.art.text(true, 12, RecUi.ORANGE, MAP_COLUMN, TextFormatAlign.LEFT);
		reach.text = "REACH MAX FLOOR " + RecData.MAX_FLOOR + ":";
		reach.x = ui.left() + 4;
		reach.y = top + 100;
		ui.texts.addChild(reach);
		var count = ui.art.text(true, 12, RecUi.WHITE, MAP_COLUMN, TextFormatAlign.LEFT);
		count.text = maxed + "/" + cells + " (" + percent(maxed, cells) + "%)";
		count.x = ui.left() + 16;
		count.y = top + 118;
		ui.texts.addChild(count);
		grid(top, floors, original ? BEST : EVER, -1, false);
		locked(top, floors);
		footer(gridBottom(top), "DEEPEST", deepest, -1, false);
		note(RecUi.CY + RecUi.H / 2 - 58, "COUNTS THIS WEEK AND EVERY RUN SINCE THIS MOD WAS INSTALLED. MAX POSSIBLE FLOOR IS " + RecData.MAX_FLOOR, "");
	}

	/** The six views of THIS WEEK and COMPARE, in two rows at the top left. */
	public function viewButtons(top:Float, chosen:Int, pick:Int->Void):Void {
		for (v in 0...VIEWS.length)
			ui.button(ui.body, VIEWS[v], ui.left() + 4 + (v % 3) * 60, top + 44 + Std.int(v / 3) * 22, 56, v == chosen, function() {
				if (v != chosen)
					pick(v);
			});
	}

	/** A saved view, or FULL when it is not one. */
	public static function viewOf(saved:Int):Int
		return saved >= 0 && saved < VIEWS.length ? saved : 0;

	/** Each hero's maps past a goal, as "got/maps"; "" for a hero not had (no floor at all, -1) or left out. */
	public static function goalCounts(floors:Array<Array<Int>>, goal:Int):Array<String> {
		var counts:Array<String> = [];
		for (column in floors) {
			var earned = 0;
			var maps = 0;
			for (floor in column) {
				if (floor >= 0)
					maps++;
				if (floor >= RecData.GOALS[goal])
					earned++;
			}
			counts.push(maps == 0 ? "" : earned + "/" + maps);
		}
		return counts;
	}

	/**
	 * The share of the account's hero and map pairs past the goals, at the top left. NEW: every goal in its
	 * color, one under the other. ORIGINAL: the chest alone. A goal's view: that goal alone.
	 */
	public function summary(y:Float, floors:Array<Array<Int>>, view:Int, width:Float):Void {
		var cells = 0;
		var done = [0, 0, 0, 0];
		for (column in floors)
			for (floor in column) {
				if (floor < 0)
					continue;
				cells++;
				for (g in 0...RecData.GOALS.length)
					if (floor >= RecData.GOALS[g])
						done[g]++;
			}
		if (view != FULL) {
			var g = view == PREV ? 0 : view - 2;
			var one = ui.art.text(true, 12, RecUi.WHITE, width, TextFormatAlign.LEFT);
			one.text = share(RecData.GOAL_NAMES[g], done[g], cells);
			RecUi.fitOneLine(one, width, 12);
			one.x = ui.left() + 4;
			one.y = y + 4;
			ui.texts.addChild(one);
			return;
		}
		for (g in 0...RecData.GOALS.length) {
			var label = ui.art.text(true, 11, RecUi.floorColor(RecData.GOALS[g]), width, TextFormatAlign.LEFT);
			label.text = share(RecData.GOAL_NAMES[g], done[g], cells);
			RecUi.fitOneLine(label, width, 11);
			label.x = ui.left() + 4;
			label.y = y + g * 14;
			ui.texts.addChild(label);
		}
	}

	static function percent(done:Int, all:Int):Int
		return all == 0 ? 0 : Math.floor(done * 100 / all);

	/** As "CHEST 72/72 (100%)". */
	public static function share(name:String, done:Int, all:Int):String
		return name + " " + done + "/" + all + " (" + percent(done, all) + "%)";

	/** What a run gives once each floor is cleared: the legendary chest, the gems, the trophy, and the last floor, with their art. */
	function rewards(y:Float):Void {
		var x = ui.left() + 8;
		var icon = new Sprite();
		ui.art.chest(RecUi.SMALL_CHEST, icon, true, false);
		x = reward(icon, "LEGENDARY CHEST: FINISH FLOOR " + RecData.LEGENDARY_FLOOR, x, y);
		icon = new Sprite();
		ui.art.gems(RecUi.SMALL_CHEST, icon);
		x = reward(icon, RecData.GEMS + " GEMS: FINISH FLOOR " + RecData.GEM_FLOOR, x, y);
		icon = new Sprite();
		ui.art.trophy(RecUi.SMALL_CHEST - 2, icon);
		x = reward(icon, "TROPHY: FINISH FLOOR " + RecData.TROPHY_FLOOR, x, y);
		icon = new Sprite();
		ui.art.crown(RecUi.SMALL_CHEST, icon);
		reward(icon, "MAX: FLOOR " + RecData.MAX_FLOOR, x, y);
	}

	/** An icon and its text at `x`; returns where the next one starts. */
	function reward(icon:Sprite, text:String, x:Float, y:Float):Float {
		icon.x = x + RecUi.SMALL_CHEST / 2;
		icon.y = y + 8;
		icon.mouseEnabled = icon.mouseChildren = false;
		ui.body.addChild(icon);
		var label = ui.art.text(false, 10, RecUi.DIM, 240, TextFormatAlign.LEFT);
		label.text = text;
		label.x = x + RecUi.SMALL_CHEST + 4;
		label.y = y;
		ui.texts.addChild(label);
		return label.x + label.textWidth + 28;
	}

	/** The week's score of each hero on each map, by column then map: -1 for a hero the account has not got. */
	public function weekly():Array<Array<Int>> {
		var info = facade.dbAccountInfo == null ? null : facade.dbAccountInfo.localFriendInfo;
		var floors:Array<Array<Int>> = [];
		for (h in 0...RecData.HERO_IDS.length) {
			var column:Array<Int> = [];
			for (m in 0...RecData.MAPS.length) {
				var hero = ui.owned[h];
				if (hero == null)
					column.push(-1);
				else if (info == null)
					column.push(0);
				else {
					var id:Int = hero.id;
					column.push(info.getIIAvatarScoreForNode(id, RecData.MAP_IDS[m]));
				}
			}
			floors.push(column);
		}
		return floors;
	}

	/** Where a table's rows end, for the row under them. */
	public inline function gridBottom(top:Float):Float
		return top + HEADER_TOP + HEADER + RecUi.ROW * RecData.MAPS.length + 4;

	/**
	 * `floors` with every hero and map but the ones picked left out (HIDDEN), as a copy: the week's and the
	 * friend's stay whole. The same `floors` when everything shows.
	 */
	public function masked(floors:Array<Array<Int>>):Array<Array<Int>> {
		if (pickedHeroes.length == 0 && pickedMaps.length == 0)
			return floors;
		return [
			for (h in 0...floors.length) [
				for (m in 0...floors[h].length)
					RecPicks.shows(pickedHeroes, h) && RecPicks.shows(pickedMaps, m) ? floors[h][m] : HIDDEN
			]
		];
	}

	/** Shows only some heroes and maps, on every table. */
	function pick(heroes:Array<Int>, maps:Array<Int>):Void {
		pickedHeroes = heroes;
		pickedMaps = maps;
		redrawAll();
	}

	/** The hero header of the views as before: each hero's icon over its name, nothing to click. */
	function heroNames(top:Float):Float {
		allColumn = 0;
		var headerTop = top + HEADER_TOP;
		for (h in 0...RecData.HERO_IDS.length) {
			ui.heroIcon(h, columnX(h), headerTop + RecUi.ICON / 2, RecUi.ICON);
			var name = ui.art.text(true, 10, ui.owned[h] == null ? RecUi.DIM : RecUi.WHITE, columnWidth(), TextFormatAlign.CENTER);
			name.multiline = true;
			name.wordWrap = true;
			name.height = 30;
			name.text = RecData.HERO_NAMES[h];
			name.x = columnX(h) - columnWidth() / 2;
			name.y = headerTop + RecUi.ICON + 2;
			ui.texts.addChild(name);
		}
		return headerTop + HEADER;
	}

	/**
	 * The hero header to choose from: each hero's icon in a square, its name on hover, ALL in its own column
	 * before them, and the game's arrows at both ends. The heroes left out are faded.
	 */
	public function heroChoice(top:Float):Float {
		allColumn = ALL_COLUMN;
		var headerTop = top + HEADER_TOP;
		var centreY = headerTop + 29;
		var values = [for (h in -1...RecData.HERO_IDS.length) h];
		for (h in values) {
			var lit = RecPicks.lit(pickedHeroes, h);
			var x = h < 0 ? ui.left() + MAP_COLUMN + allColumn / 2 : columnX(h);
			var square = ui.tile(x - RecUi.TILE / 2, centreY - RecUi.TILE / 2, lit, function(ctrl:Bool) {
				if (h >= 0 || !lit)
					pick(RecPicks.clicked(pickedHeroes, h, ctrl), pickedMaps);
			});
			if (h < 0) {
				ui.tileLabel(square, "ALL", 14);
				continue;
			}
			var icon = ui.heroArt(h, RecUi.ICON);
			icon.x = icon.y = RecUi.TILE / 2;
			square.addChild(icon);
			if (!RecPicks.shows(pickedHeroes, h))
				square.alpha = 0.4;
			ui.hover(square, RecData.HERO_NAMES[h], "", RecUi.TILE);
		}
		ui.arrows(ui.left() + MAP_COLUMN - 14, ui.right() + 14, centreY, function(step:Int) pick(RecPicks.stepped(values, pickedHeroes, step), pickedMaps));
		return headerTop + HEADER;
	}

	/**
	 * The table of maps (A-Z) by heroes, its cells in a `style`: FULL, PREV, a goal's view, BEST or EVER. `need`:
	 * the goal's index in a goal's view, else -1. With `counts`, each map's name has on its right the heroes
	 * past the goal (the legendary chest when `need` is -1), with a green check once all are. PREV and BEST
	 * are the board as before: no hero or map to choose, no map pictures.
	 */
	public function grid(top:Float, floors:Array<Array<Int>>, style:Int, need:Int, counts:Bool):Void {
		var x0 = ui.left();
		var x1 = ui.right();
		var plain = style == PREV || style == BEST;
		var rowsTop = plain ? heroNames(top) : heroChoice(top);
		var goal = need >= 0 ? RecData.GOALS[need] : RecData.GOALS[0];
		var order = RecData.order();
		for (r in 0...order.length) {
			var m = order[r];
			var y = rowsTop + RecUi.ROW * r;
			if (r % 2 == 0)
				ui.stripe(x0, y, x1 - x0, RecUi.ROW);
			var done = 0;
			var all = 0;
			var most = 0;
			for (h in 0...floors.length) {
				var floor = floors[h][m];
				if (floor > most)
					most = floor;
				if (floor >= 0) {
					all++;
					if (floor >= goal)
						done++;
				}
			}
			mapName(m, y, done, all, counts, plain);
			for (h in 0...floors.length)
				cell(columnX(h), y, floors[h][m], style, need, most);
		}
	}

	/**
	 * A map's name; with `counts`, its count on the right of its column, with a green check when complete.
	 * Unless `plain`, its picture before it, and a click on either picks that map (see `clicked`): its picture
	 * edged in gold, the others faded.
	 */
	public function mapName(m:Int, y:Float, done:Int, all:Int, counts:Bool, plain:Bool):Void {
		var x = ui.left();
		var indent = 8.0;
		var leftOut = !plain && !RecPicks.shows(pickedMaps, m);
		if (!plain) {
			var chosen = pickedMaps.indexOf(m) >= 0;
			var choice = new Sprite();
			choice.graphics.beginFill(0x000000, 0);
			choice.graphics.drawRect(0, 0, MAP_COLUMN - 56, RecUi.ROW);
			choice.graphics.endFill();
			choice.x = x;
			choice.y = y;
			choice.buttonMode = true;
			choice.mouseChildren = false;
			var picture = new Sprite();
			picture.x = 4;
			picture.y = (RecUi.ROW - ROW_PICTURE) / 2;
			if (ui.art.mapPicture(m, ROW_PICTURE, picture)) {
				picture.graphics.lineStyle(chosen ? 2 : 1, RecUi.GOLD, chosen ? 1 : 0.5);
				picture.graphics.drawRect(-0.5, -0.5, ROW_PICTURE + 1, ROW_PICTURE + 1);
				choice.addChild(picture);
				indent = ROW_PICTURE + 10;
			}
			if (leftOut)
				picture.alpha = 0.4;
			choice.addEventListener(MouseEvent.CLICK, function(event:MouseEvent) {
				event.stopPropagation();
				pick(pickedHeroes, RecPicks.clicked(pickedMaps, m, event.ctrlKey));
			});
			ui.body.addChild(choice);
		}
		// Up to where the count's digits start.
		var width = MAP_COLUMN - 56 - indent;
		var name = ui.art.text(true, 13, leftOut ? RecUi.DIM : RecUi.GOLD, width, TextFormatAlign.LEFT);
		name.text = RecData.MAP_NAMES[m];
		RecUi.fitOneLine(name, width, 13);
		name.x = x + indent;
		if (leftOut)
			name.alpha = 0.6;
		RecUi.centre(name, y);
		ui.texts.addChild(name);
		if (!counts || leftOut)
			return;
		var complete = all > 0 && done == all;
		var count = ui.art.text(true, 12, complete ? RecUi.GREEN : RecUi.WHITE, 44, TextFormatAlign.RIGHT);
		count.text = done + "/" + all;
		count.x = x + MAP_COLUMN - 70;
		RecUi.centre(count, y);
		ui.texts.addChild(count);
		if (complete)
			ui.check(x + MAP_COLUMN - 14, y + RecUi.ROW / 2);
	}

	/**
	 * A floor in a style. FULL (NEW): its goal's color and the icon of the best goal reached (a grey chest
	 * below the chest). PREV (ORIGINAL): white, the row's deepest in gold, the chest bright once earned. A
	 * goal's view: a green check once reached, else the floor in white, no icon. BEST: as PREV without the chest.
	 * EVER: white, the last floor in yellow, no icon.
	 */
	function cell(x:Float, y:Float, floor:Int, style:Int, need:Int, most:Int):Void {
		// Left out, or a hero not had: its column has a note instead.
		if (floor < 0)
			return;
		if (need >= 0 && floor >= RecData.GOALS[need]) {
			ui.check(x, y + RecUi.ROW / 2);
			return;
		}
		var withIcon = style == FULL || style == PREV;
		var color = RecUi.WHITE;
		if (floor <= 0)
			color = RecUi.DIM;
		else if (style == FULL)
			color = RecUi.floorColor(floor);
		else if (style == EVER && floor >= RecData.MAX_FLOOR || (style == PREV || style == BEST) && floor == most)
			color = RecUi.GOLD;
		var number = ui.art.text(false, 15, color, 44, withIcon ? TextFormatAlign.RIGHT : TextFormatAlign.CENTER);
		number.text = floor > 0 ? "" + floor : "-";
		number.x = withIcon ? x - 40 : x - 22;
		RecUi.centre(number, y);
		ui.texts.addChild(number);
		if (!withIcon)
			return;
		var icon = new Sprite();
		icon.x = x + 14;
		icon.y = y + RecUi.ROW / 2;
		var best = style == PREV ? (floor >= RecData.GOALS[0] ? 0 : -1) : RecData.bestGoal(floor);
		ui.goalIcon(best < 0 ? 0 : best, RecUi.SMALL_CHEST, icon, best >= 0);
		ui.body.addChild(icon);
	}

	/**
	 * The bottom row: a value per hero, "" for one left out or not had; with `goal` (its index, else -1), that goal's icon beside each count.
	 * With `checks`, a count of every map turns green with a check.
	 */
	public function footer(y:Float, title:String, values:Array<String>, goal:Int, checks:Bool):Void {
		var chests = goal >= 0;
		var x0 = ui.left();
		var line = new Sprite();
		line.graphics.lineStyle(1.5, RecUi.GOLD, 0.6);
		line.graphics.moveTo(x0, y);
		line.graphics.lineTo(ui.right(), y);
		ui.body.addChild(line);
		var label = ui.art.text(true, 11, RecUi.GOLD, MAP_COLUMN, TextFormatAlign.LEFT);
		label.text = title;
		label.x = x0 + 8;
		RecUi.centre(label, y + 2);
		ui.texts.addChild(label);
		for (h in 0...values.length) {
			if (values[h] == "")
				continue;
			var x = columnX(h);
			// Every map done: the count in green with a check.
			var count = values[h].split("/");
			var complete = checks && chests && count.length == 2 && count[0] == count[1];
			var color = complete ? RecUi.GREEN : values[h] == "-" ? RecUi.DIM : RecUi.WHITE;
			var value = ui.art.text(false, 14, color, 50, chests ? TextFormatAlign.RIGHT : TextFormatAlign.CENTER);
			value.text = values[h];
			value.x = chests ? x - 46 : x - 25;
			RecUi.centre(value, y + 2);
			ui.texts.addChild(value);
			if (complete)
				ui.check(x - 34, y + 2 + RecUi.ROW / 2);
			if (chests) {
				var icon = new Sprite();
				icon.x = x + 14;
				icon.y = y + 2 + RecUi.ROW / 2;
				ui.goalIcon(goal, RecUi.SMALL_CHEST, icon, true);
				ui.body.addChild(icon);
			}
		}
	}

	/** Until the week's rollover, as the game's world map counts it. */
	function weekLeft():String {
		var seconds = GameClock.getTimeToEpoch();
		if (seconds <= 0)
			return "";
		var days = Std.int(seconds / 86400);
		var hours = Std.int((seconds - days * 86400) / 3600);
		var minutes = Std.int((seconds - days * 86400 - hours * 3600) / 60);
		return "NEW WEEK IN " + (days > 0 ? days + "D " + hours + "H" : hours + "H " + minutes + "M");
	}

	inline function columnWidth():Float
		return (ui.right() - ui.left() - MAP_COLUMN - allColumn) / RecData.HERO_IDS.length;

	/** The centre of a hero's column. */
	public inline function columnX(h:Int):Float
		return ui.left() + MAP_COLUMN + allColumn + columnWidth() * h + columnWidth() / 2;

	/** Whether these floors are of a hero not had: no floor at all (-1), and not just left out. */
	public static function notHad(column:Array<Int>):Bool {
		var most = HIDDEN;
		for (floor in column)
			if (floor > most)
				most = floor;
		return most == -1;
	}

	/** Your heroes not unlocked yet: a note in each one's empty column, with what the shop asks. */
	public function locked(top:Float, floors:Array<Array<Int>>):Void {
		for (h in 0...floors.length)
			if (notHad(floors[h])) {
				var price = ui.art.heroPrice(RecData.HERO_IDS[h]);
				columnNote(top, h, "NOT UNLOCKED YET\n\nBUY IT IN THE SHOP" + (price == "" ? "" : "\n\n" + price), RecUi.GOLD);
			}
	}

	/** A note in the middle of a hero's column, from the header to the table's end. */
	public function columnNote(top:Float, h:Int, text:String, color:Int):Void {
		var note = ui.art.text(false, 11, color, columnWidth() - 6, TextFormatAlign.CENTER);
		note.multiline = true;
		note.wordWrap = true;
		note.text = text;
		note.height = note.textHeight + 6;
		note.x = columnX(h) - note.width / 2;
		var rowsTop = top + HEADER_TOP + HEADER;
		note.y = rowsTop + (gridBottom(top) - rowsTop - note.height) / 2;
		ui.texts.addChild(note);
	}

	/** A line under the table: an explanation on the left, something to watch on the right. */
	function note(y:Float, explanation:String, watchText:String):Void {
		var width = ui.right() - ui.left();
		var text = ui.art.text(false, 10, RecUi.DIM, width, TextFormatAlign.LEFT);
		text.text = explanation;
		text.x = ui.left() + 8;
		text.y = y;
		ui.texts.addChild(text);
		if (watchText == "")
			return;
		var watch = ui.art.text(true, 11, RecUi.GOLD, width, TextFormatAlign.RIGHT);
		watch.text = watchText;
		watch.x = ui.left() - 8;
		watch.y = y - 1;
		ui.texts.addChild(watch);
	}
}
