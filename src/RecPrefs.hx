package mods.ultimate_records;

import haxe.Json;
import sys.FileSystem;
import sys.io.File;

/**
 * The board's choices, kept in the mod's data folder so it opens the same way next time: the last tab,
 * each tab's view, full screen, and the friend's records last pasted. Read once, written only when one
 * changes.
 */
class RecPrefs {
	static inline final FILE = "board.json";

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

	var path:String;

	var log:String->Void;

	public function new(folder:String, log:String->Void) {
		path = folder + "/" + FILE;
		this.log = log;
		try {
			if (FileSystem.exists(path)) {
				var saved:Dynamic = Json.parse(File.getContent(path));
				tab = choice(saved.tab, 3);
				view = choice(saved.view, 5);
				mode = choice(saved.mode, 5);
				best = choice(saved.best, 1);
				recent = choice(saved.recent, 1);
				oldest = saved.oldest == true;
				lastWeek = saved.lastWeek == true;
				full = saved.full == true;
				friend = floors(saved.friend);
				var ends = Std.parseFloat(Std.string(saved.friendWeekEnds));
				friendWeekEnds = friend == null || Math.isNaN(ends) ? 0 : ends;
			}
		} catch (error:Dynamic) {
			log(FILE + " unreadable, the board opens as new: " + error);
		}
	}

	public function save():Void {
		try {
			File.saveContent(path, Json.stringify({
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
			}));
		} catch (error:Dynamic) {
			log("could not save " + FILE + ": " + error);
		}
	}

	/** A saved choice from 0 to `last`, 0 when missing or out of range. */
	static function choice(value:Dynamic, last:Int):Int {
		var n = Std.parseInt(Std.string(value));
		return n == null || n < 0 || n > last ? 0 : n;
	}

	/** Saved floors, kept only with the board's shape, each clamped to -1 (unowned) to the last floor. */
	static function floors(value:Dynamic):Null<Array<Array<Int>>> {
		if (!Std.isOfType(value, Array))
			return null;
		var columns:Array<Dynamic> = value;
		if (columns.length != RecData.HERO_IDS.length)
			return null;
		var result:Array<Array<Int>> = [];
		for (column in columns) {
			if (!Std.isOfType(column, Array))
				return null;
			var cells:Array<Dynamic> = column;
			if (cells.length != RecData.MAPS.length)
				return null;
			result.push([
				for (cell in cells) {
					var n = Std.parseInt(Std.string(cell));
					n == null || n < -1 ? -1 : n > RecData.MAX_FLOOR ? RecData.MAX_FLOOR : n;
				}
			]);
		}
		return result;
	}
}
