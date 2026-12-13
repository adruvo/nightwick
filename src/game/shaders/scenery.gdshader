shader_type canvas_item;
// Things that stand in a place. Their tips move with the air: UV.x is how far, UV.y when.

uniform float time = 0.0;

void vertex() {
	VERTEX.x += UV.x * sin(time * 1.3 + UV.y);
}
