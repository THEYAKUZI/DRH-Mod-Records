package mods.ultimate_records;

import brain.clock.GameClock;
import haxe.Json;
import sys.FileSystem;
import sys.io.File;

/**
 * What the mod remembers between sessions, in its data folder. records.json: the deepest floor each hero
 * reached on each Ultimate Rampage map, and the run in progress, saved on every floor so a crash loses
 * nothing. runs.json: this week's and last week's finished runs, written once per run and read only while RECENT RUNS
 * shows them; at each weekly reset this week becomes last week and the week before goes.
 */
class RecStore {
	static inline final FILE = "records.json";

	static inline final RUNS_FILE = "runs.json";

	/** Two weeks of runs at most, far above what one plays: the file stays small whatever happens. */
	static inline final KEEP = 2000;

	static inline final WEEK_MS = 7 * 24 * 3600 * 1000.0;

	var path:String;

	var runsPath:String;

	var log:String->Void;

	/** The deepest floor reached, by `hero:map`. */
	var best:Map<String, Int> = new Map();

	/** The run in progress. */
	var current:Null<RecRun>;

	/** Whether the run in progress was played in this session: one left over from a crash has no known end. */
	var live:Bool = false;

	public function new(folder:String, log:String->Void) {
		path = folder + "/" + FILE;
		runsPath = folder + "/" + RUNS_FILE;
		this.log = log;
		load();
	}

	public function bestFloor(hero:Int, map:String):Int {
		var floor = best.get(key(hero, map));
		return floor == null ? 0 : floor;
	}

	/**
	 * A floor of an Ultimate Rampage run starts. One no deeper than the last starts another run, which `kit`
	 * fills with what the hero took in.
	 */
	public function floorEntered(map:String, hero:Int, floor:Int, time:Float, kit:RecRun->Void):Void {
		if (current != null && (current.map != map || current.hero != hero || floor <= current.floor)) {
			// A new run straight after the last one: that one ended as this one began.
			if (live)
				current.end = time;
			push();
		}
		if (current == null) {
			current = new RecRun(map, hero, floor, time);
			current.start = time;
			kit(current);
		}
		live = true;
		current.floor = floor;
		current.time = time;
		if (floor > bestFloor(hero, map))
			best.set(key(hero, map), floor);
		save();
	}

	/** Whether the run on now has no kill switches yet. */
	public function needsKillSwitches():Bool {
		return current != null && current.killSwitches.length == 0;
	}

	/** The run's map's kill switches that week and the floor each starts on; written once. */
	public function killSwitches(ids:Array<Int>, starts:Array<Int>):Void {
		if (!needsKillSwitches() || ids.length == 0)
			return;
		current.killSwitches = ids;
		current.killSwitchFloors = starts;
		save();
	}

	/** The run left the dungeon. */
	public function finish():Void {
		if (current == null)
			return;
		if (live)
			current.end = Date.now().getTime();
		push();
		save();
	}

	/**
	 * This week's finished runs and last week's, each the latest first, read from runs.json now: the caller
	 * keeps them only while it shows them.
	 */
	public function weeks():Array<Array<RecRun>> {
		var now:Array<RecRun> = [];
		var before:Array<RecRun> = [];
		var start = weekStart();
		for (run in readRuns()) {
			if (run.time >= start)
				now.push(run);
			else
				before.push(run);
		}
		return [now, before];
	}

	/** The runs in runs.json from this week and last week; older ones are left out, and go with the next write. */
	function readRuns():Array<RecRun> {
		var runs:Array<RecRun> = [];
		if (!FileSystem.exists(runsPath))
			return runs;
		try {
			var data:Dynamic = Json.parse(File.getContent(runsPath));
			var list:Array<Dynamic> = data.runs;
			var start = weekStart() - WEEK_MS;
			for (saved in list) {
				var run = RecRun.read(saved);
				if (run.time >= start)
					runs.push(run);
			}
		} catch (error:Dynamic) {
			setAside(runsPath, error);
		}
		return runs;
	}

	/** The run in progress goes into runs.json, with this week's and last week's; written once per run. */
	function push():Void {
		var runs = readRuns();
		runs.unshift(current);
		saveRuns(runs);
		current = null;
	}

	/** When this week started: the game's weekly reset, a week before the next one. */
	static function weekStart():Float {
		return Date.now().getTime() + GameClock.getTimeToEpoch() * 1000.0 - WEEK_MS;
	}

	function saveRuns(runs:Array<RecRun>):Void {
		if (runs.length > KEEP)
			runs = runs.slice(0, KEEP);
		try {
			File.saveContent(runsPath, Json.stringify({version: 1, runs: [for (run in runs) run.write()]}));
		} catch (error:Dynamic) {
			log("could not save " + RUNS_FILE + ": " + error);
		}
	}

	static function key(hero:Int, map:String):String {
		return hero + ":" + map;
	}

	function load():Void {
		if (!FileSystem.exists(path))
			return;
		try {
			var data:Dynamic = Json.parse(File.getContent(path));
			var saved:Dynamic = data.best;
			for (name in Reflect.fields(saved))
				best.set(name, Std.int(Reflect.field(saved, name)));
			// Before runs.json, the last ten runs were kept here: moved there once.
			if (Std.isOfType(data.runs, Array) && !FileSystem.exists(runsPath)) {
				var list:Array<Dynamic> = data.runs;
				saveRuns([for (old in list) RecRun.read(old)]);
			}
			// The game stopped during that run. The town finishes it: the week's clock is not set yet here, and
			// finishing drops the runs from before last week.
			if (data.current != null)
				current = RecRun.read(data.current);
		} catch (error:Dynamic) {
			setAside(path, error);
			best = new Map();
			current = null;
		}
	}

	/** Keeps a copy of a file that cannot be read, as the next save writes over it. */
	function setAside(file:String, error:Dynamic):Void {
		log("could not read " + file + ", kept as " + file + ".bad: " + error);
		try {
			File.copy(file, file + ".bad");
		} catch (failed:Dynamic) {
			log("could not keep it: " + failed);
		}
	}

	function save():Void {
		var saved:Dynamic = {};
		for (name in best.keys())
			Reflect.setField(saved, name, best.get(name));
		var data = {
			version: 1,
			best: saved,
			current: current == null ? null : current.write()
		};
		try {
			File.saveContent(path, Json.stringify(data, null, "\t"));
		} catch (error:Dynamic) {
			log("could not save " + FILE + ": " + error);
		}
	}
}
