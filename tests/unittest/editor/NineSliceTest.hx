package editor;

import editors.sprite.NineSlicePreview;
import editors.sprite.SpriteResource;
import js.Browser.document;
import massive.munit.Assert;
import massive.munit.async.AsyncFactory;
import yy.YyNineSlice;
import yy.YySprite.YySprite23;

class NineSliceTest {
	@Test public function settingsPreserveResourceFormat() {
		for (revision in [null, "v1"]) {
			var data = YySprite23.generateDefault({name: "Sprites", path: "folders/Sprites.yy"}, "box", revision);
			var sprite = new SpriteResource(data);
			sprite.setNineSliceEnabled(false);
			Assert.isNull(sprite.nineSlice);
			Assert.isFalse(sprite.unsavedChanges);
			sprite.setNineSliceEnabled(true);
			var slice = sprite.nineSlice;
			Assert.areEqual(revision == null ? "1.0" : "2.0", slice.resourceVersion);
			Assert.areEqual(revision != null, Reflect.hasField(slice, "$GMNineSliceData"));
			Assert.isFalse(Reflect.hasField(slice, "%Name"));
			sprite.setNineSliceInset(0, 999);
			Assert.areEqual(sprite.width - slice.right, slice.left);
			sprite.setNineSliceMode(4, Mirror);
			sprite.setNineSliceEnabled(false);
			sprite.setNineSliceEnabled(true);
			Assert.areSame(slice, sprite.nineSlice);
			Assert.areEqual(Mirror, slice.tileMode[4]);
		}
	}

	@AsyncTest public function renderTileModes(factory:AsyncFactory) {
		var source = document.createCanvasElement();
		source.width = source.height = 4;
		var ctx = source.getContext2d();
		for (y in 0...4) for (x in 0...4) {
			ctx.fillStyle = 'rgb(${x + y * 10},0,0)';
			ctx.fillRect(x, y, 1, 1);
		}
		var image = document.createImageElement();
		var check = factory.createHandler(this, function() {
			var target = document.createCanvasElement();
			target.width = target.height = 7;
			var slice = YyNineSlice.create(4, 4, true);
			function sample(x:Int, y:Int, channel:Int = 0):Int {
				return target.getContext2d().getImageData(x, y, 1, 1).data[channel];
			}
			for (mode in [Stretch, Repeat, Mirror, Blank, Hide]) {
				slice.tileMode[4] = mode;
				NineSlicePreview.draw(target, image, slice);
				Assert.areEqual(33, sample(6, 6));
				switch (mode) {
					case Stretch: Assert.areEqual(22, sample(5, 5));
					case Repeat: Assert.areEqual(11, sample(3, 3));
					case Mirror: Assert.areEqual(22, sample(3, 3));
					case Blank:
						Assert.areEqual(11, sample(1, 1));
						Assert.areEqual(0, sample(3, 3, 3));
					case Hide: Assert.areEqual(0, sample(1, 1, 3));
				}
			}
			target.width = 8;
			slice.tileMode = [Hide, Repeat, Mirror, Blank, Stretch];
			NineSlicePreview.draw(target, image, slice);
			Assert.areEqual(0, sample(0, 2, 3));
			Assert.areEqual(2, sample(6, 0));
			Assert.areEqual(23, sample(7, 3));
			Assert.areEqual(31, sample(1, 6));
			Assert.areEqual(0, sample(3, 6, 3));
			target.width = 2;
			target.height = 1;
			slice.left = 1;
			slice.right = 2;
			NineSlicePreview.draw(target, image, slice);
			Assert.areEqual(0, sample(0, 0));
			Assert.areEqual(2, sample(1, 0));
		});
		image.onload = _ -> check();
		image.src = source.toDataURL();
	}
}
