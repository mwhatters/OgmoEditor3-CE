precision mediump float;
uniform float alpha;
uniform float invert;
uniform sampler2D texture;
varying vec2 v_textcoord;

void main(void)
{
	vec4 color = texture2D(texture, v_textcoord);
	color.rgb = mix(color.rgb, vec3(1.0) - color.rgb, invert);
	gl_FragColor = color * vec4(1, 1, 1, alpha);
}
