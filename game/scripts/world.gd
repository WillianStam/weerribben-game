extends Node3D
## Shows the real map: ground and water follow the camera and read their shape from the map image;
## plants appear around the boat, houses and trees are grouped in blocks.

const Map = preload("res://scripts/map.gd")
const Plants = preload("res://scripts/plants.gd")

const LOOKUP := "
global uniform float snow;   // 0 none, 1 everything white
global uniform float wet;    // 0 dry, 1 a thunderstorm: higher waves, rain on the water
global uniform vec2 lock;    // the lock at Zwartsluis: how high the water in it stands, and 1 when we are there
uniform sampler2D tiles : filter_linear, repeat_disable;
uniform vec4 area;
uniform float t = 0.0;
vec4 tile(vec2 p) { return textureLod(tiles, (p - area.xy) / area.zw, 0.0); }
float metres(float v) { return (v * 255.0 - 128.0) / 8.0; }
float level(vec2 p) {
	vec2 r = p - vec2(-267.75, 186.0); vec2 way = vec2(0.1636, 0.9865);
	float a = dot(r, way); float off = abs(r.x * way.y - r.y * way.x);
	if (a < -92.0 || a > 33.0) return 0.0;
	if (a > 0.0) return off < 6.0 ? lock.x : 0.0;
	return -0.65 * smoothstep(-92.0, -30.0, a) * (1.0 - smoothstep(45.0, 60.0, off));
}
float wave(vec2 p, float d) {
	float amp = 0.45 + 1.15 * clamp(-d / 16.0, 0.0, 1.0);
	float h = (1.0 + 0.9 * wet) * amp * (0.10 * sin(p.x * 0.35 + t * 1.3) + 0.08 * sin(p.y * 0.45 - t * 1.7 + p.x * 0.1));
	if (wet > 0.0) h += wet * smoothstep(1.26, 1.60, amp) * (0.62 * sin(p.x * 0.22 + p.y * 0.10 + t * 1.6) + 0.34 * sin(p.y * 0.27 - p.x * 0.12 + t * 2.0) + 0.16 * sin(p.x * 0.41 - p.y * 0.30 + t * 2.7));
	if (lock.y > 0.0) h += level(p);
	return h;
}
// Which way the rollers of a storm slope.
vec2 slope(vec2 p, float d) {
	float a = 0.62 * cos(p.x * 0.22 + p.y * 0.10 + t * 1.6); float b = 0.34 * cos(p.y * 0.27 - p.x * 0.12 + t * 2.0); float c = 0.16 * cos(p.x * 0.41 - p.y * 0.30 + t * 2.7);
	return wet * smoothstep(1.26, 1.60, 0.45 + 1.15 * clamp(-d / 16.0, 0.0, 1.0)) * vec2(0.22 * a - 0.12 * b + 0.41 * c, 0.10 * a + 0.27 * b - 0.30 * c);
}
float firm(vec4 q) { return 1.0 - smoothstep(0.03, 0.2, q.a); }
float ground(vec2 p) {
	vec4 q = tile(p);
	float d = metres(q.r);
	float soft = d < 0.0 ? max(-1.5, d * 0.75) : 0.38 * smoothstep(0.0, 3.5, d);
	// Behind a timber bank the land stays level up to the edge.
	float h = mix(soft, -1.3 + 1.68 * smoothstep(-1.0, -0.1, d), firm(q));
	return h + (d > 0.0 ? 0.22 * (1.0 - smoothstep(-0.5, 1.5, metres(q.g))) : 0.0);
}
"

const FLECKS := "
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
global uniform float fall;
" + LOOKUP + "
uniform vec2 at;
uniform vec2 heading;
uniform float stretch = 0.0;
varying float white;
float hash(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
void vertex() {
	// Bits of foam and duckweed that stay put in the water: they show how fast you go.
	float id = float(INSTANCE_ID);
	vec2 span = vec2(52.0);
	vec2 p = at + mod(vec2(hash(id), hash(id + 91.7)) * span - at, span) - span * 0.5;
	float d = metres(tile(p).r);
	float big = mix(0.03, 0.10, pow(hash(id + 17.3), 3.0)) * step(d, -0.35);
	big *= 1.0 - smoothstep(19.0, 26.0, length(p - at));
	vec2 side = vec2(-heading.y, heading.x);
	vec2 q = p + (side * VERTEX.x + heading * VERTEX.z * (1.0 + stretch)) * big;
	white = hash(id + 5.1);
	VERTEX = vec3(q.x, wave(p, d) + 0.05, q.y);
}
void fragment() {
	// In autumn it is fallen leaves, in winter grit of ice.
	vec3 bit = mix(mix(vec3(0.42, 0.50, 0.24), mix(vec3(0.72, 0.42, 0.10), vec3(0.62, 0.22, 0.08), step(0.18, white)), fall), vec3(0.75, 0.82, 0.90), snow);
	ALBEDO = mix(bit, vec3(0.88, 0.93, 0.92), step(0.35 + 0.25 * fall, white));
	// Soft drops with thin tails, fainter the longer they are drawn out.
	float r = length(UV * 2.0 - 1.0);
	ALPHA = (1.0 - smoothstep(0.15, 1.0, r)) * mix(0.75, 0.42, clamp(stretch / 6.0, 0.0, 1.0));
}
"

const SKY := "
shader_type sky;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 low; uniform vec3 middle; uniform vec3 high; uniform vec3 cloud; uniform vec3 glow; uniform float stars = 0.0; uniform float flash = 0.0;
global uniform float wet;
// Every ride has its own sky: where in the noise we look, and how much cloud there is.
uniform vec3 own = vec3(0.0, 0.0, 0.0);
uniform float heaps = 1.0;      // how clearly you see them
uniform float bow = 0.0; uniform vec3 bow_at = vec3(0.0, -0.16, 1.0);
// Not the clock of the engine: a sky that uses it is worked out for all reflections again in every picture, also by day.
global uniform float twinkle;
void sky() {
	float h = max(EYEDIR.y, 0.0);
	vec3 c = mix(low, middle, smoothstep(0.0, 0.22, h));
	c = mix(c, high, smoothstep(0.18, 0.9, h));
	if (stars > 0.0 && EYEDIR.y > 0.02) {
		vec2 g = EYEDIR.xz / (EYEDIR.y + 0.35) * 46.0;
		vec2 id = floor(g);
		float rnd = fract(sin(dot(id, vec2(12.99, 78.23))) * 4375.5);
		vec2 q = fract(g) - 0.5 - 0.3 * vec2(sin(rnd * 40.0), cos(rnd * 70.0));
		c += vec3(0.9, 0.95, 1.0) * stars * step(0.80, rnd) * smoothstep(0.10, 0.02, length(q)) * (0.5 + 0.5 * sin(twinkle * 2.0 + rnd * 90.0)) * smoothstep(0.02, 0.2, h);
	}
	if (EYEDIR.y > 0.01) {
		vec2 p = EYEDIR.xz / (EYEDIR.y + 0.18) * 0.16 + own.xy;
		float n = texture(noise, p).r * 0.62 + texture(noise, p * 2.7 + 0.3).r * 0.38;
		// Frayed along the edge and curly within: upright on a phone half of the picture is sky.
		float curl = texture(noise, p * 8.3 + n * 0.25).r * 0.65 + texture(noise, p * 19.0 - 0.2).r * 0.35 - 0.5;
		n += curl * 0.30 * (1.0 - wet * 0.6);
		float m = smoothstep(0.51 - 0.29 * wet + own.z, 0.66 - 0.12 * wet + own.z, n) * smoothstep(0.02, 0.16, h);
		// Thin towards the sun and darker away from it, or the whole layer is one flat white.
		float n2 = texture(noise, p + LIGHT0_DIRECTION.xz * 0.012).r * 0.62 + texture(noise, p * 2.7 + 0.3 + LIGHT0_DIRECTION.xz * 0.030).r * 0.38;
		float side = (clamp((n - curl * 0.30 - n2) * 4.0, -0.40, 0.40) + curl * 0.9) * (1.0 - wet);
		c = mix(c, mix(cloud * vec3(0.78, 0.715, 0.75), cloud * 1.03, clamp(smoothstep(0.52, 0.72, n) * 0.75 + 0.25 + side, 0.0, 1.0)), m * mix(0.85, 0.35, stars) * mix(0.30, 1.0, heaps));
	}
	// Heaped clouds along the horizon, flat underneath: that is what a sky over this land looks like.
	if (h > 0.012 && h < 0.30 && wet < 0.5 && heaps > 0.0) {
		float a = atan(EYEDIR.x, EYEDIR.z) / 6.283185;
		float where = textureLod(noise, vec2(a * 1.0 + own.x, own.y * 3.0), 0.0).r * 0.7 + textureLod(noise, vec2(a * 3.0 + own.y, own.x), 0.0).r * 0.3;
		float puff = textureLod(noise, vec2(a * 7.0 + own.y, h * 1.5 + own.x), 0.0).r * 0.65 + textureLod(noise, vec2(a * 16.0, h * 4.0 + own.y), 0.0).r * 0.35;
		// The outline comes from the way you look only, with the bulges added: with the height in it as well, loose scraps floated above.
		float rise = textureLod(noise, vec2(a * 4.0 + own.y, own.x + 0.12), 0.0).r;
		float body_ = smoothstep(0.40 + own.z, 0.74 + own.z, where + 0.10 * (puff - 0.5));
		float top = body_ * (0.24 * (0.45 + 0.85 * rise) + 0.17 * (puff - 0.5));
		float in_ = smoothstep(0.0, 0.022, top - h) * smoothstep(0.018, 0.040, h + 0.030 * (puff - 0.5));
		// Like a cauliflower: every bulge has a side in the sun and a fold beside it.
		float sun_ = atan(LIGHT0_DIRECTION.x, LIGHT0_DIRECTION.z) / 6.283185;
		float to = clamp(2.0 * sin(6.283185 * (sun_ - a)), -1.0, 1.0) * 0.0045;
		float next = textureLod(noise, vec2((a + to) * 7.0 + own.y, (h + 0.016) * 1.5 + own.x), 0.0).r * 0.65 + textureLod(noise, vec2((a + to) * 16.0, (h + 0.016) * 4.0 + own.y), 0.0).r * 0.35;
		float bulge = clamp((puff - next) * 3.4, -0.55, 0.45);
		float lit = smoothstep(0.0, 1.05, 0.30 + 0.62 * h / max(top, 0.01) + 0.6 * (puff - 0.5) + bulge);
		c = mix(c, mix(mix(cloud * vec3(0.72, 0.70, 0.78), middle, 0.25), cloud * 1.05, lit), in_ * mix(0.92, 0.30, stars) * heaps);
	}
	// In the mist the sky goes over into the land; only straight above it is a little blue.
	c = mix(c, low, (1.0 - heaps) * 0.85 * smoothstep(0.75, 0.05, h));
	float s = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
	c += glow * (smoothstep(0.9993, 0.9997, s) * 5.0 + pow(s, 900.0) * 2.0 + pow(s, 14.0) * 0.28) * (1.0 - wet);
	if (bow > 0.0) {
		float a = degrees(acos(clamp(dot(EYEDIR, bow_at), -1.0, 1.0)));
		float u = (a - 33.0) / 3.9;
		if (u > 0.0 && u < 1.0) {
			vec3 band = vec3(smoothstep(0.38, 0.58, u) + 0.45 * (1.0 - smoothstep(0.0, 0.22, u)), smoothstep(0.16, 0.38, u) * (1.0 - smoothstep(0.56, 0.80, u)), 1.0 - smoothstep(0.26, 0.46, u));
			c = mix(c, c * 0.52 + band * 0.62, bow * 0.62 * smoothstep(0.0, 0.18, u) * smoothstep(1.0, 0.88, u));
		}
		else if (u <= 0.0) c += 0.035 * bow;
	}
	COLOR = c * (1.0 + 0.55 * flash) + vec3(0.03, 0.04, 0.08) * flash;
}
"

const WATER := "
shader_type spatial;
// Water that looks at the screen counts as see-through: without this the back of a wave is drawn over its own top.
render_mode depth_draw_always;
" + LOOKUP + Lamp.BEAM + "
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D ripples : hint_normal, repeat_enable, filter_linear_mipmap;
uniform vec3 low; uniform vec3 middle; uniform vec3 high; uniform vec3 glow; uniform vec3 bank; uniform vec3 sun; uniform float flash = 0.0; uniform float dusk = 0.0;
// No wind: 1 is a mirror, with the banks and the clouds upside down in it.
uniform float calm = 0.0; uniform vec3 cloud = vec3(1.0);
//MIRROR uniform sampler2D seen : source_color, hint_screen_texture, repeat_disable, filter_linear;
//MIRROR uniform float mirror = 1.0;
// Rings of raindrops: a few layers of cells, each with its own moment.
vec2 drops(vec2 p) {
	vec2 id = floor(p); vec2 q = fract(p) - 0.5;
	float r1 = fract(sin(dot(id, vec2(12.99, 78.23))) * 437.5); float r2 = fract(r1 * 91.7);
	float a = fract(t * 1.3 + r1); q -= (vec2(r2, fract(r2 * 37.0)) - 0.5) * 0.5;
	float l = length(q); return q / max(l, 0.01) * sin((l - a * 0.42) * 60.0) * smoothstep(0.09, 0.0, abs(l - a * 0.42)) * (1.0 - a);
}
varying vec3 w;
void vertex() {
	vec2 rim = VERTEX.xz;
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float dist = length(w.xz - CAMERA_POSITION_WORLD.xz);
	VERTEX.y += wave(w.xz, metres(tile(w.xz).r)) * (1.0 - smoothstep(70.0, 125.0, dist));
	// The coarse ring runs on under the fine one: there it dives, or its big flat pieces stick through the waves of a storm.
	float ring = MODEL_MATRIX[3].y;
	if (ring < -0.01 && ring > -0.03 && max(abs(rim.x), abs(rim.y)) < 61.0) VERTEX.y -= 0.05 + 0.95 * wet;
}
void fragment() {
	float far = clamp(-VERTEX.z / 90.0, 0.0, 1.0);
	float d = metres(tile(w.xz).r);
	float open = clamp(-d / 16.0, 0.0, 1.0);
	vec2 a = texture(ripples, w.xz * 0.045 + vec2(t * 0.011, t * 0.016)).xy - 0.5;
	vec2 b = texture(ripples, w.xz * 0.115 - vec2(t * 0.021, t * 0.010)).xy - 0.5;
	float rough = (0.5 + 0.4 * open) * (1.0 - far * 0.7) * (1.0 - 0.80 * calm);
	// Green in this picture points up the picture, against z: without the minus every slope that was not square to the map lay the wrong way round, and the water was smeared out towards you.
	vec2 lean = (a + b * 0.7) * vec2(1.0, -1.0);
	// Close by the wind draws small sharp ripples over the waves, across the others so that nothing repeats.
	//MIRROR float fine = (1.0 - smoothstep(0.05, 0.30, far)) * (1.0 - calm);
	//MIRROR if (fine > 0.0) {
	//MIRROR 	vec2 c1 = texture(ripples, mat2(vec2(0.399, -0.063), vec2(0.186, 0.136)) * w.xz + vec2(t * 0.060, t * 0.012)).xy - 0.5;
	//MIRROR 	vec2 c2 = texture(ripples, mat2(vec2(-0.207, 0.290), vec2(-0.773, -0.078)) * w.xz + vec2(t * 0.085, -t * 0.020)).xy - 0.5;
	//MIRROR 	// Two trains of ripples, square to each other.
	//MIRROR 	lean += (vec2(0.906, 0.423) * c1.x + vec2(0.423, -0.906) * c1.y * 0.34 - (vec2(0.259, 0.966) * c2.x + vec2(0.966, -0.259) * c2.y * 0.36) * 0.60) * fine * (0.62 + 0.25 * open);
	//MIRROR }
	vec3 n = normalize(vec3(lean.x * rough, 1.0, lean.y * rough));
	if (wet > 0.0 && far < 0.5) { vec2 g = (drops(w.xz * 1.6) + drops(w.xz * 2.7 + 5.3)) * wet * (1.0 - far * 2.0); n = normalize(n + vec3(g.x, 0.0, g.y) * 0.42); }
	if (wet > 0.0) { vec2 s = slope(w.xz, d) * (1.0 - smoothstep(70.0, 125.0, distance(w.xz, CAMERA_POSITION_WORLD.xz))); n = normalize(n - vec3(s.x, 0.0, s.y) * 1.3); }
	vec3 view = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 r = reflect(-view, n);
	// Far off you only see the sides of the waves that lean towards you: they mirror the sky higher up, and less of it.
	// Close by it is the blue from higher up that comes back: with the pale rim of the sky in every ripple it looked like wool.
	float day = (1.0 - dusk) * (1.0 - calm) * (1.0 - wet) * open;
	float h = max(r.y, 0.0) + 0.16 * far + 0.20 * day * (1.0 - smoothstep(0.10, 0.75, far));
	vec3 sky = mix(low, middle, smoothstep(0.0, 0.30, h));
	sky = mix(sky, high, smoothstep(0.25, 0.9, h));
	// The banks mirror in the still water of the ditches: darker and greener towards the side.
	float shore = metres(tile(w.xz + r.xz / max(r.y, 0.12) * mix(2.6, 4.6, calm)).r);
	sky = mix(sky, bank, smoothstep(-0.8, 1.2, shore) * smoothstep(mix(0.55, 0.85, calm), 0.05, h) * mix(0.75, 0.90, calm) * (1.0 - far * 0.6));
	if (calm > 0.0) {
		vec2 up = r.xz / (max(r.y, 0.0) + 0.16);
		float heap = texture(noise, up * 0.055 + t * 0.0012).r * 0.62 + texture(noise, up * 0.15 + 0.4).r * 0.38;
		sky = mix(sky, cloud, calm * 0.75 * smoothstep(0.50, 0.66, heap) * smoothstep(0.04, 0.22, h) * (1.0 - smoothstep(-0.8, 1.2, shore)));
	}
	// The sun breaks into sparks on the ripples.
	float spark = pow(max(dot(r, sun), 0.0), mix(520.0, 220.0, dusk)) * smoothstep(0.35, 0.65, texture(noise, w.xz * 0.9 + t * 0.05).r);
	sky += glow * spark * 9.0 * (1.0 - 0.7 * calm);
	// The side of a ripple that leans to the sun lets the light through: clear green there, darker in the trough behind it.
	float thin_ = clamp(dot(n.xz, normalize(sun.xz + vec2(0.001))) * 2.6, -1.0, 1.0) * day * (1.0 - far);
	float fres = (0.04 + 0.80 * pow(1.0 - max(dot(view, n), 0.0), 4.0)) * (1.0 - 0.42 * far);
	fres = mix(fres, 0.34 + 0.56 * pow(1.0 - max(dot(view, n), 0.0), 2.0), calm);
	float foam_n = texture(noise, w.xz * 0.35 + vec2(t * 0.03, 0.0)).r;
	// Peat water, with more colour than the real thing: bottle green in the ditches, teal on the lake.
	vec3 deep = mix(vec3(0.020, 0.105, 0.078), vec3(0.006, 0.140, 0.150), open);
	deep = mix(deep, vec3(0.13, 0.11, 0.055), smoothstep(-1.8, 0.2, d));
	deep *= 1.0 + thin_ * vec3(0.55, 0.50, 0.32);
	float foam = smoothstep(0.56, 0.72, foam_n + 0.05 * sin(t * 1.5 + d * 3.0)) * smoothstep(-0.6, 0.0, d) * 0.18;
	// A rim of thin ice in winter, broken where boats go.
	float ice = snow * smoothstep(-1.9, -0.7, d + (foam_n - 0.5) * 2.4) * smoothstep(0.36, 0.44, texture(noise, w.xz * 0.8).r + 0.2 * smoothstep(-1.2, 0.0, d));
	deep = mix(deep, vec3(0.50, 0.58, 0.64) * (0.75 + 0.5 * texture(noise, w.xz * 1.7).r), ice);
	fres *= 1.0 - 0.75 * ice;
	// White horses on open water in a storm: on top of the rollers, torn to lace, with thin threads blown down the back.
	float crest = 0.0;
	if (wet * open > 0.0) {
		float high_ = wave(w.xz, d);
		float where_ = texture(noise, w.xz * vec2(0.16, 0.05) + t * 0.035).r;
		float lace = texture(noise, w.xz * vec2(0.62, 0.85) + vec2(t * 0.03, high_ * 0.10)).r * 0.42 + texture(noise, w.xz * 2.1 - t * 0.02).r * 0.30 + texture(noise, w.zx * 6.7 + t * 0.03).r * 0.28;
		float cap = smoothstep(0.58, 0.86, where_ + 0.30 * high_);
		crest = wet * open * smoothstep(0.58 - 0.17 * cap, 0.80 - 0.18 * cap, lace) * smoothstep(0.0, 0.45, cap);
	}
	ALBEDO = mix(deep, vec3(0.80, 0.80, 0.72), max(foam, crest * 0.55));
	foam = max(foam, crest * 0.55);
	sky = max(mix(vec3(dot(sky, vec3(0.3, 0.55, 0.15))), sky, 1.45), 0.0) * vec3(0.90, 1.0, 1.0);
	float found = 0.0; vec3 image = vec3(0.0);
	//MIRROR_BODY
	// Under an orange sky the water would turn to mud: keep the teal of the drawings in it.
	sky = mix(sky, vec3(0.04, 0.44, 0.48), 0.80 * dusk * smoothstep(0.10, 0.62, h));
	sky = mix(sky, image, found);
	fres = max(fres, found * (0.24 + 0.70 * pow(1.0 - max(dot(view, n), 0.0), 2.0)));
	EMISSION = mix(vec3(0.0, 0.20, 0.215), vec3(0.02, 0.05, 0.075), found) * dusk * (0.75 + 0.5 * foam_n) * (1.0 - 0.7 * far) + deep * vec3(1.0, 0.55, 1.0) * open * far * 0.8 * (1.0 - dusk) * clamp(low.r, 0.0, 1.0) + sky * fres * (1.0 - foam) * 0.85 * (1.0 + 0.6 * flash);
	//SHALLOW
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	EMISSION += LAMP * beam_on(vec3(w.x, 0.0, w.z)) * vec3(0.78, 0.92, 0.88) * (0.07 + 0.20 * foam_n + 0.50 * fres);
	ROUGHNESS = 0.16 + 0.25 * far;
	SPECULAR = 0.30 * (1.0 - 0.92 * max(dusk, calm)) * (1.0 - 0.75 * far);
}
"

## What stands on the banks, upside down in the water. The picture so far is the mirror: the map knows how far the bank is
## in the direction the light bounces, and where that spot is on the screen. Only on phones that can keep up (see detail).
const MIRROR := "
	if (mirror > 0.0) {
		// Ripples pull the image out lengthwise, hardly sideways.
		vec3 m = reflect(-view, normalize(vec3(n.x * 0.30, 1.0, n.z * 0.30)));
		m.y = max(m.y, 0.015);
		float run = max(-d, 0.3);
		for (int i = 0; i < 5; i++) run += clamp(-metres(tile(w.xz + m.xz * run).r), 0.0, 14.0);
		run += 1.5;
		vec3 spot = vec3(w.x, 0.0, w.z) + m * run;
		vec4 c = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(spot, 1.0));
		vec2 s = c.xy / c.w * 0.5 + 0.5;
		// What is higher than the picture shows is sky, and that is what stands along the top of it (its first line is the top).
		found = mirror * step(0.1, c.w) * smoothstep(-0.25, 0.10, s.x) * smoothstep(1.25, 0.90, s.x) * mix(0.55, 1.0, smoothstep(-0.7, 0.3, s.y)) * smoothstep(1.0, 0.95, s.y) * (1.0 - 0.5 * open);
		s = vec2(clamp(s.x, 0.004, 0.996), max(s.y, 0.025));
		// Drawn out up and down, as rippled water does, and that hides the hard edges close by.
		vec2 pull = vec2(0.0015, 0.016) * (1.0 - far);
		image = (textureLod(seen, s, 0.0).rgb * 2.0 + textureLod(seen, s + pull, 0.0).rgb + textureLod(seen, s - pull, 0.0).rgb) * 0.25;
	}
"

## Along the bank the water is clear: the bottom slopes away under it, brown with peat, and there is no hard edge.
const SHALLOW := "
	if (mirror > 0.0 && d > -1.9) {
		float clear_ = smoothstep(-1.7, -0.05, d + (foam_n - 0.5) * 0.5) * (1.0 - 0.8 * fres) * (1.0 - ice) * (1.0 - wet * 0.6) * mirror;
		vec3 under = textureLod(seen, SCREEN_UV + n.xz * vec2(0.012, 0.018) * smoothstep(0.0, -0.8, d), 0.0).rgb;
		under *= mix(vec3(0.42, 0.34, 0.16), vec3(0.92, 0.88, 0.78), smoothstep(-1.3, 0.05, d));
		ALBEDO *= 1.0 - clear_;
		EMISSION = mix(EMISSION, under, clear_);
	}
"

const GROUND := "
shader_type spatial;
" + LOOKUP + Lamp.BEAM + "
global uniform float fall;
global uniform float bloom;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D turf : repeat_enable, filter_linear_mipmap_anisotropic;
// Blades of grass seen from above, two layers turned against each other in patches, so that no pattern shows. About 0.41 on average.
float blades_at(vec2 q, float patch_) {
	return mix(texture(turf, q * 0.62).r, texture(turf, mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * q * 0.47).r, smoothstep(0.42, 0.58, patch_));
}
uniform sampler2D photo : source_color, filter_linear, repeat_disable;
uniform sampler2D cover : filter_linear, repeat_disable;
uniform float near_by = 1.0;
varying vec3 w;
varying float mass;
void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = ground(w.xz);
	NORMAL = normalize(vec3(h - ground(w.xz + vec2(1.0, 0.0)), 1.0, h - ground(w.xz + vec2(0.0, 1.0))));
	// Where the separate reed stems stop, the land itself rises to the height of the reed.
	float dist = length(w.xz - CAMERA_POSITION_WORLD.xz);
	vec2 at = (w.xz - area.xy) / area.zw;
	vec4 q = tile(w.xz);
	mass = max(textureLod(cover, at, 0.0).r * smoothstep(0.5, 3.0, metres(q.r)), smoothstep(0.50, 0.75, q.a)) * smoothstep(84.0, 108.0, dist);
	VERTEX.y += mix(h, max(h, 0.0) + 1.55, mass);
}
void fragment() {
	vec4 q = tile(w.xz);
	float d = metres(q.r);
	float road = metres(q.g);
	vec4 grows = texture(cover, (w.xz - area.xy) / area.zw);
	float big = texture(noise, w.xz * 0.013).r;
	float mid = texture(noise, w.xz * 0.11).r;
	float fine = texture(noise, w.xz * vec2(0.9, 0.55)).r;
	float close = clamp(1.3 - length(VERTEX) * 0.032, 0.0, 1.0);
	float tiny = mix(0.5, texture(noise, mat2(vec2(0.88, 0.47), vec2(-0.47, 0.88)) * w.xz * vec2(3.7, 2.9) + fine * 0.6).r, close);
	float lawn = max(grows.g, firm(q) * (1.0 - smoothstep(5.0, 9.0, d)));
	vec3 grass = mix(vec3(0.095, 0.185, 0.034), vec3(0.24, 0.31, 0.075), smoothstep(0.30, 0.70, big * 0.6 + mid * 0.4));
	grass = mix(grass, vec3(0.085, 0.085, 0.035), smoothstep(0.3, 0.8, q.b) * 0.8);
	// Large colour differences come from the aerial photo: mown reed land, meadows, gardens.
	vec3 seen = texture(photo, (w.xz - area.xy) / area.zw).rgb;
	grass = mix(grass, seen * vec3(0.88, 1.0, 0.62), 0.45);
	// Lawns: fresher green, with the lanes of the mower.
	float lane = smoothstep(-0.25, 0.25, sin((w.x * 0.8 + w.z * 0.6 + 3.0 * big) * 2.6));
	grass = mix(grass, mix(vec3(0.120, 0.205, 0.045), vec3(0.165, 0.260, 0.062), lane) * (0.8 + 0.4 * mid), lawn * 0.80);
	// Meadows: longer lanes. Mown reed land: pale stubble in rows, with new green coming through.
	float swath = smoothstep(-0.4, 0.4, sin((w.x * 0.35 - w.z * 0.94) * 1.1 + 2.0 * mid));
	grass *= 1.0 + (swath - 0.5) * 0.22 * grows.b;
	float row = 0.5 + 0.5 * sin((w.x * 0.94 + w.z * 0.35) * 9.0 + 3.0 * mid);
	vec3 stubble = mix(vec3(0.275, 0.250, 0.118), vec3(0.185, 0.232, 0.075), smoothstep(0.24, 0.76, mid * 0.45 + big * 0.55)) * mix(1.0, 0.72 + 0.5 * row, close);
	grass = mix(grass, stubble, grows.a * 0.85);
	grass = mix(grass, vec3(0.115, 0.120, 0.045), grows.r * 0.8 * (1.0 - mass));
	// Right next to the bank you see the blades: dark between them, light tips.
	float tufts = near_by * clamp(1.25 - length(VERTEX) * 0.045, 0.0, 1.0) * (1.0 - mass);
	grass *= (0.62 + 0.76 * fine) * mix(0.60 + 0.80 * tiny, 1.0, tufts);
	if (tufts > 0.0) {
		float blades = blades_at(w.xz, mid);
		grass *= mix(vec3(1.0), mix(vec3(0.42, 0.46, 0.50), vec3(2.05, 1.80, 1.55), blades), tufts);
	}
	// Real grass is never one green: straw and clover in patches, and not as loud as paint.
	grass = mix(grass, vec3(dot(grass, vec3(0.30, 0.60, 0.10))) * mix(vec3(1.16, 1.02, 0.50), vec3(0.72, 1.08, 0.52), smoothstep(0.36, 0.62, mid * 0.6 + fine * 0.4)), mix(0.20, 0.50, close) * (1.0 - fall) * (1.0 - bloom));
	grass = mix(grass, mix(vec3(0.17, 0.19, 0.065), vec3(0.33, 0.265, 0.15), smoothstep(0.35, 0.68, fine * 0.6 + mid * 0.4)), mass);
	// Daisies and dandelions, only close by.
	float dot_ = texture(noise, w.xz * 2.3 + 0.37).r;
	grass = mix(grass, mix(vec3(0.75, 0.74, 0.66), vec3(0.72, 0.56, 0.05), step(0.5, big)), smoothstep(0.80, 0.86, dot_) * close * lawn * step(0.45, mid));
	if (bloom > 0.0) {
		// Spring: fresh grass, and meadows yellow with dandelions and buttercups.
		grass = mix(grass, grass * vec3(1.10, 1.12, 0.85), bloom);
		float many = smoothstep(0.36, 0.56, big * 0.6 + mid * 0.4) * (1.0 - mass) * bloom;
		grass = mix(grass, vec3(0.62, 0.50, 0.04), many * mix(0.30, 0.95 * smoothstep(0.56, 0.62, texture(noise, w.xz * 2.1 + 0.71).r), close));
	}
	if (fall > 0.0) {
		// Autumn: yellower grass, with leaves on it.
		grass = mix(grass, vec3(dot(grass, vec3(0.45, 0.50, 0.05))) * vec3(1.35, 1.02, 0.42), 0.55 * fall);
		float lies = smoothstep(0.66, 0.74, texture(noise, w.xz * 1.9 + 0.13).r) * close * smoothstep(0.35, 0.60, big * 0.5 + mid * 0.5) * (1.0 - mass);
		grass = mix(grass, mix(vec3(0.42, 0.20, 0.03), vec3(0.34, 0.10, 0.03), tiny), lies * 0.85 * fall);
	}
	vec3 mud = vec3(0.13, 0.092, 0.050) * (0.6 + 0.8 * fine) * (0.7 + 0.6 * tiny);
	// Behind boards the grass runs up to the edge. Under them it is wet earth, going down into the water.
	float under = firm(q) * smoothstep(0.04, -0.14, d);
	mud *= 1.0 - 0.45 * under;
	vec3 c = mix(mud, grass, max(mass, smoothstep(0.1, 0.9, d + (mid - 0.5) * 1.2 + firm(q) * 1.9) * (1.0 - under)));
	vec3 asphalt = vec3(0.128, 0.137, 0.154);
	float path = (1.0 - smoothstep(0.1, 0.7, road + (tiny - 0.5) * 0.5)) * step(0.0, d) * (1.0 - mass);
	c = mix(c, vec3(0.27, 0.25, 0.20) * (0.7 + 0.6 * fine) * (0.75 + 0.5 * tiny), path);
	if (road < 0.2) {
		// Village streets are paved with bricks, laid in a herringbone; further off only their colour is left, in patches.
		vec2 cell = w.xz / 0.115;
		vec2 at_ = floor(cell);
		vec2 in_ = cell - at_;
		float k = mod(at_.x - at_.y, 4.0);
		vec2 first = at_ - (k < 0.5 ? vec2(0.0) : k < 1.5 ? vec2(1.0, 0.0) : k < 2.5 ? vec2(0.0, 1.0) : vec2(0.0));
		vec2 gap = min(in_, 1.0 - in_);
		// No joint in the middle of a brick.
		if (k < 0.5) gap.x = in_.x; else if (k < 1.5) gap.x = 1.0 - in_.x; else if (k < 2.5) gap.y = 1.0 - in_.y; else gap.y = in_.y;
		float show = clamp(1.5 - length(fwidth(cell)) * 1.7, 0.0, 1.0);
		float tone = fract(sin(dot(first, vec2(12.99, 78.23))) * 437.5);
		vec3 brick = mix(vec3(0.245, 0.158, 0.122), vec3(0.182, 0.156, 0.148), mix(0.5, tone, show)) * (0.80 + 0.40 * big) * (0.84 + 0.32 * fine);
		brick *= mix(1.0, 0.86 + 0.28 * fract(tone * 7.3), show) * mix(0.93, mix(0.42, 1.0, smoothstep(0.03, 0.11, min(gap.x, gap.y))), show);
		// Sand and moss where nobody walks: along the edge.
		brick = mix(brick, vec3(0.105, 0.115, 0.050), smoothstep(-0.9, -0.1, road) * smoothstep(0.40, 0.62, mid * 0.5 + fine * 0.5) * 0.6);
		asphalt = brick;
	}
	c = mix(c, asphalt, (1.0 - smoothstep(-0.35, -0.05, road + (mid - 0.5) * 0.3)) * step(0.0, d));
	// Snow: thick on the grass, trodden on the paths, with stalks and tufts sticking out.
	float lies = mix(1.0, 0.55, max(path, 1.0 - smoothstep(-0.35, 0.3, road))) * smoothstep(0.0, 0.8, d + (mid - 0.5));
	lies *= 1.0 - 0.55 * smoothstep(0.62, 0.80, tiny * 0.6 + fine * 0.4) - 0.35 * mass;
	float white = clamp(snow * lies, 0.0, 1.0);
	if (white > 0.0) {
		// Blown into low drifts by the wind: a sunny side and a blue one, and close by it glitters.
		vec2 s = mat2(vec2(0.90, 0.44), vec2(-0.44, 0.90)) * w.xz * vec2(0.085, 0.15);
		float drift = texture(noise, s).r;
		vec2 lean = vec2(drift - texture(noise, s + vec2(0.012, 0.0)).r, drift - texture(noise, s + vec2(0.0, 0.012)).r);
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(lean.x, 0.0, lean.y, 0.0)).xyz * 3.2 * white * smoothstep(60.0, 15.0, -VERTEX.z));
		vec3 flakes = mix(vec3(0.34, 0.40, 0.50), vec3(0.50, 0.53, 0.57), smoothstep(0.28, 0.66, drift * 0.6 + mid * 0.4)) * (0.88 + 0.12 * fine + 0.12 * tiny);
		flakes += vec3(0.55) * smoothstep(0.83, 0.90, texture(noise, w.xz * 5.3).r) * close;
		c = mix(c, flakes, white);
	}
	// Shadows of the clouds drift over the land.
	c *= 1.0 - 0.34 * smoothstep(0.50, 0.66, texture(noise, w.xz * 0.0028 + vec2(TIME * 0.0035, TIME * 0.0015)).r);
	// Wet: darker, and puddles on roads and paths.
	c *= 1.0 - 0.30 * wet;
	float puddle = wet * max(path, 1.0 - smoothstep(-0.35, -0.05, road)) * step(0.0, d);
	// Only in the low spots, stretched along the ground, with a damp rim around them.
	float dip = texture(noise, w.xz * 0.23).r * 0.75 + texture(noise, w.xz * 0.71 + 0.3).r * 0.25;
	float damp_ = puddle * smoothstep(0.44, 0.60, dip);
	puddle *= smoothstep(0.55, 0.66, dip);
	c *= 1.0 - 0.22 * damp_;
	c = mix(c, vec3(0.10, 0.125, 0.15), puddle * 0.70);
	ALBEDO = c;
	EMISSION = c * LAMP * beam_on(w) * 2.2;
	ROUGHNESS = mix(mix(0.95, 0.62, damp_), 0.20, puddle);
	SPECULAR = 0.12 + 0.10 * damp_ + 0.20 * puddle;
}
"

## Painted clusters of leaves on the trees, see-through between the leaves.
const TREES := 80.0      # up to here trees have leaves
## A tree far away: a photograph of the one nearby (in map/ver_bomen.bin: two sides of the alder and of the willow, with leaves
## and bare), on a card that faces you. The light goes round it as if it were round.
const BOARD := "
shader_type spatial;
render_mode cull_disabled;
global uniform float snow;
global uniform float fall;
global uniform float bloom;
uniform sampler2D trees : source_color, filter_linear_mipmap, repeat_disable;
varying float own;
varying flat float kin;
varying flat float pollard;
varying vec2 at;
varying vec3 side;
varying vec3 rise;
varying vec3 front;
varying vec2 leafs;
void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	pollard = INSTANCE_CUSTOM.z;
	own = 0.86 + 0.28 * fract(sin(dot(root.xz, vec2(12.99, 78.23))) * 437.5);
	kin = fract(sin(dot(floor(root.xz * 4.0), vec2(12.99, 78.23))) * 437.5);
	float tall = mix(7.6, 6.6, pollard);
	float wide = length(MODEL_MATRIX[0].xyz), high = length(MODEL_MATRIX[1].xyz);
	vec3 to = normalize(CAMERA_POSITION_WORLD - root - vec3(0.0, 3.5 * high, 0.0));
	vec3 right = normalize(vec3(to.z, 0.0, -to.x));
	// From a balloon you look down on them: then the card leans back.
	vec3 up = normalize(mix(vec3(0.0, 1.0, 0.0), cross(to, right), smoothstep(0.10, 0.45, to.y)));
	at = vec2(VERTEX.x, VERTEX.y + 0.5) * tall - vec2(0.0, 0.3);
	side = (VIEW_MATRIX * vec4(right, 0.0)).xyz;
	rise = (VIEW_MATRIX * vec4(up, 0.0)).xyz;
	front = (VIEW_MATRIX * vec4(cross(right, up), 0.0)).xyz;
	float mirror = fract(kin * 7.0) < 0.5 ? -1.0 : 1.0;
	leafs = vec2((VERTEX.x * mirror + 0.5 + floor(fract(kin * 3.0) * 2.0) + 2.0 * pollard) * 0.25, (0.5 - VERTEX.y + step(0.5, snow)) * 0.5);
	vec3 there = root + right * at.x * wide + up * at.y * high;
	// Up to there the tree itself stands here.
	if (distance(CAMERA_POSITION_WORLD, vec3(INSTANCE_CUSTOM.x, 6.0, INSTANCE_CUSTOM.y)) < 80.0) there = root;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(there, 1.0)).xyz;
}
void fragment() {
	vec4 c = texture(trees, leafs);
	// Smaller pictures are vaguer: without this a tree would get thinner with every step away from you.
	float small = max(0.0, log2(max(length(dFdx(leafs * vec2(1024.0, 512.0))), length(dFdy(leafs * vec2(1024.0, 512.0))))));
	if (c.a * (1.0 + 0.22 * small) < 0.45) discard;
	vec3 bare = c.rgb * own;
	float leaf = smoothstep(1.0, 1.25, c.g / max(c.r, 0.001));
	vec2 q = at - vec2(0.0, mix(3.4, 3.0, pollard));
	vec3 round_ = vec3(q, sqrt(max(7.0 - dot(q, q), 0.3)));
	round_ = mix(vec3(at.x * 9.0, 0.3, 1.4), round_ + vec3(0.0, 0.9, 0.0), leaf);
	NORMAL = normalize(side * round_.x + rise * round_.y + front * round_.z);
	if (fall > 0.0) {
		vec3 turned = kin < 0.5 ? mix(vec3(2.1, 1.20, 0.22), vec3(2.0, 0.62, 0.14), kin * 2.0) : mix(vec3(1.6, 0.95, 0.30), vec3(0.95, 1.05, 0.36), kin * 2.0 - 1.0);
		bare = mix(bare, dot(bare, vec3(0.4, 0.5, 0.1)) * turned * (0.85 + 0.3 * c.g), fall * 0.9 * leaf);
	}
	if (bloom > 0.0) {
		vec3 petals = kin < 0.24 ? vec3(0.82, 0.77, 0.74) : vec3(0.84, 0.48, 0.58);
		float speck = fract(sin(dot(floor(at * 5.0), vec2(5.3, 9.7)) + own * 311.0) * 43.7);
		bare = mix(bare, kin < 0.46 && pollard < 0.5 ? mix(bare * vec3(1.7, 1.6, 0.9), petals * (0.42 + 1.0 * c.g), smoothstep(0.04, 0.16, c.g) * step(0.22, speck)) : bare * vec3(1.40, 1.28, 0.72), bloom * 0.95 * leaf);
	}
	ALBEDO = bare;
	ROUGHNESS = 0.85;
	SPECULAR = 0.12;
	BACKLIGHT = bare * 0.30 * leaf;
}
"
const LEAF := "
shader_type spatial;
render_mode cull_disabled;
" + Lamp.BEAM + "
global uniform float snow;
global uniform float wet;
global uniform float fall;
global uniform float bloom;
uniform sampler2D leaves : source_color, filter_linear_mipmap, repeat_disable;
// 1: a pollard willow, straight shoots instead of twigs
uniform float straight = 0.0;
uniform float t = 0.0;
varying float own;
varying flat float kin;
varying float shone;
varying float deep;
varying vec3 dome;
void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	// The light goes round the crown as a whole. With a side of its own every bunch was a loose splinter.
	vec3 out_ = VERTEX - vec3(0.0, straight > 0.5 ? 3.0 : 3.4, 0.0);
	deep = smoothstep(0.7, 2.7, length(out_ * vec3(1.0, 0.85, 1.0)));
	dome = (MODELVIEW_MATRIX * vec4(normalize(out_ + vec3(0.0, 0.9, 0.0) + NORMAL * 0.9), 0.0)).xyz;
	own = 0.86 + 0.28 * fract(sin(dot(root.xz, vec2(12.99, 78.23))) * 437.5);
	// The same number as its shape far away has, so that a tree keeps its colour when you come closer.
	kin = fract(sin(dot(floor(root.xz * 4.0), vec2(12.99, 78.23))) * 437.5);
	float gust = sin(t * 1.1 + root.x * 0.2 + VERTEX.y) + 0.5 * sin(t * 2.7 + VERTEX.x * 2.0 + VERTEX.z * 1.7);
	VERTEX += vec3(0.035, 0.012, 0.025) * (1.0 + 2.6 * wet) * gust * smoothstep(1.5, 4.0, VERTEX.y);
	// A bare crown is thinner: two bunches out of five are gone.
	if (snow > 0.5 && VERTEX_ID / 4 % 5 < (straight > 0.5 ? 3 : 2)) VERTEX = vec3(0.0);
	else if (snow > 0.5 && straight > 0.5 && VERTEX.y > 2.2) VERTEX.y += (VERTEX.y - 2.2) * 0.35;
	shone = beam_on((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
}
void fragment() {
	// Every card is one branch: g.y runs along it to the tip, g.x across it. On it twigs of half the size, whole ones.
	float col = step(0.5, UV.x) * 0.5;
	vec2 g = vec2(UV.y, clamp((UV.x - col) * 2.0, 0.0, 1.0));
	vec2 many = straight > 0.5 ? vec2(2.0, 3.0) : vec2(2.0);
	vec2 in_ = vec2(g.y, g.x) * many;
	if (straight > 0.5) in_.x += floor(in_.y) * 0.37;
	vec4 c = textureGrad(leaves, vec2(col + clamp(fract(in_.x), 0.02, 0.98) * 0.5, clamp(fract(in_.y), 0.02, 0.98)), dFdx(UV) * many, dFdy(UV) * many);
	// A willow has long shoots, each with a length of its own.
	if (straight > 0.5) c.a *= step(g.y, 0.62 + 0.38 * fract(sin(floor(in_.y) * 12.9 + own * 91.0 + col * 7.0) * 437.5));
	// In the heart of the crown it is dusk, at the tips the sun comes through.
	vec3 bare = c.rgb * own * mix(vec3(0.40, 0.44, 0.42), vec3(0.86, 0.98, 0.84), deep);
	if (snow < 0.5) NORMAL = normalize(dome);
	if (snow > 0.5) {
		// In winter every bunch of leaves is a bare twig with side shoots, and snow on top of them.
		float wide = clamp(fwidth(g.x) * 0.9, 0.0, 0.07);
		float x = g.x - 0.5 + 0.045 * sin(g.y * 8.0 + col * 4.0);
		float off = abs(x);
		float shoot = fract(g.y * 5.0 - off * 3.0 + step(0.0, x) * 0.45);
		float thick = 0.115 * (1.1 - off * 1.6) + wide * 2.0;
		bool stalk = off < 0.030 * (1.25 - g.y) + wide;
		if (straight > 0.5) {
			float lane = g.x * 5.0;
			x = fract(lane) - 0.5 + 0.10 * sin(g.y * 3.0 + floor(lane) * 2.4);
			stalk = abs(x) < (0.075 + wide * 2.5) * (1.25 - g.y) && g.y < 0.60 + 0.39 * fract(floor(lane) * 0.37 + col);
			shoot = 9.0;
		}
		if (!stalk && (shoot > thick || off > 0.50 - 0.42 * g.y || g.y > 0.96)) discard;
		float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
		float lies = smoothstep(-0.35, 0.55, up) * (stalk ? step(0.0, x) * 0.8 : smoothstep(0.40, 0.55, shoot / thick));
		bare = mix(vec3(0.150, 0.110, 0.085) * own, vec3(0.62, 0.67, 0.76), lies);
	} else {
		// Seen along its side a bunch squeezes together into a blade of grass: those stay away, there are plenty behind it.
		float face = abs(dot(normalize(cross(dFdx(VERTEX), dFdy(VERTEX))), normalize(VERTEX)));
		if (c.a < 0.38 + 1.4 * smoothstep(0.46, 0.20, face)) discard;
	}
	// Autumn: every tree its own colour, and some stay green a while longer.
	if (fall > 0.0) {
		float r = kin;
		vec3 turned = r < 0.5 ? mix(vec3(2.1, 1.20, 0.22), vec3(2.0, 0.62, 0.14), r * 2.0) : mix(vec3(1.6, 0.95, 0.30), vec3(0.95, 1.05, 0.36), r * 2.0 - 1.0);
		bare = mix(bare, dot(bare, vec3(0.4, 0.5, 0.1)) * turned * (0.85 + 0.3 * c.g), fall * 0.9);
	}
	if (bloom > 0.0) {
		vec3 petals = kin < 0.24 ? vec3(0.82, 0.77, 0.74) : vec3(0.84, 0.48, 0.58);
		// A willow has no blossom: it is the first one that is yellow-green.
		bare = mix(bare, kin < 0.46 && straight < 0.5 ? mix(bare * vec3(1.7, 1.6, 0.9), petals * (0.42 + 1.0 * c.g) * mix(0.70, 1.05, deep), smoothstep(0.08, 0.26, c.g) * step(0.22, fract(sin(dot(floor(in_) + vec2(col * 9.0, 0.0), vec2(5.3, 9.7)) + own * 311.0) * 43.7))) : bare * vec3(1.40, 1.28, 0.72), bloom * 0.95);
	}
	ALBEDO = bare;
	EMISSION = bare * LAMP * shone * 2.2;
	ROUGHNESS = 0.85;
	SPECULAR = 0.12;
	BACKLIGHT = bare * 0.30;
}
"

## Everything from village.bin. The alpha of the colour says which surface it is; uv is in metres.
const VILLAGE := "
shader_type spatial;
render_mode cull_disabled;
" + Lamp.BEAM + "
uniform sampler2D noise : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float lit = 0.0;
uniform float near_by = 1.0;   // tufts and leaves close by; off on a slow phone
uniform sampler2D turf : repeat_enable, filter_linear_mipmap_anisotropic;
// Blades of grass seen from above, two layers turned against each other in patches, so that no pattern shows. About 0.41 on average.
float blades_at(vec2 q, float patch_) {
	return mix(texture(turf, q * 0.62).r, texture(turf, mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * q * 0.47).r, smoothstep(0.42, 0.58, patch_));
}
global uniform float snow;
global uniform float fall;
global uniform float wet;
varying flat int kind;
varying vec3 paint;
varying vec3 place;
varying vec3 rest;
varying flat vec2 own;
uniform float gone = 0.0;      // this near, the detailed version stands there instead
// One leaf in every square, each turned its own way. x: how much leaf there is, y: how light it is.
vec2 leaflet(vec2 q) {
	vec2 id = floor(q);
	float a = fract(sin(dot(id, vec2(12.99, 78.23))) * 437.5);
	vec2 p = fract(q) - 0.5;
	float s = sin(a * 6.28), k = cos(a * 6.28);
	p = vec2(k * p.x - s * p.y, s * p.x + k * p.y);
	float width = 0.27 * (1.0 - 1.1 * p.x * p.x - 0.35 * p.x);
	float shape = smoothstep(0.05, -0.05, abs(p.y) - width * smoothstep(0.54, 0.25, abs(p.x)));
	return vec2(shape, 0.72 + 0.50 * fract(a * 17.3) + 0.30 * sign(p.y) * smoothstep(0.0, 0.03, abs(p.y)) * 0.5);
}
void vertex() {
	rest = VERTEX;
	own = MODEL_MATRIX[3].xz;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	kind = int(COLOR.a * 25.5 + 0.5);
	// The green slopes beside a bridge: grass, not a clipped hedge.
	if (kind == 10 && (distance(COLOR.rgb, vec3(0.36, 0.50, 0.20)) < 0.012 || distance(COLOR.rgb, vec3(0.40, 0.55, 0.22)) < 0.012)) kind = 20;
	paint = pow(COLOR.rgb, vec3(2.2));
	// The laundry hangs in the wind, each piece in its own time.
	if (kind == 22) {
		float down = max(1.86 - VERTEX.y, 0.0);
		VERTEX.z += down * (1.0 + 1.6 * wet) * (0.13 * sin(TIME * 1.5 + own.x + VERTEX.x * 2.1) + 0.06 * sin(TIME * 3.7 + own.y + VERTEX.x * 6.0 + down * 2.0));
	}
	if (gone > 0.0 && distance(CAMERA_POSITION_WORLD, vec3(INSTANCE_CUSTOM.x, 1.0, INSTANCE_CUSTOM.y)) < gone) VERTEX = vec3(0.0);
}
void fragment() {
	vec2 f = max(fwidth(UV), vec2(0.0001));
	float soft = texture(noise, UV * 0.17).r;
	// Light plaster stays even; a little darker below, where the rain splashes up.
	float pale = smoothstep(0.35, 0.6, min(paint.r, paint.b));
	vec3 c = paint * mix(0.82 + 0.36 * soft, (0.74 + 0.08 * soft) * (0.90 + 0.10 * smoothstep(0.4, 1.8, place.y + soft)), pale);
	float rough = 0.9;
	float shine = 0.15;
	if (kind == 1) {
		// Brick courses, fading out where they get smaller than a pixel.
		vec2 b = vec2(UV.x / 0.30 + 0.5 * floor(UV.y / 0.11), UV.y / 0.11);
		vec2 g = step(vec2(0.07, 0.16), fract(b));
		float tone = fract(sin(dot(floor(b), vec2(12.99, 78.23))) * 437.5);
		float show = clamp(1.4 - f.y * 26.0, 0.0, 1.0);
		c *= mix(1.0, mix(mix(1.35, 0.84, pale), mix(0.80 + 0.32 * tone, 0.96 + 0.05 * tone, pale), g.x * g.y), show);
		// A tarred plinth, and weather from the ground up.
		c = mix(vec3(0.028, 0.027, 0.026), c, smoothstep(0.86, 0.90, place.y));
		c *= 0.80 + 0.20 * smoothstep(0.9, 2.4, place.y + soft);
	} else if (kind == 2) {
		float straw = texture(noise, UV * vec2(2.3, 0.22)).r;
		c = paint * (0.55 + 0.75 * straw) * (0.86 + 0.3 * soft);
		c = mix(c, vec3(0.10, 0.125, 0.035), smoothstep(0.58, 0.80, texture(noise, UV * 0.06 + 0.3).r) * 0.55);
	} else if (kind == 3) {
		float show = clamp(1.5 - f.y * 7.0, 0.0, 1.0);
		float row = fract(UV.y / 0.34);
		float wave = 0.5 + 0.5 * sin(UV.x * 25.0);
		c *= mix(1.0, (0.72 + 0.36 * smoothstep(0.0, 0.22, row)) * (0.82 + 0.26 * wave), show);
		rough = 0.7;
	} else if (kind == 4) {
		// White frame, a glazing bar in the middle and one above, sky in the glass.
		vec2 e = min(UV, 1.0 - UV);
		float bars = max(step(min(e.x, e.y), 0.075), max(step(abs(UV.x - 0.5), 0.028), step(abs(UV.y - 0.70), 0.028)));
		vec3 glass = mix(vec3(0.018, 0.028, 0.034), vec3(0.17, 0.23, 0.27), smoothstep(0.1, 1.0, UV.y * 0.8 + UV.x * 0.25));
		// Curtains at the sides, a plant or a lamp on the sill.
		float who = fract(sin(dot(floor(place.xz * 0.5), vec2(39.34, 11.13))) * 917.3);
		float fold = 0.8 + 0.2 * sin(UV.x * 90.0);
		glass = mix(glass, vec3(0.42, 0.40, 0.36) * fold, step(0.35, who) * step(abs(UV.x - 0.5), 0.5) * step(0.34 - 0.10 * UV.y, abs(UV.x - 0.5)) * 0.75);
		float pot = step(length((UV - vec2(0.30 + 0.4 * step(0.6, who), 0.21)) * vec2(1.0, 0.85)), 0.10);
		glass = mix(glass, mix(vec3(0.05, 0.13, 0.03), vec3(0.35, 0.06, 0.05), step(0.72, who)), pot * step(0.25, who));
		c = mix(glass, paint, bars);
		rough = mix(0.12, 0.7, bars);
		shine = mix(0.6, 0.2, bars);
		// In the evening most people are at home.
		float home = step(0.35, fract(sin(dot(floor(place.xz * 0.5), vec2(12.99, 78.23))) * 437.5));
		EMISSION = vec3(1.0, 0.62, 0.24) * (1.0 - bars) * lit * home * (0.55 + 0.45 * UV.y);
	} else if (kind == 5) {
		vec2 e = min(UV, 1.0 - UV);
		float frame = step(min(e.x, 1.0 - UV.y), 0.09);
		float pane = step(0.60, UV.y) * step(0.24, e.x) * step(UV.y, 0.80) + step(0.87, UV.y) * step(0.12, e.x);
		c *= 1.0 - 0.35 * step(abs(UV.y - 0.84), 0.012);
		c = mix(mix(paint, vec3(0.03, 0.04, 0.045), pane), vec3(0.75, 0.74, 0.68), frame);
	} else if (kind == 6) {
		float show = clamp(1.4 - f.x * 8.0, 0.0, 1.0);
		float board = floor(UV.x / 0.2);
		float tone = fract(sin(board * 43.7) * 91.3);
		float grain = texture(noise, vec2(UV.x * 1.7 + tone * 3.0, UV.y * 0.12)).r;
		float at_ = fract(UV.x / 0.2);
		c = paint * (0.75 + 0.5 * grain);
		// Tar wears off: grey wood comes through in streaks, one board more than the other, and green creeps up from the ground.
		float tarred = 1.0 - smoothstep(0.02, 0.10, paint.g);
		float worn = smoothstep(0.30, 0.72, texture(noise, vec2(UV.x * 5.0, UV.y * 0.35 + tone * 7.0)).r * 0.55 + grain * 0.45) * (0.35 + 0.65 * tone);
		c = mix(c, vec3(0.150, 0.128, 0.104), worn * 0.62 * tarred);
		c = mix(c, vec3(0.050, 0.066, 0.026), tarred * 0.55 * smoothstep(1.5, 0.3, place.y + soft));
		c *= mix(1.0, (0.78 + 0.44 * tone) * (0.30 + 0.70 * smoothstep(0.03, 0.12, at_)) * (1.0 + 0.45 * smoothstep(0.24, 0.12, at_)), show);
	} else if (kind == 7) {
		float show = clamp(1.4 - f.y * 9.0, 0.0, 1.0);
		float board = floor(UV.y / 0.17);
		c = paint * (0.70 + 0.6 * texture(noise, vec2(UV.x * 0.3, UV.y * 1.9)).r) * mix(0.9, (0.85 + 0.28 * fract(sin(board * 43.7) * 91.3)) * (0.45 + 0.55 * step(0.10, fract(UV.y / 0.17))), show);
	} else if (kind == 8) {
		float show = clamp(1.4 - f.x * 8.0, 0.0, 1.0);
		c *= mix(1.0, 0.80 + 0.35 * (0.5 + 0.5 * sin(UV.x * 34.0)), show);
		rough = 0.6;
	} else if (kind == 9) {
		c = paint * (0.72 + 0.56 * texture(noise, UV * 0.8).r);
		if (paint.g > paint.r * 1.25 && paint.g > paint.b * 2.0) {
			// The strip of grass behind the timber: the same tufts as on the land, see GROUND.
			float tufts = near_by * clamp(1.25 - length(VERTEX) * 0.045, 0.0, 1.0);
			float blades = blades_at(place.xz, texture(noise, place.xz * 0.11).r);
			c = c * mix(vec3(1.0), mix(vec3(0.42, 0.46, 0.50), vec3(1.95, 1.72, 1.50), blades), tufts);
			c = mix(c, vec3(dot(c, vec3(0.30, 0.60, 0.10))) * vec3(0.92, 1.04, 0.52), 0.55 * (1.0 - fall));
			c *= mix(vec3(1.0), vec3(1.05, 0.92, 1.0), smoothstep(0.35, 0.65, texture(noise, place.xz * 0.11).r));
			c = mix(c, vec3(dot(c, vec3(0.45, 0.50, 0.05))) * vec3(1.35, 1.02, 0.42), 0.55 * fall);
		}
	} else if (kind == 11) {
		// Paving bricks across the path, with a row on end along both edges; sand and moss between them.
		float half_ = floor(UV.y / 8.0 + 0.5);
		float side = UV.y - half_ * 8.0;
		vec2 b = vec2(side / 0.21 + 0.5 * floor(UV.x / 0.105), UV.x / 0.105);
		vec2 g = step(vec2(0.07, 0.14), fract(b));
		float tone = fract(sin(dot(floor(b), vec2(12.99, 78.23))) * 437.5);
		float show = clamp(1.4 - f.x * 24.0, 0.0, 1.0);
		vec3 stone = mix(paint * vec3(0.92, 0.78, 0.70), paint * vec3(0.80, 0.80, 0.84), tone) * (0.72 + 0.5 * soft);
		c = mix(stone, mix(vec3(0.055, 0.050, 0.032), stone, mix(1.0, g.x * g.y, 0.8)), show);
		c = mix(c, vec3(0.055, 0.085, 0.022), smoothstep(0.60, 0.78, texture(noise, vec2(UV.x, side) * 0.35).r) * 0.55);
		// Concrete kerb, a metre at a time, with grass creeping over it.
		float kerb = smoothstep(-0.02, 0.0, abs(side) - half_ * 0.1 + 0.11) * step(texture(noise, vec2(UV.x, side) * 0.9).r, 0.68);
		c = mix(c, vec3(0.30, 0.29, 0.27) * (0.75 + 0.5 * soft) * mix(1.0, step(0.03, fract(UV.x)), clamp(1.4 - f.x * 12.0, 0.0, 1.0)), kerb * 0.9);
	} else if (kind == 12) {
		// Shutter: green with a white hourglass, as on the old farms here.
		vec2 q = abs(UV - 0.5) * 2.0;
		float glass_ = step(q.x, 0.86 * q.y) * step(q.y, 0.88) * step(q.x, 0.78);
		c = mix(paint * (0.9 + 0.2 * step(0.5, fract(UV.x * 5.0))), vec3(0.74, 0.73, 0.67), glass_);
		c = mix(c, paint * 0.55, step(0.95, max(q.x, q.y)));
	} else if (kind == 13) {
		vec2 q = fract(UV);
		float line = step(min(min(q.x, 1.0 - q.x), min(q.y, 1.0 - q.y)), 0.025);
		vec2 cell = step(vec2(0.06), fract(q * vec2(6.0, 9.0)));
		c = mix(paint * (0.8 + 0.5 * cell.x * cell.y), vec3(0.30, 0.31, 0.32), line);
		rough = 0.18;
		shine = 0.7;
	} else if (kind == 14) {
		// Barn doors: two leaves with a white frame and a cross.
		vec2 q = vec2(fract(UV.x * 2.0), UV.y);
		vec2 e = min(q, 1.0 - q) * vec2(1.35, 2.7);
		float band = step(min(e.x, e.y), 0.12) + step(abs(abs(q.x - 0.5) * 2.0 - abs(q.y - 0.5) * 2.0), 0.07);
		c = mix(paint * (0.8 + 0.3 * step(0.12, fract(UV.x * 14.0))), vec3(0.72, 0.71, 0.65), min(band, 1.0));
	} else if (kind == 15) {
		// Firewood, seen from the sawn end.
		vec2 b = UV * 7.0;
		b.x += 0.5 * floor(b.y);
		vec2 id = floor(b);
		float r = length(fract(b) - 0.5) * (1.0 + 0.3 * fract(sin(dot(id, vec2(12.99, 78.23))) * 437.5));
		c = mix(paint * (0.8 + 0.35 * sin(r * 45.0) * 0.4 + 0.3 * fract(id.x * 0.37 + id.y * 0.71)), vec3(0.03, 0.022, 0.015), smoothstep(0.40, 0.48, r));
	} else if (kind == 16) {
		// Petals: shrivelled and brown on the bush in winter.
		// Made up of small florets, darker in between.
		vec3 q = rest * 46.0 + 1.7 * sin(rest.zxy * 21.0);
		float floret = 0.5 + 0.5 * sin(q.x) * sin(q.y) * sin(q.z) * 2.2;
		float close = clamp(1.5 - length(VERTEX) * 0.07, 0.0, 1.0);
		c = mix(paint * mix(1.0, 0.62 + 0.62 * clamp(floret, 0.0, 1.0), close), vec3(0.17, 0.11, 0.06), snow);
	} else if (kind == 18) {
		// Hide: black and white, or here and there red and white.
		float coat = COLOR.r + 0.05 * (texture(noise, rest.xy * 1.9 + rest.z).r - 0.5);
		vec3 dark = fract(sin(dot(own, vec2(12.99, 78.23))) * 437.5) < 0.22 ? vec3(0.17, 0.052, 0.022) : vec3(0.016, 0.014, 0.014);
		c = mix(vec3(0.66, 0.63, 0.57) * mix(vec3(0.72, 0.62, 0.48), vec3(1.0), smoothstep(0.0, 0.75, rest.y)), dark, smoothstep(0.485, 0.515, coat)) * (0.9 + 0.2 * texture(noise, rest.zy * 1.3).r);
		rough = 0.65;
		shine = 0.25;
	} else if (kind == 19) {
		// Wool.
		c = paint * (0.60 + 0.62 * texture(noise, rest.zy * 2.6 + rest.x * 1.7).r);
		rough = 1.0;
		shine = 0.05;
	} else if (kind == 17) {
		// Bricks on end above a window or a door.
		float show = clamp(1.4 - f.x * 26.0, 0.0, 1.0);
		float id = floor(UV.x / 0.075);
		c *= mix(1.0, (0.82 + 0.36 * fract(sin(id * 12.99) * 437.5)) * mix(1.35, 1.0, step(0.14, fract(UV.x / 0.075))), show);
	} else if (kind == 20) {
		// Rough grass on a slope: long blades hanging down, with straw and weeds in patches.
		float mid = texture(noise, place.xz * 0.23 + place.y * 0.11).r;
		vec3 out_ = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		// Along the slope and up it, so that the blades always hang down.
		vec2 along = vec2(dot(place.xz, normalize(vec2(-out_.z, out_.x) + 0.0001)), place.y * 1.25);
		along += (vec2(mid, soft) - 0.5) * 0.22;
		float blade = texture(noise, mat2(vec2(0.96, 0.28), vec2(-0.28, 0.96)) * along * vec2(6.1, 2.7)).r * 0.55 + texture(noise, mat2(vec2(0.94, -0.34), vec2(0.34, 0.94)) * along * vec2(3.3, 1.9) + 0.4).r * 0.45;
		float close = clamp(1.4 - length(VERTEX) * 0.035, 0.15, 1.0);
		c = mix(vec3(0.080, 0.145, 0.030), vec3(0.205, 0.245, 0.070), smoothstep(0.32, 0.66, mid * 0.45 + texture(noise, along * vec2(0.31, 0.47)).r * 0.55));
		c *= mix(1.0, 0.50 + 1.05 * smoothstep(0.30, 0.70, blade), close);
		c = mix(c, vec3(0.055, 0.042, 0.022), smoothstep(0.5, -0.1, place.y) * 0.7);
		if (fall > 0.0) c = mix(c, vec3(dot(c, vec3(0.45, 0.50, 0.05))) * vec3(1.35, 1.02, 0.42), 0.55 * fall);
		NORMAL = normalize(NORMAL + vec3(blade - 0.5, 0.0, 0.5 - blade) * 0.5 * close);
		rough = 1.0;
		shine = 0.05;
		// Along the water a foot of piled stones, with grass creeping in between from above.
		float foot = 0.46 + 0.34 * (mid - 0.5) + 0.22 * (blade - 0.5);
		if (place.y < foot) {
			vec2 q = vec2(along.x, along.y * 1.15) * 2.9;
			vec2 cell = floor(q - 0.5);
			float near_ = 9.0, next_ = 9.0;
			vec2 mine = cell, away_ = vec2(0.0);
			for (int i = 0; i < 4; i++) {
				vec2 id = cell + vec2(float(i & 1), float(i >> 1));
				vec2 to = id + 0.5 + 0.24 * sin(vec2(dot(id, vec2(12.7, 31.1)), dot(id, vec2(26.9, 18.3))) * 7.0) - q;
				float d = dot(to, to);
				if (d < near_) { next_ = near_; near_ = d; mine = id; away_ = to; } else next_ = min(next_, d);
			}
			float gap = sqrt(next_) - sqrt(near_);
			float tone = fract(sin(dot(mine, vec2(12.99, 78.23))) * 437.5);
			vec3 stone = mix(vec3(0.135, 0.128, 0.110), vec3(0.265, 0.250, 0.215), tone) * (0.80 + 0.40 * soft);
			// Green where the water comes and goes, and nearly black in between.
			stone = mix(stone, vec3(0.045, 0.070, 0.022), smoothstep(0.24, 0.02, place.y + 0.10 * (tone - 0.5)) * 0.85);
			c = mix(vec3(0.020, 0.022, 0.014), stone, smoothstep(0.02, 0.20, gap));
			NORMAL = normalize(NORMAL - 0.55 * close * (VIEW_MATRIX * vec4(normalize(vec3(-out_.z, 0.0, out_.x) + 0.0001) * away_.x + vec3(0.0, away_.y, 0.0), 0.0)).xyz);
			rough = mix(0.55, 0.95, smoothstep(0.02, 0.20, place.y));
			shine = 0.20;
		}
	} else if (kind == 22) {
		// Clothes on the line. The tens of UV.x say which pattern: plain, checked, striped, dotted, denim.
		int what = int(UV.x / 10.0);
		vec2 q = vec2(fract(UV.x / 10.0) * 10.0, UV.y);
		float show = clamp(1.6 - fwidth(UV.y) * 30.0, 0.0, 1.0);
		c = paint * (0.88 + 0.14 * sin(q.x * 38.0 + 2.0 * sin(q.y * 5.0 + own.x)) + 0.10 * sin(q.x * 13.0 - q.y * 3.0));
		if (what == 1) {
			vec2 b = step(0.5, fract(q / 0.11));
			c = mix(c * 0.55, mix(c * vec3(0.30, 0.14, 0.14), c, 0.5 * (b.x + b.y)), show) * (1.0 - 0.45 * show * step(0.88, fract(q.x / 0.11)));
		} else if (what == 2) c = mix(c, vec3(dot(c, vec3(0.6))) * vec3(1.0, 0.96, 0.90) + 0.12, 0.85 * step(0.55, fract(q.y / 0.13)));
		else if (what == 3) c = mix(c, vec3(0.62, 0.13, 0.20), show * step(length(fract(vec2(q.x + 0.045 * floor(q.y / 0.09), q.y) / 0.09) - 0.5), 0.23));
		else if (what == 4) c = mix(c, c * 1.9 + 0.02, 0.6 * smoothstep(0.25, 0.75, texture(noise, q * vec2(0.9, 0.5)).r));
		rough = 1.0;
		shine = 0.05;
	} else if (kind == 23) {
		// A painted hull: every boat its own colour, planks, and a green beard at the waterline.
		float whose = fract(sin(dot(own, vec2(39.34, 11.13))) * 917.3);
		vec3 coat = whose < 0.30 ? vec3(1.0, 0.98, 0.92) : whose < 0.48 ? vec3(0.055, 0.16, 0.10) : whose < 0.64 ? vec3(0.07, 0.15, 0.30) : whose < 0.78 ? vec3(0.42, 0.075, 0.050) : whose < 0.90 ? vec3(0.16, 0.36, 0.36) : vec3(0.62, 0.42, 0.10);
		float show = clamp(1.4 - f.y * 9.0, 0.0, 1.0);
		float worn = texture(noise, vec2(UV.x * 0.25, UV.y * 1.7) + whose).r;
		c = paint * coat * (0.80 + 0.40 * worn) * mix(0.95, 0.62 + 0.38 * smoothstep(0.0, 0.16, fract(UV.y / 0.17)), show);
		c = mix(c, vec3(0.060, 0.072, 0.028), smoothstep(0.20, 0.02, UV.y + 0.16 * (worn - 0.5)) * 0.85);
		rough = 0.42;
		shine = 0.4;
	} else if (kind == 24) {
		// A canvas cover, faded by the sun, with seams, folds and the odd puddle of green.
		float whose = fract(sin(dot(own, vec2(21.7, 63.1))) * 351.7);
		vec3 cloth = whose < 0.35 ? vec3(0.075, 0.16, 0.34) : whose < 0.55 ? vec3(0.10, 0.20, 0.13) : whose < 0.75 ? vec3(0.30, 0.29, 0.26) : whose < 0.90 ? vec3(0.34, 0.07, 0.06) : vec3(0.52, 0.42, 0.26);
		float fold = texture(noise, vec2(UV.x * 0.9, UV.y * 0.22) + whose).r;
		c = cloth * paint * (0.85 + 0.75 * fold) * (1.0 - 0.35 * step(fract(UV.x / 0.92), 0.02) * clamp(1.4 - f.x * 12.0, 0.0, 1.0));
		c = mix(c, vec3(0.10, 0.12, 0.05), 0.45 * smoothstep(0.55, 0.75, texture(noise, UV * 0.31 + whose).r));
		NORMAL = normalize(NORMAL + vec3(fold - 0.5, 0.0, 0.5 - fold) * 0.5);
		rough = 0.8;
		shine = 0.2;
	} else if (kind == 21) {
		// A sheaf of reed: stalks side by side, each its own yellow, with dark between them and wet feet.
		float close = clamp(1.5 - length(VERTEX) * 0.035, 0.0, 1.0);
		vec2 q = vec2(UV.x * 34.0 + 0.5 * sin(UV.y * 2.3 + UV.x * 9.0), UV.y);
		float tone = fract(sin(floor(q.x) * 43.7 + floor(own.x * 7.0)) * 91.3);
		float round_ = 1.0 - pow(abs(fract(q.x) - 0.5) * 2.0, 2.0);
		c = paint * mix(1.0, (0.62 + 0.62 * tone) * (0.35 + 0.80 * round_), close) * (0.80 + 0.40 * soft);
		c = mix(c, vec3(0.062, 0.048, 0.024), smoothstep(0.32, 0.0, UV.y) * 0.65);
		rough = 0.85;
		shine = 0.15;
	} else if (kind == 10) {
		// Clipped leaves: small lights and darks, softer further away.
		vec3 q = place * 1.9;
		float leaf = texture(noise, q.xy + q.z * 0.7).r * 0.5 + texture(noise, q.zy * 1.3 + q.x * 0.6).r * 0.5;
		float near = clamp(1.6 - length(VERTEX) * 0.03, 0.25, 1.0);
		if (UV.x < -2.0) near = 0.0;
		c = paint * mix(UV.x < -2.0 ? 1.25 : 1.0, smoothstep(0.28, 0.74, leaf) * 1.5 + 0.25, near);
		float close = near_by * clamp(1.5 - length(VERTEX) * 0.060, 0.0, 1.0);
		if (close > 0.0 && UV.x > -2.0) {
			// Close by you see the leaves themselves: two layers, with the dark of the bush between them.
			vec3 up_ = abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
			vec2 flat_ = up_.y > max(up_.x, up_.z) ? place.xz : (up_.x > up_.z ? place.zy : place.xy);
			vec2 l0 = leaflet(flat_ * 13.0 + 0.37);
			vec2 l1 = leaflet(flat_ * mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * 14.5);
			float clump = mix(0.55, 0.80, pale) + mix(0.85, 0.30, pale) * smoothstep(0.30, 0.70, leaf);
			// Between blossom it is not dark but green, with light coming through.
			vec3 detail = mix(paint * 0.42, paint * vec3(0.70, 0.66, 0.60), pale);
			detail = mix(detail, paint * vec3(0.90, 0.98, 0.95) * mix(l0.y * 0.85, 0.88, pale), l0.x);
			detail = mix(detail, paint * vec3(1.12, 1.10, 0.95) * mix(l1.y * 1.25, 0.72 + 0.30 * l1.y, pale), l1.x * (1.0 - 0.25 * pale));
			c = mix(c, detail * clump, close);
			// Every leaf catches the light its own way.
			NORMAL = normalize(NORMAL + (l1.x > 0.5 ? vec3(l1.y - 1.0, 1.0 - l1.y, 0.0) : vec3(1.0 - l0.y, l0.y - 1.0, 0.0)) * 0.55 * close * (1.0 - pale));
		}
		// Shoots of this year on top, where the shears came, and dusk at the foot. In long soft waves, not one flat wall.
		if (UV.x > -2.0 && pale < 0.5) {
			float wave = texture(noise, vec2(place.x + place.z, place.y * 0.6) * 0.16).r;
			c *= mix(0.62, 1.0, smoothstep(0.0, 0.55, rest.y)) * (0.78 + 0.44 * wave);
			c = mix(c, c * vec3(1.55, 1.30, 0.85), smoothstep(0.62, 1.15, rest.y + 0.5 * (wave - 0.5)) * (0.35 + 0.65 * leaf));
		}
		// A hedge stays green in autumn, but not the green of May.
		if (fall > 0.0 && paint.g > paint.r * 1.08) c = mix(c, vec3(dot(c, vec3(0.40, 0.52, 0.08))) * vec3(1.18, 0.98, 0.40), (0.45 + 0.4 * (leaf - 0.5)) * fall);
		//BLOSSOM
		NORMAL = normalize(NORMAL + vec3(leaf - 0.5, 0.5 - leaf, 0.2) * near * mix(1.2, 0.5, pale));
		shine = 0.08;
	}
	// By moonlight a flower has hardly any colour.
	if (lit > 1.5 && (kind == 10 || kind == 16)) c = mix(c, vec3(dot(c, vec3(0.35, 0.50, 0.15))) * vec3(0.80, 0.95, 1.10), 0.62);
	if (kind == 0 && paint.r < 0.05 && paint.r > paint.b * 1.6) {
		// Beams and posts: old oak, weathered grey on the outside and green just above the water.
		// UV.x runs along the beam, whichever way it stands, so the grain does too.
		float grain = texture(noise, vec2(UV.x * 0.16, UV.y * 2.3)).r * 0.6 + texture(noise, vec2(UV.x * 0.45 + 0.3, UV.y * 5.1)).r * 0.4;
		c = mix(vec3(0.030, 0.021, 0.014), vec3(0.165, 0.135, 0.100), smoothstep(0.30, 0.70, grain));
		c *= 0.75 + 0.5 * soft;
		c = mix(c, vec3(0.050, 0.075, 0.026), 0.65 * smoothstep(0.75, 0.10, place.y + 0.35 * grain));
	}
	// Where a wall meets the grass less light comes in: it stands on the ground instead of on top of it.
	if (kind < 9 || kind == 14) c *= mix(0.62, 1.0, smoothstep(0.25, 1.7, place.y + abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y) * 2.0));
	if (wet > 0.0 && kind != 4) {
		c *= 1.0 - 0.28 * wet;
		// Stone and tar shine in the rain, grass does not.
		float up = (kind == 9 && paint.g > paint.r * 1.25 && paint.g > paint.b * 2.0) ? 0.0 : clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, 0.0, 1.0);
		// Wet thatch only gets darker, and tiles shine a little: a whole roof in the light looked like snow.
		if (kind == 2) up *= 0.12;
		else if (kind == 3) up *= 0.55;
		// What lies flat holds the water in patches; all over it was one white sheet, like snow on every bridge.
		float film = smoothstep(0.47, 0.62, texture(noise, place.xz * 0.37).r * 0.7 + texture(noise, place.xz * 1.9).r * 0.3);
		up *= mix(1.0, 0.20 + 0.20 * film, smoothstep(0.75, 0.95, up));
		rough = mix(rough, 0.35, wet * up);
		shine = mix(shine, 0.5, wet * up);
	}
	if (snow > 0.0) {
		// On roofs, sills, hedges and jetties; thinner where people walk.
		float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
		float bed = smoothstep(0.38, 0.62, up + 0.30 * (texture(noise, place.xz * 0.33).r - 0.5));
		if (kind == 10) {
			// Between the leaves it stays lying in patches, and there is frost on the sides.
			float clot = texture(noise, place.xz * 1.3 + place.y * 0.9).r * 0.6 + texture(noise, place.zy * 3.1 + place.x).r * 0.4;
			bed = max(bed, max(smoothstep(0.05, 0.40, up + 0.9 * (clot - 0.5)), 0.42 * smoothstep(0.46, 0.66, clot)));
		}
		if (kind == 11 || kind == 7) bed *= 0.35 + 0.65 * smoothstep(0.40, 0.62, texture(noise, place.xz * 0.21).r);
		// Blown into soft ridges, with the rows of the tiles just showing.
		float ridge = texture(noise, place.xz * vec2(0.55, 0.16)).r * 0.6 + texture(noise, place.xz * 1.6).r * 0.4;
		float rows = kind == 3 ? 0.06 * smoothstep(0.0, 0.5, fract(UV.y / 0.34)) * clamp(1.5 - f.y * 7.0, 0.0, 1.0) : 0.0;
		// A roof faces the sun: a little darker, or the ridges bleach.
		c = mix(c, vec3(0.56, 0.61, 0.70) * (0.62 + 0.42 * ridge + rows) * mix(1.0, 0.72, smoothstep(0.98, 0.80, up)), bed * snow);
		rough = mix(rough, 0.9, bed * snow);
		shine = mix(shine, 0.1, bed * snow);
	}
	ALBEDO = c;
	EMISSION += c * LAMP * beam_on(place) * 2.0;
	if (kind < 9 || kind == 17 || kind == 14) {
		// A wall sees half the sky and the light water before it: on the shady side the bricks stay red instead of black.
		float stands = 1.0 - smoothstep(0.15, 0.55, abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y));
		EMISSION += (c + 0.006) * vec3(0.30, 0.34, 0.42) * stands * (1.0 - clamp(lit, 0.0, 1.0)) * (1.0 - 0.6 * pale);
	}
	if (place.y < 3.8 && near_by > 0.0) {
		// The sun comes back up from the water: under a bridge, and low on the boards along the ditch, its light dances.
		float down = -(INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
		float gets = max(smoothstep(0.35, 0.85, down) * smoothstep(3.8, 2.6, place.y), smoothstep(0.80, 0.45, place.y) * smoothstep(0.35, 0.10, abs(down)) * 0.7 * (1.0 - pale));
		gets *= (1.0 - clamp(lit, 0.0, 1.0)) * (1.0 - 0.8 * wet) * smoothstep(60.0, 25.0, -VERTEX.z);
		if (gets > 0.01) {
			vec2 p = place.xz + place.y * vec2(0.6, 0.35);
			float a = texture(noise, p * 0.23 + vec2(TIME * 0.018, TIME * 0.011)).r;
			float b = texture(noise, p.yx * 0.27 - vec2(TIME * 0.015, TIME * 0.021)).r;
			// The higher above the water, the vaguer: broad soft bands under the eaves, a sharp net just above the water.
			float high_ = smoothstep(0.6, 3.0, place.y);
			float net = clamp(1.0 - abs(a - b) * mix(4.2, 2.2, high_), 0.0, 1.0);
			net *= net * mix(0.35 + 0.65 * net, 0.50, high_);
			EMISSION += (min(c, vec3(0.16)) + mix(0.045, 0.018, high_)) * mix(vec3(0.30, 0.42, 0.38), vec3(2.0, 1.95, 1.45), net) * gets;
		}
	}
	ROUGHNESS = rough;
	SPECULAR = shine;
}
"

const WAKE := "
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
" + LOOKUP + "
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec4 trail[44];   // x, z, when, how high
uniform int count = 0;
uniform vec3 middle; uniform vec3 low;
varying vec3 w; varying float power; varying float high; varying float face;
void vertex() {
	int i = min(int(VERTEX.x + 0.5), max(count - 1, 0));
	float s = VERTEX.z;
	vec4 q = trail[i]; vec2 a = trail[max(i - 1, 0)].xy; vec2 b = trail[min(i + 1, max(count - 1, 0))].xy;
	vec2 along = normalize(a - b + vec2(0.0001, 0.0));
	float age = t - q.z;
	vec2 p = q.xy + vec2(-along.y, along.x) * s * (0.9 + 1.9 * min(age, 3.6)) / 0.78;
	power = q.w;
	high = q.w * exp(-age / 3.5) * smoothstep(0.0, 0.5, age) * (1.0 - smoothstep(2.6, 3.6, age));
	// Long and smooth on the inside, steep where it runs outwards.
	float on = abs(s);
	face = smoothstep(0.40, 0.78, on) * (1.0 - smoothstep(0.78, 1.0, on));
	high *= face;
	VERTEX = vec3(p.x, wave(p, metres(tile(p).r)) + 0.06 + high * 0.9, p.y);
	w = VERTEX;
	UV = vec2(clamp(max(float(i) / 43.0, age / 3.6), 0.0, 1.0), s * 0.5 + 0.5);
}
void fragment() {
	float big = texture(noise, w.xz * 0.42).r;
	// Ragged edges: foam does not run along a ruler.
	float side = abs(UV.y * 2.0 - 1.0) + (big - 0.5) * 0.22;
	float small = texture(noise, w.xz * 1.1 + big * 0.35).r;
	float n = big * 0.6 + small * 0.4;
	// Behind the motor it boils and is nearly closed; the older it gets, the more it is only threads.
	float web = 1.0 - smoothstep(0.0, 0.26, abs(small - 0.5));
	float closed = smoothstep(0.34, 0.66, n + 0.20 - UV.x * 0.9);
	float edge = smoothstep(0.62, 0.90, side) * smoothstep(1.0, 0.93, side);
	float core = smoothstep(0.42, 0.0, side) * (1.0 - UV.x);
	// Right behind the screw it is all air: white, full of bubbles, and it falls apart into threads.
	float fresh = smoothstep(0.34, 0.02, UV.x) * min(power * 2.0, 1.0);
	float bubbles = texture(noise, w.xz * 3.9 + small * 0.2).r;
	closed = clamp(closed + fresh * 0.55 * smoothstep(0.30, 0.52, bubbles * 0.6 + small * 0.4), 0.0, 1.0);
	float a = (edge * 0.75 + core * 0.95) * clamp(closed * (0.72 + 0.28 * mix(small, bubbles, 0.5)) + web * 0.24 * (1.0 - UV.x), 0.0, 1.0);
	// The crest itself: water that stands up, white on top when it is a big one.
	a = a * min(power * 2.6, 1.0) * pow(1.0 - UV.x, 1.3) * (0.85 + 0.12 * fresh);
	a = max(a, smoothstep(0.30, 0.70, high) * smoothstep(0.72, 0.97, face) * smoothstep(0.34, 0.70, n) * 0.85);
	a = max(a, smoothstep(0.10, 0.26, high) * smoothstep(0.86, 0.99, face) * smoothstep(0.40, 0.58, n) * 0.75);
	float body = smoothstep(0.03, 0.30, high) * 0.72;
	// Outside it mirrors the low sky, inside you look into the water.
	float out_ = smoothstep(0.76, 0.90, side);
	// The colour of the water around it, or the wave looks like a road. Near the top the light shines through.
	float open = clamp(-metres(tile(w.xz).r) / 16.0, 0.0, 1.0);
	float light = clamp(0.10 + 1.25 * dot(middle, vec3(0.33)), 0.0, 1.0);
	vec3 deep = mix(vec3(0.045, 0.120, 0.095), vec3(0.035, 0.185, 0.195), open) * (0.62 + 0.76 * n);
	deep += mix(vec3(0.05, 0.10, 0.05), vec3(0.05, 0.24, 0.21), open) * smoothstep(0.35, 1.0, face) * smoothstep(0.10, 0.45, high);
	deep = mix(deep * light, mix(low, middle, 0.6) * 0.72, 0.05 + 0.30 * out_ + 0.32 * smoothstep(0.46, 0.70, small));
	// Peat: churned up it is as brown as tea.
	vec3 froth = mix(vec3(0.93, 0.92, 0.86), vec3(0.70, 0.56, 0.38), core * (0.06 + 0.34 * smoothstep(0.35, 0.80, big)) * (1.0 - 0.75 * fresh) * (1.0 - 0.6 * open));
	froth *= 0.88 + 0.24 * smoothstep(0.35, 0.65, bubbles);
	// By night the peat does not show: it would look like mud.
	froth = mix(vec3(0.80, 0.92, 1.05) * dot(froth, vec3(0.4, 0.45, 0.15)), froth, smoothstep(0.10, 0.35, dot(middle, vec3(0.33))));
	froth *= clamp(0.30 + 1.3 * dot(middle, vec3(0.33)), 0.0, 1.0);
	ALBEDO = mix(deep, froth, a / max(max(a, body), 0.001));
	ALPHA = max(a, body);
}
"

const People = preload("res://scripts/people.gd")
const Lamp = preload("res://scripts/vaarlicht.gd")
const Bridges = preload("res://scripts/bridges.gd")
const Night = preload("res://scripts/night.gd")
const Smoke = preload("res://scripts/smoke.gd")
const Camping = preload("res://scripts/camping.gd")
const Herfst = preload("res://scripts/herfst.gd")
const Winter = preload("res://scripts/winter.gd")
const Person = preload("res://scripts/person.gd")
const Storm = preload("res://scripts/storm.gd")
const Wash = preload("res://scripts/wash.gd")

## Times of the day. bank: what the shore looks like in the water.
# "shine": a low white sun straight ahead turned the water and every deck into one white sheet, so there it shines back less.
## Early in the morning and in the mist there is no wind yet, and in the evening it lies down again.
const CALM := {"ochtend": 0.75, "mist": 0.85, "avond": 0.30, "nacht": 0.45, "kerstnacht": 0.45}
const MOODS := {
	"ochtend": {"shine": 0.10, "low": Color(1.0, 0.84, 0.70), "middle": Color(0.68, 0.80, 0.88), "high": Color(0.32, 0.54, 0.76), "cloud": Color(1.0, 0.93, 0.90), "glow": Color(0.62, 0.46, 0.30), "bank": Color(0.12, 0.16, 0.09), "stars": 0.0, "lit": 0.10,
		"sun": Vector3(-22, 24, 0), "light": Color(1.0, 0.88, 0.74), "power": 0.92, "ambient": Color(0.74, 0.79, 0.88), "fill": 0.88, "fog": Color(0.93, 0.87, 0.82), "thick": 0.0062, "lamp": 0.0},
	"dag": {"shine": 0.35, "low": Color(0.97, 0.80, 0.60), "middle": Color(0.55, 0.72, 0.84), "high": Color(0.20, 0.42, 0.68), "cloud": Color(1.0, 0.95, 0.88), "glow": Color(1.0, 0.72, 0.40), "bank": Color(0.10, 0.14, 0.05), "stars": 0.0, "lit": 0.0,
		"sun": Vector3(-36, -46, 0), "light": Color(1.0, 0.86, 0.66), "power": 0.98, "ambient": Color(0.70, 0.76, 0.84), "fill": 0.92, "fog": Color(0.88, 0.80, 0.70), "thick": 0.0032, "lamp": 0.0},
	"avond": {"low": Color(1.0, 0.52, 0.24), "middle": Color(0.80, 0.52, 0.56), "high": Color(0.24, 0.26, 0.50), "cloud": Color(1.0, 0.66, 0.48), "glow": Color(1.0, 0.50, 0.20), "bank": Color(0.07, 0.06, 0.03), "stars": 0.12, "lit": 0.75,
		"sun": Vector3(-13, -72, 0), "light": Color(1.0, 0.62, 0.34), "power": 1.15, "ambient": Color(0.66, 0.58, 0.72), "fill": 0.66, "fog": Color(0.92, 0.60, 0.44), "thick": 0.0042, "lamp": 0.0},
	"nacht": {"shine": 0.45, "low": Color(0.19, 0.29, 0.44), "middle": Color(0.07, 0.14, 0.29), "high": Color(0.02, 0.045, 0.13), "cloud": Color(0.17, 0.22, 0.32), "glow": Color(0.62, 0.74, 0.95), "bank": Color(0.022, 0.038, 0.042), "stars": 1.0, "lit": 2.2,
		"sun": Vector3(-38, 150, 0), "light": Color(0.52, 0.66, 0.95), "power": 0.92, "ambient": Color(0.34, 0.46, 0.72), "fill": 0.86, "fog": Color(0.14, 0.21, 0.34), "thick": 0.0050, "lamp": 7.0},
	"oudjaar": {"shine": 0.45, "low": Color(0.13, 0.20, 0.32), "middle": Color(0.05, 0.10, 0.21), "high": Color(0.015, 0.035, 0.10), "cloud": Color(0.17, 0.22, 0.32), "glow": Color(0.62, 0.74, 0.95), "bank": Color(0.010, 0.018, 0.020), "stars": 1.0, "lit": 2.5,
		"sun": Vector3(-38, 150, 0), "light": Color(0.52, 0.66, 0.95), "power": 0.62, "ambient": Color(0.34, 0.46, 0.72), "fill": 0.62, "fog": Color(0.10, 0.15, 0.25), "thick": 0.0050, "lamp": 7.0},
	"mist": {"shine": 0.10, "low": Color(0.90, 0.88, 0.82), "middle": Color(0.80, 0.83, 0.84), "high": Color(0.55, 0.66, 0.76), "cloud": Color(0.98, 0.96, 0.92), "glow": Color(1.0, 0.86, 0.62), "bank": Color(0.20, 0.23, 0.18), "stars": 0.0, "lit": 0.25,
		"sun": Vector3(-16, -50, 0), "light": Color(1.0, 0.90, 0.74), "power": 0.95, "ambient": Color(0.80, 0.83, 0.86), "fill": 0.86, "fog": Color(0.86, 0.85, 0.80), "thick": 0.0125, "lamp": 0.0},
	"storm": {"low": Color(0.50, 0.54, 0.54), "middle": Color(0.30, 0.35, 0.40), "high": Color(0.15, 0.19, 0.25), "cloud": Color(0.36, 0.40, 0.45), "glow": Color(0.30, 0.34, 0.36), "bank": Color(0.05, 0.07, 0.04), "stars": 0.0, "lit": 0.8,
		"sun": Vector3(-52, -46, 0), "light": Color(0.76, 0.84, 0.92), "power": 0.45, "ambient": Color(0.62, 0.70, 0.78), "fill": 0.74, "fog": Color(0.46, 0.51, 0.53), "thick": 0.0070, "lamp": 0.0},
	"kerstnacht": {"shine": 0.45, "low": Color(0.20, 0.24, 0.40), "middle": Color(0.07, 0.12, 0.27), "high": Color(0.02, 0.04, 0.13), "cloud": Color(0.22, 0.27, 0.40), "glow": Color(0.70, 0.80, 1.0), "bank": Color(0.07, 0.09, 0.14), "stars": 1.0, "lit": 2.4,
		"sun": Vector3(-42, 150, 0), "light": Color(0.58, 0.70, 1.0), "power": 0.55, "ambient": Color(0.36, 0.46, 0.76), "fill": 0.50, "fog": Color(0.13, 0.18, 0.31), "thick": 0.0046, "lamp": 5.0},
	"herfst": {"shine": 0.20, "low": Color(1.0, 0.80, 0.58), "middle": Color(0.62, 0.74, 0.86), "high": Color(0.22, 0.40, 0.66), "cloud": Color(1.0, 0.94, 0.88), "glow": Color(1.0, 0.72, 0.42), "bank": Color(0.14, 0.11, 0.04), "stars": 0.0, "lit": 0.35,
		"sun": Vector3(-24, -52, 0), "light": Color(1.0, 0.82, 0.58), "power": 1.05, "ambient": Color(0.72, 0.72, 0.80), "fill": 0.82, "fog": Color(0.93, 0.80, 0.66), "thick": 0.0040, "lamp": 0.0},
	"lente": {"shine": 0.25, "low": Color(1.0, 0.90, 0.80), "middle": Color(0.60, 0.79, 0.92), "high": Color(0.20, 0.48, 0.80), "cloud": Color(1.0, 0.98, 0.96), "glow": Color(1.0, 0.86, 0.62), "bank": Color(0.10, 0.17, 0.05), "stars": 0.0, "lit": 0.0,
		"sun": Vector3(-33, -50, 0), "light": Color(1.0, 0.93, 0.80), "power": 1.0, "ambient": Color(0.74, 0.80, 0.90), "fill": 0.90, "fog": Color(0.88, 0.89, 0.88), "thick": 0.0028, "lamp": 0.0},
	"winter": {"shine": 0.10, "low": Color(0.98, 0.80, 0.70), "middle": Color(0.72, 0.78, 0.90), "high": Color(0.36, 0.52, 0.76), "cloud": Color(0.98, 0.94, 0.95), "glow": Color(1.0, 0.76, 0.52), "bank": Color(0.40, 0.43, 0.47), "stars": 0.0, "lit": 1.1,
		"sun": Vector3(-21, -36, 0), "light": Color(1.0, 0.84, 0.70), "power": 0.98, "ambient": Color(0.62, 0.72, 0.96), "fill": 0.58, "fog": Color(0.80, 0.80, 0.90), "thick": 0.0034, "lamp": 0.0},
}
## Snow on the land? Then this much.
const SNOW := {"winter": 1.0, "kerstnacht": 1.0}
## Time to play the thunder.
signal thunder
var now := ""
var _between := false
var winter: Node3D
var herfst: Node3D
## How far the year is in the story, 0 summer to 1 autumn: the trees turn, whatever the light.
var late := 0.0
var storm: Node3D
var jaar: Node3D
var ijs: Node3D
var baan: Node3D
var smoke: MultiMeshInstance3D
var _env: Environment
var _sun: DirectionalLight3D
var _sky_mat: ShaderMaterial
var _house_mats: Array[ShaderMaterial] = []
var lamp: SpotLight3D
var _noise: ImageTexture
var _ripples: ImageTexture
var _tiles: ImageTexture
var _area: Vector4
var _flecks: ShaderMaterial
var _water: ShaderMaterial
var _leaf_mats: Array[ShaderMaterial] = []
var _wake := _strip()
var _wake_mat: ShaderMaterial
var _rings: Array = []
var _cover: ImageTexture
var plants: Plants
var bridges: Node3D
var _buoys: Node3D
var _posts: Array = []
var people: People
var night: Night


func build() -> void:
	seed(7)
	Map.setup()
	_textures()
	raw = _shader(RAW)
	_blocks = null
	_sky()
	_land_and_water()
	plants = Plants.new()
	add_child(plants)
	plants.setup(self)
	_trees()
	_village()
	_obstacles()
	_trunks()
	_gates()
	_build_flecks()
	jaar = preload("res://scripts/jaar.gd").new()
	add_child(jaar)
	ijs = preload("res://scripts/ijs.gd").new()
	add_child(ijs)
	baan = preload("res://scripts/ijsbaan.gd").new()
	add_child(baan)
	storm = Storm.new()
	add_child(storm)
	lamp = SpotLight3D.new()
	lamp.spot_range = 60.0
	lamp.spot_attenuation = 1.5
	lamp.spot_angle_attenuation = 1.6
	lamp.spot_angle = 30.0
	lamp.light_color = Color(1.0, 0.92, 0.74)
	lamp.visible = false
	add_child(lamp)
	mood("dag")


func _build_flecks() -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	var flat := PlaneMesh.new()
	flat.size = Vector2(2, 2)
	many.mesh = flat
	many.instance_count = 420
	for i in many.instance_count:
		many.set_instance_transform(i, Transform3D.IDENTITY)
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	_flecks = _shader(FLECKS)
	node.material_override = _flecks
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-3000, -5, -3000), Vector3(6000, 10, 6000))
	add_child(node)


## Fills in everything around a point at once; used at the start and after a jump to another place.
func arrive(p: Vector2) -> void:
	while plants.grow(p):
		pass
	people.arrive(p)


## Called every frame: moves water, plants and wake along with the boat.
func update(boat, trail: Array[Vector4], gate: int) -> void:
	if MOODS[now].stars > 0.0: RenderingServer.global_shader_parameter_set("twinkle", fmod(boat.time, 3600.0))
	_water.set_shader_parameter("t", boat.time)
	var way := Vector2(-sin(boat.vel_yaw), -cos(boat.vel_yaw))
	_flecks.set_shader_parameter("t", boat.time)
	_flecks.set_shader_parameter("at", boat.pos + way * 8.0)
	_flecks.set_shader_parameter("heading", way)
	_flecks.set_shader_parameter("stretch", minf(boat.speed, 34.0) * 0.22)
	for r in _rings:
		var step: float = r[1] * 2.0
		r[0].position.x = snappedf(boat.pos.x, step)
		r[0].position.z = snappedf(boat.pos.y, step)
	var track := PackedVector4Array()
	track.append(Vector4(boat.pos.x, boat.pos.y, 1.0 - smoothstep(0.9, 2.0, boat.y), 0))
	for i in range(1, 6):
		var j := i * 2
		var v := Vector4.ZERO
		if j < trail.size():
			v = Vector4(trail[j].x, trail[j].y, minf(trail[j].w * 3.0, 1.0) * clampf(1.0 - (boat.time - trail[j].z) / 1.6, 0.0, 1.0), 0)
		track.append(v)
	plants.update(boat.time, track)
	if _cow_mat:
		_cow_mat.set_shader_parameter("me", camp if camp != Vector2.INF else boat.pos)
		_cow_mat.set_shader_parameter("wide", 130.0 if camp != Vector2.INF else 13.0)
	for m in _leaf_mats:
		m.set_shader_parameter("t", boat.time)
	people.slider = boat.pos if boat.get("canal") and boat.on_land and boat.y < 1.8 else Vector2.INF
	people.update(boat.pos, boat.time, get_process_delta_time(), boat.speed)
	bridges.update(boat.time)
	_draw_wake(boat, trail)
	night.update(boat.time, boat.pos)
	herfst.update(boat)
	winter.update(boat, get_process_delta_time())
	baan.update(boat, boat.time, get_process_delta_time())
	if storm.on:
		if storm.update(boat, get_process_delta_time()): thunder.emit()
		_flash(storm.flash)
	if lamp.visible:
		lamp.position = Vector3(boat.pos.x, boat.y + 1.7, boat.pos.y) + Vector3(way.x, 0, way.y) * 1.5
		lamp.rotation = Vector3(-0.13, boat.yaw, 0)
	plants.grow(boat.pos)
	_buoys.visible = gate >= 0
	if gate >= 0:
		var g: Dictionary = Map.marks()[gate]
		_buoys.position = Vector3(g.p.x, 0, g.p.y)
		_buoys.rotation.y = atan2(-g.d.x, -g.d.y)
		_buoys.get_child(0).position.x = -g.half
		_buoys.get_child(1).position.x = g.half


func _draw_wake(boat, trail: Array[Vector4]) -> void:
	var pts := PackedVector4Array(trail)
	pts.resize(Wash.COUNT)
	_wake_mat.set_shader_parameter("trail", pts)
	_wake_mat.set_shader_parameter("count", trail.size())
	_wake_mat.set_shader_parameter("t", boat.time)


## A strip of water, folded into shape by its shader: x is the point of the trail, z goes from side to side.
static func _strip() -> ArrayMesh:
	var across := [-1.0, -0.88, -0.78, -0.66, -0.42, 0.0, 0.42, 0.66, 0.78, 0.88, 1.0]
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var n := across.size()
	for i in Wash.COUNT:
		for k in n:
			v.append(Vector3(i, 0, across[k]))
			uv.append(Vector2.ZERO)
			if i > 0 and k > 0:
				var a := i * n + k
				idx.append_array([a - n - 1, a - n, a - 1, a - n, a, a - 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


# --- Small helpers -----------------------------------------------------------

static func material(c: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
	m.metallic_specular = 0.2      # as the models, see tests/import_mat.gd
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m


## Something built from loose blocks that never move against each other: one mesh with the colours in the corners. Every
## loose block was a separate thing to draw, and once more for its shadow. What glows or has a picture stays apart by material.
static func melt(n: Node3D) -> void:
	var tools := {}
	for g in n.find_children("*", "MeshInstance3D", true, false):
		var mat := g.material_override as StandardMaterial3D
		if not mat or not g.visible or g.get_child_count() or g.get_script(): continue
		var plain := not mat.emission_enabled and not mat.albedo_texture and mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and mat.metallic < 0.3
		var key = 0 if plain else mat
		if not tools.has(key): tools[key] = [SurfaceTool.new(), PackedColorArray(), 0]
		var at: Transform3D = g.transform
		var up: Node = g.get_parent()
		while up != n:
			at = up.transform * at
			up = up.get_parent()
		for i in g.mesh.get_surface_count():
			tools[key][0].append_from(g.mesh, i, at)
			var part := PackedColorArray()
			part.resize((g.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
			part.fill(mat.albedo_color)
			tools[key][1].append_array(part)
		g.get_parent().remove_child(g)
		g.queue_free()
	if tools.is_empty(): return
	var one := ArrayMesh.new()
	for key in tools:
		var a: Array = tools[key][0].commit_to_arrays()
		a[Mesh.ARRAY_TANGENT] = null
		if key is int:
			a[Mesh.ARRAY_COLOR] = tools[key][1]
			a[Mesh.ARRAY_TEX_UV] = null
		else: a[Mesh.ARRAY_COLOR] = null
		one.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		if not _blocks and raw:
			_blocks = raw.duplicate()
			_blocks.set_shader_parameter("screen", 1.0)
		one.surface_set_material(one.get_surface_count() - 1, _blocks if key is int else key)
	var m := MeshInstance3D.new()
	m.mesh = one
	n.add_child(m)


static var _blocks: ShaderMaterial


## Soft round billboard for spray and reed fluff.
static func puff(size: float, c: Color) -> QuadMesh:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 32
	tex.height = 32
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = m
	return q


## Flying water: a handful of loose drops in a little mist. Give the particles an angle, so that no two look alike.
static var _wet: ImageTexture
static func drops(size: float, c: Color) -> QuadMesh:
	if not _wet:
		var rng := RandomNumberGenerator.new()
		rng.seed = 12
		var n := 64
		var some := []
		for k in 20:
			var far := pow(rng.randf(), 0.8) * 27.0
			var a := rng.randf() * TAU
			some.append([Vector2(32, 32) + Vector2(cos(a), sin(a)) * far, lerpf(0.9, 3.0, pow(rng.randf(), 2.5)), rng.randf_range(0.45, 1.0)])
		var im := Image.create(n, n, true, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var p := Vector2(x + 0.5, y + 0.5)
				var v := 0.16 * smoothstep(30.0, 4.0, p.distance_to(Vector2(32, 32)))
				for d in some: v = maxf(v, d[2] * smoothstep(d[1] + 0.8, d[1] - 0.8, ((p - d[0]) * Vector2(1.35, 0.8)).length()))
				im.set_pixel(x, y, Color(1, 1, 1, v))
		im.generate_mipmaps()
		_wet = ImageTexture.create_from_image(im)
	var q := puff(size, c)
	q.material.albedo_texture = _wet
	return q


static func add(parent: Node3D, mesh: Mesh, m: Material, at: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.position = at
	n.rotation = rot
	parent.add_child(n)
	return n


static func box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b


static func cyl(r: float, h: float, top := -1.0) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = r
	c.top_radius = r if top < 0.0 else top
	c.height = h
	c.radial_segments = 12
	c.rings = 1
	return c


## Blades of grass from above, painted by blender/gras.py.
static var _turf: ImageTexture
static func _blades() -> ImageTexture:
	if _turf == null:
		var im := Image.new()
		im.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://map/gras.bin"))
		im.convert(Image.FORMAT_L8)
		im.generate_mipmaps()
		_turf = ImageTexture.create_from_image(im)
	return _turf


## The same recipe is mixed once and kept, also on the way to the next village: every boat with a wake used to bring its own,
## and the phone had to work it out again each time one came into sight.
static var _mixed := {}
static func mix_(code: String) -> Shader:
	if not _mixed.has(code):
		var sh := Shader.new()
		sh.code = code
		_mixed[code] = sh
	return _mixed[code]


func _shader(code: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = mix_(code)
	m.set_shader_parameter("noise", _noise)
	if "turf" in code: m.set_shader_parameter("turf", _blades())
	m.set_shader_parameter("ripples", _ripples)
	m.set_shader_parameter("tiles", _tiles)
	m.set_shader_parameter("area", _area)
	m.set_shader_parameter("cover", _cover)
	if "near_by" in code: _close.append(m)
	return m


static func _meshes(file: String) -> Array:
	var n: Node3D = load("res://models/%s.glb" % file).instantiate()
	var out := []
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		out.append(mi.mesh)
	n.free()
	return out


func _multi(mesh: Mesh, m: Material, xf: Array, mid: Vector3, from: float, to: float, shadow: bool, near := 0.0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.use_custom_data = near > 0.0
	mm.use_colors = near > 0.0      # without these the colours of the mesh itself get lost
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i].translated(-mid))
		# The middle of the block its detailed version is in.
		if near > 0.0: mm.set_instance_color(i, Color.WHITE)
		if near > 0.0: mm.set_instance_custom_data(i, Color((floorf(xf[i].origin.x / near) + 0.5) * near, (floorf(xf[i].origin.z / near) + 0.5) * near, 1.0 if _pollard.has(Vector2(xf[i].origin.x, xf[i].origin.z)) else 0.0))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.position = mid
	n.material_override = m
	n.visibility_range_begin = from
	n.visibility_range_end = to
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


## Spreads copies over square blocks, so the camera only draws what is near.
func _scatter(meshes: Array, m: Material, xf: Array, block: float, from: float, to: float, shadow := false, near := 0.0, low := false) -> void:
	var blocks := {}
	for x in xf:
		var key := Vector2i(floori(x.origin.x / block), floori(x.origin.z / block))
		if not blocks.has(key):
			blocks[key] = []
		blocks[key].append(x)
	for key in blocks:
		for mesh in meshes:
			var n := _multi(mesh, m, blocks[key], Vector3((key.x + 0.5) * block, 0, (key.y + 0.5) * block), from, to, shadow, near)
			# The distance is measured to the middle of this box, so it has to be the same for the near and the far version.
			if low: n.custom_aabb = AABB(Vector3(-block * 0.5 - 2.5, -4.0, -block * 0.5 - 2.5), Vector3(block + 5.0, 10.0 if block < 100.0 else 30.0, block + 5.0))
			if to == TREES: n.custom_aabb = AABB(Vector3(-block * 0.5 - 8.0, -3.0, -block * 0.5 - 8.0), Vector3(block + 16.0, 18.0, block + 16.0))


## Something simple for far away, in big blocks: every block is an order to the graphics chip, and that is what a phone is slow at.
## Each copy hides by itself as soon as the small block with its detailed version shows (made with low = true).
func _far_off(mesh: Mesh, m: ShaderMaterial, xf: Array, near: float, from: float, to: float, block := 112.0) -> void:
	var paint: ShaderMaterial = m.duplicate()
	paint.set_shader_parameter("gone", from)
	_house_mats.append(paint)
	_close.append(paint)
	_scatter([mesh], paint, xf, block, 0.0, to + block * 0.5, false, near)


## One mesh out of many coloured boxes: [centre, size, colour, basis].
static func _boxes(list: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in list:
		var h: Vector3 = b[1] * 0.5
		var turn: Basis = b[3] if b.size() > 3 else Basis()
		for ax in 3:
			for s in [-1.0, 1.0]:
				var n := Vector3.ZERO
				n[ax] = s
				var u := Vector3.ZERO
				u[(ax + 1) % 3] = 1.0
				var v := n.cross(u)
				for c in [[-1, -1], [1, 1], [1, -1], [-1, -1], [-1, 1], [1, 1]]:
					st.set_color(b[2])
					st.set_normal(turn * n)
					st.add_vertex(b[0] + turn * ((n + u * c[0] + v * c[1]) * h))
	st.index()
	return st.commit()


# --- Land, water, sky --------------------------------------------------------

func _textures() -> void:
	var f := FastNoiseLite.new()
	f.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	f.frequency = 0.02
	f.fractal_octaves = 4
	var img := f.get_seamless_image(256, 256)
	# Finer noise, so neighbouring pixels differ enough for smooth ripples.
	f.frequency = 0.05
	f.fractal_octaves = 3
	var bumps := f.get_seamless_image(256, 256)
	img.generate_mipmaps()
	_noise = ImageTexture.create_from_image(img)
	bumps.convert(Image.FORMAT_RGBA8)
	bumps.bump_map_to_normal_map(3.0)
	bumps.generate_mipmaps()
	_ripples = ImageTexture.create_from_image(bumps)
	_tiles = ImageTexture.create_from_image(Map.image)
	_cover = ImageTexture.create_from_image(Map.land)
	# Texel centres sit on the grid points, hence the half cell.
	_area = Vector4(Map.origin.x - Map.cell * 0.5, Map.origin.y - Map.cell * 0.5, Map.nx * Map.cell, Map.nz * Map.cell)


func _sky() -> void:
	_env = Environment.new()
	var sky := Sky.new()
	_sky_mat = _shader(SKY)
	sky.sky_material = _sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.tonemap_exposure = 1.35
	_env.tonemap_white = 1.6  # light colours roll off instead of being cut
	_env.fog_enabled = true
	_env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = 60.0
	_sun.shadow_bias = 0.06
	add_child(_sun)


## How little wind there is, from 0 to 1 for a mirror.
func still(k: float) -> void: _water.set_shader_parameter("calm", k)


## Autumn or not: in the mood of that name, and in the last weekends of the story.
func _turn() -> void:
	var fall := 0.0 if SNOW.has(now) or now in ["oudjaar", "lente"] else 1.0 if now == "herfst" else maxf(late, 0.0)
	RenderingServer.global_shader_parameter_set("fall", fall)
	RenderingServer.global_shader_parameter_set("bloom", 1.0 if now == "lente" or late < 0.0 else 0.0)
	herfst.visible = fall > 0.6 or now == "lente" or late < 0.0
	if not SNOW.has(now) and now != "oudjaar": plants.winter(fall if fall > 0.6 else 0.0)


## Sets the time of the day: see MOODS.
func mood(name: String) -> void:
	if name == now and not _between and (name != "oudjaar" or ijs.on == (late >= 1.0)):
		_turn()
		return
	_between = false
	now = name
	var m: Dictionary = MOODS[name]
	_sun.rotation_degrees = m.sun
	_sun.light_color = m.light
	# The sun does most of it and the sky the rest, so that a roof has a sunny side and a tree a shadow.
	_sun.light_energy = m.power * lerpf(1.08 if SNOW.has(name) else 1.42, 1.0, m.stars)
	_sun.light_specular = m.get("shine", 1.0)
	_env.ambient_light_color = m.ambient
	_env.ambient_light_energy = m.fill * lerpf(0.75, 1.0, m.stars)
	_env.ambient_light_sky_contribution = lerpf(0.6, 0.0, m.stars)
	_env.fog_light_color = m.fog
	_env.fog_density = m.thick
	for k in ["low", "middle", "high", "cloud", "glow"]:
		var c: Color = m[k]
		_sky_mat.set_shader_parameter(k, Vector3(c.r, c.g, c.b))
		_water.set_shader_parameter(k, Vector3(c.r, c.g, c.b))
		if k in ["low", "middle"]: _wake_mat.set_shader_parameter(k, Vector3(c.r, c.g, c.b))
	_sky_mat.set_shader_parameter("stars", m.stars)
	_sky_mat.set_shader_parameter("heaps", 0.12 if name == "mist" else 1.0)
	_water.set_shader_parameter("bank", Vector3(m.bank.r, m.bank.g, m.bank.b))
	_water.set_shader_parameter("dusk", 1.0 if name == "avond" else 0.0)
	RenderingServer.global_shader_parameter_set("low_sun", 1.0 if name == "avond" else 0.0)
	_water.set_shader_parameter("sun", _sun.basis.z.normalized())
	still(CALM.get(name, 0.0))
	for h in _house_mats: h.set_shader_parameter("lit", m.lit)
	night.set_dark({"nacht": 1.0, "oudjaar": 1.0, "avond": 0.6, "mist": 0.25, "winter": 0.45, "kerstnacht": 1.0, "storm": 0.55}.get(name, 0.0), name == "nacht")
	# In the story the year ends white.
	var white: float = SNOW.get(name, 1.0 if name == "oudjaar" and late >= 1.0 else 0.0)
	RenderingServer.global_shader_parameter_set("snow", white)
	plants.winter(white)
	_turn()
	if Person.cold != (white > 0.0):
		Person.cold = white > 0.0
		if is_inside_tree(): get_tree().call_group("mensen", "season")
	people.cold(white)
	winter.show_up(white > 0.0)
	ijs.show_up(white > 0.0)
	baan.show_up(white > 0.0)
	for p in plants.mats: p.set_shader_parameter("rink", Vector4(baan.mid.x, baan.mid.y, baan._d.x, baan._d.y) if baan.visible else Vector4.ZERO)
	# In winter the cows are in the shed.
	for n in get_children():
		if _cow_mat and n is MultiMeshInstance3D and n.material_override == _cow_mat: n.visible = white <= 0.0
	_stabled = white > 0.0
	RenderingServer.global_shader_parameter_set("wet", 1.0 if name == "storm" else 0.0)
	storm.show_up(name == "storm")
	jaar.show_up(name == "oudjaar")
	_flash(0.0)
	winter.dark(name == "kerstnacht")
	baan.dark(name == "kerstnacht")
	smoke.dark({"nacht": 1.0, "oudjaar": 1.0, "kerstnacht": 0.9, "avond": 0.35}.get(name, 0.0))
	lamp.visible = m.lamp > 0.0
	lamp.light_energy = m.lamp


## Another sky for every ride: other clouds, and more or less of them.
func new_sky(rng_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	_sky_mat.set_shader_parameter("own", Vector3(rng.randf(), rng.randf(), rng.randf_range(-0.035, 0.055)))


## A rainbow, always with the sun behind you. The sun stands too high for a real one: nobody minds.
func bow_way() -> Vector2: return -Vector2(_sun.basis.z.x, _sun.basis.z.z).normalized()


func rainbow(k: float) -> void:
	var to := bow_way()
	_sky_mat.set_shader_parameter("bow", k)
	_sky_mat.set_shader_parameter("bow_at", Vector3(to.x, -0.16, to.y).normalized())


## How hard it rains, 0 to 1.
func rain(k: float) -> void:
	RenderingServer.global_shader_parameter_set("wet", k)
	storm.thin(k)


## Somewhere on the way from one time of the day to the next. k: 0 the first, 1 the second.
func between(a: String, b: String, k: float) -> void:
	if now != (a if k < 0.5 else b): mood(a if k < 0.5 else b)
	_between = true
	var p: Dictionary = MOODS[a]
	var q: Dictionary = MOODS[b]
	_sun.rotation_degrees = p.sun.lerp(q.sun, k)
	_sun.light_color = p.light.lerp(q.light, k)
	_sun.light_energy = lerpf(p.power, q.power, k)
	_sun.light_specular = lerpf(p.get("shine", 1.0), q.get("shine", 1.0), k)
	_env.ambient_light_color = p.ambient.lerp(q.ambient, k)
	_env.ambient_light_energy = lerpf(p.fill, q.fill, k)
	_env.fog_light_color = p.fog.lerp(q.fog, k)
	_env.fog_density = lerpf(p.thick, q.thick, k)
	for n in ["low", "middle", "high", "cloud", "glow", "bank"]:
		var c: Color = p[n].lerp(q[n], k)
		var v := Vector3(c.r, c.g, c.b)
		if n != "bank": _sky_mat.set_shader_parameter(n, v)
		_water.set_shader_parameter(n, v)
		if n in ["low", "middle"]: _wake_mat.set_shader_parameter(n, v)
	_sky_mat.set_shader_parameter("stars", lerpf(p.stars, q.stars, k))
	_sky_mat.set_shader_parameter("heaps", lerpf(0.12 if a == "mist" else 1.0, 0.12 if b == "mist" else 1.0, k))
	_water.set_shader_parameter("dusk", k if b == "avond" else 0.0)
	RenderingServer.global_shader_parameter_set("low_sun", k if b == "avond" else 0.0)
	_water.set_shader_parameter("sun", _sun.basis.z.normalized())
	still(lerpf(CALM.get(a, 0.0), CALM.get(b, 0.0), k))
	for h in _house_mats: h.set_shader_parameter("lit", lerpf(p.lit, q.lit, k))
	if b == "avond":
		night.set_dark(0.6 * k, false)
		smoke.dark(0.35 * k)


## The leaves of the trees, for a tree somewhere else.
func leaf() -> Material:
	return _leaf_mats[0] if not _leaf_mats.is_empty() else null


## Lightning lights up land, sky and water.
func _flash(k: float) -> void:
	_env.ambient_light_energy = MOODS[now].fill + 0.55 * k
	_sky_mat.set_shader_parameter("flash", k)
	_water.set_shader_parameter("flash", k)


## Fireworks light up land and water. Not the sky: that would have to be mirrored anew every picture.
func glow(k: float) -> void:
	_env.ambient_light_energy = MOODS[now].fill + 0.5 * k
	_water.set_shader_parameter("flash", k * 0.5)


## 0 everything, 1 thinner reed and shorter shadows, 2 for old phones.
func detail(level: int) -> void:
	plants.detail(level)
	_sun.shadow_enabled = level < 2
	_sun.directional_shadow_max_distance = [60.0, 38.0, 38.0][level]
	get_viewport().msaa_3d = Viewport.MSAA_2X if level < 2 else Viewport.MSAA_DISABLED


## Whether the banks show in the water. It costs a copy of the picture, so it is the first thing a slower phone goes without.
func mirror(yes: bool) -> void:
	if mirrors == yes: return
	mirrors = yes
	_water.shader = mix_(_water_code(yes))
	# What you only see close by goes with it.
	for m in _close: m.set_shader_parameter("near_by", 1.0 if yes else 0.0)


var mirrors := false
var _close: Array[ShaderMaterial] = []
static func _water_code(yes: bool) -> String:
	return WATER.replace("//MIRROR_BODY", MIRROR).replace("//SHALLOW", SHALLOW).replace("//MIRROR ", "") if yes else WATER


## How much of the village has power: 0 nothing, 1 every lamp.
func lights(part: float) -> void:
	for h in _house_mats: h.set_shader_parameter("lit", MOODS[now].lit * part)
	night.power(part)
	winter.lights(part)


## Around Christmas the game shows itself in the snow.
static func december() -> bool:
	var d := Time.get_date_dict_from_system()
	return d.month == 12 and d.day >= 6 or d.month == 1 and d.day <= 6


## Square ring of cells around the centre. The hole is a bit too small, so rings overlap.
static func _ring(step: float, half: int, hole: int) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	var w := half * 2 + 1
	for j in w:
		for i in w:
			v.append(Vector3((i - half) * step, 0, (j - half) * step))
			n.append(Vector3.UP)
	for j in half * 2:
		for i in half * 2:
			if mini(i, j) >= half - hole and maxi(i, j) < half + hole:
				continue
			var a := j * w + i
			idx.append_array([a, a + 1, a + w, a + 1, a + w + 1, a + w])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func _land_and_water() -> void:
	var gm := _shader(GROUND)
	gm.set_shader_parameter("photo", Map.picture("ground.jpg"))
	_water = _shader(WATER)
	_water.render_priority = -100
	mirror(true)
	var land := [[1.0, 36, 0], [3.0, 36, 10], [9.0, 34, 10], [36.0, 34, 7]]
	var lake := [[2.5, 26, 0], [7.5, 24, 7], [60.0, 21, 2]]
	for i in land.size():
		_add_ring(_ring(land[i][0], land[i][1], land[i][2]), gm, land[i][0], -0.03 * i)
	for i in lake.size():
		_add_ring(_ring(lake[i][0], lake[i][1], lake[i][2]), _water, lake[i][0], -0.02 * i)
	var wake := add(self, _wake, _shader(WAKE), Vector3.ZERO)
	_wake_mat = wake.material_override
	wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wake.custom_aabb = AABB(Vector3(-3000, -5, -3000), Vector3(6000, 10, 6000))


func _add_ring(mesh: ArrayMesh, m: Material, step: float, y: float) -> void:
	var n := add(self, mesh, m, Vector3(0, y, 0))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.extra_cull_margin = 4.0
	_rings.append([n, step])


# --- Trees and village --------------------------------------------------------

## Where the willows are: from afar both kinds are the same shape, in one go, and only the colour differs.
var _pollard := {}


func _trees() -> void:
	var woods: Array = []
	var willows: Array = []
	# Real trees with their real height, found in the height map. Low and free-standing: pollard willow. Tall or in a wood: alder.
	Map.trees = Map.village.trees
	for q in Map.village.trees:
		var p := Vector2(q[0], q[1])
		var wood: bool = q[2] > 9.0 or Map.forest(p) > 0.4
		var s := clampf(q[2] / (6.6 if wood else 4.6), 0.75, 2.1)
		var wide := pow(s, 0.8)
		(woods if wood else willows).append(Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3(wide, s, wide)), Vector3(p.x, 0.3, p.y)))
	for file in ["willow", "alder"]:
		var list: Array = willows if file == "willow" else woods
		var meshes := _meshes(file)
		var painted := Image.new()
		painted.load_png_from_buffer(FileAccess.get_file_as_bytes("res://map/leaf_%s.bin" % file))
		painted.generate_mipmaps()
		var leaf := _shader(LEAF)
		leaf.set_shader_parameter("leaves", ImageTexture.create_from_image(painted))
		if file == "willow": leaf.set_shader_parameter("straight", 1.0)
		_leaf_mats.append(leaf)
		for mesh in meshes:
			for k in mesh.get_surface_count():
				if not mesh.surface_get_material(k).albedo_texture:
					mesh.surface_set_material(k, leaf)
		_scatter(meshes, null, list, 56.0, 0.0, TREES, true)
	# Far away a picture of the same trees is enough, turned towards you, see BOARD.
	for t in willows: _pollard[Vector2(t.origin.x, t.origin.z)] = true
	var seen := Image.new()
	seen.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://map/ver_bomen.bin"))
	seen.generate_mipmaps()
	var board := _shader(BOARD)
	board.set_shader_parameter("trees", ImageTexture.create_from_image(seen))
	var quad := QuadMesh.new()
	_scatter([quad], board, willows + woods, 336.0, 0.0, 690.0, false, 56.0)
	_pollard.clear()


# --- Things ------------------------------------------------------------------

## VILLAGE knows every material there is. Whoever uses it takes only his own along: a phone has to work out the whole of it
## before the first cow can be drawn, and that was a hitch of its own for each kind of thing. See tests/verf.gd.
const HOUSE := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 17, 20]
const GARDEN := [6, 7, 9, 10, 16, 20, 21, 22]
const AFLOAT := [7, 21, 23, 24]
const COW := [18, 19]
static func only(code: String, kinds: Array) -> String:
	var out := PackedStringArray()
	var drop := false
	for line in code.split("\n"):
		var ends := line.begins_with("\t}")
		if ends: drop = false
		if not drop: out.append(line)
		var at := line.find("if (kind == ")
		if at > 0 and line.ends_with(") {") and (ends or line.begins_with("\tif (kind == 1) {")):
			drop = not line.substr(at + 12).to_int() in kinds
	return "\n".join(out)


## Houses, bridges, jetties and paths come ready-made from mapdata/village.py, in blocks of 90 m.
func _village() -> void:
	var j := Map.village
	var raw := Map.unpack(Map.file("village.bin"), int(j.size))
	var m := _shader(only(VILLAGE, HOUSE))
	_house_mats.append(m)
	var green := _shader(only(VILLAGE, GARDEN))
	_house_mats.append(green)
	var loose := {}
	var at := 0
	for h in j.meshes:
		var mesh := Map.mesh(raw, at, h)
		at += int(h[3]) * 48 + int(h[4]) * 4
		if h[0] == "big" or h[0] == "small":
			var node := add(self, mesh, m, Vector3(h[1], 0, h[2]))
			if h[0] == "small":
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.visibility_range_end = 520.0 if h[0] == "big" else 170.0
		else:
			loose[h[0]] = mesh
	var bank: Array = j.bank.map(func(b): return Transform3D(Basis(Vector3.UP, b[2]).scaled_local(Vector3(b[3] * 1.04, 1, 1)), Vector3(b[0], 0, b[1])))
	_scatter([loose.bank], green, bank, 42.0, 0.0, 105.0, false, 0.0, true)
	_far_off(loose.bank_far, green, bank, 42.0, 105.0, 400.0, 210.0)
	# Boats at the bank ride the ripples, and only some of the reed cutters' punts are loaded.
	var afloat := _shader(only(VILLAGE, AFLOAT).replace("	if (gone > 0.0", """	float whose = fract(sin(dot(own, vec2(12.99, 78.23))) * 437.5);
	if (kind == 21 && whose < 0.55) VERTEX = vec3(0.0);
	VERTEX.y += 0.018 * sin(TIME * 1.3 + own.x) + VERTEX.x * 0.030 * sin(TIME * 1.7 + own.y) + VERTEX.z * 0.006 * sin(TIME * 1.1 + own.x);
	if (gone > 0.0"""))
	_house_mats.append(afloat)
	for k in 3:
		var boats: Array = j.moored.filter(func(b): return int(b[3]) == k).map(func(b): return Transform3D(Basis(Vector3.UP, b[2]), Vector3(b[0], 0, b[1])))
		_scatter([_fine()["moored%d" % k]], afloat, boats, 84.0, 0.0, 260.0, true)
	loose.laundry = _fine().laundry
	_gardens(j.green, loose, green)
	yard = {"paint": green, "laundry": loose.get("laundry"), "trampoline": loose.get("trampoline"), "terrace": loose.get("terrace")}
	add_child(Camping.make(j.get("chalets", []), j.get("parks", [])))
	herfst = Herfst.new()
	add_child(herfst)
	herfst.setup(self)
	winter = Winter.new()
	add_child(winter)
	night = Night.new()
	add_child(night)
	night.setup(j.lamps)
	winter.doors = j.wreaths
	smoke = Smoke.make(j.smoke)
	add_child(smoke)
	people = People.new()
	add_child(people)
	people.setup(j, loose)
	bridges = Bridges.new()
	add_child(bridges)
	bridges.setup(j.get("draws", []), loose, m)
	bridges.shoulders(m)
	# Only needed while building.
	for k in ["bank", "edges", "nodes", "meshes", "blocks", "trees", "green", "chalets", "parks"]:
		j.erase(k)


## The meshes of what stands in gardens, for whoever wants to put some down.
var yard := {}


## Where the cows stand. They step aside for a boat in their meadow, with a little hop: the shader moves them.
var cows := PackedVector2Array()
var _cow_mat: ShaderMaterial
## Where people sit round a fire: the cows keep further away from it than from a boat.
var camp := Vector2.INF
const ASIDE := "
	vec2 off = MODEL_MATRIX[3].xz - me;
	float l = max(length(off), 0.05);
	if (l < 16.0) {
		float go = (mix(sqrt(l * l + wide), l, smoothstep(5.0, 16.0, l)) - l);
		vec3 to = vec3(off.x / l * go, 0.16 * abs(sin(l * 2.3)) * (1.0 - smoothstep(5.0, 9.0, l)), off.y / l * go);
		VERTEX += inverse(mat3(MODEL_MATRIX)) * to;
	}
	// Tails swish, heads go slowly from side to side.
	float mind = TIME * 0.7 + dot(own, vec2(0.7, 1.3));
	if (rest.z > 1.02) VERTEX.x += (1.32 - min(rest.y, 1.32)) * 0.30 * sin(mind * 3.1) * smoothstep(0.1, 0.7, sin(mind));
	if (rest.z < -0.55) VERTEX.x += (rest.z + 0.55) * 0.16 * sin(mind * 0.8);
	place ="


## Finer plants and animals than the ones in the village file, from mapdata/tuin.py. The same on every map.
static var _finer := {}
static func _fine() -> Dictionary:
	if _finer.is_empty():
		var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://figures/garden.json"))
		var raw := Map.unpack(FileAccess.get_file_as_bytes("res://figures/garden.bin"), int(j.size))
		var at := 0
		for h in j.meshes:
			_finer[h[0]] = Map.mesh(raw, at, h)
			at += int(h[3]) * 48 + int(h[4]) * 4
	return _finer


## An apple tree in spring: the apples are gone, and the crown is mostly blossom.
const APPLE := "
	{
		// No apples in winter, and none among the blossom either.
		if ((snow > 0.5 || bloom > 0.5) && paint.r > paint.g * 1.9) VERTEX = vec3(0.0, 1.0, 0.0);
		// Light comes through the outer leaves; the crown is only dark underneath and inside.
		float green = step(paint.r * 1.08, paint.g);
		float out_ = smoothstep(0.35, 1.25, length(VERTEX.xz) + 0.55 * max(VERTEX.y - 2.0, 0.0));
		float up_ = smoothstep(1.3, 3.0, VERTEX.y);
		float own_ = 0.80 + 0.45 * fract(sin(dot(floor(VERTEX * 8.0), vec3(21.7, 63.1, 9.3))) * 351.7);
		paint = mix(paint, paint * vec3(1.45, 1.15, 0.85) * (UV.x < -2.0 ? 0.95 + 0.75 * up_ * out_ : 1.55 + 1.25 * up_) * own_, green);
		if (fall > 0.0) {
			// Autumn: every tree on its way to yellow or rust, some leaves later than others.
			float late_ = fract(sin(dot(floor(VERTEX * 7.0), vec3(17.1, 41.7, 29.3))) * 213.7);
			float which = fract(sin(dot(own, vec2(12.99, 78.23))) * 437.5);
			vec3 leaf_ = dot(paint, vec3(0.35, 0.55, 0.10)) * mix(vec3(2.5, 1.35, 0.16), vec3(2.5, 0.80, 0.14), smoothstep(0.35, 0.65, which + 0.35 * (late_ - 0.5)));
			paint = mix(paint, leaf_, fall * green * (0.62 + 0.38 * late_));
		}
		if (snow > 0.0) {
			// Winter: no leaves and no apples, but twigs under snow.
			float leafy = max(green, step(paint.g * 1.9, paint.r));
			float lies = clamp(0.25 + 0.75 * up_ * own_ + 0.35 * max(NORMAL.y, 0.0), 0.0, 1.0);
			paint = mix(paint, mix(vec3(0.085, 0.066, 0.052), vec3(0.62, 0.67, 0.76), lies), snow * leafy * step(1.0, VERTEX.y));
		}
	}
	if (bloom > 0.0) {
		vec3 petals = mix(vec3(0.95, 0.90, 0.88), vec3(0.95, 0.66, 0.74), fract(sin(dot(floor(VERTEX * 9.0), vec3(12.99, 78.23, 37.7))) * 437.5));
		float fruit = step(paint.g * 1.9, paint.r);
		float leaf = step(paint.r * 1.08, paint.g);
		paint = mix(paint, petals * petals * 0.9, bloom * max(fruit, leaf * (0.55 + 0.4 * fract(sin(dot(floor(VERTEX * 6.0), vec3(39.3, 11.1, 71.7))) * 213.1))));
	}
"
## Then the crown is specks of blossom, as on the trees further off (FAR), and not single leaves.
const BLOSSOM := "if (bloom > 0.0 && UV.x > -2.0) {
			vec3 k = abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
			vec2 q = k.y > max(k.x, k.z) ? place.xz : (k.x > k.z ? place.zy : place.xy);
			float speck = texture(noise, q * 1.9).r * 0.5 + texture(noise, q * 0.9 + 0.4).r * 0.5;
			c = mix(c, mix(paint, vec3(0.80, 0.62, 0.64), 0.45) * mix(vec3(0.50, 0.52, 0.40), vec3(1.10), smoothstep(0.38, 0.55, speck)), bloom);
		}"
var _apple_mat: ShaderMaterial

## Gardens, hedges, cows and stacks of reed: small models, only drawn close by.
func _gardens(green: Dictionary, loose: Dictionary, m: Material) -> void:
	var far := {"hedge": 190.0, "low": 70.0, "picket": 40.0, "apple": 130.0, "cow0": 170.0, "cow1": 170.0, "bale": 200.0, "stack": 200.0, "terrace": 120.0, "flagpole": 200.0, "trampoline": 120.0}
	for kind in green:
		var list: Array = green[kind].map(func(g):
			var p := Vector2(g[0], g[1])
			var y := 0.37 if Map._sample(p, 3) < 30.0 else Map.ground(p)
			return Transform3D(Basis(Vector3.UP, g[2]).scaled(Vector3.ONE * g[3]), Vector3(p.x, y - 0.02, p.y)))
		if kind.begins_with("cow"):
			if _cow_mat == null: _cow_mat = _shader(only(VILLAGE, COW).replace("void vertex()", "uniform vec2 me = vec2(99999.0);\nuniform float wide = 13.0;\nvoid vertex()").replace("\tplace =", ASIDE))
			for x in list: cows.append(Vector2(x.origin.x, x.origin.z))
		var mat: Material = _cow_mat if kind.begins_with("cow") else m
		if kind == "apple":
			if _apple_mat == null: _apple_mat = _shader(only(VILLAGE, []).replace("void vertex()", "global uniform float bloom;\nvoid vertex()").replace("\tpaint = pow(COLOR.rgb, vec3(2.2));", "\tpaint = pow(COLOR.rgb, vec3(2.2));" + APPLE).replace("//BLOSSOM", BLOSSOM).replace("float close = near_by", "float close = (1.0 - bloom) * near_by"))
			if _apple_mat not in _house_mats: _house_mats.append(_apple_mat)
			mat = _apple_mat
		var fine := _fine()
		if not fine.has(kind):
			_scatter([loose[kind]], mat, list, 56.0, 0.0, far.get(kind, 50.0), kind in ["terrace"])
		elif kind.begins_with("cow"):
			# One meadow in four has sheep.
			var flock := list.filter(func(x): return _sheep(x.origin))
			_scatter([fine[kind]], mat, list.filter(func(x): return not _sheep(x.origin)), 56.0, 0.0, 170.0)
			_scatter([fine["sheep" + kind[3]]], mat, flock, 56.0, 0.0, 120.0)
			# And a lamb next to every other one.
			_scatter([fine.lamb], mat, flock.filter(func(x): return int(absf(x.origin.x) * 10.0) % 2 == 0).map(func(x): return x.translated_local(Vector3(0.9, 0, 0.5)).rotated_local(Vector3.UP, 0.7)), 56.0, 0.0, 80.0)
		elif kind == "apple":
			# The crown is made of twigs like the big trees, and light enough to keep the same tree all the way.
			_scatter([fine.apple], mat, list, 56.0, 0.0, far.apple, true)
			_scatter([fine.crown], _orchard(), list, 56.0, 0.0, far.apple, true)
		elif kind in ["hedge", "low"]:
			# Loose leaves only where you can see them.
			_scatter([fine[kind]], mat, list, 28.0, 0.0, 44.0, kind == "hedge", 0.0, true)
			_far_off(loose[kind], mat, list, 28.0, 44.0, far[kind])      # no shadow: that fades out at this distance, and it was a quarter of all shadow work
		else:
			_scatter([fine[kind]], m, list, 56.0, 0.0, far.get(kind, 50.0), false, 0.0, kind == "picket")
		if kind == "picket":
			_far_off(loose.picket_far, m, list, 56.0, 40.0, 130.0)


## The leaves of the apple tree: those of the alder, but its crown is lower and rounder.
var _shrub: ShaderMaterial
## The same leaves for a bush that sails along: its colour does not hang on the place where it is.
func shrub() -> ShaderMaterial:
	if _shrub == null and _leaf_mats.size() > 1: _shrub = _orchard("vec3(41.0, 0.0, 7.0)")
	return _shrub


func _orchard(root := "MODEL_MATRIX[3].xyz") -> ShaderMaterial:
	var leaf := _shader(LEAF.replace("root = MODEL_MATRIX[3].xyz", "root = " + root).replace("straight > 0.5 ? 3.0 : 3.4", "1.75").replace("smoothstep(0.7, 2.7, length(out_", "smoothstep(0.35, 1.45, length(out_").replace("off < 0.030 *", "off < 0.016 *").replace("0.115 * (1.1", "0.070 * (1.1"))
	leaf.set_shader_parameter("leaves", _leaf_mats[1].get_shader_parameter("leaves"))
	_leaf_mats.append(leaf)
	return leaf


static func _sheep(p: Vector3) -> bool: return posmod(floori(p.x / 140.0) * 7 + floori(p.z / 140.0) * 3, 4) == 1


## How many cows have to step aside here.
var _stabled := false
func cows_near(p: Vector2, far := 5.0) -> int:
	var n := 0
	if _stabled: return 0
	for c in cows: if c.distance_squared_to(p) < far * far: n += 1
	return n


## Leaves out everything in a node that is further away than this.
static func _until(n: Node, far: float) -> void:
	for g in n.find_children("*", "GeometryInstance3D", true, false):
		# What has a shorter reach of its own, like the letters on a sign, keeps it.
		g.visibility_range_end = far if g.visibility_range_end <= 0.0 else minf(g.visibility_range_end, far)


func _obstacles() -> void:
	var drum := material(Color(0.12, 0.33, 0.58))
	for i in Map.ramps.size():
		var r: Dictionary = Map.ramps[i]
		if r.has("cut"):
			_until(ramp(r, 1), 240.0)
			_sign(r)
			continue
		if i % 5 > 0:
			r.look = WRECKS[(i + i / 5) % 4]
			_until(wreck(r), 240.0)
			continue
		r.look = "romp"
		var n := Node3D.new()
		n.position = Vector3(r.p.x, 0, r.p.y)
		n.rotation.y = atan2(-r.d.x, -r.d.y)
		add_child(n)
		# Upside down, bow in the water and stern on two drums: that is the ramp.
		var tilt := Node3D.new()
		tilt.position.y = Map.RAMP.h * 0.5 - 0.22
		tilt.rotation.x = atan2(Map.RAMP.h, Map.RAMP.l)
		n.add_child(tilt)
		var hull: Node3D = load("res://models/hull.glb").instantiate()
		hull.rotation.x = PI
		hull.scale = Vector3(1.55, 1.4, 1.42)
		tilt.add_child(hull)
		for x in [-0.75, 0.75]:
			add(n, cyl(0.34, 1.0), drum, Vector3(x, 0.35, -2.1))
		_until(n, 240.0)
	for r in Map.crooked: _until(_willow(r), 220.0)
	for l in Map.logs:
		var n: Node3D = load("res://models/log.glb").instantiate()
		n.position = Vector3(l[0], 0, l[1])
		n.rotation.y = l[2]
		n.scale.x = l[3] * 2.0 / 16.5
		add_child(n)
		_until(n, 240.0)


## What lies about in this water that you can sail up: a hay wagon, a billboard of Rinus, a jetty, a ramp of the wakeboard club.
## Models without a picture get their grain here, by their colour: straw on what is yellow like hay, grain along brown planks,
## and wear on paint.
const RAW := "
shader_type spatial;
varying vec3 at;
varying vec3 side_;
varying float shone;
// 1: the colours are as on the screen, not as light
uniform float screen = 0.0;
global uniform float snow;
" + Lamp.BEAM + "
void vertex() {
	at = VERTEX;
	side_ = NORMAL;
	shone = beam_on((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
}
" + GRAIN + "
void fragment() {
	float dull;
	vec3 c = grain_of(mix(COLOR.rgb, pow(COLOR.rgb, vec3(2.2)), screen), at, side_, dull);
	if (snow > 0.0) {
		// A veil that is thin in some places and thick in others, not white patches on bare wood.
		float fine = texture(noise, at.xz * vec2(1.7, 3.4)).r;
		float thick = texture(noise, at.xz * 0.13).r * 0.5 + texture(noise, at.xz * vec2(0.45, 1.3) + 0.3).r * 0.35 + fine * 0.15;
		float lies = snow * smoothstep(0.55, 0.85, side_.y) * (0.30 + 0.62 * smoothstep(0.32, 0.60, thick));
		c = mix(mix(c, vec3(dot(c, vec3(0.35, 0.55, 0.10))), 0.55 * lies), vec3(0.58, 0.63, 0.72) * (0.78 + 0.40 * fine), lies);
		dull = max(dull, lies);
	}
	ALBEDO = c;
	EMISSION = c * LAMP * shone * 1.6;
	ROUGHNESS = mix(0.62, 1.0, dull);
	SPECULAR = mix(0.4, 0.1, dull);
}
"
const GRAIN := "
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
vec3 grain_of(vec3 c, vec3 p, vec3 side, out float dull) {
	vec3 k = abs(side);
	// Along the length first.
	vec2 q = k.y > max(k.x, k.z) ? p.zx : (k.x > k.z ? p.zy : p.xy);
	float big = texture(noise, q * 0.35).r;
	float top = max(c.r, 0.001);
	float hay = step(0.24, c.b / top) * step(c.b / top, 0.41) * step(0.66, c.g / top) * step(0.12, c.r);
	float wood = (1.0 - hay) * step(0.41, c.b / top) * step(c.b / top, 0.70) * step(0.60, c.g / top) * step(c.g / top, 0.92);
	// Warm brown planks: redder, but never as bright as orange paint.
	wood = max(wood, (1.0 - hay) * step(0.40, c.g / top) * step(c.g / top, 0.80) * step(0.10, c.b / top) * step(c.b / top, 0.41) * step(c.r, 0.42));
	vec2 lean = vec2(q.x + 0.35 * q.y, q.y - 0.25 * q.x);
	float straw = texture(noise, q * vec2(0.8, 6.0) + 0.05 * big).r * 0.68 + texture(noise, lean.yx * vec2(1.1, 5.0) + 0.4).r * 0.32;
	// A round post that stands up: it bends sideways and not upwards. There the grain climbs along it.
	vec3 bend = fwidth(side);
	float post = step(0.0004, bend.x + bend.z) * step(bend.y * 2.5, bend.x + bend.z) * step(k.y, 0.35);
	float grain = texture(noise, mix(q * vec2(0.25, 3.4) + floor(p.x * 2.94) * 0.37, vec2(p.y * 0.30, atan(side.x, side.z) * 0.62), post)).r;
	c *= mix(0.84 + 0.32 * big, 1.0, hay);
	c = mix(c, c * vec3(0.84, 0.82, 0.86) * (0.42 + 1.10 * smoothstep(0.28, 0.72, straw)), hay);
	c = mix(c, c * (0.55 + 0.90 * mix(grain, smoothstep(0.22, 0.78, grain), post)), wood);
	dull = max(hay, wood);
	return c;
}
"
static var raw: ShaderMaterial


## Gives a model without pictures its grain.
static func rough(n: Node) -> void:
	for m in n.find_children("*", "MeshInstance3D", true, false):
		for s in m.mesh.get_surface_count():
			var was: Material = m.mesh.surface_get_material(s)
			if raw and was and was.resource_name == "flat" and not m.material_override: m.set_surface_override_material(s, raw)


const WRECKS := ["steiger", "bord", "hooi", "wake"]
func wreck(r: Dictionary) -> Node3D:
	var n: Node3D = load("res://models/schans_%s.glb" % r.look).instantiate()
	n.position = Vector3(r.p.x, 0, r.p.y)
	n.rotation.y = atan2(-r.d.x, -r.d.y)
	add_child(n)
	rough(n)
	return n


## Other things to jump from. kind: 1 planks on oil drums, 2 a jetty that has sunk at one end, 3 the pontoon of the police.
func ramp(r: Dictionary, kind: int) -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(r.p.x, 0, r.p.y)
	n.rotation.y = atan2(-r.d.x, -r.d.y)
	add_child(n)
	var tilt := Node3D.new()
	tilt.position.y = Map.RAMP.h * 0.5 - 0.10
	tilt.rotation.x = atan2(Map.RAMP.h, Map.RAMP.l)
	n.add_child(tilt)
	var wood := [material(Color(0.54, 0.47, 0.37)), material(Color(0.62, 0.55, 0.44)), material(Color(0.45, 0.38, 0.30))]
	var long: float = Vector2(Map.RAMP.h, Map.RAMP.l).length()
	if kind == 3:
		var stripe := [material(Color(0.90, 0.14, 0.10), 0.2), material(Color(0.95, 0.94, 0.90), 0.2)]
		for k in 8: add(tilt, box(Map.RAMP.w, 0.10, long / 8.0), stripe[k % 2], Vector3(0, 0, long * (0.5 - (k + 0.5) / 8.0)))
		for x in [-1.1, 1.1]: add(n, box(0.7, 0.8, 4.6), material(Color(0.12, 0.22, 0.52)), Vector3(x, 0.10, -0.6))
	else:
		var many := 15 if kind == 1 else 19
		for k in many:
			var plank := add(tilt, box(Map.RAMP.w * (1.0 + 0.10 * sin(k * 5.1)), 0.07, long / many * 0.86), wood[(k * 7) % 3], Vector3(0.06 * sin(k * 3.7), 0.02 * sin(k * 2.3), long * (0.5 - (k + 0.5) / many)))
			plank.rotation.y = 0.05 * sin(k * 4.3)
		for x in [-1.1, 1.1]: add(tilt, box(0.14, 0.18, long), wood[2], Vector3(x, -0.11, 0))
		if kind == 1:
			for z in [-2.3, -0.9]:
				for x in [-0.8, 0.8]: add(n, cyl(0.36, 1.05), material([Color(0.12, 0.33, 0.58), Color(0.70, 0.30, 0.10)][int(x > 0.0)]), Vector3(x, 0.30 if z < -2.0 else 0.02, z), Vector3(0, 0, PI * 0.5))
			for x in [-1.1, 1.1]: add(n, box(0.14, 1.5, 0.14), wood[2], Vector3(x, 0.85, -2.3))
		else:
			for z in [-2.8, -1.0, 0.8]:
				for x in [-1.25, 1.25]: add(n, cyl(0.12, 3.6), wood[2], Vector3(x, 0.55 - 0.18 * z * 0.5, z), Vector3(0.05 * x, 0, 0.06 * z))
	melt(n)
	return n


## A willow that fell half over and went on growing: roots on the bank, a worn back you can sail up, shoots straight up on the land side.
var _willows := {}
func _willow(r: Dictionary) -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(r.p.x, 0, r.p.y)
	n.rotation.y = atan2(-r.d.x, -r.d.y)
	add_child(n)
	if _willows.has(r.side):
		for m in _willows[r.side].get_children(): n.add_child(m.duplicate())
		return n
	var bark := material(Color(0.34, 0.27, 0.19))
	var worn := material(Color.WHITE)
	worn.vertex_color_use_as_albedo = true
	bark.albedo_color = Color(0.80, 0.76, 0.70)
	for m in [bark, worn]: m.albedo_texture = load("res://models/stam_bark.jpg")
	bark.uv1_scale = Vector3(3.0, 1.0, 1.0)
	var shoots := []
	# Local x to the bank: in the data the side counts along (-d.y, d.x), and that is +x here.
	var land: float = r.side
	var half: float = Map.CROOKED.l * 0.5
	add(n, _back(half), worn, Vector3.ZERO)
	for k in 5: add(n, cyl(0.16, 2.0, 0.04), bark, Vector3(land * (0.5 + 0.3 * k), 0.15, half - 0.3 + 0.15 * sin(k * 3.0)), Vector3(0.5 * sin(k * 2.1), 0, land * (1.1 + 0.12 * k)))
	for k in 7:
		var z := -half * 0.8 + k * half * 0.25
		var high := 1.9 + 0.8 * sin(k * 2.3)
		var y0: float = Map.CROOKED.h * (1.0 - pow(absf(z) / half, 1.2)) - 0.5
		add(n, cyl(0.09, high, 0.04), bark, Vector3(land * 0.75, y0 + high * 0.5, z), Vector3(0, 0, -land * 0.22))
		shoots.append([Vector3(land * (0.75 - 0.11 * high), y0, z), Vector3(land * 0.22, 0.98, 0), high])
	melt(n)
	add(n, _tufts(shoots), leaf(), Vector3.ZERO)
	_willows[land] = n
	return n


## The trunk itself, in one piece: round below, worn flat and pale on top where the boats go.
func _back(half: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 22
	var seg := 12
	for i in rings + 1:
		var z := lerpf(-half - 0.5, half + 0.5, float(i) / rings)
		var y: float = Map.CROOKED.h * (1.0 - pow(absf(z) / half, 1.2))
		var thick := 0.66 + 0.07 * sin(i * 1.3) - 0.16 * smoothstep(0.6, 1.0, absf(z) / half)
		for k in seg + 1:
			var a := TAU * k / seg
			var up := cos(a)
			var x := sin(a) * thick * (1.0 + 0.05 * sin(k * 2.6 + i * 0.7))
			# The top lies exactly where the boat slides.
			var v := Vector3(x + 0.10 * sin(i * 0.9), y + 0.02 - thick * 0.75 * (1.0 - minf(up, 0.72) / 0.72), z)
			var top := smoothstep(0.55, 0.85, up)
			st.set_color(Color(0.80, 0.75, 0.68).lerp(Color(1.0, 0.92, 0.80), top))
			st.set_uv(Vector2(3.0 * k / seg, z * 0.45))
			st.add_vertex(v)
	for i in rings:
		for k in seg:
			var q := i * (seg + 1) + k
			for w in [q, q + 1, q + seg + 1, q + 1, q + seg + 2, q + seg + 1]: st.add_index(w)
	st.generate_normals()
	st.index()
	return st.commit()


## Leaves on young shoots, the same painted ones as on the willows. shoots: [foot, direction, length].
func _tufts(shoots: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for q in shoots:
		for i in 40:
			var u := lerpf(0.30, 1.10, i / 39.0)
			var turn := i * 2.4
			var side := Vector3(cos(turn), 0, sin(turn))
			var at: Vector3 = q[0] + q[1] * q[2] * u + side * rng.randf_range(0.02, 0.16)
			var to := (side * rng.randf_range(0.7, 1.1) + Vector3(0, rng.randf_range(0.0, 0.9), 0)).normalized() * rng.randf_range(0.55, 0.85)
			var wide := to.cross(Vector3.UP).normalized() * rng.randf_range(0.17, 0.24)
			var col := 0.5 * float(rng.randi() % 2)
			var norm := (side + Vector3(0, 0.9, 0)).normalized()
			var c := [[at - wide, Vector2(col + 0.004, 1)], [at + wide, Vector2(col + 0.496, 1)], [at + wide + to, Vector2(col + 0.496, 0)], [at - wide + to, Vector2(col + 0.004, 0)]]
			for k in [0, 1, 2, 0, 2, 3]:
				st.set_normal(norm)
				st.set_uv(c[k][1])
				st.add_vertex(c[k][0])
	st.index()
	return st.commit()


## An arrow board by a short cut.
func _sign(r: Dictionary) -> void:
	var side := Vector2(-r.d.y, r.d.x)
	var p: Vector2 = r.p + side * 2.5 + r.d * 1.5
	var n := Node3D.new()
	n.position = Vector3(p.x, 0, p.y)
	n.rotation.y = atan2(-r.d.x, -r.d.y)
	add_child(n)
	add(n, cyl(0.07, 3.6), material(Color(0.36, 0.27, 0.19)), Vector3(0, 1.0, 0))
	add(n, box(1.9, 0.62, 0.06), material(Color(1.0, 0.72, 0.12), 0.25), Vector3(0, 2.7, 0.05), Vector3(0, 0, 0.05))
	var word := Label3D.new()
	word.text = "BINNENDOOR"
	word.font_size = 56
	word.outline_size = 0
	word.pixel_size = 0.0050
	word.modulate = Color(0.12, 0.09, 0.05)
	word.position = Vector3(0, 2.7, 0.10)
	word.rotation.z = 0.05
	n.add_child(word)
	_until(n, 200.0)


func _trunks() -> void:
	var models := [load("res://models/stam.glb"), load("res://models/stam_schuin.glb")]
	for l in Map.trunks:
		var n: Node3D = models[int(l[4])].instantiate()
		n.position = Vector3(l[0], 0, l[1])
		n.rotation.y = l[2]
		n.scale.x = l[3] / 5.0
		add_child(n)
		_until(n, 190.0)


func _gates() -> void:
	for i in 2: _posts.append(_goal())
	track(0, 0)
	_buoys = Node3D.new()
	add_child(_buoys)
	var orange := material(Color(1.0, 0.42, 0.06), 0.35)
	var ball := SphereMesh.new()
	ball.radius = 0.6
	ball.height = 1.2
	for side in 2:
		var n := Node3D.new()
		_buoys.add_child(n)
		add(n, ball, orange, Vector3(0, 0.3, 0))
		add(n, cyl(0.05, 3.0), material(Color(0.95, 0.95, 0.92)), Vector3(0, 2.0, 0))
		add(n, box(0.9, 0.55, 0.03), orange, Vector3(0.45, 3.2, 0))
		melt(n)


## Puts the rows of poles at the start and the finish of a race.
func track(from: int, to: int) -> void:
	for k in 2:
		var g: Dictionary = Map.marks()[[from, to][k] % Map.marks().size()]
		var post: Node3D = _posts[k]
		post.visible = k == 0 or from != to
		post.position = Vector3(g.p.x, 0, g.p.y)
		post.rotation.y = atan2(-g.d.x, -g.d.y)
		post.get_child(0).position.x = -g.half
		post.get_child(1).position.x = g.half


func _goal() -> Node3D:
	var pole := material(Color(0.36, 0.27, 0.19))
	var tip := material(Color(0.95, 0.35, 0.12), 0.3)
	var goal := Node3D.new()
	add_child(goal)
	for side in [-1.0, 1.0]:
		var row := Node3D.new()
		goal.add_child(row)
		for k in 6:
			var at := Vector3(side * k * 0.22, 0.9, -k * 1.5)
			var rot := Vector3(0.05 * sin(k * 3.0), 0, -side * 0.06 + 0.05 * sin(k * 7.0))
			add(row, cyl(0.085, 3.6, 0.06), pole, at, rot)
			add(row, cyl(0.10, 0.3), tip, at + Vector3(side * 0.08, 1.55, 0), rot)
			if k > 0:
				add(row, box(0.025, 0.025, 1.5), pole, at + Vector3(-side * 0.1, 0.1, 0.75))
		melt(row)
	_until(goal, 200.0)
	return goal
