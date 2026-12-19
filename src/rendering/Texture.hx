package rendering;

import js.html.webgl.RenderingContext;
import js.Browser;
import js.html.ImageElement;
import io.FileSystem;
import util.Vector;

/*
	WARNING!
	We assume that all Textures are created AFTER ALL GL Renderers are created
	Also, all Textures are disposed BEFORE ALL GL Renderers are disposed
*/
class Texture
{
	public var path:String;
	public var image: ImageElement;
	public var textures:Map<String, js.html.webgl.Texture> = new Map();
	public var center:Vector;
	public var width(get, null):Int;
	public var height(get, null):Int;

	public static function fromString(data: String): Texture
	{
		var image = Browser.document.createImageElement();
		image.src = haxe.io.Path.normalize(data);
		return new Texture(image);
	}
	
	public static function fromFile(path: String): Texture
	{
		path = haxe.io.Path.normalize(path);
		var img = FileSystem.loadImage(path);
		if (img != null)
		{
			var tex = new Texture(img);
			tex.path = path;
			return tex;
		}
		return null;
	}
	
	public function new(image: ImageElement)
	{
		this.image = image;
		
		if (image.width <= 0) image.onload = function() { load(); };
		else load();
	}

	function load():Void
	{
		center = new Vector(image.width / 2, image.height / 2);
		for (name in GLRenderer.renderers.keys())
		{
			if (GLRenderer.renderers[name].loadTextures)
			{
				var gl = GLRenderer.renderers[name].gl;
				var tex = gl.createTexture();
				
				gl.bindTexture(RenderingContext.TEXTURE_2D, tex);
				gl.texImage2D(RenderingContext.TEXTURE_2D, 0, RenderingContext.RGBA, RenderingContext.RGBA, RenderingContext.UNSIGNED_BYTE, image);
				gl.texParameteri(RenderingContext.TEXTURE_2D, RenderingContext.TEXTURE_MAG_FILTER, RenderingContext.NEAREST);
				gl.texParameteri(RenderingContext.TEXTURE_2D, RenderingContext.TEXTURE_MIN_FILTER, RenderingContext.NEAREST);
				gl.texParameteri(RenderingContext.TEXTURE_2D, RenderingContext.TEXTURE_WRAP_S, RenderingContext.CLAMP_TO_EDGE);
				gl.texParameteri(RenderingContext.TEXTURE_2D, RenderingContext.TEXTURE_WRAP_T, RenderingContext.CLAMP_TO_EDGE);
				gl.bindTexture(RenderingContext.TEXTURE_2D, null);
				
				textures[name] = tex;
			}
		}
	}
	
	public inline function dispose(): Void
	{
		for (name in textures.keys()) GLRenderer.renderers[name].gl.deleteTexture(textures[name]);
		textures = new Map();
	}
	
	/**
		Alpha (0-255) of the pixel at x,y. Pixel data is read once from the image
		and cached. Returns 255 if the pixels can't be read, so callers fall back
		to treating the texture as fully opaque.
	**/
	public function getAlphaAt(x:Int, y:Int):Int
	{
		if (x < 0 || y < 0 || x >= width || y >= height) return 0;
		if (alphaData == null && !alphaFailed)
		{
			try
			{
				var canvas = Browser.document.createCanvasElement();
				canvas.width = width;
				canvas.height = height;
				var ctx = canvas.getContext2d();
				ctx.drawImage(image, 0, 0);
				alphaData = ctx.getImageData(0, 0, width, height).data;
				alphaDataWidth = width;
			}
			catch (e:Dynamic)
			{
				alphaFailed = true;
			}
		}
		if (alphaData == null) return 255;
		return alphaData[(y * alphaDataWidth + x) * 4 + 3];
	}

	var alphaData:js.lib.Uint8ClampedArray = null;
	var alphaDataWidth:Int = 0;
	var alphaFailed:Bool = false;

	inline function get_width(): Int return image.width;
	
	inline function get_height(): Int return image.height;
}