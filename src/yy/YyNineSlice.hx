package yy;

import yy.YyBase.YyVersioned;

@:forward
abstract YyNineSlice(YyNineSliceData) from YyNineSliceData to YyNineSliceData {
	// GameMaker stores tile modes in this order, with the centre at index 4.
	public static final edges = ["left", "top", "right", "bottom"];

	public static function create(width:Int, height:Int, versioned:Bool):YyNineSlice {
		var x = Std.int(width / 3), y = Std.int(height / 3);
		var slice:YyNineSliceData = {
			left: x, top: y, right: x, bottom: y, enabled: true,
			tileMode: [for (_ in 0...5) Stretch],
			guideColour: [for (_ in 0...4) 4294902015.0],
			highlightColour: 1728023040, highlightStyle: 0,
			resourceType: "GMNineSliceData", resourceVersion: "1.0"
		};
		if (versioned) YyVersioned.setHeader(slice, "");
		else slice.loadedVersion = null;
		return slice;
	}

	public inline function inset(edge:Int):Int return Reflect.field(this, edges[edge]);
	public inline function setInset(edge:Int, value:Int):Void Reflect.setField(this, edges[edge], value);
}

typedef YyNineSliceData = {
	left:Int, top:Int, right:Int, bottom:Int,
	enabled:Bool,
	tileMode:Array<NineSliceTileMode>,
	guideColour:Array<Float>,
	highlightColour:Float,
	highlightStyle:Int,
	resourceType:String,
	resourceVersion:String,
	?loadedVersion:String
}

enum abstract NineSliceTileMode(Int) from Int to Int {
	var Stretch = 0;
	var Repeat = 1;
	var Mirror = 2;
	var Blank = 3;
	var Hide = 4;
}
