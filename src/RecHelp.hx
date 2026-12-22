package mods.ultimate_records;

import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.text.TextFormatAlign;

/**
 * The board's HOW IT WORKS page: a list of topics on the left, the chosen one's lines on the right. Made
 * when it opens and let go when it closes.
 */
class RecHelp {
	static inline final LIST_WIDTH = 190.0;

	static inline final LIST_ROW = 40.0;

	static inline final ICON = 24.0;

	/** Over the board: it also keeps clicks from what is under it. */
	public var panel:Sprite;

	var ui:RecUi;

	var topics:Array<Array<String>>;

	var rows:Array<Sprite> = [];

	/** The lines of the topic shown, made again for each. */
	var shown:Sprite;

	var width:Float;

	/** `shortcut`: the key bound to the board, as the menu names it, "" for none. `first`: the topic open first. */
	public function new(ui:RecUi, width:Float, height:Float, shortcut:String, first:Int) {
		this.ui = ui;
		this.width = width;
		topics = lines(shortcut);
		panel = new Sprite();
		panel.graphics.lineStyle(2, RecUi.GOLD, 0.8);
		panel.graphics.beginFill(0x2A1A0C, 0.98);
		panel.graphics.drawRoundRect(0, 0, width, height, 16, 16);
		panel.graphics.endFill();
		var names = ui.art.labels();
		var title = ui.art.text(true, 20, RecUi.GOLD, width, TextFormatAlign.CENTER);
		title.text = "HOW IT WORKS";
		title.y = 12;
		names.addChild(title);
		for (i in 0...topics.length) {
			var row = new Sprite();
			row.x = 20;
			row.y = 54 + i * (LIST_ROW + 8);
			row.buttonMode = true;
			row.addEventListener(MouseEvent.CLICK, function(event:MouseEvent) {
				event.stopPropagation();
				show(i);
			});
			panel.addChild(row);
			rows.push(row);
			var name = ui.art.text(true, 14, RecUi.WHITE, LIST_WIDTH, TextFormatAlign.CENTER);
			name.text = topics[i][0];
			name.x = row.x;
			name.y = row.y + (LIST_ROW - name.textHeight) / 2 - 2;
			names.addChild(name);
		}
		panel.addChild(names);
		shown = new Sprite();
		shown.mouseEnabled = shown.mouseChildren = false;
		panel.addChild(shown);
		show(first);
	}

	function show(topic:Int):Void {
		for (i in 0...rows.length) {
			var lit = i == topic;
			var g = rows[i].graphics;
			g.clear();
			g.lineStyle(lit ? 2 : 1, RecUi.GOLD, lit ? 1 : 0.4);
			g.beginFill(lit ? 0x6B3A12 : 0x000000, lit ? 0.9 : 0.3);
			g.drawRoundRect(0, 0, LIST_WIDTH, LIST_ROW, 10, 10);
			g.endFill();
		}
		shown.removeChildren();
		var texts = ui.art.labels();
		var x = LIST_WIDTH + 48;
		var head = ui.art.text(true, 18, RecUi.GOLD, width - x - 20, TextFormatAlign.LEFT);
		head.text = topics[topic][0];
		head.x = x;
		head.y = 56;
		texts.addChild(head);
		var y = 94.0;
		for (n in 1...topics[topic].length) {
			var line = topics[topic][n];
			var indent = 0.0;
			// "2|text": that goal's icon before the text.
			if (line.charAt(1) == "|") {
				var icon = new Sprite();
				icon.x = x + ICON / 2;
				icon.y = y + 9;
				ui.goalIcon(Std.parseInt(line.charAt(0)), ICON, icon, true);
				shown.addChild(icon);
				line = line.substr(2);
				indent = ICON + 10;
			}
			var text = ui.art.text(false, 14, RecUi.WHITE, width - x - indent - 20, TextFormatAlign.LEFT);
			text.multiline = true;
			text.wordWrap = true;
			text.text = line;
			text.height = text.textHeight + 6;
			text.x = x + indent;
			text.y = y;
			texts.addChild(text);
			y += text.height + 12;
		}
		shown.addChild(texts);
	}

	/** Each topic's name, then its lines. */
	static function lines(shortcut:String):Array<Array<String>> {
		return [
			[
				"THE BOARD",
				"SEE HOW DEEP EACH HERO WENT ON EACH ULTIMATE RAMPAGE MAP.",
				"THIS WEEK SHOWS YOUR FLOORS OF THE CURRENT WEEK.",
				"COMPARE PUTS YOUR WEEK NEXT TO A FRIEND'S.",
				"BEST EVER SHOWS YOUR DEEPEST FLOORS.",
				"RECENT RUNS LISTS YOUR RUNS OF THIS WEEK AND LAST WEEK.",
				"NEW HAS THE COLORS, PICTURES AND CHOICES. ORIGINAL IS THE SIMPLE BOARD."
			],
			[
				"THIS WEEK",
				"EACH NUMBER IS A HERO'S DEEPEST FLOOR ON THAT MAP THIS WEEK.",
				"0|FINISH FLOOR " + RecData.LEGENDARY_FLOOR + " FOR THE LEGENDARY CHEST. IT IS GREY UNTIL YOU GET IT.",
				"1|FINISH FLOOR " + RecData.GEM_FLOOR + " FOR " + RecData.GEMS + " GEMS.",
				"2|FINISH FLOOR " + RecData.TROPHY_FLOOR + " FOR THE TROPHY.",
				"3|FLOOR " + RecData.MAX_FLOOR + " IS THE LAST ONE.",
				"CHEST, GEMS, TROPHY AND MAX SHOW ONE GOAL EACH. A GREEN CHECK MEANS YOU GOT IT.",
				"CHESTS AND GEMS CAN BE WON AGAIN EACH WEEK, AND AFTER EACH ASCENSION."
			],
			[
				"COMPARE",
				"YOUR FLOORS ARE GREEN AND YOUR FRIEND'S ARE BLUE.",
				"1. YOUR FRIEND PRESSES COPY MINE ON THEIR BOARD AND SENDS YOU THE TEXT.",
				"2. COPY THAT TEXT AND PRESS PASTE FRIEND.",
				"RESET REMOVES YOUR FRIEND'S FLOORS.",
				"TO DO COUNTS WHAT AT LEAST ONE OF YOU STILL NEEDS.",
				"THE MOD SENDS NOTHING. COPY MINE ONLY PUTS THE TEXT ON YOUR CLIPBOARD."
			],
			[
				"BEST EVER",
				"THE DEEPEST FLOOR EACH HERO REACHED ON EACH MAP.",
				"IT COUNTS THIS WEEK AND EVERY RUN SINCE YOU INSTALLED THE MOD.",
				"THE BOTTOM ROW IS EACH HERO'S DEEPEST FLOOR.",
				"AT THE TOP LEFT IS HOW MANY TIMES A HERO REACHED FLOOR " + RecData.MAX_FLOOR + " ON A MAP, OUT OF ALL HEROES AND MAPS."
			],
			[
				"RECENT RUNS",
				"LOADOUT SHOWS THE WEAPONS, PET AND ITEMS YOU TOOK.",
				"KILL SWITCHES ARE THE MAP'S THAT WEEK. A GREY ONE STARTS ON A FLOOR YOU DID NOT REACH.",
				"POINT AT AN ICON TO READ ABOUT IT.",
				"PRESS NEWEST FIRST TO SEE THE OLDEST FIRST.",
				"SCROLL WITH THE MOUSE WHEEL OR THE BAR ON THE RIGHT."
			],
			[
				"CHOOSING",
				"CLICK A HERO OR A MAP TO SHOW ONLY THAT ONE.",
				"HOLD CTRL AND CLICK TO SHOW MORE THAN ONE.",
				"CLICK THE CHOSEN ONE AGAIN TO SHOW THEM ALL.",
				"THE ARROWS GO THROUGH THEM ONE BY ONE.",
				"THE COUNTS FOLLOW WHAT YOU CHOOSE.",
				"ORIGINAL ALWAYS SHOWS EVERY HERO AND MAP."
			],
			[
				"SHORTCUTS",
				shortcut == "" ? "THE BOARD HAS NO KEY YET. SET ONE UNDER CONTROLS IN THE GAME'S SETTINGS." : "PRESS " + shortcut
					+ " TO OPEN OR CLOSE THE BOARD. YOU CAN CHANGE THE KEY UNDER CONTROLS IN THE GAME'S SETTINGS.",
				"THE KEY DOES NOT WORK WHILE YOU TYPE IN THE CHAT.",
				"PRESS ESC TO CLOSE THIS PAGE OR THE BOARD.",
				"DOUBLE CLICK AN EMPTY PART OF THE BOARD FOR FULL SCREEN, AND AGAIN FOR NORMAL SIZE.",
				"HOLD CTRL AND CLICK TO CHOOSE MORE THAN ONE HERO OR MAP."
			]
		];
	}
}
