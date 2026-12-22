package mods.ultimate_records;

/**
 * An Ultimate Rampage run: its map, the hero, the deepest floor reached, and when; and what the hero took
 * in, read when the run started: its weapons, its pet, its consumables.
 */
class RecRun {
	/** An Ultimate Rampage run's kill switches at most. */
	public static inline final MAX_KILL_SWITCHES = 4;

	public var map:String;

	/** GameMaster hero id. */
	public var hero:Int;

	public var floor:Int;

	/** When that floor was reached, in milliseconds since 1970. */
	public var time:Float;

	/** When the run's first floor was entered and when it ended (back in town, or the next run began), in
	 * milliseconds since 1970; 0 for a run saved before runs kept them, or one whose end was lost to a crash. */
	public var start:Float = 0;

	public var end:Float = 0;

	/** Each weapon's own id in the account (its icon and the game's tooltip come from it), name and rarity color. */
	public var weaponUids:Array<Float> = [];

	public var weapons:Array<String> = [];

	public var colors:Array<Int> = [];

	/** The pet's kind (game id, 0 without one) and name. */
	public var petId:Int = 0;

	public var pet:String = "";

	/** Each consumable's game id, how many, and its name. */
	public var itemIds:Array<Int> = [];

	public var counts:Array<Int> = [];

	public var items:Array<String> = [];

	/** The map's kill switches that week, by game id (dungeon modifiers), and the floor each starts on (0 unknown). */
	public var killSwitches:Array<Int> = [];

	public var killSwitchFloors:Array<Int> = [];

	public function new(map:String, hero:Int, floor:Int, time:Float) {
		this.map = map;
		this.hero = hero;
		this.floor = floor;
		this.time = time;
	}

	/** A saved run; one saved before runs kept their loadout has none. */
	public static function read(data:Dynamic):RecRun {
		var time:Float = data.time;
		var run = new RecRun(Std.string(data.map), Std.int(data.hero), Std.int(data.floor), time);
		run.start = moment(data.start);
		run.end = moment(data.end);
		var uids = list(data.weaponUids);
		var names = list(data.weapons);
		var colors = list(data.colors);
		if (uids.length == names.length && names.length == colors.length)
			for (i in 0...names.length) {
				var uid = Std.parseFloat(Std.string(uids[i]));
				run.weaponUids.push(Math.isNaN(uid) ? 0 : uid);
				run.weapons.push(Std.string(names[i]));
				run.colors.push(number(colors[i], 0xFFFFFF));
			}
		run.petId = number(data.petId, 0);
		if (run.petId > 0 && data.pet != null)
			run.pet = Std.string(data.pet);
		var ids = list(data.itemIds);
		var counts = list(data.counts);
		var items = list(data.items);
		if (ids.length == counts.length && counts.length == items.length)
			for (i in 0...ids.length) {
				run.itemIds.push(number(ids[i], 0));
				run.counts.push(number(counts[i], 1));
				run.items.push(Std.string(items[i]));
			}
		var switches = list(data.killSwitches);
		var starts = list(data.killSwitchFloors);
		for (i in 0...switches.length) {
			var n = number(switches[i], 0);
			if (n > 0 && run.killSwitches.length < MAX_KILL_SWITCHES) {
				run.killSwitches.push(n);
				run.killSwitchFloors.push(i < starts.length ? number(starts[i], 0) : 0);
			}
		}
		return run;
	}

	/** How long the run took, in milliseconds; to its deepest floor when its end was lost; -1 when not kept. */
	public function took():Float {
		if (start <= 0)
			return -1;
		return Math.max(0, (end > 0 ? end : time) - start);
	}

	public function write():Dynamic {
		return {
			map: map,
			hero: hero,
			floor: floor,
			time: time,
			start: start,
			end: end,
			weaponUids: weaponUids,
			weapons: weapons,
			colors: colors,
			petId: petId,
			pet: pet,
			itemIds: itemIds,
			counts: counts,
			items: items,
			killSwitches: killSwitches,
			killSwitchFloors: killSwitchFloors
		};
	}

	static function list(value:Dynamic):Array<Dynamic> {
		if (!Std.isOfType(value, Array))
			return [];
		var out:Array<Dynamic> = value;
		return out;
	}

	/** A saved time in milliseconds; 0 when missing or not a number. */
	static function moment(value:Dynamic):Float {
		var n = Std.parseFloat(Std.string(value));
		return Math.isNaN(n) || n < 0 ? 0 : n;
	}

	static function number(value:Dynamic, otherwise:Int):Int {
		var n = Std.parseInt(Std.string(value));
		return n == null ? otherwise : n;
	}
}
