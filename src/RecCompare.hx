package mods.ultimate_records;

import brain.clock.GameClock;
import haxe.Json;
import openfl.text.TextField;
import openfl.text.TextFormatAlign;

/** COMPARE: your week beside a friend's, which the friend copies as text and you paste. */
class RecCompare {
	/** The longest clipboard text read as a friend's records. */
	static inline final PASTE_LIMIT = 4000;

	/** A friend's week, by board column then map, as last pasted (kept in the prefs until RESET); null before. */
	var friend:Null<Array<Array<Int>>>;

	/** What the last COPY or PASTE did, under the compare table. */
	var status:String = "";

	var statusLabel:Null<TextField>;

	/** How COPY and PASTE go together, in the status's place until one is pressed. */
	var statusHint:Null<TextField>;

	var ui:RecUi;

	var tables:RecTables;

	var prefs:RecPrefs;

	/** Draws the tab again, after a choice changed it. */
	var redraw:Void->Void;

	public function new(ui:RecUi, tables:RecTables, prefs:RecPrefs, redraw:Void->Void) {
		this.ui = ui;
		this.tables = tables;
		this.prefs = prefs;
		this.redraw = redraw;
		friend = prefs.friend;
		if (friend != null && prefs.friendWeekEnds > 0 && prefs.friendWeekEnds < Date.now().getTime())
			status = "YOUR FRIEND'S RECORDS ARE FROM AN OLDER WEEK";
	}

	/**
	 * THIS WEEK's six views. NEW: both floors everywhere, yours green, theirs blue. ORIGINAL: the friend's
	 * week (yours before a paste) as the board was before. A goal's view: a green check where you both got
	 * it, else both floors. Your week is copied with COPY MINE, a friend's read from the clipboard with
	 * PASTE FRIEND, on the player's press only.
	 */
	public function build(top:Float):Void {
		var view = RecTables.viewOf(prefs.mode);
		tables.viewButtons(top, view, function(v:Int) {
			prefs.mode = v;
			prefs.save();
			redraw();
		});
		if (view == RecTables.PREV)
			oneWeek(top);
		else
			pairs(top, tables.masked(tables.weekly()), view);
		var y = RecUi.CY + RecUi.H / 2 - 34;
		var x = ui.left();
		ui.button(ui.body, "COPY MINE", x + 4, y, 96, false, copyMine);
		ui.button(ui.body, "PASTE FRIEND", x + 104, y, 104, false, pasteFriend);
		ui.button(ui.body, "RESET", x + 212, y, 64, false, resetFriend);
		// Up to the full screen button.
		var width = ui.right() - x - 284 - 120;
		statusLabel = ui.art.text(true, 11, RecUi.GOLD, width, TextFormatAlign.LEFT);
		statusLabel.text = status;
		statusLabel.x = x + 284;
		statusLabel.y = y;
		ui.texts.addChild(statusLabel);
		statusHint = null;
		if (status != "")
			return;
		// Until a COPY or PASTE, how the two buttons go together.
		statusHint = ui.art.text(false, 10, RecUi.DIM, width, TextFormatAlign.LEFT);
		statusHint.multiline = true;
		statusHint.height = 32;
		statusHint.text = "YOUR FRIEND PRESSES COPY MINE AND SENDS YOU THE TEXT.\nCOPY IT, THEN PRESS PASTE FRIEND. IT STAYS UNTIL RESET.";
		statusHint.x = x + 284;
		statusHint.y = y - 5;
		ui.texts.addChild(statusHint);
	}

	/** ORIGINAL: one week as the board was before, your friend's once pasted. */
	function oneWeek(top:Float):Void {
		var mine = friend == null;
		var floors = mine ? tables.weekly() : friend;
		var whose = mine ? "YOUR WEEK" : "YOUR FRIEND'S WEEK";
		var color = mine ? RecUi.GREEN : RecUi.BLUE;
		tables.summary(top + 100, floors, RecTables.PREV, RecTables.MAP_COLUMN - 36);
		var label = ui.art.text(true, 12, color, RecTables.MAP_COLUMN, TextFormatAlign.LEFT);
		label.text = whose;
		label.x = ui.left() + 4;
		label.y = top + 122;
		ui.texts.addChild(label);
		tables.grid(top, floors, RecTables.PREV, -1, false);
		if (mine)
			tables.locked(top, floors);
		else
			friendLocked(top, floors, null);
		var bottom = tables.gridBottom(top);
		tables.footer(bottom, "LEGENDARY", RecTables.goalCounts(floors, 0), 0, false);
		legend(bottom + RecUi.ROW + 6, [{text: mine ? "YOUR WEEK: PASTE A FRIEND'S TO SEE THEIRS HERE" : whose, color: color}]);
	}

	/** Your friend's heroes not unlocked yet: a note in each one's column, unless yours (`mine`) has one already. */
	function friendLocked(top:Float, theirs:Array<Array<Int>>, mine:Null<Array<Array<Int>>>):Void {
		for (h in 0...theirs.length)
			if (RecTables.notHad(theirs[h]) && (mine == null || !RecTables.notHad(mine[h])))
				tables.columnNote(top, h, "NOT UNLOCKED YET\n\nBY YOUR FRIEND", RecUi.BLUE);
	}

	/** Lines under a table, one under the other, each in its color. */
	function legend(y:Float, lines:Array<Dynamic>):Void {
		for (i in 0...lines.length) {
			var label = ui.art.text(true, 11, lines[i].color, RecUi.W - 2 * RecUi.MARGIN, TextFormatAlign.LEFT);
			label.text = lines[i].text;
			label.x = ui.left() + 8;
			label.y = y + i * 15;
			ui.texts.addChild(label);
		}
	}

	/** The compare's FULL and goal views: both floors per hero and map, and the counts. */
	function pairs(top:Float, mine:Array<Array<Int>>, view:Int):Void {
		var need = view == RecTables.FULL ? -1 : view - 2;
		var goal = RecData.GOALS[need >= 0 ? need : 0];
		var rowsTop = tables.heroChoice(top);
		var order = RecData.order();
		var you = 0, yours = 0, them = 0, theirs = 0, together = 0;
		for (r in 0...order.length) {
			var m = order[r];
			var y = rowsTop + RecUi.ROW * r;
			if (r % 2 == 0)
				ui.stripe(ui.left(), y, ui.right() - ui.left(), RecUi.ROW);
			var done = 0;
			var all = 0;
			for (h in 0...mine.length) {
				var a = mine[h][m];
				var b = friend == null || a == RecTables.HIDDEN ? -1 : friend[h][m];
				if (a >= 0) {
					yours++;
					if (a >= goal)
						you++;
				}
				if (b >= 0) {
					theirs++;
					if (b >= goal)
						them++;
				}
				// Only the heroes you both have (you alone, before a paste).
				if (a < 0 || (friend != null && b < 0))
					continue;
				all++;
				var got = a >= goal && (friend == null || b >= goal);
				if (got)
					done++;
				else
					together++;
				// A goal's view: a check once you both got it. FULL: both floors always.
				if (got && need >= 0)
					ui.check(tables.columnX(h), y + RecUi.ROW / 2);
				else
					pairCell(tables.columnX(h), y, a, friend == null ? RecTables.HIDDEN : b);
			}
			tables.mapName(m, y, done, all, true, false);
		}
		tables.locked(top, mine);
		if (friend != null)
			friendLocked(top, tables.masked(friend), mine);
		var lines = [
			{text: RecTables.share("YOU", you, yours), color: RecUi.GREEN},
			{text: friend == null ? "FRIEND -" : RecTables.share("FRIEND", them, theirs), color: RecUi.BLUE},
			{text: "TO DO " + together, color: RecUi.GOLD}
		];
		for (i in 0...lines.length) {
			var label = ui.art.text(true, 11, lines[i].color, RecTables.MAP_COLUMN - 36, TextFormatAlign.LEFT);
			label.text = lines[i].text;
			RecUi.fitOneLine(label, RecTables.MAP_COLUMN - 36, 11);
			label.x = ui.left() + 4;
			label.y = top + 100 + i * 14;
			ui.texts.addChild(label);
		}
		// The bottom row: per hero, the maps where you both got the goal (you alone, before a paste), with its icon.
		var g = need >= 0 ? need : 0;
		var both:Array<Array<Int>> = [];
		for (h in 0...mine.length)
			both.push([for (m in 0...mine[h].length) bothFloor(h, m, mine[h][m])]);
		var bottom = tables.gridBottom(top);
		tables.footer(bottom, friend == null ? "YOU" : "BOTH", RecTables.goalCounts(both, g), g, true);
		var name = RecData.GOAL_NAMES[g];
		legend(bottom + RecUi.ROW + 6, [
			{text: "GREEN IS YOUR FLOOR", color: RecUi.GREEN},
			{text: friend == null ? "BLUE IS YOUR FRIEND'S FLOOR, ONCE PASTED" : "BLUE IS YOUR FRIEND'S FLOOR", color: RecUi.BLUE},
			{
				text: (need >= 0 ? "CHECK: " + (friend == null ? "YOU GOT IT" : "YOU BOTH GOT IT") + ". " : "") + name + ": FLOOR " + goal
					+ (need >= 0 ? "" : " (BOTTOM ROW)"),
				color: RecUi.DIM
			}
		]);
	}

	/** The floor you both reached: the lower one, yours alone before a paste, -1 when one of you has not got the hero. */
	function bothFloor(h:Int, m:Int, mine:Int):Int {
		if (friend == null || mine < 0)
			return mine;
		return friend[h][m] < mine ? friend[h][m] : mine;
	}

	static function floorText(floor:Int):String
		return floor > 0 ? "" + floor : "-";

	/**
	 * Your floor in green and your friend's in blue, either side of a bar, centred in the hero's column;
	 * yours alone, centred, before a paste (`theirs` HIDDEN).
	 */
	function pairCell(x:Float, y:Float, mine:Int, theirs:Int):Void {
		if (theirs == RecTables.HIDDEN) {
			var alone = ui.art.text(false, 15, RecUi.GREEN, 44, TextFormatAlign.CENTER);
			alone.text = floorText(mine);
			alone.x = x - 22;
			RecUi.centre(alone, y);
			ui.texts.addChild(alone);
			return;
		}
		var you = ui.art.text(false, 15, RecUi.GREEN, 40, TextFormatAlign.RIGHT);
		you.text = floorText(mine);
		you.x = x - 46;
		RecUi.centre(you, y);
		ui.texts.addChild(you);
		var bar = ui.art.text(false, 13, RecUi.DIM, 12, TextFormatAlign.CENTER);
		bar.text = "|";
		bar.x = x - 6;
		RecUi.centre(bar, y);
		ui.texts.addChild(bar);
		var them = ui.art.text(false, 15, RecUi.BLUE, 40, TextFormatAlign.LEFT);
		them.text = floorText(theirs);
		them.x = x + 6;
		RecUi.centre(them, y);
		ui.texts.addChild(them);
	}

	/** Your week as text on the clipboard, for a friend to paste. */
	function copyMine():Void {
		var floors = tables.weekly();
		var maps:Dynamic = {};
		for (m in 0...RecData.MAPS.length)
			Reflect.setField(maps, RecData.MAPS[m], [for (h in 0...floors.length) floors[h][m]]);
		var text = Json.stringify({
			mod: "ultimate_records",
			version: 1,
			weekEnds: Date.now().getTime() + GameClock.getTimeToEpoch() * 1000.0,
			heroes: RecData.HERO_CONSTANTS,
			week: maps
		});
		setStatus(Clip.write(text) ? "COPIED: SEND IT TO A FRIEND" : "COULD NOT COPY");
	}

	/** A friend's week from the clipboard, checked, then kept in the prefs until RESET or the next paste. */
	function pasteFriend():Void {
		var text = Clip.read();
		if (text == null || StringTools.trim(text) == "") {
			setStatus("THE CLIPBOARD HAS NO TEXT");
			return;
		}
		if (text.length > PASTE_LIMIT) {
			setStatus("NOT ULTIMATE RECORDS TEXT");
			return;
		}
		var floors:Null<Array<Array<Int>>> = null;
		var old = false;
		var ends = 0.0;
		try {
			var data:Dynamic = Json.parse(text);
			if (data != null && data.mod == "ultimate_records" && Std.isOfType(data.heroes, Array) && data.week != null) {
				var heroes:Array<Dynamic> = data.heroes;
				floors = [for (h in 0...RecData.HERO_IDS.length) [for (m in 0...RecData.MAPS.length) -1]];
				for (m in 0...RecData.MAPS.length) {
					var value:Dynamic = Reflect.field(data.week, RecData.MAPS[m]);
					if (!Std.isOfType(value, Array))
						continue;
					var list:Array<Dynamic> = value;
					for (i in 0...Std.int(Math.min(list.length, heroes.length))) {
						var h = RecData.HERO_CONSTANTS.indexOf(Std.string(heroes[i]));
						var floor = Std.parseInt(Std.string(list[i]));
						if (h >= 0 && floor != null)
							floors[h][m] = floor < -1 ? -1 : floor > RecData.MAX_FLOOR ? RecData.MAX_FLOOR : floor;
					}
				}
				ends = Std.parseFloat(Std.string(data.weekEnds));
				if (Math.isNaN(ends))
					ends = 0;
				old = ends > 0 && ends < Date.now().getTime();
			}
		} catch (error:Dynamic) {
			floors = null;
		}
		if (floors == null) {
			setStatus("NOT ULTIMATE RECORDS TEXT");
			return;
		}
		friend = floors;
		prefs.friend = floors;
		prefs.friendWeekEnds = ends;
		prefs.save();
		status = old ? "PASTED, BUT FROM AN OLDER WEEK" : "FRIEND'S RECORDS PASTED AND SAVED";
		redraw();
	}

	/** Forgets the friend's records pasted. */
	function resetFriend():Void {
		if (friend == null) {
			setStatus("NO FRIEND'S RECORDS TO RESET");
			return;
		}
		friend = null;
		prefs.friend = null;
		prefs.friendWeekEnds = 0;
		prefs.save();
		status = "FRIEND'S RECORDS RESET";
		redraw();
	}

	function setStatus(text:String):Void {
		status = text;
		if (statusLabel != null)
			statusLabel.text = text;
		if (statusHint != null)
			statusHint.visible = false;
	}
}
