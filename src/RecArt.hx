package mods.ultimate_records;

import brain.assetRepository.AssetLoadingComponent;
import brain.assetRepository.SwfAsset;
import brain.uI.UIObject;
import brain.utils.ColorMatrix;
import facade.DBFacade;
import facade.GameMasterLocale;
import gameMasterDictionary.GMDungeonModifier;
import gameMasterDictionary.GMNpc;
import gameMasterDictionary.GMOffer;
import gameMasterDictionary.GMSkin;
import gameMasterDictionary.GMStackable;
import mods.api.Dictionaries;
import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.DisplayObject;
import openfl.display.DisplayObjectContainer;
import openfl.display.MovieClip;
import openfl.display.PixelSnapping;
import openfl.display.Sprite;
import openfl.filters.ColorMatrixFilter;
import openfl.filters.GlowFilter;
import openfl.geom.Matrix;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;

/**
 * The game's art the board is made of: the town popup and tab, the hero and chest icons,
 * and the popup's two fonts (its title's comic one, its message's bold one).
 */
class RecArt {
	static inline final TOWN_SWF = "Resources/Art2D/UI/db_UI_town.swf";

	static inline final ITEMS_SWF = "Resources/Art2D/Icons/Items/db_icons_items.swf";

	static inline final CHEST = "db_items_chests_legendary";

	static inline final GEMS = "db_items_gems_small";

	/** The world map, whose map nodes hold the golden trophy of a map cleared. */
	static inline final MAP_SWF = "Resources/Art2D/UI/db_UI_map.swf";

	static inline final WORLD_MAP = "Map_2_1";

	static inline final CUP_PIXELS = 64;

	/** The campaign boss of each of RecData.MAPS: its icon on the world map stands for the map. The Ruins have none. */
	static var BOSSES:Array<String> = [
		"ARENA_BOSS_2", "CATACOMBS_BOSS", "PRISON_BOSS", "ICE_CAVES_BOSS", "NORDIC_VILLAGE_BOSS", "TEMPLE_BOSS", "DINO_BOSS", "", "TRIBAL_BOSS"
	];

	/** The pyramid of the Ruins on the world map's own picture: its centre and the side of the square around it. */
	static inline final PYRAMID_X = 9546.0;

	static inline final PYRAMID_Y = 820.0;

	static inline final PYRAMID_SIDE = 165.0;

	/** A map's picture, twice the largest size it shows at. */
	static inline final PICTURE_PIXELS = 84;

	/** The shop's panel for a tab bought out, in the town swf: its orange crown marks an Ultimate Rampage map's last floor. */
	static inline final CROWN_PANEL = "shop_offer_inventory_empty";

	/** The chest's own size in its symbol, around the symbol's origin. */
	static inline final CHEST_BOX = 104.0;

	static inline final GREYED_ALPHA = 0.45;

	/** The outline of the game's popup text. */
	static inline final OUTLINE = 0x330000;

	public var ready(get, never):Bool;

	var facade:DBFacade;

	var loader:AssetLoadingComponent;

	/** The game art of RECENT RUNS' loadouts and kill switches: only while a board shows it. */
	var iconLoader:Null<AssetLoadingComponent>;

	var town:Null<SwfAsset>;

	var titleFont:String = "_sans";

	var bodyFont:String = "_sans";

	var embedded:Bool = false;

	var items:Null<SwfAsset>;

	/** The world map's trophy, drawn once; null until the map's swf is in, or if it has none. */
	var cup:Null<BitmapData>;

	/** The maps' pictures, by RecData.MAPS' order, drawn once from the world map; null until its swf is in. */
	var mapPictures:Null<Array<Null<BitmapData>>>;

	/** Runs `loaded` once the town art and the chest are in. */
	public function new(facade:DBFacade, loaded:Void->Void) {
		this.facade = facade;
		loader = new AssetLoadingComponent(facade);
		loader.getSwfAsset(DBFacade.buildFullDownloadPath(TOWN_SWF), function(asset:SwfAsset) {
			var sample = create(asset, "popup");
			var title = sample == null ? null : field(sample, "title_label");
			var body = sample == null ? null : field(sample, "message_label");
			if (title == null || body == null)
				return;
			titleFont = title.defaultTextFormat.font;
			bodyFont = body.defaultTextFormat.font;
			embedded = title.embedFonts;
			town = asset;
			if (ready)
				loaded();
		});
		loader.getSwfAsset(DBFacade.buildFullDownloadPath(ITEMS_SWF), function(asset:SwfAsset) {
			items = asset;
			if (ready)
				loaded();
		});
		loader.getSwfAsset(DBFacade.buildFullDownloadPath(MAP_SWF), makeCup);
	}

	function get_ready():Bool {
		return town != null && items != null;
	}

	/** The game's town popup: a frame (`popup_base`), a banner and its title, a close button. */
	public function popup():MovieClip {
		return create(town, "popup");
	}

	/** The game's page switcher (the shop's): `page_left` and `page_right`, each with up, over and disabled looks. */
	public function pager():MovieClip {
		return create(town, "pagination_fm");
	}

	/** The game's prompt button, used for the tabs. */
	public function tab():MovieClip {
		return create(town, "UI_prompt_button_extended");
	}

	/** Turns the green prompt button red, for closing. */
	public static function red():ColorMatrixFilter {
		var matrix = new ColorMatrix();
		matrix.adjustHue(-115);
		matrix.adjustSaturation(1.5);
		return matrix.filter;
	}

	public static function field(clip:MovieClip, name:String):Null<TextField> {
		var child = clip.getChildByName(name);
		return Std.isOfType(child, TextField) ? cast child : null;
	}

	/**
	 * A layer for labels, outlined as the game's popups are: one outline for all of them, as one for
	 * each would cost a render pass per label.
	 */
	public function labels():Sprite {
		var layer = new Sprite();
		layer.mouseEnabled = false;
		layer.mouseChildren = false;
		layer.filters = [new GlowFilter(OUTLINE, 1, 4, 4, 4)];
		return layer;
	}

	/** A label in the popup's title font, or else its message font, to go in `labels()`. */
	public function text(title:Bool, size:Int, color:Int, width:Float, align:TextFormatAlign):TextField {
		var label = new TextField();
		label.selectable = false;
		label.mouseEnabled = false;
		label.embedFonts = embedded;
		label.width = width;
		label.height = size * 1.7;
		var format = new TextFormat(title ? titleFont : bodyFont, size, color);
		format.align = align;
		label.defaultTextFormat = format;
		return label;
	}

	/**
	 * The legendary chest, in a `size` square centred on `into`'s origin, greyed when not `earned`. Its
	 * symbol is a shine looping over the chest through masks, and holds more art beside it, so it is
	 * scaled on the chest's own box and clipped to it. It stays on its first frame and is drawn once into a
	 * cached image: the board shows dozens, which would all redraw every frame.
	 */
	public function chest(size:Float, into:Sprite, earned:Bool):Void {
		var clip = create(items, CHEST);
		if (clip == null)
			return;
		clip.scaleX = clip.scaleY = size / CHEST_BOX;
		var clipMask = new Sprite();
		clipMask.graphics.beginFill(0);
		clipMask.graphics.drawRect(-size / 2, -size / 2, size, size);
		clipMask.graphics.endFill();
		into.addChild(clip);
		into.addChild(clipMask);
		clip.mask = clipMask;
		if (!earned)
			grey(into);
		still(clip);
		into.cacheAsBitmap = true;
	}

	/**
	 * The same chest as one flat image, for the round button: the game sets every clip inside its buttons
	 * playing, still or not, and the shine would run over it.
	 */
	public function flatChest(size:Float, into:Sprite):Void {
		var clip = create(items, CHEST);
		if (clip == null)
			return;
		still(clip);
		var image = new Bitmap(picture(clip, 0, 0, CHEST_BOX), PixelSnapping.AUTO, true);
		image.width = image.height = size;
		image.x = image.y = -size / 2;
		into.addChild(image);
	}

	/** The game's small pile of gems, fitted in a `size` square centred on `into`, drawn once into an image. */
	public function gems(size:Float, into:Sprite):Void {
		var clip = create(items, GEMS);
		if (clip == null)
			return;
		still(clip);
		var bounds = clip.getBounds(clip);
		var scale = size / Math.max(bounds.width, bounds.height);
		clip.scaleX = clip.scaleY = scale;
		clip.x = -(bounds.x + bounds.width / 2) * scale;
		clip.y = -(bounds.y + bounds.height / 2) * scale;
		into.addChild(clip);
		into.cacheAsBitmap = true;
	}

	/** The world map's golden trophy, centred on `into`. */
	public function trophy(size:Float, into:Sprite):Void {
		if (cup == null)
			return;
		var image = new Bitmap(cup, PixelSnapping.AUTO, true);
		image.width = image.height = size;
		image.x = image.y = -size / 2;
		into.addChild(image);
	}

	/** The golden trophy of a map node of the world map (its `defeated` clip's last part), drawn once. */
	function makeCup(map:SwfAsset):Void {
		var world = create(map, WORLD_MAP);
		if (world != null)
			makeMapPictures(world);
		var art = world == null ? null : defeatedTrophy(world, 0);
		if (art == null)
			return;
		var bounds = art.getBounds(art);
		var scale = CUP_PIXELS / Math.max(bounds.width, bounds.height);
		cup = new BitmapData(CUP_PIXELS, CUP_PIXELS, true, 0);
		var matrix = new Matrix();
		matrix.translate(-(bounds.x + bounds.width / 2), -(bounds.y + bounds.height / 2));
		matrix.scale(scale, scale);
		matrix.translate(CUP_PIXELS / 2, CUP_PIXELS / 2);
		cup.draw(art, matrix, null, null, null, true);
	}

	/** Each map's picture, from the world map: its boss's icon, and for the Ruins the pyramid of the map itself. */
	function makeMapPictures(world:MovieClip):Void {
		var ground:Null<DisplayObjectContainer> = cast world.getChildByName("worldmap");
		if (ground == null)
			return;
		mapPictures = [];
		for (boss in BOSSES) {
			var node = boss == "" ? null : named(ground, boss, 0);
			var unlocked:Null<DisplayObjectContainer> = node == null ? null : cast node.getChildByName("unlocked");
			if (unlocked != null) {
				var icon = unlocked.getChildAt(0);
				var box = icon.getBounds(icon);
				mapPictures.push(picture(icon, box.x + box.width / 2, box.y + box.height / 2, Math.max(box.width, box.height)));
			} else
				mapPictures.push(boss == "" ? round(picture(ground.getChildAt(0), PYRAMID_X, PYRAMID_Y, PYRAMID_SIDE)) : null);
		}
	}

	/** The clip called `name` in `box`: the world map keeps its nodes by region. */
	static function named(box:DisplayObjectContainer, name:String, depth:Int):Null<DisplayObjectContainer> {
		var found = box.getChildByName(name);
		if (found != null)
			return cast found;
		if (depth < 2)
			for (i in 0...box.numChildren)
				if (Std.isOfType(box.getChildAt(i), DisplayObjectContainer)) {
					var inside = named(cast box.getChildAt(i), name, depth + 1);
					if (inside != null)
						return inside;
				}
		return null;
	}

	/** A `side` square of `art` around a point, as an image: drawn four times larger, then halved twice, to stay sharp. */
	static function picture(art:DisplayObject, x:Float, y:Float, side:Float):BitmapData {
		var pixels = PICTURE_PIXELS * 4;
		var image = new BitmapData(pixels, pixels, true, 0);
		var scale = pixels / side;
		image.draw(art, new Matrix(scale, 0, 0, scale, pixels / 2 - x * scale, pixels / 2 - y * scale), null, null, null, true);
		while (pixels > PICTURE_PIXELS) {
			pixels = pixels >> 1;
			var half = new BitmapData(pixels, pixels, true, 0);
			half.draw(image, new Matrix(0.5, 0, 0, 0.5), null, null, null, true);
			image.dispose();
			image = half;
		}
		return image;
	}

	/** Cut to a disc with a dark edge, as the bosses' icons have. */
	static function round(image:BitmapData):BitmapData {
		var disc = new Sprite();
		disc.graphics.lineStyle(4, 0x2A1406);
		disc.graphics.beginBitmapFill(image, null, false, true);
		disc.graphics.drawCircle(image.width / 2, image.height / 2, image.width / 2 - 3);
		disc.graphics.endFill();
		var out = new BitmapData(image.width, image.height, true, 0);
		out.draw(disc, null, null, null, null, true);
		image.dispose();
		return out;
	}

	static function defeatedTrophy(node:DisplayObject, depth:Int):Null<DisplayObject> {
		if (!Std.isOfType(node, DisplayObjectContainer) || depth > 6)
			return null;
		var box:DisplayObjectContainer = cast node;
		if (node.name == "defeated" && box.numChildren > 0)
			return box.getChildAt(box.numChildren - 1);
		for (i in 0...box.numChildren) {
			var found = defeatedTrophy(box.getChildAt(i), depth + 1);
			if (found != null)
				return found;
		}
		return null;
	}

	/** Stops a clip and every clip in it on their first frame. */
	static function still(target:DisplayObject):Void {
		if (Std.isOfType(target, MovieClip)) {
			var clip:MovieClip = cast target;
			clip.gotoAndStop(1);
		}
		if (Std.isOfType(target, DisplayObjectContainer)) {
			var box:DisplayObjectContainer = cast target;
			for (i in 0...box.numChildren)
				still(box.getChildAt(i));
		}
	}

	/**
	 * The shop's orange crown (its "nothing here, you bought it all" panel), for an Ultimate Rampage map's
	 * last floor, in a `size` square centred on `into`, drawn once into a cached image. The crown has no
	 * symbol of its own: it is the panel's one part that is neither its art (`bg`, `ribbon`) nor a text.
	 */
	public function crown(size:Float, into:Sprite):Void {
		var panel = create(town, CROWN_PANEL);
		if (panel == null)
			return;
		var art:Null<DisplayObject> = null;
		for (i in 0...panel.numChildren) {
			var child = panel.getChildAt(i);
			if (!Std.isOfType(child, TextField) && child.name != "bg" && child.name != "ribbon")
				art = child;
		}
		if (art == null)
			return;
		panel.removeChild(art);
		fit(art, size);
		into.addChild(art);
		into.cacheAsBitmap = true;
	}

	/** Scales `art` to fill a `size` square, centred on its parent's origin, whatever the symbol's own origin. */
	static function fit(art:DisplayObject, size:Float):Void {
		art.x = art.y = 0;
		art.scaleX = art.scaleY = 1;
		var bounds = art.getBounds(art);
		if (bounds.width <= 0 || bounds.height <= 0)
			return;
		var scale = size / Math.max(bounds.width, bounds.height);
		art.scaleX = art.scaleY = scale;
		art.x = -(bounds.x + bounds.width / 2) * scale;
		art.y = -(bounds.y + bounds.height / 2) * scale;
	}

	/**
	 * Game text, as the floor shows it on hover, by `kind` (0 a pet, 1 a consumable, 2 a kill switch):
	 * [name, description, its icon's swf, its icon's symbol]; null when the game does not know the id.
	 */
	public function itemInfo(id:Int, kind:Int):Null<Array<String>> {
		var gm = facade.gameMaster;
		if (gm == null)
			return null;
		if (kind == 0) {
			var npc:GMNpc = cast Dictionaries.get(gm.npcById, id);
			if (npc == null)
				return null;
			return [
				GameMasterLocale.getGameMasterSubString("PET_NAME", npc.Constant),
				GameMasterLocale.getGameMasterSubString("PET_DESCRIPTION", npc.Constant),
				npc.IconSwfFilepath,
				npc.IconName
			];
		}
		if (kind == 2) {
			var modifier:GMDungeonModifier = cast Dictionaries.get(gm.dungeonModifierById, id);
			if (modifier == null)
				return null;
			return [
				GameMasterLocale.getGameMasterSubString("DUNGEON_MODIFIER_NAME", modifier.Constant),
				GameMasterLocale.getGameMasterSubString("DUNGEON_MODIFIER_DESCRIPTION", modifier.Constant),
				modifier.IconFilepath,
				modifier.IconName
			];
		}
		var stack:GMStackable = cast Dictionaries.get(gm.stackableById, id);
		if (stack == null)
			return null;
		return [
			GameMasterLocale.getGameMasterSubString("STACKABLE_NAME", stack.Constant),
			GameMasterLocale.getGameMasterSubString("STACKABLE_DESCRIPTION", stack.Constant),
			stack.UISwfFilepath,
			stack.IconName
		];
	}

	/**
	 * A symbol of a game swf (loaded once, the loader keeps it), still, in a `size` square centred on `into`.
	 */
	public function gameIcon(swf:String, symbol:String, size:Float, into:Sprite):Void {
		if (swf == null || swf == "" || symbol == null || symbol == "")
			return;
		if (iconLoader == null)
			iconLoader = new AssetLoadingComponent(facade);
		iconLoader.getSwfAsset(DBFacade.buildFullDownloadPath(swf), function(asset:SwfAsset) {
			var clip = create(asset, symbol);
			if (clip == null)
				return;
			still(clip);
			fit(clip, size);
			into.addChild(clip);
		});
	}

	/** A hero's round icon: its skin's, else its default skin's. */
	public function hero(constant:String, skinId:Int, size:Float, into:Sprite):Void {
		var gm = facade.gameMaster;
		var skin:GMSkin = skinId > 0 ? gm.getSkinByType(skinId) : null;
		if (skin == null) {
			var gmHero = gm.getHeroByConstant(constant);
			if (gmHero != null)
				skin = gm.getSkinByConstant(gmHero.DefaultSkin);
		}
		if (skin != null)
			icon(skin.UISwfFilepath, skin.IconName, size, into);
	}

	/** What the shop asks for a hero, such as "500 GEMS", from its offer; "" when it sells none. */
	public function heroPrice(heroId:Int):String {
		for (offer in facade.gameMaster.Offers) {
			var o:GMOffer = offer;
			if (o.Details != null && o.Details.length > 0 && (o.Details[0].HeroId : Int) == heroId)
				return o.mPrice + " " + (o.CurrencyType == null || o.CurrencyType == "PREMIUM" ? "GEMS" : o.CurrencyType.toUpperCase());
		}
		return "";
	}

	/** Greys out art, as for what is not there yet. */
	public static function grey(target:DisplayObject):Void {
		target.filters = [
			new ColorMatrixFilter([
				0.3, 0.59, 0.11, 0, 0,
				0.3, 0.59, 0.11, 0, 0,
				0.3, 0.59, 0.11, 0, 0,
				  0,    0,    0, 1, 0
			])
		];
		target.alpha = GREYED_ALPHA;
	}

	function icon(swf:String, name:String, size:Float, into:Sprite):Void {
		loader.getSwfAsset(DBFacade.buildFullDownloadPath(swf), function(asset:SwfAsset) {
			var clip = create(asset, name);
			if (clip == null)
				return;
			UIObject.scaleToFit(clip, size);
			into.addChild(clip);
		});
	}

	static function create(asset:SwfAsset, name:String):Null<MovieClip> {
		var type:Dynamic = asset.getClass(name);
		return type == null ? null : cast ASCompat.createInstance(type, []);
	}

	/**
	 * The picture of an Ultimate Rampage map (`m` in RecData.MAPS), in a `size` square from the top left of
	 * `into`; false until the world map's swf is in.
	 */
	public function mapPicture(m:Int, size:Float, into:Sprite):Bool {
		var picture = mapPictures == null ? null : mapPictures[m];
		if (picture == null)
			return false;
		var image = new Bitmap(picture, PixelSnapping.AUTO, true);
		image.width = image.height = size;
		into.addChild(image);
		return true;
	}

	/** Lets go of the loadout and kill switch art, once the board that showed it closes. */
	public function releaseIcons():Void {
		if (iconLoader != null)
			iconLoader.destroy();
		iconLoader = null;
	}

	public function destroy():Void {
		releaseIcons();
		if (cup != null)
			cup.dispose();
		cup = null;
		if (mapPictures != null)
			for (picture in mapPictures)
				if (picture != null)
					picture.dispose();
		mapPictures = null;
		loader.destroy();
	}
}
