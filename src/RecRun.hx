package mods.ultimate_records;

/**
 * An Ultimate Rampage run: its map, the hero, the deepest floor reached, and when; and what the hero took
 * in, read when the run started: its weapons, its pet, its consumables.
 */
class RecRun {
	/** An Ultimate Rampage run's kill switches at most. */
	public static inline final MAX_KILL_SWITCHES = 4;

	/** What a saved run can hold at most, far above what the game gives: game ids, floors, weapons or consumables. */
	static inline final MAX_ID = 9999999;

	static inline final MAX_FLOOR = 999;

	static inline final MAX_KIT = 8;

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

	/** A saved run, null when it is none; one saved before runs kept their loadout has none. */
	public static function read(data:Dynamic):Null<RecRun> {
		if (!RecFile.isGroup(data) || !RecFile.isMap(data.map))
			return null;
		var hero = RecFile.whole(data.hero, 1, MAX_ID, 0);
		var floor = RecFile.whole(data.floor, 1, MAX_FLOOR, 0);
		var time = moment(data.time);
		if (hero == 0 || floor == 0 || time == 0)
			return null;
		var run = new RecRun(data.map, hero, floor, time);
		run.start = moment(data.start);
		run.end = moment(data.end);
		var uids = RecFile.list(data.weaponUids, MAX_KIT);
		var names = RecFile.list(data.weapons, MAX_KIT);
		var colors = RecFile.list(data.colors, MAX_KIT);
		if (uids.length == names.length && names.length == colors.length)
			for (i in 0...names.length) {
				run.weaponUids.push(RecFile.number(uids[i], 0, 1e15, 0));
				run.weapons.push(RecFile.name(names[i]));
				run.colors.push(RecFile.whole(colors[i], 0, 0xFFFFFF, 0xFFFFFF));
			}
		run.petId = RecFile.whole(data.petId, 0, MAX_ID, 0);
		if (run.petId > 0)
			run.pet = RecFile.name(data.pet);
		var ids = RecFile.list(data.itemIds, MAX_KIT);
		var counts = RecFile.list(data.counts, MAX_KIT);
		var items = RecFile.list(data.items, MAX_KIT);
		if (ids.length == counts.length && counts.length == items.length)
			for (i in 0...ids.length) {
				run.itemIds.push(RecFile.whole(ids[i], 0, MAX_ID, 0));
				run.counts.push(RecFile.whole(counts[i], 0, 99999, 1));
				run.items.push(RecFile.name(items[i]));
			}
		var starts = RecFile.list(data.killSwitchFloors, MAX_KILL_SWITCHES);
		var switches = RecFile.list(data.killSwitches, MAX_KILL_SWITCHES);
		for (i in 0...switches.length) {
			var id = RecFile.whole(switches[i], 1, MAX_ID, 0);
			if (id == 0)
				continue;
			run.killSwitches.push(id);
			run.killSwitchFloors.push(i < starts.length ? RecFile.whole(starts[i], 0, MAX_FLOOR, 0) : 0);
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

	/** A saved time in milliseconds; 0 when missing or no time. */
	static function moment(value:Dynamic):Float {
		return RecFile.number(value, 0, 1e14, 0);
	}
}
