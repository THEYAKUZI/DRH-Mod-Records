package mods.ultimate_records;

import brain.stateMachine.State;
import brain.stateMachine.StateMachine;
import facade.DBFacade;
import gameMasterDictionary.GMInfiniteDungeon;
import gameMasterDictionary.GMMapNode;
import mods.api.Context;
import mods.api.Dictionaries;
import mods.api.MenuButton;
import mods.api.Mod;
import mods.api.dungeon.Floor;
import mods.api.settings.KeyAction;
import openfl.display.Sprite;
import openfl.events.DataEvent;
import openfl.ui.Keyboard;
import stateMachine.mainStateMachine.RunState;
import stateMachine.mainStateMachine.TownState;
import town.HomeState;

/**
 * Ultimate Records: a board in town with each hero's floor on each Ultimate Rampage map, this week
 * (the game's own weekly scores), beside a friend's, and ever (kept by this mod from its runs), and the
 * runs of this week and last week. It opens with its key or from the api's round button, which the player
 * keeps in town, in dungeons, in both or in neither.
 */
class Main extends Mod {
	/** The Ultimate Rampage maps' constants all start so. */
	static inline final ULTIMATE = "INFINITE_";

	/** Dungeon Replay Cinema's event: "start" before it plays a recorded dungeon, "end" after it. */
	static inline final REPLAY = "DUNGEON_REPLAY_CINEMA_STATE";

	/** The chest on the round button, which has room for 40 by 40. */
	static inline final CHEST_SIZE = 40.0;

	var ctx:Context;

	var facade:Null<DBFacade>;

	var art:Null<RecArt>;

	var store:RecStore;

	var prefs:RecPrefs;

	var board:Null<RecPopup>;

	var button:MenuButton;

	/** On the town's home screen or in a dungeon: where the board opens. */
	var here:Bool = false;

	/** A recorded dungeon plays: its floors are no run. */
	var replaying:Bool = false;

	var onReplay:DataEvent->Void;

	/** Opens or closes the board; the help page names its key. */
	var boardKey:KeyAction;

	override public function init(ctx:Context):Void {
		this.ctx = ctx;
		// Without a picture it does not show: that comes with the game's art.
		button = ctx.menuButton(null, [MenuButton.TOWN, MenuButton.DUNGEONS]);
		button.onPress(openBoard);
		// U opens or closes the board, with the button hidden too; the player can rebind it under CONTROLS.
		boardKey = ctx.keys.action("board", "Records board", "Opens or closes the records board.", Keyboard.U);
		boardKey.onPress(function() {
			if (board != null)
				closeBoard();
			else if (here)
				openBoard();
		});
		store = new RecStore(ctx);
		prefs = new RecPrefs(ctx);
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
			button.icon = function(into:Sprite) art.flatChest(CHEST_SIZE, into);
		});
	}

	override public function dispose():Void {
		closeBoard();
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
			var node:GMMapNode = cast Dictionaries.get(facade.gameMaster.mapNodeById, nodeId);
			var dungeon:GMInfiniteDungeon = node == null ? null : cast Dictionaries.get(facade.gameMaster.infiniteDungeonsByConstant,
				node.InfiniteDungeon);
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

	/** Fires for every monster's state too: two class checks, nothing else. */
	function stateEntered(machine:StateMachine, state:State):Void {
		if (!Std.isOfType(state, HomeState) && !Std.isOfType(state, RunState))
			return;
		// Going from home straight into a run (party, matchmaking) does not exit the home screen.
		closeBoard(true);
		here = true;
	}

	function stateExited(machine:StateMachine, state:State):Void {
		// Leaving the town from its home screen exits the town alone, up to DRH 21.
		if (Std.isOfType(state, HomeState) || Std.isOfType(state, TownState) || Std.isOfType(state, RunState)) {
			here = false;
			closeBoard(true);
		}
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
