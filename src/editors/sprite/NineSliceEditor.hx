package editors.sprite;

import Main.document;
import js.html.*;
import yy.YyNineSlice;

class NineSliceEditor {
	static final partNames = ["Left", "Top", "Right", "Bottom", "Centre"];
	static final modeNames = ["Stretch", "Repeat", "Mirror", "Blank Repeat", "Hide"];
	static inline var maxPreviewSize = 2048;
	final sprite:SpriteResource;
	final image:ImageElement;
	final enabled = document.createInputElement();
	final settings = document.createDivElement();
	final overlay = document.createDivElement();
	final preview = document.createDivElement();
	final canvas = document.createCanvasElement();
	final offsets:Array<InputElement> = [];
	final modes:Array<SelectElement> = [];
	final guides:Array<DivElement> = [];

	public function new(sprite:SpriteResource, options:Element, imageRoot:Element, panner:Panner, previewRoot:Element) {
		this.sprite = sprite;
		image = panner.image;
		var heading = document.createElement("h4");
		var toggle = document.createLabelElement();
		enabled.type = "checkbox";
		toggle.appendChild(enabled);
		toggle.appendChild(document.createTextNode(" Nine Slice"));
		heading.appendChild(toggle);
		options.appendChild(heading);
		options.appendChild(settings);
		settings.className = "nine-slice-grid";
		for (title in ["Slice", "Inset (px)", "Tile mode"]) {
			var caption = document.createElement("small");
			caption.textContent = title;
			settings.appendChild(caption);
		}
		overlay.className = "nine-slice-guides";
		imageRoot.appendChild(overlay);
		for (i in 0...partNames.length) {
			var label = document.createSpanElement();
			label.textContent = partNames[i];
			settings.appendChild(label);
			if (i < 4) {
				var input = numberInput(partNames[i] + " inset", 0);
				settings.appendChild(input);
				offsets.push(input);
				input.oninput = _ -> {
					if (!Math.isFinite(input.valueAsNumber)) return;
					sprite.setNineSliceInset(i, Math.round(input.valueAsNumber));
					input.valueAsNumber = sprite.nineSlice.inset(i);
				};
				input.onblur = _ -> refresh();
				addGuide(i);
			} else settings.appendChild(document.createSpanElement());
			var select = document.createSelectElement();
			select.setAttribute("aria-label", partNames[i] + " tile mode");
			for (name in modeNames) {
				var option = document.createOptionElement();
				option.text = name;
				select.add(option);
			}
			settings.appendChild(select);
			modes.push(select);
			select.onchange = _ -> {
				sprite.setNineSliceMode(i, select.selectedIndex);
			};
		}

		preview.className = "nine-slice-preview";
		var toolbar = document.createDivElement();
		toolbar.className = "nine-slice-toolbar";
		var title = document.createElement("strong");
		title.textContent = "Nine Slice Preview";
		toolbar.appendChild(title);
		addSizeInput(toolbar, "Width", sprite.width * 2, true);
		addSizeInput(toolbar, "Height", sprite.height * 2, false);
		preview.appendChild(toolbar);
		var stage = document.createDivElement();
		stage.className = "nine-slice-stage";
		canvas.setAttribute("aria-label", "Resized sprite preview");
		stage.appendChild(canvas);
		preview.appendChild(stage);
		previewRoot.appendChild(preview);

		enabled.onchange = _ -> {
			sprite.setNineSliceEnabled(enabled.checked);
			panner.recenter();
		};
		image.addEventListener("load", _ -> draw());
		image.addEventListener("error", _ -> draw());
		sprite.onWidthChanged.add(_ -> refresh());
		sprite.onHeightChanged.add(_ -> refresh());
		sprite.onNineSliceChanged.add(_ -> refresh());
		refresh();
	}

	static function numberInput(label:String, min:Int):InputElement {
		var input = document.createInputElement();
		input.type = "number";
		input.min = Std.string(min);
		input.step = "1";
		input.setAttribute("aria-label", label);
		return input;
	}

	function addSizeInput(toolbar:Element, name:String, initial:Int, horizontal:Bool) {
		var label = document.createLabelElement();
		label.textContent = name + " ";
		var input = numberInput("Preview " + name.toLowerCase(), 1);
		input.max = Std.string(maxPreviewSize);
		label.appendChild(input);
		toolbar.appendChild(label);
		function apply(value:Int) {
			var size = Std.int(Math.max(1, Math.min(maxPreviewSize, value)));
			if (horizontal) canvas.width = size; else canvas.height = size;
			input.valueAsNumber = size;
			draw();
		}
		apply(initial);
		input.oninput = _ -> {
			if (input.validity.valid && Math.isFinite(input.valueAsNumber)) apply(Std.int(input.valueAsNumber));
		};
		input.onchange = _ -> apply(Math.isFinite(input.valueAsNumber) ? Math.round(input.valueAsNumber)
			: (horizontal ? canvas.width : canvas.height));
		input.onblur = _ -> input.valueAsNumber = horizontal ? canvas.width : canvas.height;
	}

	function addGuide(edge:Int) {
		var guide = document.createDivElement();
		var vertical = edge % 2 == 0;
		guide.className = "nine-slice-guide " + (vertical ? "vertical" : "horizontal");
		guide.title = partNames[edge] + " guide";
		guides.push(guide);
		overlay.appendChild(guide);
		var grabOffset = 0.0;
		function position(e:PointerEvent):Float {
			var rect = image.getBoundingClientRect();
			var value = vertical ? (e.clientX - rect.left) * sprite.width / rect.width
				: (e.clientY - rect.top) * sprite.height / rect.height;
			return edge < 2 ? value : (vertical ? sprite.width : sprite.height) - value;
		}
		guide.onpointerdown = (e:PointerEvent) -> {
			if (e.button != 0 || !e.isPrimary) return;
			e.preventDefault();
			grabOffset = position(e) - sprite.nineSlice.inset(edge);
			guide.setPointerCapture(e.pointerId);
		};
		guide.onpointermove = (e:PointerEvent) -> {
			if (!guide.hasPointerCapture(e.pointerId)) return;
			sprite.setNineSliceInset(edge, Math.round(position(e) - grabOffset));
		};
	}

	function refresh() {
		var slice = sprite.nineSlice;
		var active = slice != null && slice.enabled;
		enabled.checked = active;
		settings.hidden = overlay.hidden = preview.hidden = !active;
		if (!active) return;
		overlay.style.width = sprite.width + "px";
		overlay.style.height = sprite.height + "px";
		for (i in 0...4) {
			var inset = slice.inset(i);
			offsets[i].valueAsNumber = inset;
			offsets[i].max = Std.string(sprite.maxInset(i));
			var pos = i < 2 ? inset : (i == 2 ? sprite.width : sprite.height) - inset;
			guides[i].style.setProperty(i % 2 == 0 ? "left" : "top", pos + "px");
			if (slice.guideColour != null && i < slice.guideColour.length) {
				var colour = Std.int(slice.guideColour[i]);
				guides[i].style.color = 'rgba(${colour & 255},${(colour >>> 8) & 255},${(colour >>> 16) & 255},${(colour >>> 24) / 255})';
			}
		}
		for (i in 0...modes.length) modes[i].selectedIndex = slice.tileMode[i];
		draw();
	}

	function draw() {
		if (enabled.checked) NineSlicePreview.draw(canvas, image, sprite.nineSlice);
	}
}
