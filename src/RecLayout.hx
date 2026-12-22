package mods.ultimate_records;

/** Fits the board to the window, whatever the game's own interface scale and place are. */
class RecLayout {
	/** Room kept around the board: this much, or this share of a small window. */
	static inline final MARGIN = 16.0;

	static inline final MARGIN_SHARE = 0.04;

	/** The place and scale that centre the box `b` in the view `v`, as large as fits, up to `maximum`. */
	public static function fit(bx:Float, by:Float, bw:Float, bh:Float, vx:Float, vy:Float, vw:Float, vh:Float,
			maximum:Float):{x:Float, y:Float, scale:Float} {
		var margin = Math.min(MARGIN, Math.min(vw, vh) * MARGIN_SHARE);
		var fits = Math.min(Math.max(1, vw - margin * 2) / bw, Math.max(1, vh - margin * 2) / bh);
		var scale = Math.max(0.001, Math.min(maximum, fits));
		return {
			x: vx + vw / 2 - (bx + bw / 2) * scale,
			y: vy + vh / 2 - (by + bh / 2) * scale,
			scale: scale
		};
	}
}
