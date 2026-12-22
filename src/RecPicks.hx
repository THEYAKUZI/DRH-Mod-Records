package mods.ultimate_records;

/**
 * Which heroes, or which maps, the player chose to show: a list of their indexes, empty for all of them.
 * -1 stands for the ALL square.
 */
class RecPicks {
	/** Whether `one` shows: it is among those picked, or none is. */
	public static function shows(picked:Array<Int>, one:Int):Bool
		return picked.length == 0 || picked.indexOf(one) >= 0;

	/** Whether the square of `one` is lit. */
	public static function lit(picked:Array<Int>, one:Int):Bool
		return one < 0 ? picked.length == 0 : picked.indexOf(one) >= 0;

	/**
	 * What is picked after a click on `one`: it alone, or everything when it was alone already; with `ctrl`,
	 * it joins the others or leaves them.
	 */
	public static function clicked(picked:Array<Int>, one:Int, ctrl:Bool):Array<Int> {
		if (one < 0)
			return [];
		if (!ctrl)
			return picked.length == 1 && picked[0] == one ? [] : [one];
		var out = picked.copy();
		if (!out.remove(one))
			out.push(one);
		return out;
	}

	/** What an arrow picks: the one after (`step` 1) or before (-1) the last picked, round again; `values` starts with ALL. */
	public static function stepped(values:Array<Int>, picked:Array<Int>, step:Int):Array<Int> {
		var at = picked.length == 0 ? 0 : values.indexOf(picked[picked.length - 1]);
		var next = values[(at + step + values.length) % values.length];
		return next < 0 ? [] : [next];
	}
}
