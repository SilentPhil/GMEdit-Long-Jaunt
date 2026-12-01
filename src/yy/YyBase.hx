package yy;
import haxe.DynamicAccess;

/**
 * ...
 * @author YellowAfterlife
 */
typedef YyBase = {
	// older:
	?id:YyGUID,
	?modelName:String,
	?mvc:String,
	
	// newer:
	?resourceType:String,
	?resourceVersion:String,
	?tags:Array<String>,
	
	// field order for YyJson
	?hxOrder:Array<String>,
	?hxDigits:DynamicAccess<Int>,
};

typedef YyBase23 = {
	name: String,
	resourceType:String,
	resourceVersion:String,
	?tags:Array<String>,
}

class YyVersioned {
	public static function setHeader(record:{resourceVersion:String, resourceType:String}, revision:String, ?name:String):Void {
		record.resourceVersion = "2.0";
		Reflect.setField(record, "$" + record.resourceType, revision);
		if (name != null) Reflect.setField(record, "%Name", name);
	}
}
