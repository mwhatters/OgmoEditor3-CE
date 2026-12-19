package modules.decals;

import level.data.Value;
import rendering.Texture;

class Decal
{
	public var position:Vector;
	public var scale:Vector;
	public var origin:Vector;
	public var rotation:Float;
	public var texture:Texture;
	public var path:String;
	public var width(get, never):Int;
	public var height(get, never):Int;
	public var values:Array<Value>;

	/** rotation is in radians. Convert from the project's export units when loading from a file. **/
	public function new(position:Vector, path:String, texture:Texture, ?origin:Vector, ?scale:Vector, ?rotation:Float, ?values:Array<Value>)
	{
		this.position = position.clone();
		this.texture = texture;
		this.path = path;
		this.scale = scale == null ? new Vector(1, 1) : scale.clone();
		this.rotation = rotation == null ? 0 : rotation;
		this.values = values == null ? [] : [for (value in values) value.clone()];
		this.origin = origin == null ? new Vector(0.5, 0.5) : origin.clone();
	}

	public function save(scaleable:Bool, rotatable:Bool):Dynamic
	{
		var data:Dynamic = {};
		data._name = "decal";
		data.x = position.x;
		data.y = position.y;
		if (scaleable)
		{
			data.scaleX = scale.x;
			data.scaleY = scale.y;
		}
		if (rotatable) data.rotation = OGMO.project.anglesRadians ? rotation : rotation * Calc.RTD;
		data.texture = FileSystem.normalize(path);
		data.originX = origin.x;
		data.originY = origin.y;
		Export.values(data, values);

		return data;
	}

	public function clone():Decal
	{
		return new Decal(position, path, texture, origin, scale, rotation, values);
	}

	function get_width():Int
	{
		return texture != null ? texture.width : 32;
	}

	function get_height():Int
	{
		return texture != null ? texture.height : 32;
	}

	public function rotate(diff:Float)
	{
		rotation = rotation + diff;
	}

	public function resize(diff:Vector)
	{
		diff.scale(0.1);

		scale.set(
			Calc.roundTo(scale.x + diff.x, 3),
			Calc.roundTo(scale.y + diff.y, 3)
		);
		// TODO - there's probably a more elegant way of doing this! -01010111
		if (OGMO.ctrl) return;
		scale.x = Calc.snap(scale.x, 1);
		scale.y = Calc.snap(scale.y, 1);
	}

	/**
		Converts a level-space point into this decal's texture pixel space,
		undoing position, rotation, scale and origin (the inverse of how it is drawn).
		Returns null if the decal has zero scale on either axis.
	**/
	public function toLocal(pos:Vector):Null<Vector>
	{
		if (scale.x == 0 || scale.y == 0) return null;
		var dx = pos.x - position.x;
		var dy = pos.y - position.y;
		var c = Math.cos(-rotation);
		var s = Math.sin(-rotation);
		var rx = dx * c - dy * s;
		var ry = dx * s + dy * c;
		return new Vector(rx / scale.x + width * origin.x, ry / scale.y + height * origin.y);
	}

	/** True if pos lies within this decal's drawn (scaled and rotated) bounds. **/
	public function boundsContain(pos:Vector):Bool
	{
		var local = toLocal(pos);
		return local != null && local.x >= 0 && local.y >= 0 && local.x < width && local.y < height;
	}

	/** True if the decal's texture is visibly opaque at pos. Decals without a texture count their whole box. **/
	public function opaqueAt(pos:Vector):Bool
	{
		var local = toLocal(pos);
		if (local == null || local.x < 0 || local.y < 0 || local.x >= width || local.y >= height) return false;
		if (texture == null) return true;
		return texture.getAlphaAt(Math.floor(local.x), Math.floor(local.y)) > ALPHA_THRESHOLD;
	}

	/** Pixels at or below this alpha count as see-through for clicking. **/
	public static inline var ALPHA_THRESHOLD:Int = 16;

	public function drawSelectionBox(origin:Bool, ?col:Color)
	{
		if (col == null) col = Color.green;
		var corners = getCorners(2);
		EDITOR.overlay.drawLine(corners[0], corners[1], col);
		EDITOR.overlay.drawLine(corners[1], corners[3], col);
		EDITOR.overlay.drawLine(corners[2], corners[3], col);
		EDITOR.overlay.drawLine(corners[2], corners[0], col);
		if (!origin) return;
		EDITOR.overlay.drawLine(
			Vector.midPoint(corners[0], corners[1]),
			Vector.midPoint(corners[2], corners[3]),
			Color.white
		);
		EDITOR.overlay.drawLine(
			Vector.midPoint(corners[0], corners[2]),
			Vector.midPoint(corners[1], corners[3]),
			Color.white
		);
		EDITOR.overlay.drawRect(position.x - 2, position.y - 2, 4, 4, Color.white);
	}

	/** Axis-aligned bounding box of the decal as drawn (scaled and rotated). **/
	public function getBounds():Rectangle
	{
		var corners = getCorners(0);
		var minX = corners[0].x, maxX = corners[0].x, minY = corners[0].y, maxY = corners[0].y;
		for (c in corners)
		{
			if (c.x < minX) minX = c.x;
			if (c.x > maxX) maxX = c.x;
			if (c.y < minY) minY = c.y;
			if (c.y > maxY) maxY = c.y;
		}
		return new Rectangle(minX, minY, maxX - minX, maxY - minY);
	}

	public function getCorners(pad:Float):Array<Vector>
	{
		var corners:Array<Vector> = [
			new Vector(-pad - width * origin.x * scale.x, -pad - height * origin.y * scale.y),
			new Vector(pad + width * (1-origin.x) * scale.x, -pad - height * origin.y * scale.y),
			new Vector(-pad - width * origin.x * scale.x, pad + height * (1-origin.y) * scale.y),
			new Vector(pad + width * (1-origin.x) * scale.x, pad + height * (1-origin.y) * scale.y)
		];

		for (corner in corners)
		{
			var x = corner.x;
			var y = corner.y;
			corner.x = x * rotation.cos() - y * rotation.sin();
			corner.y = x * rotation.sin() + y * rotation.cos();
		}
		for (corner in corners) corner.add(position);

		return corners;
	}

}