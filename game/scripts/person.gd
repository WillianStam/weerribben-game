extends MeshInstance3D
## A figure with joints. Say where hips, hands and feet are; elbows, knees and the rest follow from that.
## The parts come from figures/make_person.py. Facing -z, feet at 0, metres.

enum { HIPS, CHEST, HEAD, UL, FL, HL, UR, FR, HR, TL, SL, OL, TR, SR, OR, TAIL }
const UPPER := 0.28
const LOWER := 0.33   # to the middle of the fist
const THIGH := 0.43
const SHIN := 0.42
const CODE := "
shader_type spatial;
render_mode cull_disabled;
global uniform float low_sun;
uniform vec4 bones[48];
uniform vec3 paint[10];
uniform float plaid = 0.0;
uniform int print = 0;
varying vec3 rest;
varying flat int slot;
void vertex() {
	rest = VERTEX;
	slot = int(UV.x + 0.5);
	// No shirt on: the chest is skin.
	if (slot == 1 && distance(paint[0], paint[1]) < 0.002) slot = 0;
	int a = int(UV.y + 0.5) * 3;
	int b = int(UV2.x + 0.5) * 3;
	vec4 r0 = mix(bones[a], bones[b], UV2.y);
	vec4 r1 = mix(bones[a + 1], bones[b + 1], UV2.y);
	vec4 r2 = mix(bones[a + 2], bones[b + 2], UV2.y);
	vec4 p = vec4(VERTEX, 1.0);
	VERTEX = vec3(dot(r0, p), dot(r1, p), dot(r2, p));
	NORMAL = normalize(vec3(dot(r0.xyz, NORMAL), dot(r1.xyz, NORMAL), dot(r2.xyz, NORMAL)));
}
void fragment() {
	vec3 c = paint[slot];
	if (slot == 1 && plaid > 0.5) {
		vec2 q = vec2(rest.x + rest.z, rest.y) * 13.0;
		vec2 band = step(0.5, fract(q));
		vec2 thin = step(0.92, fract(q + 0.30));
		c *= 1.0 - 0.42 * band.x - 0.36 * band.y;
		c = mix(c, vec3(0.62, 0.52, 0.30), 0.55 * max(thin.x, thin.y));
	} else if (slot == 2) {
		// Seams down the sides, creases at the hips and the knees.
		c *= 1.0 - 0.16 * smoothstep(0.010, 0.004, abs(rest.z)) * step(rest.y, 0.98);
		float knee = exp(-pow((rest.y - 0.50) * 9.0, 2.0)) + exp(-pow((rest.y - 0.86) * 9.0, 2.0));
		c *= 1.0 - 0.10 * knee * (0.5 + 0.5 * sin(rest.y * 120.0 + sin(rest.x * 38.0) * 2.0));
	}
	if (slot == 1 && rest.y < 1.5) {
		// Collar, hem and the folds of a loose shirt.
		c *= 1.0 - 0.22 * smoothstep(1.452, 1.458, rest.y);
		float loose = smoothstep(1.24, 1.02, rest.y) * step(abs(rest.x), 0.21);
		c *= 1.0 - 0.11 * loose * (0.5 + 0.5 * sin(rest.y * 74.0 + sin(rest.x * 21.0 + rest.z * 9.0) * 2.4));
	} else if (slot == 0 && rest.y > 1.5) {
		// Lips, a blush on the cheeks and the nose, shade under the chin.
		float lip = smoothstep(0.0105, 0.0070, abs(rest.y - 1.5855 - rest.x * rest.x * 5.0)) * step(abs(rest.x), 0.036) * step(rest.z, -0.1135);
		c = mix(c, c * vec3(0.86, 0.50, 0.50), lip);
		float red = exp(-dot(vec2(abs(rest.x) - 0.066, rest.y - 1.622), vec2(abs(rest.x) - 0.066, rest.y - 1.622)) * 1400.0) * step(rest.z, -0.02);
		red += 0.8 * exp(-pow((rest.y - 1.628) * 60.0, 2.0)) * step(rest.z, -0.125);
		c *= mix(vec3(1.0), vec3(1.02, 0.80, 0.78), min(red, 1.0));
		c *= 1.0 - 0.22 * smoothstep(1.545, 1.515, rest.y);
	} else if (slot == 0 && abs(rest.x) < 0.19 && rest.y > 1.0) {
		// A bare chest: the line under the chest, the middle and a navel.
		float front = step(rest.z, -0.05);
		float under = exp(-pow((rest.y - 1.262 - abs(abs(rest.x) - 0.08) * 0.22) * 75.0, 2.0)) * smoothstep(0.165, 0.10, abs(rest.x)) * smoothstep(0.004, 0.03, abs(rest.x));
		float middle = exp(-pow(rest.x * 90.0, 2.0)) * smoothstep(1.06, 1.12, rest.y) * smoothstep(1.40, 1.30, rest.y);
		float navel = exp(-dot(vec2(rest.x, rest.y - 1.065), vec2(rest.x, rest.y - 1.065)) * 16000.0);
		c *= 1.0 - front * (0.20 * under + 0.09 * middle + 0.45 * navel);
		// And a back: the spine, and the shoulder blades beside it.
		float behind = step(0.03, rest.z);
		float spine = exp(-pow(rest.x * 62.0, 2.0)) * smoothstep(1.02, 1.10, rest.y) * smoothstep(1.46, 1.36, rest.y);
		float blade = exp(-pow((length(vec2(abs(rest.x) - 0.085, (rest.y - 1.345) * 0.62)) - 0.050) * 85.0, 2.0)) * smoothstep(1.375, 1.31, rest.y);
		c *= 1.0 - behind * (0.17 * spine + 0.13 * blade);
	} else if (slot == 4) {
		float beard = step(rest.y, 1.64) * step(rest.z, -0.02);
		c *= 0.92 + mix(0.12, 0.05, beard) * sin(atan(rest.x, -rest.z) * mix(34.0, 47.0, beard) + rest.y * 16.0 + beard * 3.0 * sin(rest.y * 60.0));
		// A band of shine over the back of the head, and sun-bleached ends.
		c *= 1.0 + (1.0 - beard) * (0.55 * exp(-pow((rest.y - 1.60 + 0.012 * sin(rest.x * 90.0)) * 22.0, 2.0)) + 0.50 * smoothstep(1.46, 1.32, rest.y));
	}
	// Swimming trunks and shirts: stripes, flowers, or flowers on the shirt.
	if (print == 1 && slot == 2) c = mix(c, vec3(0.86, 0.84, 0.78), step(0.5, fract(rest.y * 19.0)));
	else if (print == 4 && (slot == 1 || slot == 2)) {
		// An apron: over the chest and down to the knees, with a band round the neck and a pocket.
		float wide = mix(0.185, 0.095, smoothstep(1.02, 1.24, rest.y));
		float on = step(rest.z, -0.02) * step(abs(rest.x), wide) * step(0.56, rest.y) * step(rest.y, 1.31);
		on = max(on, step(abs(abs(rest.x) - 0.082), 0.011) * step(1.30, rest.y) * step(rest.y, 1.46));
		float pocket = step(abs(rest.x), 0.085) * step(abs(rest.y - 0.94), 0.055) - step(abs(rest.x), 0.079) * step(abs(rest.y - 0.938), 0.049);
		c = mix(c, paint[8] * (1.0 - 0.30 * pocket) * (0.94 + 0.06 * sin(rest.x * 60.0)), on);
	}
	else if (print == 5 && slot == 1) c = mix(c, vec3(0.88, 0.87, 0.82), step(0.5, fract(rest.y * 14.0)));
	else if (print == 6 && slot == 1) c = mix(c, paint[8], step(abs(rest.y - 1.285), 0.028) * step(abs(rest.x), 0.20) + step(0.27, abs(rest.x)) * step(abs(rest.x), 0.30));
	else if (print == 7 && slot == 1 && abs(rest.x) < 0.20) {
		// An open jacket with another shirt under it, and its zip.
		float gap = 0.045 + 0.05 * smoothstep(1.05, 1.42, rest.y);
		c = mix(c, paint[8], step(rest.z, -0.02) * step(abs(rest.x), gap));
		c *= 1.0 - 0.45 * step(rest.z, -0.02) * step(abs(abs(rest.x) - gap), 0.006);
	}
	else if (print == 8 && slot == 1) {
		// A waistcoat over a white shirt, and a bow tie.
		float white = max(step(0.185, abs(rest.x)), step(rest.z, -0.02) * step(abs(rest.x), 0.055 * smoothstep(1.22, 1.44, rest.y)));
		c = mix(c, vec3(0.90, 0.88, 0.80), white);
		vec2 b = vec2(abs(rest.x), rest.y - 1.425);
		c = mix(c, paint[8], step(rest.z, -0.02) * step(b.x, 0.055) * step(abs(b.y), 0.006 + b.x * 0.42));
	}
	else if (print == 9 && slot == 1 && abs(rest.x) < 0.195) {
		// A yellow-orange waistcoat with bands that shine.
		c = mix(paint[8], vec3(0.80, 0.82, 0.80), step(abs(rest.y - 1.10), 0.016) + step(abs(rest.y - 1.20), 0.016));
		c *= 1.0 - 0.5 * step(rest.z, -0.02) * step(abs(rest.x), 0.005);
	}
	else if (print == 10 && slot == 1) {
		// Lace at the neck and two rows of gold buttons.
		float front = step(rest.z, -0.02);
		c = mix(c, vec3(0.92, 0.88, 0.80) * (0.86 + 0.14 * sin(rest.y * 150.0)), front * step(abs(rest.x), 0.052 * smoothstep(1.24, 1.44, rest.y)));
		c = mix(c, paint[8], front * step(length(vec2(abs(rest.x) - 0.072, (fract(rest.y * 14.0) - 0.5) / 14.0)), 0.011) * step(1.0, rest.y) * step(rest.y, 1.40));
	}
	else if (print == 12 && slot == 1) {
		// An open shirt full of palm leaves, over a white vest.
		vec2 q = vec2(rest.x * 1.2 + rest.z, rest.y) * 9.5;
		q.x += 0.5 * mod(floor(q.y), 2.0);
		vec2 f = fract(q) - 0.5;
		float turn = atan(f.y, f.x) + floor(q.x) * 0.8;
		c = mix(c, paint[8], step(length(f), 0.27 + 0.19 * cos(7.0 * turn)));
		float gap = 0.055 + 0.045 * smoothstep(1.05, 1.42, rest.y);
		float front = step(rest.z, -0.02);
		c = mix(c, mix(vec3(0.90, 0.86, 0.80), paint[0], step(1.385 - 0.5 * abs(rest.x), rest.y)), front * step(abs(rest.x), gap));
		c *= 1.0 - 0.45 * front * step(abs(abs(rest.x) - gap), 0.006);
	}
	else if ((print == 2 && slot == 2) || (print == 3 && slot == 1) || (print == 11 && (slot == 1 || slot == 2))) {
		vec2 q = vec2(rest.x * 1.3 + rest.z, rest.y) * 15.0;
		q.x += 0.5 * mod(floor(q.y), 2.0);
		vec2 f = fract(q) - 0.5;
		float r = length(f);
		float leaf = 0.24 + 0.12 * cos(5.0 * atan(f.y, f.x) + floor(q.x) * 1.7);
		c = mix(c, mix(vec3(0.90, 0.86, 0.76), vec3(0.86, 0.34, 0.10), step(r, 0.10)), step(r, leaf));
	}
	// Evening light is warm already: paint that is as bright as the sun turns into plastic.
	float grey = dot(c, vec3(0.30, 0.59, 0.11));
	c = mix(vec3(grey), c, slot == 0 ? 0.66 : 0.76);
	if (slot == 0) c *= vec3(0.95, 1.01, 1.07);
	c *= 0.52 / max(0.52, max(c.r, max(c.g, c.b)));
	ALBEDO = c;
	// With a low sun behind them you would only see black shapes: the water throws some of that light back.
	EMISSION = c * vec3(0.95, 0.70, 0.60) * low_sun;
	// Real folds in the cloth, so that the light plays over them. Only close by.
	float near_ = clamp(1.5 - length(VERTEX) * 0.14, 0.0, 1.0);
	if (near_ > 0.0 && (slot == 1 || slot == 2) && rest.y < 1.47) {
		float h;
		if (slot == 1) {
			float side = abs(rest.x);
			float body = smoothstep(0.225, 0.19, side);
			// From the armpit down to the middle, and hanging at the waist; on the sleeves around the arm.
			float pull = sin((rest.y * 0.9 - side * 0.8) * 58.0 + sin(rest.x * 15.0 + rest.z * 11.0) * 1.6) * smoothstep(1.02, 1.16, rest.y);
			float hang = sin(rest.x * 47.0 + rest.z * 30.0 + sin(rest.y * 13.0) * 1.7) * smoothstep(1.24, 1.04, rest.y);
			float arm = sin((side * 0.7 + rest.y) * 78.0 + sin(rest.z * 40.0 + rest.y * 9.0) * 1.8);
			h = mix(arm * 0.0046, pull * 0.0056 + hang * 0.0056, body);
		} else {
			h = 0.0038 * sin(rest.y * 62.0 + sin(rest.x * 30.0 + rest.z * 22.0) * 2.0) * (0.25 + exp(-pow((rest.y - 0.50) * 7.0, 2.0)) + exp(-pow((rest.y - 0.88) * 7.0, 2.0)));
		}
		h *= near_;
		vec3 dx = dFdx(VERTEX);
		vec3 dy = dFdy(VERTEX);
		vec3 r1 = cross(dy, NORMAL);
		vec3 r2 = cross(NORMAL, dx);
		float det = dot(dx, r1);
		NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2));
	}
	ROUGHNESS = slot == 7 ? 0.3 : 0.85;
	SPECULAR = slot == 7 ? 0.5 : 0.15;
	RIM = 0.15;
}
"
## Skin, top, legs, shoes, hair, cap, back of the cap, dark things, extra, light things.
const PLAIN := [Color(0.76, 0.53, 0.40), Color(0.66, 0.14, 0.11), Color(0.17, 0.27, 0.43), Color(0.15, 0.25, 0.15), Color(0.34, 0.19, 0.10), Color(0.90, 0.40, 0.07), Color(0.86, 0.83, 0.76), Color(0.05, 0.05, 0.06), Color(0.90, 0.32, 0.08), Color(0.90, 0.89, 0.84)]
const BASE := ["torso", "pelvis", "head", "forearms"]
const OUTFITS := {
	"skipper": ["belt", "shades", "beard", "mullet", "cap", "sleeves", "fists", "trousers", "boots", "bib"],
	"rider": ["shades", "beard", "mullet", "cap", "bare", "fists", "shorts", "calves", "feet", "vest"],
	"officer": ["belt", "eyes", "hair", "officer", "sleeves", "cuffs", "fists", "trousers", "boots", "stripes", "radio"],
	"fisher": ["eyes", "beard", "hair", "straw", "sleeves", "cuffs", "fists", "trousers", "boots", "bib"],
	"man": ["eyes", "crop", "sleeves", "palms", "shorts", "calves", "sneakers"],
	"woman": ["eyes", "long", "sleeves", "palms", "trousers", "sneakers"],
	"tourist": ["shades", "hair", "straw", "sleeves", "palms", "shorts", "calves", "sneakers"],
	"swimmer": ["eyes", "crop", "bare", "palms", "shorts", "calves", "feet"],
	"paddler": ["eyes", "long", "bare", "fists", "shorts", "calves", "feet", "vest"],
}
## Everybody with a name looks like their drawing: parts, colours, plaid, print. Dressed by that name: wear("geert").
const WHO := {
	"neef": [["eyes", "crop", "sleeves", "cuffs", "palms", "trousers", "sneakers"], {0: Color(0.84, 0.60, 0.45), 1: Color(0.95, 0.48, 0.08), 2: Color(0.25, 0.30, 0.42), 4: Color(0.36, 0.21, 0.11)}, false, 0],
	"geert": [["belt", "shades", "beard", "mullet", "schipper", "sleeves", "fists", "trousers", "boots", "bib"], {0: Color(0.80, 0.52, 0.40), 1: Color(0.78, 0.26, 0.12), 2: Color(0.32, 0.42, 0.55), 4: Color(0.84, 0.82, 0.77), 5: Color(0.16, 0.24, 0.42), 6: Color(0.16, 0.24, 0.42)}, true, 0],
	"truus": [["eyes", "krul", "sleeves", "palms", "trousers", "sneakers"], {0: Color(0.88, 0.63, 0.51), 1: Color(0.72, 0.18, 0.15), 2: Color(0.72, 0.18, 0.15), 4: Color(0.80, 0.30, 0.10), 8: Color(0.93, 0.89, 0.78)}, false, 4],
	"rinus": [["shades", "hair", "straw", "sleeves", "palms", "shorts", "calves", "sneakers"], {0: Color(0.88, 0.52, 0.32), 1: Color(0.95, 0.28, 0.58), 2: Color(0.95, 0.94, 0.90), 4: Color(0.92, 0.76, 0.32), 5: Color(0.95, 0.93, 0.86), 6: Color(0.75, 0.20, 0.42)}, false, 0],
	"wouter": [["belt", "eyes", "hair", "snor", "officer", "sleeves", "cuffs", "fists", "trousers", "boots", "stripes", "radio"], {0: Color(0.80, 0.56, 0.44), 1: Color(0.08, 0.13, 0.26), 2: Color(0.07, 0.09, 0.15), 3: Color(0.06, 0.06, 0.07), 4: Color(0.42, 0.24, 0.12), 8: Color(0.90, 0.74, 0.20)}, false, 0],
	"loes": [["eyes", "long", "sleeves", "cuffs", "palms", "trousers", "boots"], {0: Color(0.86, 0.64, 0.52), 1: Color(0.22, 0.24, 0.32), 2: Color(0.20, 0.22, 0.28), 4: Color(0.10, 0.09, 0.10), 8: Color(0.95, 0.42, 0.06)}, false, 9],
	"siem": [["eyes", "beard", "hair", "straw", "sleeves", "cuffs", "fists", "trousers", "boots", "bib"], {0: Color(0.72, 0.48, 0.36), 1: Color(0.46, 0.44, 0.38), 2: Color(0.46, 0.27, 0.14), 4: Color(0.70, 0.68, 0.63), 5: Color(0.84, 0.70, 0.42)}, false, 0],
	"sjaak": [["eyes", "beard", "hair", "straw", "sleeves", "cuffs", "fists", "trousers", "boots", "bib"], {0: Color(0.72, 0.48, 0.36), 1: Color(0.46, 0.44, 0.38), 2: Color(0.14, 0.28, 0.62), 4: Color(0.70, 0.68, 0.63), 5: Color(0.84, 0.70, 0.42)}, false, 0],
	"riet": [["eyes", "staart", "muts", "sleeves", "cuffs", "palms", "trousers", "boots", "bib"], {0: Color(0.80, 0.56, 0.44), 1: Color(0.18, 0.36, 0.20), 2: Color(0.48, 0.28, 0.15), 4: Color(0.74, 0.73, 0.70), 5: Color(0.78, 0.46, 0.38), 6: Color(0.78, 0.46, 0.38)}, false, 0],
	"barones": [["eyes", "krul", "sleeves", "cuffs", "palms", "trousers", "sneakers"], {0: Color(0.92, 0.74, 0.64), 1: Color(0.48, 0.15, 0.40), 2: Color(0.48, 0.15, 0.40), 4: Color(0.94, 0.91, 0.84), 8: Color(0.90, 0.70, 0.24)}, false, 10],
	"gijs": [["eyes", "hair", "straw", "sleeves", "cuffs", "palms", "trousers", "sneakers"], {0: Color(0.88, 0.64, 0.50), 1: Color(0.16, 0.46, 0.24), 2: Color(0.62, 0.56, 0.42), 4: Color(0.86, 0.40, 0.08), 5: Color(0.90, 0.74, 0.32), 6: Color(0.16, 0.46, 0.24), 8: Color(0.95, 0.45, 0.10)}, false, 8],
	"sproet": [["eyes", "crop", "sleeves", "palms", "shorts", "calves", "sneakers"], {0: Color(0.90, 0.67, 0.54), 1: Color(0.86, 0.16, 0.13), 2: Color(0.94, 0.90, 0.80), 4: Color(0.86, 0.38, 0.12)}, false, 3],
	"lange": [["eyes", "long", "sleeves", "palms", "shorts", "calves", "sneakers"], {0: Color(0.86, 0.64, 0.50), 1: Color(0.24, 0.42, 0.66), 2: Color(0.90, 0.88, 0.80), 4: Color(0.88, 0.68, 0.30)}, false, 5],
	"krullie": [["eyes", "krul", "sleeves", "cuffs", "palms", "trousers", "sneakers"], {0: Color(0.62, 0.40, 0.27), 1: Color(0.95, 0.68, 0.08), 2: Color(0.18, 0.26, 0.42), 4: Color(0.14, 0.09, 0.07), 8: Color(0.14, 0.24, 0.42)}, false, 7],
	"slof": [["eyes", "crop", "sleeves", "palms", "shorts", "calves", "sneakers"], {0: Color(0.86, 0.60, 0.44), 1: Color(0.46, 0.20, 0.52), 2: Color(0.40, 0.20, 0.46), 4: Color(0.74, 0.50, 0.22), 8: Color(0.95, 0.44, 0.10)}, false, 6],
	"bolle": [["eyes", "beard", "cap", "hair", "sleeves", "palms", "shorts", "calves", "sneakers"], {0: Color(0.50, 0.31, 0.21), 1: Color(0.05, 0.70, 0.68), 2: Color(0.88, 0.28, 0.13), 4: Color(0.07, 0.05, 0.05), 5: Color(0.80, 0.10, 0.10), 6: Color(0.80, 0.10, 0.10), 8: Color(0.05, 0.12, 0.26)}, false, 12],
	"harm": [["belt", "eyes", "beard", "hair", "cap", "sleeves", "cuffs", "fists", "trousers", "boots", "bib"], {0: Color(0.88, 0.60, 0.46), 1: Color(0.90, 0.58, 0.10), 2: Color(0.26, 0.38, 0.54), 4: Color(0.74, 0.28, 0.07), 5: Color(0.24, 0.36, 0.16), 6: Color(0.24, 0.36, 0.16)}, false, 0],
	"oma": [["eyes", "krul", "sleeves", "palms", "trousers", "sneakers", "vest"], {0: Color(0.90, 0.68, 0.58), 1: Color(0.38, 0.28, 0.62), 2: Color(0.38, 0.28, 0.62), 4: Color(0.94, 0.94, 0.95), 8: Color(0.95, 0.42, 0.06)}, false, 11],
}
const HATS := ["cap", "straw", "officer", "schipper", "muts"]
const STAND := {"hip": Vector3(0, 0.93, 0), "turn": Vector3.ZERO, "bend": Vector3.ZERO, "look": Vector3.ZERO, "hl": Vector3(-0.30, 0.86, -0.08), "hr": Vector3(0.30, 0.86, -0.08),
	"pl": Vector3(1, 0, 0), "pr": Vector3(-1, 0, 0), "fl": Vector3(-0.11, 0.08, 0), "fr": Vector3(0.11, 0.08, 0), "tl": 0.12, "tr": -0.12, "knee": Vector3(0, 0.3, -1), "elbow": Vector3(0, -1, 0.35), "tip": 0.0}

static var _meta := {}
static var _raw: PackedByteArray
static var _shared := {}
## Lighter lists of triangles for who is far away: part -> three of them. From figures/lods.gd.
static var _far := {}
const EDGE := [0.012, 0.030, 0.070]
static var _code: Shader
static var _joints: Array[Vector3] = []
static var _frames: Array[Basis] = []

## The pose now; every value moves towards the pose that is asked for.
var now := STAND.duplicate()
var swing := Vector2.ZERO
var _swing_speed := Vector2.ZERO
var _bones := PackedVector4Array()
var _paint: ShaderMaterial


static func _load() -> void:
	_meta = JSON.parse_string(FileAccess.get_file_as_string("res://figures/person.json"))
	_raw = FileAccess.get_file_as_bytes("res://figures/person.bin").decompress(int(_meta.size), FileAccess.COMPRESSION_DEFLATE)
	_far = bytes_to_var(FileAccess.get_file_as_bytes("res://figures/person_ver.bin").decompress_dynamic(-1, FileAccess.COMPRESSION_DEFLATE))
	for q in _meta.joints:
		_joints.append(Vector3(q[0], q[1], q[2]))
	_code = Shader.new()
	_code.code = CODE
	# Resting frame of every limb: along the bone, and the axis it bends around.
	for i in 16:
		_frames.append(Basis())
	for side in 2:
		var u := UL if side == 0 else UR
		var d := (_joints[u + 1] - _joints[u]).normalized()
		_frames[u] = _frame(d, d.cross(Vector3.FORWARD))
		_frames[u + 1] = _frames[u]
		_frames[u + 2] = _frame(d, Vector3(1.0 if side == 0 else -1.0, 0, 0))
		var t := TL if side == 0 else TR
		_frames[t] = _frame(Vector3.DOWN, Vector3.DOWN.cross(Vector3.BACK))
		_frames[t + 1] = _frames[t]
		_frames[t + 2] = _frame(Vector3.FORWARD, Vector3.UP)


static func _frame(along: Vector3, other: Vector3) -> Basis:
	var x := along.normalized()
	var y := (other - x * other.dot(x))
	y = y.normalized() if y.length_squared() > 1e-6 else x.cross(Vector3(0.3, 0.9, 0.1)).normalized()
	return Basis(x, y, x.cross(y))


## Adding the base one by one takes long enough to see the boat stand still; as points moved aside it takes no time.
static func _shift(list: PackedInt32Array, base: int) -> PackedInt32Array:
	var three := PackedFloat32Array(Array(list)).to_byte_array().to_vector3_array()
	three = Transform3D(Basis(), Vector3.ONE * base) * three
	return PackedInt32Array(Array(three.to_byte_array().to_float32_array()))


## One mesh for every set of parts, shared by everyone who wears it.
static func _dress(outfit: String, parts := []) -> ArrayMesh:
	if _meta.is_empty():
		_load()
	# Long hair goes with a shirt or a vest.
	if parts.has("bare") and not parts.has("vest") and not parts.has("blok") and parts.any(func(p): return p in ["long", "staart", "langrand", "staartrand"]):
		parts = parts.map(func(p): return "sleeves" if p == "bare" else p)
	# With something on your head your hair lies flat.
	if parts.any(func(p): return p in HATS):
		parts = parts.map(func(p): return {"crop": "hair", "long": "langrand", "staart": "staartrand", "krul": "krulrand"}.get(p, p))
	if not parts.is_empty(): outfit = "+".join(parts)
	if _shared.has(outfit):
		return _shared[outfit]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ix := PackedInt32Array()
	var far: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	for part in BASE + (parts if not parts.is_empty() else OUTFITS[outfit]):
		var h: Array = _meta.parts[part]
		var at := int(h[0])
		var m := int(h[1])
		var base := v.size()
		v.append_array(_raw.slice(at, at + m * 12).to_vector3_array())
		n.append_array(_raw.slice(at + m * 12, at + m * 24).to_vector3_array())
		uv.append_array(_raw.slice(at + m * 24, at + m * 32).to_vector2_array())
		uv2.append_array(_raw.slice(at + m * 32, at + m * 40).to_vector2_array())
		ix.append_array(_shift(_raw.slice(at + m * 40, at + m * 40 + int(h[2]) * 12).to_int32_array(), base))
		for k in 3: far[k].append_array(_shift(_far[part][k], base))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {EDGE[0]: far[0], EDGE[1]: far[1], EDGE[2]: far[2]})
	_shared[outfit] = mesh
	return mesh


## Snow outside: everybody puts on long trousers, sleeves and a woolly hat. world.gd sets it with the mood.
static var cold := false
const COATS := [Color(0.62, 0.16, 0.14), Color(0.16, 0.28, 0.48), Color(0.20, 0.38, 0.26), Color(0.78, 0.56, 0.16), Color(0.44, 0.22, 0.40), Color(0.24, 0.26, 0.30)]
const RUBBER := Color(0.12, 0.13, 0.16)
var _worn := []


## The same person in winter clothes: [parts, colours]. Behind the boat that is a wetsuit.
static func _warm(parts: Array, colours: Dictionary) -> Array:
	var out := []
	var ink := colours.duplicate()
	var wet: bool = parts.has("vest") or parts.has("blok")
	var pick := int((ink.get(2, PLAIN[2]).r + ink.get(4, PLAIN[4]).g * 3.0) * 97.0) % COATS.size()
	for p in parts:
		if p == "shorts" or p == "slip": p = "trousers"
		elif p == "calves": continue
		elif p == "sneakers" or p == "feet" and not wet: p = "boots"
		elif p == "bare":
			p = "sleeves"
			ink[1] = RUBBER if wet else COATS[pick]
			if not parts.has("cuffs"): out.append("cuffs")
		out.append(p)
	if wet: ink[2] = RUBBER
	elif parts.has("slip") or parts.has("shorts"): ink[2] = ink.get(2, PLAIN[2]).lerp(RUBBER, 0.55)
	if not parts.any(func(p): return p in HATS):
		out.append("muts")
		ink[5] = COATS[(pick + 2) % COATS.size()]
		ink[6] = Color(0.88, 0.86, 0.80)
	return [out, ink]


## Winter came or went: put on something else.
func season() -> void:
	if not _worn.is_empty(): wear(_worn[0], _worn[1], _worn[2], _worn[3], _worn[4])


## colours: slot number -> colour, for whatever differs from the standard ones.
## Strangers do not all buy the same plain shirt: striped, checked, flowers, an open jacket, or plain after all.
static func shirt(n: int) -> Array: return [[false, 0], [false, 5], [true, 0], [false, 3], [false, 7], [false, 0], [false, 5], [false, 11]][posmod(n, 8)]


func wear(outfit: String, colours := {}, plaid := false, parts := [], pattern := 0) -> void:
	if WHO.has(outfit):
		var own: Array = WHO[outfit]
		colours = own[1].merged(colours, true)
		plaid = own[2]
		if parts.is_empty(): parts = own[0]
		pattern = own[3]
		outfit = "feest"      # with parts of its own, and warm clothes in the snow
	_worn = [outfit, colours, plaid, parts, pattern]
	add_to_group("mensen")
	# What you chose for yourself in the shed stays on.
	if cold and (parts.is_empty() or outfit == "feest"):
		var w := _warm(parts if not parts.is_empty() else OUTFITS[outfit], colours)
		parts = w[0]
		colours = w[1]
		if pattern < 3: pattern = 0      # trunks are under the trousers; what is on a shirt stays
	mesh = _dress(outfit, parts)
	lod_bias = 0.55
	custom_aabb = AABB(Vector3(-1.6, -1.0, -1.6), Vector3(3.2, 3.6, 3.2))
	_paint = ShaderMaterial.new()
	_paint.shader = _code
	var list := PackedVector3Array()
	for i in 10:
		var c: Color = colours.get(i, PLAIN[i])
		c = c.srgb_to_linear()
		list.append(Vector3(c.r, c.g, c.b))
	_paint.set_shader_parameter("paint", list)
	_paint.set_shader_parameter("plaid", 1.0 if plaid else 0.0)
	_paint.set_shader_parameter("print", pattern)
	material_override = _paint
	_bones.resize(48)
	solve()


## The same clothes and the same pose as somebody else.
func like(other) -> void:
	mesh = other.mesh
	lod_bias = 0.55
	custom_aabb = AABB(Vector3(-2.5, -2.5, -2.5), Vector3(5, 5, 5))
	_paint = other._paint.duplicate()
	material_override = _paint
	_bones.resize(48)
	now = other.now.duplicate()


## Moves towards a pose. quick: higher is faster. Whatever the pose does not name goes back to standing.
func pose(want: Dictionary, dt: float, quick := 12.0) -> void:
	var k := 1.0 - exp(-quick * dt)
	for key in now:
		now[key] = lerp(now[key], want.get(key, STAND[key]), k)
	solve()


func snap(want: Dictionary) -> void:
	for key in now:
		now[key] = want.get(key, STAND[key])
	solve()


## Hair hangs behind: it lifts with speed and whips when the head moves.
func blow(wind: float, side: float, dt: float) -> void:
	var want := Vector2(minf(wind, 1.3) * 0.85 + 0.12 * sin(Time.get_ticks_msec() * 0.021) * wind, side)
	dt = minf(dt, 0.033)
	_swing_speed += ((want - swing) * 90.0 - _swing_speed * 9.0) * dt
	swing += _swing_speed * dt


func solve() -> void:
	var hips := Basis.from_euler(now.turn)
	var chest := hips * Basis.from_euler(now.bend)
	var hip: Vector3 = now.hip
	var spine := hip + hips * (_joints[CHEST] - _joints[HIPS])
	_put(HIPS, hips, hip)
	_put(CHEST, chest, spine)
	var neck := spine + chest * (_joints[HEAD] - _joints[CHEST])
	# The head stays upright as far as it can: it follows the chest only half way.
	var head := Basis(Quaternion(chest.orthonormalized()).slerp(Quaternion(Basis(Vector3.UP, (now.turn as Vector3).y)), 0.55)) * Basis.from_euler(now.look)
	_put(HEAD, head, neck)
	_put(TAIL, head * Basis.from_euler(Vector3(swing.x, 0, swing.y)), neck + head * (_joints[TAIL] - _joints[HEAD]))
	_limb(UL, spine + chest * (_joints[UL] - _joints[CHEST]), now.hl, UPPER, LOWER, now.elbow + Vector3(-0.55, 0, 0), true)
	_limb(UR, spine + chest * (_joints[UR] - _joints[CHEST]), now.hr, UPPER, LOWER, now.elbow + Vector3(0.55, 0, 0), true)
	_limb(TL, hip + hips * (_joints[TL] - _joints[HIPS]), now.fl, THIGH, SHIN, hips * (now.knee as Vector3), false)
	_limb(TR, hip + hips * (_joints[TR] - _joints[HIPS]), now.fr, THIGH, SHIN, hips * (now.knee as Vector3), false)
	_paint.set_shader_parameter("bones", _bones)


## Two bones from a to b, bending towards the pole. Out of reach: stretched in that direction.
func _limb(first: int, a: Vector3, b: Vector3, l1: float, l2: float, pole: Vector3, arm: bool) -> void:
	var to := b - a
	var len := clampf(to.length(), absf(l1 - l2) + 0.02, (l1 + l2) * 0.998)
	var d := to.normalized() if to.length_squared() > 1e-6 else Vector3.DOWN
	var side := pole - d * pole.dot(d)
	side = side.normalized() if side.length_squared() > 1e-5 else d.cross(Vector3.RIGHT).normalized()
	var x := (l1 * l1 - l2 * l2 + len * len) / (2.0 * len)
	var joint := a + d * x + side * sqrt(maxf(l1 * l1 - x * x, 0.0))
	var end := a + d * len
	var d1 := (joint - a).normalized()
	var d2 := (end - joint).normalized()
	var axis := d.cross(-side)
	_put(first, _frame(d1, axis) * _frames[first].transposed(), a)
	_put(first + 1, _frame(d2, axis) * _frames[first + 1].transposed(), joint)
	if arm:
		var palm: Vector3 = now.pl if first == UL else now.pr
		_put(first + 2, _frame(d2, palm) * _frames[first + 2].transposed(), end - d2 * 0.075)
	else:
		var yaw: float = now.turn.y + (now.tl if first == TL else now.tr)
		_put(first + 2, Basis.from_euler(Vector3(now.tip, yaw, 0)), end)


func _put(i: int, b: Basis, at: Vector3) -> void:
	var o := at - b * _joints[i]
	_bones[i * 3] = Vector4(b.x.x, b.y.x, b.z.x, o.x)
	_bones[i * 3 + 1] = Vector4(b.x.y, b.y.y, b.z.y, o.y)
	_bones[i * 3 + 2] = Vector4(b.x.z, b.y.z, b.z.z, o.z)
