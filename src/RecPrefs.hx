package mods.ultimate_records;

import mods.api.Context;

/**
 * The board's choices, kept in the mod's data folder so it opens the same way next time: the last tab,
 * each tab's view, full screen, and the friend's records last pasted. Read once, written only when one
 * changes.
 */
class RecPrefs {
	static inline final FILE = "board";

	/** Its size at most, in bytes, far above what the mod writes. */
	static inline final SIZE = 20000;

	/** The tab the board opens on: the last one shown. */
	public var tab:Int = 0;

	/** This week's view: 0 NEW, 1 ORIGINAL, 2-5 the chest, gems, trophy or max. */
	public var view:Int = 0;

	/** The compare's view, the same six. */
	public var mode:Int = 0;

	/** BEST EVER: 0 NEW (heroes and maps to choose), 1 ORIGINAL. */
	public var best:Int = 0;

	/** RECENT RUNS: 0 NEW (with each run's loadout), 1 ORIGINAL. */
	public var recent:Int = 0;

	/** RECENT RUNS: the oldest first, not the newest. */
	public var oldest:Bool = false;

	/** RECENT RUNS: last week's runs, not this week's. */
	public var lastWeek:Bool = false;

	public var full:Bool = false;

	/** The friend's floors last pasted, per hero and map (-1 unowned), until RESET; null before a paste. */
	public var friend:Null<Array<Array<Int>>> = null;

	/** When the pasted week ends, in milliseconds since 1970 (0 unknown). */
	public var friendWeekEnds:Float = 0;

	var ctx:Context;

	public function new(ctx:Context) {
		this.ctx = ctx;
		var saved = RecFile.load(ctx, FILE, SIZE);
		if (saved == null)
			return;
		// A choice out of its range is the first one.
		tab = RecFile.whole(saved.tab, 0, 3, 0);
		view = RecFile.whole(saved.view, 0, 5, 0);
		mode = RecFile.whole(saved.mode, 0, 5, 0);
		best = RecFile.whole(saved.best, 0, 1, 0);
		recent = RecFile.whole(saved.recent, 0, 1, 0);
		oldest = saved.oldest == true;
		lastWeek = saved.lastWeek == true;
		full = saved.full == true;
		friend = floors(saved.friend);
		if (friend != null)
			friendWeekEnds = RecFile.number(saved.friendWeekEnds, 0, 1e14, 0);
	}

	public function save():Void {
		ctx.save(FILE, {
			tab: tab,
			view: view,
			mode: mode,
			best: best,
			recent: recent,
			oldest: oldest,
			lastWeek: lastWeek,
			full: full,
			friend: friend,
			friendWeekEnds: friendWeekEnds
		});
	}

	/** Saved floors, kept only with the board's shape, each from -1 (unowned) to the last floor. */
	static function floors(value:Dynamic):Null<Array<Array<Int>>> {
		var columns = RecFile.list(value, 99);
		if (columns.length != RecData.HERO_IDS.length)
			return null;
		var result:Array<Array<Int>> = [];
		for (column in columns) {
			var cells = RecFile.list(column, 99);
			if (cells.length != RecData.MAPS.length)
				return null;
			result.push([for (cell in cells) RecFile.whole(cell, -1, RecData.MAX_FLOOR, -1)]);
		}
		return result;
	}
}
