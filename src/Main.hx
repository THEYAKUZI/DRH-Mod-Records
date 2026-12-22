package mods.ultimate_records;

import brain.stateMachine.State;
import brain.stateMachine.StateMachine;
import brain.uI.UIButton;
import dBGlobals.DBGlobal;
import facade.DBFacade;
import gameMasterDictionary.GMInfiniteDungeon;
import gameMasterDictionary.GMMapNode;
import mods.api.Context;
import mods.api.Mod;
import mods.api.dungeon.Floor;
import mods.api.settings.Flag;
import mods.api.settings.KeyAction;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.DataEvent;
import openfl.ui.Keyboard;
import stateMachine.mainStateMachine.RunState;
import town.HomeState;

/**
 * Ultimate Records: a board in town with each hero's floor on each Ultimate Rampage map, this week
 * (the game's own weekly scores), beside a friend's, and ever (kept by this mod from its runs), and the
 * runs of this week and last week. It opens from a round button under the options button of the town's home screen, and in dungeons too
 * unless the Dungeon button setting is off.
 */
class Main extends Mod {
	/** The Ultimate Rampage maps' constants all start so. */
	static inline final ULTIMATE = "INFINITE_";

	/** Dungeon Replay Cinema's event: "start" before it plays a recorded dungeon, "end" after it. */
	static inline final REPLAY = "DUNGEON_REPLAY_CINEMA_STATE";

	/** Under the home screen's options button, at its scale, in that screen's units. */
	static inline final BUTTON_X = 1861.0;

	static inline final BUTTON_Y = 236.0;

	static inline final BUTTON_SCALE = 1.19;

	static inline final CHEST_SIZE = 40.0;

	/** The town screens' layer. */
	static inline final TOWN_LAYER = 50;

	var ctx:Context;

	var facade:Null<DBFacade>;

	var art:Null<RecArt>;

	var store:RecStore;

	var prefs:RecPrefs;

	var board:Null<RecPopup>;

	var button:Null<UIButton>;

	var buttonClip:Null<MovieClip>;

	var atHome:Bool = false;

	var inRun:Bool = false;

	/** A recorded dungeon plays: its floors are no run. */
	var replaying:Bool = false;

	var onReplay:DataEvent->Void;

	/** Off: no button in dungeons, only in town. */
	var dungeonButton:Flag;

	/** Opens or closes the board; the help page names its key. */
	var boardKey:KeyAction;

	override public function init(ctx:Context):Void {
		this.ctx = ctx;
		dungeonButton = ctx.settings.flag("dungeon_button", "Dungeon button", "Show the board's button in dungeons too.", true);
		dungeonButton.onChange(function(on) {
			if (!inRun)
				return;
			if (on)
				showButton();
			else {
				closeBoard();
				hideButton();
			}
		});
		// U opens or closes the board wherever its button shows; the player can rebind it under CONTROLS.
		boardKey = ctx.keys.action("board", "Records board", "Opens or closes the records board.", Keyboard.U);
		boardKey.onPress(function() {
			if (board != null)
				closeBoard();
			else if (buttonClip != null)
				openBoard();
		});
		store = new RecStore(ctx.data, ctx.log);
		prefs = new RecPrefs(ctx.data, ctx.log);
		ctx.onFloorEnter(floorEntered);
		ctx.onTownEnter(store.finish);
		ctx.core.onStateEnter(stateEntered);
		ctx.core.onStateExit(stateExited);
	}

	override public function ready(ctx:Context):Void {
		facade = ctx.core.facade;
		onReplay = function(event:DataEvent) {
			replaying = event.data == "start";
			ctx.log(replaying ? "replay on: its floors are not recorded" : "replay over");
		};
		facade.eventManager.addEventListener(REPLAY, onReplay);
		art = new RecArt(facade, function() {
			if (atHome || (inRun && dungeonButton.value))
				showButton();
		});
	}

	override public function dispose():Void {
		closeBoard();
		hideButton();
		if (art != null)
			art.destroy();
		if (facade != null)
			facade.eventManager.removeEventListener(REPLAY, onReplay);
	}

	/** Each floor of an Ultimate Rampage run, with the hero played. */
	function floorEntered(floor:Floor):Void {
		if (replaying)
			return;
		var account = ctx.state.account;
		if (account == null || !StringTools.startsWith(floor.map, ULTIMATE))
			return;
		for (hero in account.inventory.heroes)
			if (hero.id == account.activeAvatarId) {
				var id:Int = hero.classId;
				store.floorEntered(floor.map, id, floor.number, Date.now().getTime(), function(run) {
					// What the hero took in, read once, when the run starts.
					for (weapon in hero.weapons) {
						var uid:Float = weapon.uid;
						var color:Int = weapon.rarityColor;
						run.weaponUids.push(uid);
						run.weapons.push(weapon.name);
						run.colors.push(color);
					}
					if (hero.pets.length > 0) {
						var petId:Int = hero.pets[0].id;
						run.petId = petId;
						run.pet = hero.pets[0].name;
					}
					for (stack in hero.consumables) {
						var itemId:Int = stack.id;
						var count:Int = stack.count;
						run.itemIds.push(itemId);
						run.counts.push(count);
						run.items.push(stack.name);
					}
				});
			}
		killSwitches(floor);
	}

	/**
	 * The map's kill switches this week, as its battle pop-up lists them, with the floor each starts on:
	 * the game keeps them per map for the week. Read while the run has none yet (one local lookup a floor
	 * until then), written once.
	 */
	function killSwitches(floor:Floor):Void {
		var m = RecData.MAPS.indexOf(floor.map);
		if (facade == null || m < 0 || !store.needsKillSwitches())
			return;
		var nodeId = RecData.MAP_IDS[m];
		var ids:Array<Int> = [];
		var starts:Array<Int> = [];
		try {
			var detail = facade.getInfiniteDungeonDetailForNodeId(nodeId);
			if (detail == null || detail.modifiers == null)
				return;
			var node:GMMapNode = cast facade.gameMaster.mapNodeById.itemFor(nodeId);
			var dungeon:GMInfiniteDungeon = node == null ? null : cast facade.gameMaster.infiniteDungeonsByConstant.itemFor(node.InfiniteDungeon);
			for (i in 0...detail.modifiers.length) {
				if (ids.length == RecRun.MAX_KILL_SWITCHES)
					break;
				var id:Int = detail.modifiers[i];
				var start = 0;
				if (dungeon != null && dungeon.DModFloorStart != null && i < dungeon.DModFloorStart.length) {
					var first:Int = dungeon.DModFloorStart[i];
					start = first;
				}
				ids.push(id);
				starts.push(start);
			}
		} catch (error:Dynamic) {
			ctx.log("kill switches unreadable for " + floor.map + ": " + error);
			return;
		}
		store.killSwitches(ids, starts);
	}

	function stateEntered(machine:StateMachine, state:State):Void {
		var home = Std.isOfType(state, HomeState);
		if (!home && !Std.isOfType(state, RunState))
			return;
		// Going from home straight into a run (party, matchmaking) does not exit the home screen: drop its
		// button and board here, or the old button stays and the next town's art covers it.
		closeBoard(true);
		hideButton();
		atHome = home;
		inRun = !home;
		if (home || dungeonButton.value)
			showButton();
	}

	function stateExited(machine:StateMachine, state:State):Void {
		if (Std.isOfType(state, HomeState) || Std.isOfType(state, RunState)) {
			atHome = false;
			inRun = false;
			closeBoard(true);
			hideButton();
		}
	}

	/** The options button's round frame, its gear swapped for the legendary chest. */
	function showButton():Void {
		if (buttonClip != null || art == null || !art.ready || facade == null)
			return;
		var clip = art.roundButton();
		var up:MovieClip = cast clip.getChildByName("up");
		if (up != null) {
			// The gear is drawn last, over the frame and its gold ring.
			if (up.numChildren > 2)
				up.getChildAt(up.numChildren - 1).visible = false;
			var chest = new Sprite();
			art.chest(CHEST_SIZE, chest, true, true);
			up.addChild(chest);
		}
		clip.x = BUTTON_X;
		clip.y = BUTTON_Y;
		clip.scaleX = clip.scaleY = BUTTON_SCALE;
		facade.sceneGraphManager.addChild(clip, TOWN_LAYER);
		buttonClip = clip;
		button = new UIButton(facade, clip);
		button.rolloverFilter = DBGlobal.UI_ROLLOVER_FILTER;
		button.releaseCallback = openBoard;
	}

	function hideButton():Void {
		if (button != null)
			button.destroy();
		if (buttonClip != null && facade != null)
			facade.sceneGraphManager.removeChild(buttonClip);
		button = null;
		buttonClip = null;
	}

	function openBoard():Void {
		if (board != null || art == null || facade == null || ctx.state.account == null)
			return;
		board = new RecPopup(ctx, art, store, prefs, boardKey.label, function() board = null);
	}

	/** `leaving`: the town or the dungeon is ending (see `RecPopup.close`). */
	function closeBoard(leaving:Bool = false):Void {
		if (board != null)
			board.close(leaving);
	}
}
