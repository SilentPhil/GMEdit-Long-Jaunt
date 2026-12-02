package editor;

import yy.YySprite.SpriteOriginType;
import yy.YySprite.YySprite23;
import yy.YyGUID;
import yy.YyJson;
import editors.sprite.SpriteResource;
import gml.Project;
import massive.munit.Assert;

class SpriteResourceTest {
	private var wasGM2024:Bool;

	@Before public function rememberProjectFormat() {
		wasGM2024 = Project.current.isGM2024;
	}

	@After public function restoreProjectFormat() {
		Project.current.isGM2024 = wasGM2024;
	}

	@Test public function testVersionedSpriteSaveAndImport() {
		Project.current.isGM2024 = true;
		for (revision in ["", "v1"]) {
			var sprite = YySprite23.generateDefault({name: "Sprites", path: "folders/Sprites.yy"}, "spr_test", revision);
			sprite.nineSlice = YyJson.parse('{"$$GMNineSliceData":"","resourceType":"GMNineSliceData","resourceVersion":"2.0"}');
			var frames = [new YyGUID(), new YyGUID()];
			sprite.replaceFrames(frames);
			var saved = YyJson.parse(YyJson.stringify(sprite, true));
			Assert.areEqual("spr_test", Reflect.field(saved, "%Name"));
			Assert.isFalse(Reflect.hasField(saved.nineSlice, "%Name"));
			Assert.isFalse(Reflect.hasField(saved.sequence.events, "%Name"));
			var track = saved.sequence.tracks[0];
			Assert.isFalse(Reflect.hasField(track, "%Name"));
			Assert.isFalse(Reflect.hasField(track.keyframes, "%Name"));
			Assert.areEqual(2, saved.sequence.length);
			for (i in 0...frames.length) {
				var frame = saved.frames[i];
				Assert.areEqual(revision, Reflect.field(frame, "$GMSpriteFrame"));
				Assert.areEqual(frames[i], Reflect.field(frame, "%Name"));
				Assert.areEqual("2.0", frame.resourceVersion);
				Assert.isFalse(Reflect.hasField(frame, "compositeImage"));
				Assert.isFalse(Reflect.hasField(frame, "images"));
				var key = track.keyframes.Keyframes[i];
				var channel = Reflect.field(key.Channels, "0");
				Assert.areEqual(i, key.Key);
				Assert.areEqual("", Reflect.field(key, "$Keyframe<SpriteFrameKeyframe>"));
				Assert.areEqual("", Reflect.field(channel, "$SpriteFrameKeyframe"));
				Assert.isFalse(Reflect.hasField(key, "%Name"));
				Assert.isFalse(Reflect.hasField(channel, "%Name"));
				Assert.areEqual("2.0", channel.resourceVersion);
				Assert.areEqual(frames[i], channel.Id.name);
				Assert.areEqual("sprites/spr_test/spr_test.yy", channel.Id.path);
			}
		}
	}

	@Test public function testLegacySpriteImport() {
		Project.current.isGM2024 = false;
		var sprite = YySprite23.generateDefault({name: "Sprites", path: "folders/Sprites.yy"}, "spr_test");
		var id = new YyGUID();
		sprite.replaceFrames([id]);
		var saved = YyJson.parse(YyJson.stringify(sprite, true));
		var frame = saved.frames[0];
		Assert.isFalse(Reflect.hasField(frame, "$GMSpriteFrame"));
		Assert.areEqual("1.0", frame.resourceVersion);
		Assert.areEqual(id, frame.compositeImage.FrameId.name);
		Assert.areEqual(sprite.layers[0].name, frame.images[0].LayerId.name);
		Assert.areEqual("1.0", saved.sequence.tracks[0].keyframes.Keyframes[0].resourceVersion);
	}

	@Test public function TestOriginEvents() {
		
		var spriteResource = new SpriteResource(YySprite23.generateDefault({path: "", name: "test"}, "testSprite"));
		spriteResource.setOriginType(SpriteOriginType.Custom);
		spriteResource.width = 100;
		spriteResource.height = 100;
		spriteResource.originX = 123;
		spriteResource.originY = 123;

		var originXSet = false;
		spriteResource.onOriginXChanged.add(x -> {
			if (originXSet) Assert.fail("originXSet already set");
			originXSet = true;
		});
		var originYSet = false;
		spriteResource.onOriginYChanged.add(y -> {
			if (originYSet) Assert.fail("originYSet already set");
			originYSet = true;
		});

		spriteResource.setOriginType(SpriteOriginType.Custom);
		spriteResource.originX = 123;
		spriteResource.originY = 123;

		if (originXSet || originYSet) {
			Assert.fail("Events were called with no change");
		}

		spriteResource.originX = 120;
		if (originXSet == false) {
			Assert.fail("originX event was not called");
		}
		if (originYSet) {
			Assert.fail("originY was called even though only x changed");
		}

		originXSet = false;
		spriteResource.setOriginType(SpriteOriginType.BottomRight);
		if (originXSet == false || originYSet == false) {
			Assert.fail("Event were not called");
		}

		Assert.areEqual( spriteResource.originX, spriteResource.width );
		Assert.areEqual( spriteResource.originY, spriteResource.height );

		originXSet = false;
		originYSet = false;
		spriteResource.setOriginType(SpriteOriginType.BottomRight);
		if (originXSet || originYSet) {
			Assert.fail("Event were called even though nothing changed");
		}
	}

}
