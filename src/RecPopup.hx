package mods.ultimate_records;

import brain.uI.UIButton;
import dBGlobals.DBGlobal;
import facade.DBFacade;
import mods.api.Context;
import mods.api.Subscription;
import openfl.display.DisplayObject;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import openfl.text.TextField;
import openfl.text.TextFormatAlign;
import openfl.ui.Keyboard;

/**
 * The records board: the game's town popup stretched, with four tabs (THIS WEEK, COMPARE, BEST EVER, RECENT
 * RUNS), a help page and a full screen size. Each tab is built when first shown and let go with the board.
 */
class RecPopup {
	static inline final SCALE = 1.8;

	static inline final POPUP_LAYER = 105;

	/** The menu layer that gives Escape to the board. */
	static inline final NAV_LAYER = "ULTIMATE_RECORDS";

	static var TABS:Array<String> = ["THIS WEEK", "COMPARE", "BEST EVER", "RECENT RUNS"];

	var facade:DBFacade;

	var art:RecArt;

	var prefs:RecPrefs;

	/** The key that opens the board, as the game's menu names it. */
	var shortcut:String;

	var onClose:Void->Void;

	var ui:RecUi;

	var tables:RecTables;

	var compare:RecCompare;

	var runs:RecRuns;

	var holder:Sprite;

	var frame:MovieClip;

	/** Each tab's content, once built. */
	var bodies:Array<Null<Sprite>> = [null, null, null, null];

	var closeButton:UIButton;

	var tabs:Array<UIButton> = [];

	var open:Bool = true;

	/** The board's own art (frame, banner, cross, tabs), which the window is fitted to. */
	var artBounds:Rectangle;

	/** The same without the banner, for full screen. */
	var fullBounds:Rectangle;

	var fullButton:Sprite;

	var fullLabel:TextField;

	/** The help page and its close button, while open. */
	var help:Null<RecHelp>;

	var helpClose:Null<UIButton>;

	/** The tab the board opened on: the last one is saved on close only if it differs. */
	var openedTab:Int;

	/** The game's menu layers under the board when it opened. */
	var below:Array<String>;

	/** Escape, the board's own while it is open. */
	var keys:Subscription;

	/** Kept in a field, so the very same listener is removed when the board closes. */
	var resizeListener:Event->Void;

	public function new(ctx:Context, art:RecArt, store:RecStore, prefs:RecPrefs, shortcut:String, onClose:Void->Void) {
		facade = ctx.core.facade;
		this.art = art;
		this.prefs = prefs;
		this.shortcut = shortcut;
		this.onClose = onClose;
		openedTab = prefs.tab;
		frame = art.popup();
		var inventory = ctx.state.account.inventory;
		ui = new RecUi(art, frame, inventory.heroes);
		tables = new RecTables(ui, facade, store, prefs, rebuild, rebuildTables);
		compare = new RecCompare(ui, tables, prefs, rebuild);
		// The game's weapon tooltips open in the overlay's parent.
		runs = new RecRuns(ui, store, prefs, inventory, ctx.overlay.parent, rebuild);
		layoutFrame();
		// Measured before any tab is built: the tabs differ in size, and the board must not move between them.
		for (i in 0...frame.numChildren) {
			var child = frame.getChildAt(i);
			if (!child.visible)
				continue;
			var r = child.getBounds(frame);
			artBounds = artBounds == null ? r : artBounds.union(r);
			if (child.name != "banner_title_label" && child.name != "title_label")
				fullBounds = fullBounds == null ? r : fullBounds.union(r);
		}
		if (prefs.full)
			showBanner(false);
		holder = new Sprite();
		holder.addChild(frame);
		// A press on the board stops here: in a dungeon the game would also take it as a click to walk or attack.
		for (type in [MouseEvent.MOUSE_DOWN, MouseEvent.RIGHT_MOUSE_DOWN, MouseEvent.MIDDLE_MOUSE_DOWN])
			holder.addEventListener(type, keepPress);
		// As the game's popups: a curtain over the town, the board centred over it, Escape to close.
		facade.sceneGraphManager.showPopupCurtain();
		facade.sceneGraphManager.addChild(holder, POPUP_LAYER);
		resizeListener = resize;
		facade.stageRef.addEventListener(Event.RESIZE, resizeListener);
		keys = ctx.onKeyDown(keyDown);
		below = layers();
		facade.menuNavigationController.pushNewLayer(NAV_LAYER, close, closeButton);
		show(prefs.tab);
	}

	/** Escape closes the help, then the board; true keeps it from the game, whose menu it would open. */
	function keyDown(key:UInt):Bool {
		if (key != Keyboard.ESCAPE)
			return false;
		if (help != null)
			closeHelp();
		else
			close();
		return true;
	}

	/**
	 * Closes the board. `leaving`: the town or the dungeon is ending. The game then takes its own menu layers
	 * away, but cannot while the board's layer is on top of them; left behind, they keep a controller in its
	 * menu mode (the stick no longer moves the hero). So the layers that were under the board go with it.
	 */
	public function close(leaving:Bool = false):Void {
		if (!open)
			return;
		open = false;
		keys.cancel();
		facade.stageRef.removeEventListener(Event.RESIZE, resizeListener);
		// Removed wherever it is: when a floor ends with the board open, the game's summary sits on top of it.
		facade.menuNavigationController.removeLayer(NAV_LAYER);
		if (leaving)
			for (layer in below)
				if (layers().indexOf(layer) >= 0)
					facade.menuNavigationController.removeLayer(layer);
		freeKeys(holder);
		facade.sceneGraphManager.removeChild(holder);
		facade.sceneGraphManager.removePopupCurtain();
		closeHelp();
		closeButton.destroy();
		for (tab in tabs)
			tab.destroy();
		art.releaseIcons();
		if (prefs.tab != openedTab)
			prefs.save();
		onClose();
	}

	static function keepPress(event:MouseEvent):Void
		event.stopPropagation();

	/** The game's menu layers now, bottom first. */
	function layers():Array<String> {
		return [for (layer in facade.menuNavigationController.getAllCurrentLayers().split(", ")) if (layer != "") layer];
	}

	/** Fit visible art in the popup layer's coordinates; in full screen without the banner and as big as it goes. */
	function resize(event:Event):Void {
		if (!open || holder == null || holder.parent == null)
			return;
		var stage = facade.stageRef;
		var a = holder.globalToLocal(stage.localToGlobal(new Point(0, 0)));
		var b = holder.globalToLocal(stage.localToGlobal(new Point(stage.stageWidth, stage.stageHeight)));
		var bounds = prefs.full ? fullBounds : artBounds;
		if (bounds == null || bounds.width <= 0 || bounds.height <= 0)
			return;
		var layout = RecLayout.fit(bounds.x, bounds.y, bounds.width, bounds.height, Math.min(a.x, b.x), Math.min(a.y, b.y), Math.abs(b.x - a.x),
			Math.abs(b.y - a.y), prefs.full ? 100.0 : SCALE);
		frame.scaleX = frame.scaleY = layout.scale;
		frame.x = layout.x;
		frame.y = layout.y;
	}

	function showBanner(on:Bool):Void {
		for (name in ["banner_title_label", "title_label"]) {
			var part = frame.getChildByName(name);
			if (part != null)
				part.visible = on;
		}
	}

	function toggleFull():Void {
		prefs.full = !prefs.full;
		prefs.save();
		showBanner(!prefs.full);
		fullLabel.text = prefs.full ? "NORMAL SIZE" : "FULL SCREEN";
		resize(null);
	}

	/** Scales art to a size, from its own size at scale 1. */
	static function fit(art:DisplayObject, width:Float, height:Float):Void {
		art.scaleX = art.scaleY = 1;
		art.scaleX = width / art.width;
		art.scaleY = height / art.height;
	}

	/** The town popup, stretched to the board as the game stretches it for its larger popups. */
	function layoutFrame():Void {
		for (name in ["message_label", "left_button", "center_button", "right_button", "content"]) {
			var child = frame.getChildByName(name);
			if (child != null)
				child.visible = false;
		}
		var top = RecUi.CY - RecUi.H / 2;
		var base = frame.getChildByName("popup_base");
		fit(base, RecUi.W, RecUi.H);
		base.x = RecUi.CX;
		base.y = RecUi.CY;

		var banner = frame.getChildByName("banner_title_label");
		fit(banner, RecUi.W * 0.7, banner.height * 1.3);
		banner.x = RecUi.CX;
		banner.y = top - 4;
		var title = RecArt.field(frame, "title_label");
		var format = title.defaultTextFormat;
		format.size = 26;
		format.align = TextFormatAlign.CENTER;
		title.defaultTextFormat = format;
		title.width = RecUi.W * 0.7;
		title.height = 42;
		title.x = RecUi.CX - title.width / 2;
		title.y = banner.y - 13;
		title.text = "ULTIMATE RECORDS";
		title.mouseEnabled = false;

		// A double click on the board itself, not on a button, is the full screen button.
		frame.doubleClickEnabled = true;
		for (part in [base, banner])
			if (Std.isOfType(part, Sprite)) {
				var back:Sprite = cast part;
				back.mouseChildren = false;
				back.doubleClickEnabled = true;
			}
		frame.addEventListener(MouseEvent.DOUBLE_CLICK, function(_) toggleFull());

		var cross:MovieClip = cast frame.getChildByName("close");
		cross.x = RecUi.CX + RecUi.W / 2 - 6;
		cross.y = top + 8;
		closeButton = new UIButton(facade, cross);
		closeButton.rolloverFilter = DBGlobal.UI_ROLLOVER_FILTER;
		closeButton.releaseCallback = close;

		// Four tabs, right of the view switch and the summary at the top left.
		for (i in 0...TABS.length) {
			var tab = gameButton(frame, TABS[i], RecUi.CX + 60 + (i - 1.5) * 150.0, top + 56, false, function() show(i));
			tab.selectedFilter = DBGlobal.UI_SELECTED_FILTER;
			tabs.push(tab);
		}
		addHelpMark(RecUi.CX + RecUi.W / 2 - 34, top + 56);

		// Full screen, at the bottom right of every tab.
		fullButton = ui.button(frame, prefs.full ? "NORMAL SIZE" : "FULL SCREEN", ui.right() - 112, top + RecUi.H - 34, 110, false, toggleFull);
		fullLabel = cast fullButton.getChildAt(0);
	}

	/** The game's prompt button centred on a point: green, or `red` and a size smaller. */
	function gameButton(parent:Sprite, text:String, x:Float, y:Float, red:Bool, pressed:Void->Void):UIButton {
		var clip = art.tab();
		var label = RecArt.field(clip, "label");
		if (label != null)
			label.text = text;
		if (red) {
			clip.scaleX = clip.scaleY = 0.8;
			clip.filters = [RecArt.red()];
			// The button's highlight is a filter too: on a clip around this one, the red stays under it.
			var face = clip;
			clip = new MovieClip();
			clip.addChild(face);
		}
		clip.x = x;
		clip.y = y;
		parent.addChild(clip);
		var made = new UIButton(facade, clip);
		made.rolloverFilter = DBGlobal.UI_ROLLOVER_FILTER;
		made.releaseCallback = pressed;
		return made;
	}

	/** HELP and a round blue "?" centred on a point, right of the tabs: opens the help page. */
	function addHelpMark(x:Float, y:Float):Void {
		var mark = new Sprite();
		mark.x = x;
		mark.y = y;
		// The word is part of the button.
		mark.graphics.beginFill(0x000000, 0);
		mark.graphics.drawRect(-44, -10, 54, 20);
		mark.graphics.endFill();
		mark.graphics.lineStyle(1.5, RecUi.WHITE);
		mark.graphics.beginFill(0x1E78E0);
		mark.graphics.drawCircle(0, 0, 9);
		mark.graphics.endFill();
		var word = art.text(true, 10, RecUi.WHITE, 34, TextFormatAlign.RIGHT);
		word.text = "HELP";
		word.x = -46;
		word.y = -word.textHeight / 2 - 2;
		var sign = art.text(true, 12, RecUi.WHITE, 18, TextFormatAlign.CENTER);
		sign.text = "?";
		sign.x = -9;
		sign.y = -sign.textHeight / 2 - 2;
		var labels = art.labels();
		labels.addChild(word);
		labels.addChild(sign);
		mark.addChild(labels);
		mark.buttonMode = true;
		mark.mouseChildren = false;
		mark.addEventListener(MouseEvent.CLICK, function(event:MouseEvent) {
			event.stopPropagation();
			openHelp();
		});
		frame.addChild(mark);
	}

	/** The help page over the board, under its title and beside its cross, on the topic of the tab shown. */
	function openHelp():Void {
		ui.hideTip();
		var width = RecUi.W - 40;
		var height = RecUi.H - 52;
		help = new RecHelp(ui, width, height, shortcut, prefs.tab + 1);
		help.panel.x = RecUi.CX - width / 2;
		help.panel.y = RecUi.CY - RecUi.H / 2 + 36;
		helpClose = gameButton(help.panel, "CLOSE", width / 2, height - 28, true, closeHelp);
		frame.addChild(help.panel);
	}

	function closeHelp():Void {
		if (help == null)
			return;
		freeKeys(help.panel);
		helpClose.destroy();
		frame.removeChild(help.panel);
		help = null;
		helpClose = null;
	}

	/** Shows a tab, built the first time only: the board does not change while it is open. */
	function show(tab:Int):Void {
		// The board opens next time on the tab last shown: saved once, when it closes.
		prefs.tab = tab;
		for (i in 0...tabs.length) {
			tabs[i].selected = i == tab;
			if (bodies[i] != null)
				bodies[i].visible = i == tab;
		}
		if (bodies[tab] == null) {
			bodies[tab] = ui.begin();
			frame.addChild(bodies[tab]);
			var top = RecUi.CY - RecUi.H / 2;
			if (tab == 0)
				tables.week(top);
			else if (tab == 1)
				compare.build(top);
			else if (tab == 2)
				tables.ever(top);
			else
				runs.build(top);
			ui.end();
		}
		// The full screen button stays over every tab.
		frame.addChild(fullButton);
		resize(null);
	}

	/** Builds the tab shown again, after a choice changed what it shows. */
	function rebuild():Void {
		ui.hideTip();
		drop(prefs.tab);
		show(prefs.tab);
	}

	/** The same after a choice the tables share: the other two are built again when next shown. */
	function rebuildTables():Void {
		for (tab in 0...3)
			drop(tab);
		rebuild();
	}

	function drop(tab:Int):Void {
		if (bodies[tab] == null)
			return;
		freeKeys(bodies[tab]);
		frame.removeChild(bodies[tab]);
		bodies[tab] = null;
	}

	/** Key presses go to what was last clicked: gone with a removed `part`, no key would work until the next click. */
	function freeKeys(part:Sprite):Void {
		var stage = facade.stageRef;
		if (stage.focus != null && part.contains(stage.focus))
			stage.focus = null;
	}
}
