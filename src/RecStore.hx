package mods.ultimate_records;

import brain.clock.GameClock;
import mods.api.Context;

/**
 * What the mod remembers between sessions, in its data folder. records.json: the deepest floor each hero
 * reached on each Ultimate Rampage map, and the run in progress, saved on every floor so a crash loses
 * nothing. runs.json: this week's and last week's finished runs, written once per run and read only while RECENT RUNS
 * shows them; at each weekly reset this week becomes last week and the week before goes.
 */
class RecStore {
	static inline final FILE = "records";

	static inline final RUNS_FILE = "runs";

	/** Two weeks of runs at most, far above what one plays: the file stays small whatever happens. */
	static inline final KEEP = 1000;

	/** The files' sizes at most, in bytes, far above what the mod writes. */
	static inline final SIZE = 200000;

	static inline final RUNS_SIZE = 4000000;

	/** Every hero on every map, and room for the game's next ones. */
	static inline final MOST_BEST = 1000;

	static inline final MAX_FLOOR = 999;

	static inline final WEEK_MS = 7 * 24 * 3600 * 1000.0;

	var ctx:Context;

	/** The deepest floor reached, by `hero:map`. */
	var best:Map<String, Int> = new Map();

	/** The run in progress. */
	var current:Null<RecRun>;

	/** Whether the run in progress was played in this session: one left over from a crash has no known end. */
	var live:Bool = false;

	public function new(ctx:Context) {
		this.ctx = ctx;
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
		var data = RecFile.load(ctx, RUNS_FILE, RUNS_SIZE);
		if (data == null)
			return runs;
		var start = weekStart() - WEEK_MS;
		for (saved in RecFile.list(data.runs, KEEP)) {
			var run = RecRun.read(saved);
			if (run != null && run.time >= start)
				runs.push(run);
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
		ctx.save(RUNS_FILE, {version: 1, runs: [for (run in runs) run.write()]});
	}

	static function key(hero:Int, map:String):String {
		return hero + ":" + map;
	}

	function load():Void {
		var data = RecFile.load(ctx, FILE, SIZE);
		if (data == null)
			return;
		if (RecFile.isGroup(data.best)) {
			var name = new EReg("^[0-9]{1,7}:(.+)$", "");
			var count = 0;
			for (key in Reflect.fields(data.best)) {
				if (!name.match(key) || !RecFile.isMap(name.matched(1)))
					continue;
				var floor = RecFile.whole(Reflect.field(data.best, key), 1, MAX_FLOOR, 0);
				if (floor > 0 && ++count <= MOST_BEST)
					best.set(key, floor);
			}
		}
		// Before runs.json, the last ten runs were kept here: moved there once.
		var old = [for (run in RecFile.list(data.runs, 10)) RecRun.read(run)];
		if (old.length > 0 && RecFile.load(ctx, RUNS_FILE, RUNS_SIZE) == null)
			saveRuns([for (run in old) if (run != null) run]);
		// The game stopped during that run. The town finishes it: the week's clock is not set yet here, and
		// finishing drops the runs from before last week.
		current = RecRun.read(data.current);
	}

	function save():Void {
		var saved:Dynamic = {};
		for (name in best.keys())
			Reflect.setField(saved, name, best.get(name));
		ctx.save(FILE, {
			version: 1,
			best: saved,
			current: current == null ? null : current.write()
		});
	}
}
