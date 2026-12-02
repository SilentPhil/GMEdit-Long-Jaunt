package editors.sprite;

import js.html.CanvasElement;
import js.html.CanvasRenderingContext2D;
import js.html.ImageElement;
import yy.YyNineSlice;

class NineSlicePreview {
	// Corner cells are always drawn at their original scale.
	static final parts = [-1, 1, -1, 0, 4, 2, -1, 3, -1];

	public static function draw(canvas:CanvasElement, image:ImageElement, slice:YyNineSlice):Void {
		var ctx = canvas.getContext2d();
		ctx.clearRect(0, 0, canvas.width, canvas.height);
		if (!image.complete || image.naturalWidth == 0 || slice == null || !slice.enabled) return;
		ctx.imageSmoothingEnabled = false;
		var cols = axis(image.naturalWidth, canvas.width, slice.left, slice.right);
		var rows = axis(image.naturalHeight, canvas.height, slice.top, slice.bottom);
		for (row in 0...3) for (col in 0...3) {
			var x = cols[col], y = rows[row];
			if (x.sourceSize <= 0 || y.sourceSize <= 0 || x.size <= 0 || y.size <= 0) continue;
			var part = parts[row * 3 + col];
			var mode:NineSliceTileMode = part < 0 ? Stretch : slice.tileMode[part];
			switch (mode) {
				case Hide: continue;
				case Blank:
					var w = Math.min(x.sourceSize, x.size), h = Math.min(y.sourceSize, y.size);
					ctx.drawImage(image, x.source, y.source, w, h, x.start, y.start, w, h);
				case Repeat, Mirror: tile(ctx, image, x, y, mode == Mirror);
				default:
					ctx.drawImage(image, x.source, y.source, x.sourceSize, y.sourceSize, x.start, y.start, x.size, y.size);
			}
		}
	}

	static function axis(source:Int, dest:Int, before:Int, after:Int):Array<SliceSpan> {
		before = Std.int(Math.max(0, Math.min(before, source)));
		after = Std.int(Math.max(0, Math.min(after, source - before)));
		// When the margins exceed the target, GameMaker clips the trailing border first.
		var first = Std.int(Math.min(dest, before));
		var last = Std.int(Math.min(dest - first, after));
		return [
			{source: 0, sourceSize: first, start: 0, size: first},
			{source: before, sourceSize: source - before - after, start: first, size: dest - first - last},
			{source: source - after, sourceSize: last, start: dest - last, size: last}
		];
	}

	static function tile(ctx:CanvasRenderingContext2D, image:ImageElement, x:SliceSpan, y:SliceSpan, mirror:Bool):Void {
		ctx.save();
		ctx.beginPath();
		ctx.rect(x.start, y.start, x.size, y.size);
		ctx.clip();
		var cols = mirror && x.size > x.sourceSize ? 2 : 1;
		var rows = mirror && y.size > y.sourceSize ? 2 : 1;
		for (row in 0...rows) for (col in 0...cols) {
			ctx.save();
			ctx.translate(x.start + col * 2 * x.sourceSize, y.start + row * 2 * y.sourceSize);
			ctx.scale(col == 0 ? 1 : -1, row == 0 ? 1 : -1);
			ctx.drawImage(image, x.source, y.source, x.sourceSize, y.sourceSize, 0, 0, x.sourceSize, y.sourceSize);
			ctx.restore();
		}
		// Double the painted area to keep even a repeating 1px centre cheap to preview.
		var w = Std.int(Math.min(x.size, cols * x.sourceSize));
		var h = Std.int(Math.min(y.size, rows * y.sourceSize));
		while (w < x.size) {
			var n = Std.int(Math.min(w, x.size - w));
			ctx.drawImage(ctx.canvas, x.start, y.start, n, h, x.start + w, y.start, n, h);
			w += n;
		}
		while (h < y.size) {
			var n = Std.int(Math.min(h, y.size - h));
			ctx.drawImage(ctx.canvas, x.start, y.start, x.size, n, x.start, y.start + h, x.size, n);
			h += n;
		}
		ctx.restore();
	}
}

private typedef SliceSpan = {
	source:Int, sourceSize:Int, start:Int, size:Int
}
