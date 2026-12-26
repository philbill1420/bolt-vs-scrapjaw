extends Node
## Makes the game start faster in a browser.
## Godot also prepares its drawing code for "area lights" (flat glowing panels), which takes the browser
## seconds for every kind of material. This game has none, so in a browser we leave that part out.
## If you ever add an AreaLight3D, remove this file from the autoload list.

func _init() -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("""(() => {
		if (typeof WebGL2RenderingContext === 'undefined') return;
		const gl = WebGL2RenderingContext.prototype;
		const send = gl.shaderSource;
		gl.shaderSource = function (shader, code) {
			if (code.includes('#define BASE_PASS\\n') && !code.includes('#define DISABLE_LIGHT_AREA'))
				code = code.replace('#define BASE_PASS\\n', '#define BASE_PASS\\n#define DISABLE_LIGHT_AREA\\n');
			return send.call(this, shader, code);
		};
	})()""", true)
