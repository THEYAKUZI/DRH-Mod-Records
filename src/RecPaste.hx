package mods.ultimate_records;

/**
 * Reads the text a friend's COPY MINE made, and nothing else: one { } of names with a short text or a number
 * each, in it one "heroes" list of short texts and one "week" { } of lists of numbers. Not a reader of any
 * JSON: a pasted text can come from anyone, so anything deeper, a \, a letter outside plain English, a name
 * given twice or anything too long ends it at once. It goes over the text one time; nothing in it is ever
 * run, opened or looked up but the board's own heroes and maps.
 */
class RecPaste {
	/** The longest text read, and the longest name or word in it. */
	static inline final LIMIT = 4000;

	static inline final LONG = 40;

	/** How many values a { } or a list can have. */
	static inline final MOST = 24;

	static inline final DAY = 86400000.0;

	/** The friend's floors by board column then map, -1 for a hero they have not got. */
	public var floors(default, null):Array<Array<Int>> = [];

	/** When that week ends, in milliseconds since 1970 (0 unknown). */
	public var weekEnds(default, null):Float = 0;

	var texts:Map<String, String> = new Map();

	var numbers:Map<String, Float> = new Map();

	var heroes:Array<String> = [];

	var week:Map<String, Array<Float>> = new Map();

	var source:String;

	var at:Int = 0;

	/** Something was not as it must be: all of it is refused. */
	var bad:Bool = false;

	function new(source:String) {
		this.source = source;
	}

	/** The records in `source`, null when it is not a COPY MINE text. */
	public static function read(source:String):Null<RecPaste> {
		if (source.length > LIMIT)
			return null;
		var paste = new RecPaste(source);
		return paste.readAll() ? paste : null;
	}

	function readAll():Bool {
		group(function(name:String) {
			var c = next();
			if (name == "heroes")
				list(function() heroes.push(text()));
			else if (name == "week")
				group(function(map:String) {
					var row:Array<Float> = [];
					list(function() row.push(number()));
					week.set(map, row);
				});
			else if (c == '"')
				texts.set(name, text());
			else
				numbers.set(name, number());
		});
		if (bad || next() != "" || texts.get("mod") != "ultimate_records" || heroes.length == 0)
			return false;
		var known = false;
		floors = [for (h in 0...RecData.HERO_IDS.length) [for (m in 0...RecData.MAPS.length) -1]];
		for (m in 0...RecData.MAPS.length) {
			var row = week.get(RecData.MAPS[m]);
			if (row == null)
				continue;
			known = true;
			for (i in 0...row.length) {
				var h = i < heroes.length ? RecData.HERO_CONSTANTS.indexOf(heroes[i]) : -1;
				if (h >= 0)
					floors[h][m] = Std.int(Math.max(-1, Math.min(RecData.MAX_FLOOR, row[i])));
			}
		}
		// A week ends within eight days (the friend's clock may be off): any other time is no week's end.
		var ends = numbers.get("weekEnds");
		if (ends != null && ends > 0 && ends < Date.now().getTime() + 8 * DAY)
			weekEnds = ends;
		return known;
	}

	/** A { }; `value` reads what comes after each name's colon. */
	function group(value:String->Void):Void {
		var seen:Array<String> = [];
		take("{");
		several("}", function() {
			var name = text();
			take(":");
			if (seen.indexOf(name) >= 0)
				bad = true;
			seen.push(name);
			if (!bad)
				value(name);
		});
	}

	function list(value:Void->Void):Void {
		take("[");
		several("]", value);
	}

	/** Up to MOST values with commas between them, up to `end`. */
	function several(end:String, value:Void->Void):Void {
		if (next() == end) {
			take(end);
			return;
		}
		var count = 0;
		while (!bad) {
			if (++count > MOST) {
				bad = true;
				return;
			}
			value();
			if (next() != ",") {
				take(end);
				return;
			}
			take(",");
		}
	}

	/** What comes next, past spaces and line ends; "" at the end. */
	function next():String {
		while (at < source.length && " \n\r\t".indexOf(source.charAt(at)) >= 0)
			at++;
		return source.charAt(at);
	}

	function take(what:String):Void {
		if (next() == what)
			at++;
		else
			bad = true;
	}

	/** A text between quotes: up to LONG plain letters, digits and signs. */
	function text():String {
		take('"');
		var from = at;
		while (!bad) {
			var c = source.charAt(at);
			if (c == '"')
				break;
			var code = source.charCodeAt(at);
			if (code == null || code < 32 || code > 126 || c == "\\" || at - from >= LONG)
				bad = true;
			at++;
		}
		if (bad)
			return "";
		at++;
		return source.substring(from, at - 1);
	}

	/** A number as the game writes one: 23, -1, 1.7e+12. */
	function number():Float {
		next();
		var from = at;
		while (at < source.length && "0123456789.+-eE".indexOf(source.charAt(at)) >= 0)
			at++;
		var written = source.substring(from, at);
		if (written.length > LONG || !new EReg("^-?[0-9]+(\\.[0-9]+)?([eE][+-]?[0-9]{1,2})?$", "").match(written)) {
			bad = true;
			return 0;
		}
		return Std.parseFloat(written);
	}
}
