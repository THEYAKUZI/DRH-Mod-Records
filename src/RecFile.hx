package mods.ultimate_records;

import haxe.Json;
import mods.api.Context;
import sys.FileSystem;
import sys.io.File;

/**
 * Reads the mod's own files as if anyone could have written them: a file too big, with groups inside groups
 * inside groups, or that is no JSON is kept as `<file>.bad` and never used, and what a good one holds
 * is taken value by value, each of its own kind and within its bounds. Nothing in a file is ever run or
 * opened. The api writes them (`Context.save`), whole or not at all, and keeps the last content beside.
 */
class RecFile {
	/** How many { } and [ ] can be inside one another: the mod's own files have four. */
	static inline final DEEPEST = 8;

	/** What `name`.json holds, or its last content when it cannot be used; null for neither. `most`: its size in bytes at most. */
	public static function load(ctx:Context, name:String, most:Int):Dynamic {
		var path = ctx.data + "/" + name + ".json";
		if (!FileSystem.exists(path)) {
			// The new content alone: the game stopped while it took the old one's place.
			path += ".tmp";
			if (!FileSystem.exists(path))
				return null;
		}
		for (file in [path, ctx.data + "/" + name + ".json.bak"])
			try {
				if (!FileSystem.exists(file))
					continue;
				if (FileSystem.stat(file).size > most)
					throw "too big";
				var text = File.getContent(file);
				if (!shallow(text))
					throw "too deep";
				var data:Dynamic = Json.parse(text);
				if (!isGroup(data))
					throw "not a { }";
				return data;
			} catch (error:Dynamic) {
				ctx.log("could not use " + file + ", kept as " + file + ".bad: " + error);
				setAside(ctx, file, file + ".bad");
			}
		return null;
	}

	static function setAside(ctx:Context, file:String, bad:String):Void {
		try {
			if (FileSystem.exists(bad))
				FileSystem.deleteFile(bad);
			FileSystem.rename(file, bad);
		} catch (error:Dynamic) {
			ctx.log("could not keep it: " + error);
		}
	}

	/** Whether nothing in it is deeper than DEEPEST: the game's reader goes down with it, thousands deep would stop the game. */
	static function shallow(text:String):Bool {
		// Only the signs that matter stay, so a long file is a short walk.
		var signs = new EReg("\\\\.|[^\\[\\]{}\"\\\\]+", "gs").replace(text, "");
		var depth = 0;
		var quoted = false;
		for (i in 0...signs.length) {
			var c = signs.charAt(i);
			if (c == '"')
				quoted = !quoted;
			else if (!quoted && (c == "{" || c == "[")) {
				if (++depth > DEEPEST)
					return false;
			} else if (!quoted)
				depth--;
		}
		return true;
	}

	/** Whether it is a { }. */
	public static function isGroup(value:Dynamic):Bool {
		return Reflect.isObject(value) && !Std.isOfType(value, Array) && !Std.isOfType(value, String);
	}

	/** A list's values, `most` of them at most; none when it is no list. */
	public static function list(value:Dynamic, most:Int):Array<Dynamic> {
		if (!Std.isOfType(value, Array))
			return [];
		var all:Array<Dynamic> = value;
		return all.length > most ? all.slice(0, most) : all;
	}

	/** A number between two others, else `otherwise`. */
	public static function number(value:Dynamic, least:Float, most:Float, otherwise:Float):Float {
		if (!Std.isOfType(value, Float))
			return otherwise;
		var n:Float = value;
		return n >= least && n <= most ? n : otherwise;
	}

	public static function whole(value:Dynamic, least:Int, most:Int, otherwise:Int):Int {
		return Std.int(number(value, least, most, otherwise));
	}

	/** A name as it shows on the board: one short line. */
	public static function name(value:Dynamic):String {
		if (!Std.isOfType(value, String))
			return "";
		var text:String = value;
		return new EReg("[\\x00-\\x1F\\x7F]+", "g").replace(text.substr(0, 60), " ");
	}

	/** Whether it is an Ultimate Rampage map's constant; one the board does not know yet counts too. */
	public static function isMap(value:Dynamic):Bool {
		return Std.isOfType(value, String) && new EReg("^INFINITE_[A-Z0-9_]{1,40}$", "").match(value);
	}
}
