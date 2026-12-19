package modules.decals;

import rendering.Texture;
import js.node.Path;
import level.data.Layer;

class DecalLayer extends Layer
{
	public var decals:Array<Decal> = [];

	override function save():Dynamic
	{
		var data = super.save();
		data._contents = "decals";
		data.decals = [];
		for (decal in decals) data.decals.push(decal.save((cast template : DecalLayerTemplate).scaleable, (cast template : DecalLayerTemplate).rotatable));
		data.folder = (cast template : DecalLayerTemplate).folder;

		return data;
	}

	override function load(data:Dynamic):Void
	{
		super.load(data);

		var decals = Imports.contentsArray(data, "decals");

		for (decal in decals)
		{
			
			var position = Imports.vector(decal, "x", "y");
			var path = haxe.io.Path.normalize(decal.texture);
			var relative = Path.join((cast template : DecalLayerTemplate).folder, path);
			var texture:Texture = null;
			var origin = Imports.vector(decal, "originX", "originY", new Vector(0.5, 0.5));
			var scale = Imports.vector(decal, "scaleX", "scaleY", new Vector(1, 1));
			// Files store rotation in the project's chosen units; decals use radians internally.
			var rotation = Imports.float(decal.rotation, 0);
			if (!OGMO.project.anglesRadians) rotation *= Calc.DTR;

			var values = Imports.values(decal, (cast template:DecalLayerTemplate).values);

			for (tex in (cast template : DecalLayerTemplate).textures)
				if (tex.path == relative)
				{
					texture	= tex;
					break;
				}

			this.decals.push(new Decal(position, path, texture, origin, scale, rotation, values));
		}
	}

	public function getFirstAt(pos:Vector):Array<Decal>
	{
		var stack = getAt(pos);
		return stack.length > 0 ? [stack[0]] : [];
	}

	/**
		Every decal under pos, in click priority order: decals whose visible
		(non-transparent) pixels are under pos come first, then decals whose box
		covers pos only with see-through pixels. Within each group, topmost first.
	**/
	public function getAt(pos:Vector):Array<Decal>
	{
		var opaque:Array<Decal> = [];
		var boxOnly:Array<Decal> = [];
		var i = decals.length - 1;
		while (i >= 0)
		{
			var decal = decals[i];
			if (decal.boundsContain(pos))
			{
				if (decal.opaqueAt(pos)) opaque.push(decal);
				else boxOnly.push(decal);
			}
			i--;
		}
		return opaque.concat(boxOnly);
	}

	/** Decals whose drawn (scaled and rotated) bounding box overlaps rect, topmost first. **/
	public function getRect(rect:Rectangle):Array<Decal>
	{
		var list:Array<Decal> = [];
		var i = decals.length - 1;
		while (i >= 0)
		{
			var decal = decals[i];
			var b = decal.getBounds();
			if (rect.right > b.left && rect.bottom > b.top && rect.left < b.right && rect.top < b.bottom)
				list.push(decal);
			i--;
		}
		return list;
	}

	override function clone():DecalLayer
	{
		var layer = new DecalLayer(level, id);
		for (decal in decals) layer.decals.push(decal.clone());
		return layer;
	}

	override function resize(newSize:Vector, shiftBy:Vector):Void
	{
		shift(shiftBy);
	}

	override function shift(amount:Vector):Void
	{
		for (decal in decals)
		{
			decal.position.x += amount.x;
			decal.position.y += amount.y;
		}
	}
}
