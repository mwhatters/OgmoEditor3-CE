package modules.decals;

import level.editor.ui.SidePanel;
import rendering.Texture;
import level.editor.LayerEditor;

class DecalLayerEditor extends LayerEditor
{
	public var brush:Texture;
	public var selected:Array<Decal> = [];
	public var hovered:Array<Decal> = [];
	public var selectedChanged:Bool = true;

	public function toggleSelected(list:Array<Decal>):Void
	{
		var removing:Array<Decal> = [];
		for (decal in list)
		{
			if (selected.indexOf(decal) >= 0) removing.push(decal);
			else selected.push(decal);
		}
		for (decal in removing) selected.remove(decal);
		selectedChanged = true;
	}

	public function selectedContainsAny(list:Array<Decal>):Bool
	{
		for (decal in list) if (selected.indexOf(decal) >= 0) return true;
		return false;
	}

	/**
		Given the stack of decals under the cursor (from DecalLayer.getAt), returns the
		decal the next plain click (or Tab press) should select:
		- if exactly one decal is selected and it is in the stack, the next one in the
		  stack after it (dir = 1) or before it (dir = -1), wrapping around;
		- otherwise the top of the stack.
		Returns null if the stack is empty, or if the only decal in it is already selected.
	**/
	public function getCycleTarget(stack:Array<Decal>, dir:Int = 1):Null<Decal>
	{
		if (stack.length == 0) return null;
		if (selected.length == 1)
		{
			var i = stack.indexOf(selected[0]);
			if (i >= 0)
			{
				if (stack.length == 1) return null;
				var n = stack.length;
				return stack[((i + dir) % n + n) % n];
			}
		}
		return stack[0];
	}

	public function remove(decal:Decal):Void
	{
		(cast layer : DecalLayer).decals.remove(decal);
		hovered.remove(decal);
		selected.remove(decal);
	}

	override function draw(): Void
	{
		var decals = (cast layer : DecalLayer).decals;

		// While this layer is being edited, selected decals are drawn after (above)
		// every other decal so they stay visible while selecting and dragging. This is
		// display only: their real order in the layer doesn't change.
		var lifted = active && selected.length > 0;
		for (decal in decals)
			if (!lifted || selected.indexOf(decal) < 0)
				drawDecal(decal);

		if (lifted)
		{
			for (decal in decals)
			{
				if (selected.indexOf(decal) < 0) continue;
				// Invert a selected decal's colors when it overlaps another decal, so it stands out.
				var invert = overlapsOther(decal, decals);
				if (invert) EDITOR.draw.setInvert(true);
				drawDecal(decal);
				if (invert) EDITOR.draw.setInvert(false);
			}
		}

		if (active && hovered.length > 0)
		{
			// Faint outline for every decal in the stack under the cursor, solid
			// outline for the one a click (or Tab) would select next.
			var next = getCycleTarget(hovered);
			for (decal in hovered) if (decal != next) decal.drawSelectionBox(false, HOVER_OTHER);
			if (next != null) next.drawSelectionBox(false, HOVER_NEXT);
		}
	}
	
	function drawDecal(decal:Decal):Void
	{
		if (decal.texture != null)
		{
			var originInPixels = new Vector(decal.width * decal.origin.x, decal.height * decal.origin.y);
			EDITOR.draw.drawTexture(decal.position.x, decal.position.y, decal.texture, originInPixels, decal.scale, decal.rotation);
		}
		else
		{
			var ox = decal.position.x;
			var oy = decal.position.y;
			var w = decal.width;
			var h = decal.height;
			var originx = decal.origin.x * w;
			var originy = decal.origin.y * h;
			EDITOR.draw.drawRect(ox - originx, oy - originy, w, 1, Color.red);
			EDITOR.draw.drawRect(ox - originx, oy - originy, 1, h, Color.red);
			EDITOR.draw.drawRect(ox + originx - 1, oy - originy, 1, h, Color.red);
			EDITOR.draw.drawRect(ox - originx, oy + originy - 1, w, 1, Color.red);
			EDITOR.draw.drawLine(new Vector(ox - originx, oy - originy), new Vector(ox + originx, oy + originy), Color.red);
			EDITOR.draw.drawLine(new Vector(ox + originx, oy - originy), new Vector(ox - originx, oy + originy), Color.red);
		}
	}

	/** True if decal's drawn bounding box overlaps any unselected decal's. **/
	function overlapsOther(decal:Decal, decals:Array<Decal>):Bool
	{
		var box = decal.getBounds();
		for (other in decals)
		{
			if (other == decal || selected.indexOf(other) >= 0) continue;
			var o = other.getBounds();
			if (box.right > o.left && box.left < o.right && box.bottom > o.top && box.top < o.bottom) return true;
		}
		return false;
	}

	static var HOVER_OTHER:Color = Color.green.x(0.3);
	static var HOVER_NEXT:Color = Color.white;

	override function drawOverlay()
	{
		if (selected.length <= 0) return;
		for (decal in selected) decal.drawSelectionBox(true);
	}

	override function loop() {
		if (!selectedChanged) return;
		selectedChanged = false;
		selectionPanel.refresh();
		EDITOR.dirty();
	}

	override function refresh() {
		selected.resize(0);
		selectedChanged = true;
	}

	override function createPalettePanel():SidePanel
	{
		return new DecalPalettePanel(this);
	}

	override function createSelectionPanel():Null<SidePanel> 
	{
		return new DecalSelectionPanel(this);
	}

	override function afterUndoRedo():Void
	{
		selected = [];
		hovered = [];
	}
}
