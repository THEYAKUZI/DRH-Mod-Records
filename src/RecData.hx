package mods.ultimate_records;

/** The eight heroes and the nine Ultimate Rampage maps, in the order the board shows them. */
class RecData {
	/** GameMaster hero ids, their constants (for the default skin) and the names the game shows. */
	public static var HERO_IDS:Array<Int> = [101, 102, 103, 104, 105, 106, 107, 108];

	public static var HERO_CONSTANTS:Array<String> = [
		"BERSERKER", "RANGER", "SORCERER", "BATTLE_CHEF", "VAMPIRE_HUNTER", "GHOST_SAMURAI", "PYROMANCER", "DRAGON_KNIGHT"
	];

	public static var HERO_NAMES:Array<String> = [
		"BERSERKER", "RANGER", "SORCERER", "BATTLE CHEF", "VAMPIRE HUNTER", "GHOST SAMURAI", "PYROMANCER", "DRAGON KNIGHT"
	];

	/** The maps' node constants (as `Floor.map`), node ids (as the weekly scores) and names. */
	public static var MAPS:Array<String> = [
		"INFINITE_ARENA", "INFINITE_CATACOMBS", "INFINITE_PRISON", "INFINITE_ICE_CAVES", "INFINITE_VILLAGE", "INFINITE_TEMPLE", "INFINITE_DINO",
		"INFINITE_AZTECH", "INFINITE_TRIBAL"
	];

	public static var MAP_IDS:Array<Int> = [50150, 50151, 50153, 50155, 50156, 50158, 50159, 50161, 50162];

	public static var MAP_NAMES:Array<String> = ["ARENA", "BARROWS", "PRISON", "CAVERNS", "BATTLEHEIM", "FROSTGAARD", "DINO PARK", "RUINS", "JUNGLE"];

	/**
	 * The floor whose clear gives the legendary chest, once a week per hero and map. The game counts it
	 * earned when the week's score is above it, as its world map does.
	 */
	public static inline final LEGENDARY_FLOOR = 15;

	/** The floors whose clear gives the gems, how many, and the trophy. */
	public static inline final GEM_FLOOR = 20;

	public static inline final GEMS = 25;

	public static inline final TROPHY_FLOOR = 25;

	/** An Ultimate Rampage map's last floor. */
	public static inline final MAX_FLOOR = 55;

	/** The floor to reach for each goal: the chest, the gems, the trophy, the last floor. */
	public static var GOALS:Array<Int> = [16, 21, 26, 55];

	public static var GOAL_NAMES:Array<String> = ["CHEST", "GEMS", "TROPHY", "MAX"];

	/** The last goal a floor reached, -1 for none. */
	public static function bestGoal(floor:Int):Int {
		var best = -1;
		for (g in 0...GOALS.length)
			if (floor >= GOALS[g])
				best = g;
		return best;
	}

	/** The maps' indexes in A-Z order of their names, as the board lists them. */
	public static function order():Array<Int> {
		var list = [for (m in 0...MAP_NAMES.length) m];
		list.sort(function(a, b) return MAP_NAMES[a] < MAP_NAMES[b] ? -1 : 1);
		return list;
	}
}
