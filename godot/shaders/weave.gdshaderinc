// Fine shape and colour laid on a body from three sides, by where a point is while the golfer stands still. The pictures are from tools/weaves.py:
// red and green are slopes, blue is how light it is. Needs: varying vec3 at (metres, standing still), varying vec3 way_out (the normal, standing still).

// xyz: how fast the height grows along x, y and z; w: how light.
vec4 weave(sampler2D pic, vec3 p, vec3 n, float wide) {
	vec3 w = pow(abs(n), vec3(5.0));
	w /= w.x + w.y + w.z + 1e-5;
	vec3 a = texture(pic, vec2(p.x, -p.y) / wide).rgb, b = texture(pic, vec2(p.z, -p.y) / wide + 0.37).rgb, c = texture(pic, vec2(p.x, -p.z) / wide + 0.71).rgb;
	a.rg = a.rg * 2.0 - 1.0; b.rg = b.rg * 2.0 - 1.0; c.rg = c.rg * 2.0 - 1.0;
	return vec4(a.r * w.z + c.r * w.y, a.g * w.z + b.g * w.x, b.r * w.x + c.g * w.y, a.b * w.z + b.b * w.x + c.b * w.y);
}

// Tilts a normal by a height that changes by d for one pixel to the right and one up. pos: the point itself.
vec3 tilted(vec3 n, vec3 pos_x, vec3 pos_y, vec2 d) {
	vec3 r1 = cross(pos_y, n), r2 = cross(n, pos_x);
	float area = dot(pos_x, r1);
	return normalize(abs(area) * n - sign(area) * (d.x * r1 + d.y * r2) + n * 1e-12);
}
