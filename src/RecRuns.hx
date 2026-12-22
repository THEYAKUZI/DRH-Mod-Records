package mods.ultimate_records;

import mods.api.account.Inventory;
import mods.api.account.Weapon;
import openfl.display.DisplayObject;
import openfl.display.DisplayObjectContainer;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import openfl.text.TextFormatAlign;
import uI.inventory.UIWeaponTooltip;

/**
 * RECENT RUNS: this week's runs or last week's, newest or oldest first, RUNS_PAGE to a page, scrolled with
 * the mouse wheel or a bar. NEW: the runs counted, heroes and maps to choose, and each run's loadout and kill
 * switches. ORIGINAL: the list alone.
 */
class RecRuns {
	/** A run's row in RECENT RUNS' NEW view, tall enough for its loadout icons. */
	static inline final RUN_ROW = 36.0;

	/** A loadout icon's square. */
	static inline final KIT_ICON = 30.0;

	/** From one loadout icon to the next. */
	static inline final KIT_STEP = 33.0;

	/** RECENT RUNS' runs to a page; the page scrolls. */
	static inline final RUNS_PAGE = 20;

	/** A map's picture in its square. */
	static inline final MAP_PICTURE = 38.0;

	/** RECENT RUNS' hero and map choices: room for each arrow, and its height. */
	static inline final ARROW_ROOM = 40.0;

	static inline final DAY = 86400000.0;

	var ui:RecUi;

	var store:RecStore;

	var prefs:RecPrefs;

	/** The account's storage: where a run's weapons that no hero carries now are found. */
	var inventory:Inventory;

	/** Where the game shows the weapon tooltips: over the board. */
	var tooltipLayer:DisplayObjectContainer;

	/** Draws the tab again, after a choice changed it. */
	var redraw:Void->Void;

	/** This week's runs and last week's, read once per board; null until the tab shows. */
	var weeks:Null<Array<Array<RecRun>>>;

	var page:Int = 0;

	/** The heroes and the maps whose runs show, as RecPicks lists them. */
	var heroes:Array<Int> = [];

	var maps:Array<Int> = [];

	/** Weapon tooltip frames turned over to open under their icon, and where each was before. */
	var turnedBacks:Array<DisplayObject> = [];

	var turnedYs:Array<Float> = [];

	public function new(ui:RecUi, store:RecStore, prefs:RecPrefs, inventory:Inventory, tooltipLayer:DisplayObjectContainer, redraw:Void->Void) {
		this.ui = ui;
		this.store = store;
		this.prefs = prefs;
		this.inventory = inventory;
		this.tooltipLayer = tooltipLayer;
		this.redraw = redraw;
	}

	public function build(top:Float):Void {
		var original = prefs.recent == 1;
		ui.pair(["NEW", "ORIGINAL"], top + 44, prefs.recent, function(v:Int) {
			prefs.recent = v;
			prefs.save();
			redraw();
		});
		ui.pair(["THIS WEEK", "LAST WEEK"], top + 66, prefs.lastWeek ? 1 : 0, function(w:Int) {
			prefs.lastWeek = w == 1;
			prefs.save();
			firstPage();
		});
		if (weeks == null)
			weeks = store.weeks();
		var x0 = ui.left();
		var x1 = ui.right();
		var all = weeks[prefs.lastWeek ? 1 : 0];
		if (!original) {
			all = [
				for (run in all)
					if (RecPicks.shows(heroes, RecData.HERO_IDS.indexOf(run.hero)) && RecPicks.shows(maps, RecData.MAPS.indexOf(run.map))) run
			];
			glance(all, top + 94, prefs.lastWeek ? "LAST WEEK" : "THIS WEEK");
			choices(x0 + 284, x1, top + 94);
		}
		var pages = Std.int(Math.max(1, Math.ceil(all.length / RUNS_PAGE)));
		page = Std.int(Math.min(page, pages - 1));
		// This page's runs, in the order chosen.
		var shown:Array<RecRun> = [];
		for (k in page * RUNS_PAGE...Std.int(Math.min(all.length, (page + 1) * RUNS_PAGE)))
			shown.push(all[prefs.oldest ? all.length - 1 - k : k]);
		// HERO, MAP, FLOOR, TIME, WHEN (its right edge), and NEW's LOADOUT and KILL SWITCHES.
		var heads = ["HERO", "MAP", "FLOOR", "TIME", "", "LOADOUT", "KILL SWITCHES"];
		var columns = original ? [x0 + 8, x0 + 230, x0 + 400, x0 + 540, x1 - 8] : [x0 + 8, x0 + 150, x0 + 262, x0 + 352, x1 - 8, x0 + 414, x1 - 224];
		var headTop = original ? top + 96 : top + 200;
		for (i in 0...columns.length) {
			var head = ui.art.text(true, 11, RecUi.GOLD, 150, TextFormatAlign.LEFT);
			head.text = heads[i];
			head.x = columns[i];
			head.y = headTop;
			ui.texts.addChild(head);
		}
		// WHEN's header is also the order: pressed, it turns between newest and oldest first.
		ui.button(ui.body, prefs.oldest ? "OLDEST FIRST" : "NEWEST FIRST", x1 - 84, headTop - 1, 76, true, function() {
			prefs.oldest = !prefs.oldest;
			prefs.save();
			firstPage();
		});
		var low = RecUi.CY + RecUi.H / 2;
		var listTop = headTop + 22;
		var viewHeight = low - 50 - listTop;
		var row = original ? RecUi.ROW : RUN_ROW;
		// The rows go in their own layers, scrolled under a mask: the pieces they use add to the ui's.
		var outerBody = ui.body;
		var outerTexts = ui.texts;
		var rows = new Sprite();
		ui.body = rows;
		ui.texts = ui.art.labels();
		var weapons = original || shown.length == 0 ? null : accountWeapons();
		var now = Date.now().getTime();
		// Empty, the table keeps its stripes, with a word in the middle.
		var lines = Std.int(Math.max(shown.length, Math.floor(viewHeight / row)));
		for (i in 0...lines) {
			var y = listTop + row * i;
			if (i % 2 == 0)
				ui.stripe(x0, y, x1 - x0, row);
			if (i < shown.length)
				runRow(shown[i], columns, y, row, weapons, now);
		}
		if (shown.length == 0) {
			var empty = ui.art.text(true, 14, RecUi.DIM, x1 - x0, TextFormatAlign.CENTER);
			empty.text = prefs.lastWeek ? "NO RUNS LAST WEEK" : "NO RUNS THIS WEEK YET. THEY SHOW UP HERE AS YOU PLAY";
			if (!original && heroes.length + maps.length > 0)
				empty.text = "NO RUNS FOR THE HEROES AND MAPS CHOSEN";
			empty.x = x0;
			empty.y = listTop + viewHeight / 2 - 12;
			ui.texts.addChild(empty);
		}
		rows.addChild(ui.texts);
		ui.body = outerBody;
		ui.texts = outerTexts;
		scroller(rows, x0, x1, listTop, viewHeight, row * lines);
		pager(pages, low - 24);
	}

	/** The list changed: drawn again from its first page. */
	function firstPage():Void {
		page = 0;
		redraw();
	}

	/** A run's row; without `weapons`, ORIGINAL's, a size bigger and without its loadout. */
	function runRow(run:RecRun, columns:Array<Float>, y:Float, row:Float, weapons:Null<Map<String, Weapon>>, now:Float):Void {
		var art = ui.art;
		var small = weapons == null ? 0 : 1;
		// The text rows' top, so a taller row keeps its texts in the middle.
		var textY = y + (row - RecUi.ROW) / 2;
		var h = RecData.HERO_IDS.indexOf(run.hero);
		if (h >= 0)
			ui.heroIcon(h, columns[0] + 11, y + row / 2, 22);
		ui.add(art.text(true, 12 - small, RecUi.WHITE, columns[1] - columns[0] - 32, TextFormatAlign.LEFT), h >= 0 ? RecData.HERO_NAMES[h] : "?",
			columns[0] + 26, textY);
		var m = RecData.MAPS.indexOf(run.map);
		ui.add(art.text(true, 12 - small, RecUi.GOLD, columns[2] - columns[1] - 6, TextFormatAlign.LEFT), m >= 0 ? RecData.MAP_NAMES[m] : run.map,
			columns[1], textY);
		ui.add(art.text(false, 14 - small * 2, RecUi.WHITE, 90, TextFormatAlign.LEFT), "FLOOR " + run.floor, columns[2], textY);
		// ORIGINAL shows the chest alone.
		var goal = weapons != null ? RecData.bestGoal(run.floor) : run.floor > RecData.LEGENDARY_FLOOR ? 0 : -1;
		if (goal >= 0) {
			var icon = new Sprite();
			icon.x = columns[2] + (weapons == null ? 98 : 76);
			icon.y = y + row / 2;
			ui.goalIcon(goal, RecUi.SMALL_CHEST, icon, true);
			ui.body.addChild(icon);
		}
		ui.add(art.text(false, 12 - small, RecUi.WHITE, 60, TextFormatAlign.LEFT), runTime(run.took()), columns[3], textY);
		ui.add(art.text(false, 12 - small, RecUi.DIM, 76, TextFormatAlign.RIGHT), ago(now - run.time), columns[4] - 76, textY);
		if (weapons == null)
			return;
		var iconY = y + (row - KIT_ICON) / 2;
		kit(run, weapons, columns[5], iconY, columns[6] - 8);
		killSwitchIcons(run, columns[6], iconY);
	}

	/** The account's weapons by their own id, among what the heroes carry and the storage. */
	function accountWeapons():Map<String, Weapon> {
		var weapons = new Map<String, Weapon>();
		for (hero in ui.owned)
			if (hero != null)
				for (weapon in hero.weapons)
					keep(weapons, weapon);
		for (weapon in inventory.weapons)
			keep(weapons, weapon);
		return weapons;
	}

	/** How long a run took, as "12:34" or "1:02:34"; "-" when not kept. */
	static function runTime(ms:Float):String {
		if (ms < 0)
			return "-";
		var seconds = Std.int(ms / 1000);
		var hours = Std.int(seconds / 3600);
		var minutes = Std.int(seconds / 60) % 60;
		return (hours > 0 ? hours + ":" + twoDigits(minutes) : "" + minutes) + ":" + twoDigits(seconds % 60);
	}

	static function twoDigits(n:Int):String
		return n < 10 ? "0" + n : "" + n;

	/** The runs shown, counted, and the map played most among them: two boxes at the left, under the buttons. */
	function glance(runs:Array<RecRun>, y:Float, week:String):Void {
		var plays = [for (m in 0...RecData.MAPS.length) 0];
		for (run in runs) {
			var m = RecData.MAPS.indexOf(run.map);
			if (m >= 0)
				plays[m]++;
		}
		var most = -1;
		for (m in 0...plays.length)
			if (plays[m] > 0 && (most < 0 || plays[m] > plays[most]))
				most = m;
		var boxes = [
			["TOTAL RUNS", "" + runs.length, week],
			["MOST PLAYED", most < 0 ? "-" : RecData.MAP_NAMES[most], most < 0 ? "" : plays[most] + (plays[most] == 1 ? " RUN" : " RUNS")]
		];
		var width = 130.0;
		for (b in 0...boxes.length) {
			var x = ui.left() + b * (width + 8);
			var box = new Sprite();
			box.graphics.lineStyle(1, RecUi.GOLD, 0.35);
			box.graphics.beginFill(0x000000, 0.25);
			box.graphics.drawRoundRect(0, 0, width, 2 * RecUi.TILE + 8, 10, 10);
			box.graphics.endFill();
			box.x = x;
			box.y = y;
			box.mouseEnabled = false;
			ui.body.addChild(box);
			var title = ui.art.text(true, 11, RecUi.GOLD, width - 12, TextFormatAlign.CENTER);
			title.text = boxes[b][0];
			title.x = x + 6;
			title.y = y + 7;
			ui.texts.addChild(title);
			var value = ui.art.text(true, 20, RecUi.WHITE, width - 12, TextFormatAlign.CENTER);
			value.text = boxes[b][1];
			RecUi.fitOneLine(value, width - 12, 20);
			value.x = x + 6;
			value.y = y + 31;
			ui.texts.addChild(value);
			var under = ui.art.text(false, 11, RecUi.DIM, width - 12, TextFormatAlign.CENTER);
			under.text = boxes[b][2];
			under.x = x + 6;
			under.y = y + 67;
			ui.texts.addChild(under);
		}
	}

	/** The heroes and the maps (A to Z) whose runs show, one row of squares each. */
	function choices(x0:Float, x1:Float, y:Float):Void {
		strip(x0, x1, y, [for (h in -1...RecData.HERO_IDS.length) h], heroes, function(h:Int, square:Sprite) {
			var icon = ui.heroArt(h, RecUi.ICON);
			icon.x = icon.y = RecUi.TILE / 2;
			square.addChild(icon);
			return RecData.HERO_NAMES[h];
		}, function(picked:Array<Int>) {
			heroes = picked;
			firstPage();
		});
		strip(x0, x1, y + RecUi.TILE + 8, [-1].concat(RecData.order()), maps, function(m:Int, square:Sprite) {
			var picture = new Sprite();
			picture.x = picture.y = (RecUi.TILE - MAP_PICTURE) / 2;
			square.addChild(picture);
			if (!ui.art.mapPicture(m, MAP_PICTURE, picture))
				ui.tileLabel(square, RecData.MAP_NAMES[m], 9);
			return RecData.MAP_NAMES[m];
		}, function(picked:Array<Int>) {
			maps = picked;
			firstPage();
		});
	}

	/**
	 * A row of squares in the middle of `x0` to `x1`, one per value, the first ALL (-1), with the game's arrows
	 * at the ends. `fill` draws a value in its square and gives its name for the hover; `choose` takes what is
	 * picked after a click.
	 */
	function strip(x0:Float, x1:Float, y:Float, values:Array<Int>, picked:Array<Int>, fill:Int->Sprite->String, choose:Array<Int>->Void):Void {
		var step = RecUi.TILE + 6;
		var start = (x0 + x1 - values.length * step + 6) / 2;
		for (i in 0...values.length) {
			var value = values[i];
			var lit = RecPicks.lit(picked, value);
			var square = ui.tile(start + i * step, y, lit, function(ctrl:Bool) {
				if (value >= 0 || !lit)
					choose(RecPicks.clicked(picked, value, ctrl));
			});
			if (value < 0)
				ui.tileLabel(square, "ALL", 14);
			else
				ui.hover(square, fill(value, square), "", RecUi.TILE);
		}
		ui.arrows(x0 + ARROW_ROOM / 2, x1 - ARROW_ROOM / 2, y + RecUi.TILE / 2, function(by:Int) choose(RecPicks.stepped(values, picked, by)));
	}

	/** The game's page arrows around "PAGE 1 / 3", centred at `y`; an arrow with no page that way is greyed. */
	function pager(pages:Int, y:Float):Void {
		var label = ui.art.text(true, 12, RecUi.WHITE, 140, TextFormatAlign.CENTER);
		label.text = "PAGE " + (page + 1) + " / " + pages;
		label.x = RecUi.CX - 70;
		label.y = y - 10;
		ui.texts.addChild(label);
		var clip = ui.art.pager();
		if (clip == null)
			return;
		clip.x = RecUi.CX;
		clip.y = y - 4;
		clip.mouseEnabled = false;
		ui.body.addChild(clip);
		var back:MovieClip = cast clip.getChildByName("page_left");
		var next:MovieClip = cast clip.getChildByName("page_right");
		ui.arrow(back, page > 0, function() {
			page--;
			redraw();
		});
		ui.arrow(next, page < pages - 1, function() {
			page++;
			redraw();
		});
	}

	/**
	 * Shows `rows` in a `height` window from `y`, scrolled with the mouse wheel over it or by dragging its
	 * bar on the right; no bar when everything fits. The drag listens to the stage only while held.
	 */
	function scroller(rows:Sprite, x0:Float, x1:Float, y:Float, height:Float, full:Float):Void {
		var window = new Sprite();
		// The window catches the wheel wherever it is, rows or not.
		window.graphics.beginFill(0x000000, 0);
		window.graphics.drawRect(x0, y, x1 - x0, height);
		window.graphics.endFill();
		var cover = new Sprite();
		cover.graphics.beginFill(0x000000);
		cover.graphics.drawRect(x0 - 2, y - 2, x1 - x0 + 30, height + 4);
		cover.graphics.endFill();
		window.doubleClickEnabled = true;
		rows.mouseEnabled = false;
		window.addChild(rows);
		window.addChild(cover);
		rows.mask = cover;
		ui.body.addChild(window);
		var room = full - height;
		if (room <= 0)
			return;
		var track = new Sprite();
		track.graphics.beginFill(0x000000, 0.35);
		track.graphics.drawRoundRect(0, 0, 8, height, 8, 8);
		track.graphics.endFill();
		track.x = x1 + 10;
		track.y = y;
		var thumbHeight = Math.max(30, height * height / full);
		var thumb = new Sprite();
		thumb.graphics.beginFill(RecUi.GOLD, 0.85);
		thumb.graphics.drawRoundRect(0, 0, 8, thumbHeight, 8, 8);
		thumb.graphics.endFill();
		thumb.buttonMode = true;
		track.addChild(thumb);
		ui.body.addChild(track);
		function scrollTo(offset:Float):Void {
			var clamped = Math.max(0, Math.min(room, offset));
			rows.y = -clamped;
			thumb.y = (height - thumbHeight) * clamped / room;
			ui.hideTip();
		}
		window.addEventListener(MouseEvent.MOUSE_WHEEL, function(event:MouseEvent) {
			scrollTo(-rows.y - event.delta * RecUi.ROW);
			event.stopPropagation();
		});
		var grab = 0.0;
		function drag(event:MouseEvent):Void {
			var at = track.globalToLocal(new Point(event.stageX, event.stageY));
			scrollTo((at.y - grab) / (height - thumbHeight) * room);
		}
		function drop(event:MouseEvent):Void {
			if (thumb.stage != null) {
				thumb.stage.removeEventListener(MouseEvent.MOUSE_MOVE, drag);
				thumb.stage.removeEventListener(MouseEvent.MOUSE_UP, drop);
			}
		}
		thumb.addEventListener(MouseEvent.MOUSE_DOWN, function(event:MouseEvent) {
			grab = thumb.mouseY;
			if (thumb.stage != null) {
				thumb.stage.addEventListener(MouseEvent.MOUSE_MOVE, drag);
				thumb.stage.addEventListener(MouseEvent.MOUSE_UP, drop);
			}
		});
		// A board closed mid-drag lets go of the stage too.
		thumb.addEventListener(Event.REMOVED_FROM_STAGE, function(_) drop(null));
	}

	static function uidKey(uid:Float):String
		return Std.string(Math.round(uid));

	static function keep(weapons:Map<String, Weapon>, weapon:Weapon):Void {
		var uid:Float = weapon.uid;
		if (uid > 0)
			weapons.set(uidKey(uid), weapon);
	}

	/** A run's loadout as icons from `x`, as many as fit before `end`: weapons, then the pet, then consumables. */
	function kit(run:RecRun, weapons:Map<String, Weapon>, x:Float, y:Float, end:Float):Void {
		if (run.weapons.length == 0 && run.petId == 0 && run.itemIds.length == 0) {
			ui.add(ui.art.text(false, 10, RecUi.DIM, end - x, TextFormatAlign.LEFT), "NOT SAVED FOR THIS RUN", x, y + (KIT_ICON - RecUi.ROW) / 2);
			return;
		}
		for (i in 0...run.weapons.length) {
			if (x + KIT_ICON > end)
				return;
			var weapon = run.weaponUids[i] > 0 ? weapons.get(uidKey(run.weaponUids[i])) : null;
			if (weapon != null) {
				// The game's own icon and tooltip.
				var icon = weapon.createIcon(KIT_ICON);
				icon.x = x;
				icon.y = y;
				icon.addEventListener(MouseEvent.ROLL_OVER, function(_) fitWeaponTip(icon));
				ui.body.addChild(icon);
			} else
				slot(x, y, run.colors[i], null, run.weapons[i].toUpperCase(), "NO LONGER IN YOUR ACCOUNT.", 0);
			x += KIT_STEP;
		}
		if (run.petId > 0) {
			if (x + KIT_ICON > end)
				return;
			var info = ui.art.itemInfo(run.petId, 0);
			slot(x, y, RecUi.GOLD, info, info == null ? run.pet.toUpperCase() : info[0].toUpperCase(), info == null ? "" : info[1], 0);
			x += KIT_STEP;
		}
		for (i in 0...run.itemIds.length) {
			if (x + KIT_ICON > end)
				return;
			var info = ui.art.itemInfo(run.itemIds[i], 1);
			slot(x, y, RecUi.DIM, info, info == null ? run.items[i].toUpperCase() : info[0].toUpperCase(), info == null ? "" : info[1], run.counts[i]);
			x += KIT_STEP;
		}
	}

	/**
	 * The map's kill switches that week (four at most), each with the game's name and description on hover,
	 * greyed when the run ended before the floor it starts on; "-" for a run saved without them.
	 */
	function killSwitchIcons(run:RecRun, x:Float, y:Float):Void {
		if (run.killSwitches.length == 0) {
			ui.add(ui.art.text(false, 11, RecUi.DIM, 40, TextFormatAlign.LEFT), "-", x + 4, y + (KIT_ICON - RecUi.ROW) / 2);
			return;
		}
		for (i in 0...run.killSwitches.length) {
			var info = ui.art.itemInfo(run.killSwitches[i], 2);
			var start = i < run.killSwitchFloors.length ? run.killSwitchFloors[i] : 0;
			var reached = start <= 0 || run.floor >= start;
			if (info != null) {
				var text = info[1] + (start > 0 ? "\n\n" + (reached ? "ON FROM FLOOR " : "NOT REACHED: STARTS ON FLOOR ") + start + "." : "");
				var square = slot(x, y, reached ? RecUi.RED : RecUi.DIM, info, info[0].toUpperCase(), text, 0);
				if (!reached)
					RecArt.grey(square.getChildAt(0));
			}
			x += KIT_STEP;
		}
	}

	/**
	 * The game's weapon tooltip opens above its icon. Cut off by the top of the screen, it goes under the
	 * icon instead, its frame turned over so its pointer still points at it; back above where it fits.
	 * Runs after the api's own handler has opened it on top of the overlay.
	 */
	function fitWeaponTip(icon:Sprite):Void {
		var layer = tooltipLayer;
		if (layer == null || layer.numChildren == 0 || layer.stage == null)
			return;
		var last = layer.getChildAt(layer.numChildren - 1);
		if (!Std.isOfType(last, UIWeaponTooltip))
			return;
		var tooltip:UIWeaponTooltip = cast last;
		if (tooltip.numChildren == 0 || !Std.isOfType(tooltip.getChildAt(0), DisplayObjectContainer))
			return;
		var box:DisplayObjectContainer = cast tooltip.getChildAt(0);
		var back = box.numChildren > 1 ? box.getChildAt(0) : null;
		if (back == null)
			return;
		// Turned back first, as the game drew it, to see where it falls above the icon.
		var was = turnedBacks.indexOf(back);
		if (was >= 0) {
			back.scaleY = -back.scaleY;
			back.y = turnedYs[was];
			turnedBacks.splice(was, 1);
			turnedYs.splice(was, 1);
		}
		if (tooltip.getBounds(layer.stage).top >= 0)
			return;
		var content:Null<Rectangle> = null;
		for (i in 1...box.numChildren) {
			var part = box.getChildAt(i).getBounds(box);
			content = content == null ? part : content.union(part);
		}
		var frame = back.getBounds(box);
		var local = back.getBounds(back);
		if (content == null || local.height <= 0)
			return;
		var pointer = Math.max(0, (frame.bottom - content.bottom) - (content.top - frame.top));
		var scale = back.scaleY;
		turnedBacks.push(back);
		turnedYs.push(back.y);
		back.scaleY = -scale;
		back.y = back.y + scale * (local.top + local.bottom) - pointer;
		var tipBounds = tooltip.getBounds(layer);
		var iconBounds = icon.getBounds(layer);
		tooltip.y += iconBounds.bottom + 2 - tipBounds.top;
	}

	static function ago(ms:Float):String {
		var minutes = Std.int(ms / 60000);
		if (minutes < 1)
			return "JUST NOW";
		if (minutes < 60)
			return minutes + " MIN AGO";
		if (ms < DAY)
			return Std.int(minutes / 60) + " H AGO";
		var days = Std.int(ms / DAY);
		return days == 1 ? "YESTERDAY" : days + " DAYS AGO";
	}

	/**
	 * A pet's, consumable's or kill switch's icon (from `info`, as `RecArt.itemInfo` gives it) on a dark
	 * square edged in `color`, with its count, and its name and description on hover. Without `info`, its
	 * initial instead.
	 */
	function slot(x:Float, y:Float, color:Int, info:Null<Array<String>>, name:String, text:String, count:Int):Sprite {
		var square = new Sprite();
		square.graphics.lineStyle(1.5, color, 0.9);
		square.graphics.beginFill(0x120C08, 0.85);
		square.graphics.drawRoundRect(0, 0, KIT_ICON, KIT_ICON, 6, 6);
		square.graphics.endFill();
		square.x = x;
		square.y = y;
		square.mouseChildren = false;
		var picture = new Sprite();
		picture.x = picture.y = KIT_ICON / 2;
		square.addChild(picture);
		if (info != null)
			ui.art.gameIcon(info[2], info[3], KIT_ICON - 3, picture);
		else {
			var letter = ui.art.text(true, 12, color, KIT_ICON, TextFormatAlign.CENTER);
			letter.text = name.length > 0 ? name.charAt(0) : "?";
			letter.x = -KIT_ICON / 2;
			letter.y = -10;
			picture.addChild(letter);
		}
		if (count > 1) {
			var amount = ui.art.text(true, 10, RecUi.WHITE, KIT_ICON - 2, TextFormatAlign.RIGHT);
			amount.text = "" + count;
			amount.y = KIT_ICON - 15;
			square.addChild(amount);
		}
		ui.hover(square, name, text, KIT_ICON);
		ui.body.addChild(square);
		return square;
	}
}
