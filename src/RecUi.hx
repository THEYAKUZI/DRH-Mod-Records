package mods.ultimate_records;

import mods.api.account.OwnedHero;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.geom.Point;
import openfl.text.TextField;
import openfl.text.TextFormatAlign;

/**
 * What the board's tabs are drawn with: its measures and colors, the layers of the tab being built, and
 * the pieces they share (buttons, squares to choose, labels, icons, the hover card).
 */
class RecUi {
	/** The board's size, in the popup symbol's own units. */
	public static inline final W = 940.0;

	public static inline final H = 520.0;

	/** The centre of the popup symbol's frame, which the board keeps. */
	public static inline final CX = 380.0;

	public static inline final CY = 253.0;

	public static inline final MARGIN = 36.0;

	/** The square of a hero or a map to choose. */
	public static inline final TILE = 42.0;

	static inline final ARROW_SIZE = 30.0;

	/** The hover card of a pet, consumable or kill switch. */
	static inline final TIP_WIDTH = 240.0;

	public static inline final ICON = 34.0;

	public static inline final ROW = 26.0;

	public static inline final SMALL_CHEST = 19.0;

	public static inline final GOLD = 0xFFCC00;

	public static inline final WHITE = 0xFFFFFF;

	public static inline final DIM = 0xB8A48C;

	static inline final PURPLE = 0xC27BFF;

	public static inline final RED = 0xFF5B4D;

	static inline final YELLOW = 0xFFE14D;

	public static inline final GREEN = 0x58E35A;

	/** Floor 55, the colour of its crown. */
	public static inline final ORANGE = 0xFF9A2E;

	/** The friend's floors in the compare. */
	public static inline final BLUE = 0x4FB4FF;

	public var art:RecArt;

	/** The account's heroes by board column, null where the account has not got that hero. */
	public var owned:Array<Null<OwnedHero>>;

	/** The tab being built. */
	public var body:Sprite;

	/** Its labels, over the rest of it. */
	public var texts:Sprite;

	/** Its green checks, drawn in one shape. */
	var marks:Sprite;

	/** The board's art: the tabs are in it, the hover card on top of them. */
	var frame:Sprite;

	/** The hover card, made on the first hover. */
	var tip:Null<Sprite>;

	var tipName:Null<TextField>;

	var tipText:Null<TextField>;

	public function new(art:RecArt, frame:Sprite, heroes:Array<OwnedHero>) {
		this.art = art;
		this.frame = frame;
		owned = [];
		for (i in 0...RecData.HERO_IDS.length)
			owned.push(null);
		for (hero in heroes) {
			var id:Int = hero.classId;
			var column = RecData.HERO_IDS.indexOf(id);
			if (column >= 0)
				owned[column] = hero;
		}
	}

	/** Starts a tab, on new layers. */
	public function begin():Sprite {
		body = new Sprite();
		body.mouseEnabled = false;
		texts = art.labels();
		marks = new Sprite();
		marks.mouseEnabled = false;
		return body;
	}

	/** Ends the tab: its checks, then its labels, over the rest. */
	public function end():Void {
		body.addChild(marks);
		body.addChild(texts);
	}

	/** A row of two buttons at the top left, one of them chosen. */
	public function pair(names:Array<String>, y:Float, chosen:Int, pick:Int->Void):Void {
		for (i in 0...names.length)
			button(body, names[i], left() + 4 + i * 76, y, 72, i == chosen, function() {
				if (i != chosen)
					pick(i);
			});
	}

	/** A `TILE` square to click, edged in gold when `lit`; `pressed` is told whether Ctrl is held. */
	public function tile(x:Float, y:Float, lit:Bool, pressed:Bool->Void):Sprite {
		var square = new Sprite();
		square.graphics.lineStyle(lit ? 2 : 1, GOLD, lit ? 1 : 0.3);
		square.graphics.beginFill(lit ? 0x6B3A12 : 0x000000, lit ? 0.7 : 0.3);
		square.graphics.drawRoundRect(0, 0, TILE, TILE, 8, 8);
		square.graphics.endFill();
		square.x = x;
		square.y = y;
		square.buttonMode = true;
		square.mouseChildren = false;
		square.addEventListener(MouseEvent.CLICK, function(event:MouseEvent) {
			event.stopPropagation();
			pressed(event.ctrlKey);
		});
		body.addChild(square);
		return square;
	}

	/** Shows the hover card over a `size` square while the mouse is on it. */
	public function hover(square:Sprite, name:String, text:String, size:Float):Void {
		square.addEventListener(MouseEvent.ROLL_OVER, function(_) showTip(square, name, text, size));
		square.addEventListener(MouseEvent.ROLL_OUT, function(_) hideTip());
	}

	/** A small button: gold when chosen. Its label is its only child. */
	public function button(parent:Sprite, text:String, x:Float, y:Float, width:Float, chosen:Bool, pressed:Void->Void):Sprite {
		var button = new Sprite();
		button.x = x;
		button.y = y;
		button.buttonMode = true;
		button.mouseChildren = false;
		button.graphics.beginFill(chosen ? 0x6B3A12 : 0x000000, chosen ? 0.9 : 0.35);
		button.graphics.lineStyle(1, GOLD, chosen ? 1 : 0.4);
		button.graphics.drawRoundRect(0, 0, width, 18, 6, 6);
		button.graphics.endFill();
		var label = art.text(true, 9, chosen ? GOLD : WHITE, width, TextFormatAlign.CENTER);
		label.text = text;
		fitOneLine(label, width, 9);
		label.y = 1;
		button.addChild(label);
		button.addEventListener(MouseEvent.CLICK, function(event:MouseEvent) {
			event.stopPropagation();
			pressed();
		});
		parent.addChild(button);
		return button;
	}

	/** A word in the middle of a choice's square. */
	public function tileLabel(tile:Sprite, word:String, size:Int):Void {
		var label = art.text(true, size, GOLD, TILE, TextFormatAlign.CENTER);
		label.text = word;
		fitOneLine(label, TILE, size);
		label.y = (TILE - label.textHeight) / 2 - 2;
		var outlined = art.labels();
		outlined.addChild(label);
		tile.addChild(outlined);
	}

	/** The game's page arrows, left and right, centred on `leftX` and `rightX` at `y`: `step` takes -1 or 1. */
	public function arrows(leftX:Float, rightX:Float, y:Float, step:Int->Void):Void {
		var clip = art.pager();
		if (clip == null)
			return;
		for (k in 0...2) {
			var found = clip.getChildByName(k == 0 ? "page_left" : "page_right");
			if (!Std.isOfType(found, MovieClip))
				continue;
			var side:MovieClip = cast found;
			clip.removeChild(side);
			side.scaleX = side.scaleY = 1;
			var natural = side.getBounds(side);
			var scale = ARROW_SIZE / Math.max(1, natural.height);
			side.scaleX = k == 0 ? scale : -scale;
			side.scaleY = scale;
			body.addChild(side);
			var placed = side.getBounds(body);
			side.x += (k == 0 ? leftX : rightX) - (placed.x + placed.width / 2);
			side.y += y - (placed.y + placed.height / 2);
			arrow(side, true, function() step(k == 0 ? -1 : 1));
		}
	}

	/** One of the game's page arrows: its up, over and disabled looks shown by hand, `pressed` on a click while `on`. */
	public function arrow(clip:Null<MovieClip>, on:Bool, pressed:Void->Void):Void {
		if (clip == null)
			return;
		var up = clip.getChildByName("up");
		var over = clip.getChildByName("over");
		var off = clip.getChildByName("disabled");
		function look(hover:Bool):Void {
			if (up != null)
				up.visible = on && !hover;
			if (over != null)
				over.visible = on && hover;
			if (off != null)
				off.visible = !on;
		}
		look(false);
		clip.mouseChildren = false;
		if (!on) {
			clip.mouseEnabled = false;
			return;
		}
		clip.buttonMode = true;
		clip.addEventListener(MouseEvent.ROLL_OVER, function(_) look(true));
		clip.addEventListener(MouseEvent.ROLL_OUT, function(_) look(false));
		clip.addEventListener(MouseEvent.CLICK, function(event:MouseEvent) {
			event.stopPropagation();
			pressed();
		});
	}

	/** A dark band behind every other row, as the game's leaderboards. */
	public function stripe(x:Float, y:Float, width:Float, height:Float):Void {
		var band = new Sprite();
		band.graphics.beginFill(0x000000, 0.22);
		band.graphics.drawRoundRect(x, y, width, height, 8, 8);
		band.graphics.endFill();
		band.mouseEnabled = false;
		body.addChild(band);
	}

	public function add(label:TextField, text:String, x:Float, rowY:Float):Void {
		label.text = text;
		label.x = x;
		centre(label, rowY);
		texts.addChild(label);
	}

	/** A green check mark centred on a point. */
	public function check(x:Float, y:Float):Void {
		var g = marks.graphics;
		g.lineStyle(3, GREEN);
		g.moveTo(x - 6, y);
		g.lineTo(x - 2, y + 4);
		g.lineTo(x + 6, y - 5);
	}

	/** A goal's icon in a `size` square centred on `into`: the legendary chest, the gems, the trophy, the last floor's; grey until `earned`. */
	public function goalIcon(goal:Int, size:Float, into:Sprite, earned:Bool):Void {
		into.mouseEnabled = into.mouseChildren = false;
		if (goal == 0) {
			art.chest(size, into, earned, false);
			return;
		}
		if (goal == 1)
			art.gems(size, into);
		else if (goal == 2)
			art.trophy(size - 2, into);
		else
			art.crown(size, into);
		if (!earned)
			RecArt.grey(into);
	}

	/** 1-15 white, 16-20 purple (chest), 21-25 red (gems), 26-54 yellow (trophy), 55 orange (the last floor, as its crown). */
	public static function floorColor(floor:Int):Int {
		if (floor <= 0)
			return DIM;
		if (floor < RecData.GOALS[0])
			return WHITE;
		if (floor < RecData.GOALS[1])
			return PURPLE;
		if (floor < RecData.GOALS[2])
			return RED;
		if (floor < RecData.GOALS[3])
			return YELLOW;
		return ORANGE;
	}

	/** A hero's icon, its skin's when the account has it, greyed when not. */
	public function heroIcon(column:Int, x:Float, y:Float, size:Float):Void {
		var icon = heroArt(column, size);
		icon.x = x;
		icon.y = y;
		icon.mouseEnabled = icon.mouseChildren = false;
		body.addChild(icon);
	}

	/** A hero's icon centred on its origin, as `heroIcon` places it. */
	public function heroArt(column:Int, size:Float):Sprite {
		var icon = new Sprite();
		var hero = owned[column];
		var skin:Int = hero == null ? 0 : hero.skinId;
		art.hero(RecData.HERO_CONSTANTS[column], skin, size, icon);
		if (hero == null)
			RecArt.grey(icon);
		return icon;
	}

	/** The hover card above `over` (a `size` square), or under it where the top of the screen would cut it: a name in gold and a description. */
	function showTip(over:Sprite, name:String, text:String, size:Float):Void {
		if (tip == null) {
			tip = new Sprite();
			tip.mouseEnabled = false;
			tip.mouseChildren = false;
			tipName = art.text(true, 12, GOLD, TIP_WIDTH - 16, TextFormatAlign.LEFT);
			tipText = art.text(false, 11, WHITE, TIP_WIDTH - 16, TextFormatAlign.LEFT);
			tipText.multiline = true;
			tipText.wordWrap = true;
			tipName.x = 8;
			tipText.x = 8;
			tipName.y = 6;
			tipText.y = 26;
			tip.addChild(tipName);
			tip.addChild(tipText);
		}
		tipName.text = name;
		tipText.text = text;
		tipText.height = text == "" ? 0 : tipText.textHeight + 6;
		// A name alone gets a card its own width.
		var width = text == "" ? tipName.textWidth + 20 : TIP_WIDTH;
		var height = 30 + (text == "" ? 0 : tipText.height);
		tip.graphics.clear();
		tip.graphics.lineStyle(1.5, GOLD, 0.8);
		tip.graphics.beginFill(0x120C08, 0.95);
		tip.graphics.drawRoundRect(0, 0, width, height, 10, 10);
		tip.graphics.endFill();
		// Kept inside the board's width.
		var above = frame.globalToLocal(over.localToGlobal(new Point(size / 2, 0)));
		tip.x = Math.min(Math.max(above.x - width / 2, left()), right() - width);
		tip.y = above.y - height - 6;
		frame.addChild(tip);
		if (tip.stage != null && tip.getBounds(tip.stage).top < 0) {
			var under = frame.globalToLocal(over.localToGlobal(new Point(size / 2, size)));
			tip.y = under.y + 6;
		}
	}

	public function hideTip():Void {
		if (tip != null && tip.parent != null)
			tip.parent.removeChild(tip);
	}

	/** Shrinks a one-line label's font until it fits its width. */
	public static function fitOneLine(label:TextField, width:Float, size:Int):Void {
		if (label.textWidth <= width - 4)
			return;
		var format = label.getTextFormat();
		format.size = Std.int(Math.max(7, Math.floor(size * (width - 4) / label.textWidth)));
		label.setTextFormat(format);
	}

	/** Centres a label on a row's height. */
	public static function centre(label:TextField, rowY:Float):Void {
		label.y = rowY + (ROW - label.textHeight) / 2 - 2;
	}

	public inline function left():Float
		return CX - W / 2 + MARGIN;

	public inline function right():Float
		return CX + W / 2 - MARGIN;
}
