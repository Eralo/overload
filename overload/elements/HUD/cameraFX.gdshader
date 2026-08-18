shader_type canvas_item;

uniform sampler2D screen_texture :
	hint_screen_texture,
	repeat_disable,
	filter_linear_mipmap;


// ----------------------------------------------------
// LENTILLE
// ----------------------------------------------------

uniform float radial_blur_amount : hint_range(0.0, 1.0) = 0.08;
uniform float radial_blur_start : hint_range(0.0, 1.0) = 0.35;
uniform float radial_blur_max_lod : hint_range(0.0, 5.0) = 1.5;


// ----------------------------------------------------
// ABERRATION CHROMATIQUE
// ----------------------------------------------------

uniform float chromatic_amount : hint_range(0.0, 1.0) = 0.08;
uniform float chromatic_max_pixels : hint_range(0.0, 8.0) = 2.0;
uniform float chromatic_start : hint_range(0.0, 1.0) = 0.25;


// ----------------------------------------------------
// SAMPLING / PIXELS
// ----------------------------------------------------

uniform float pixel_amount : hint_range(0.0, 1.0) = 0.05;
uniform float pixel_size : hint_range(1.0, 6.0) = 2.0;

uniform float grid_vertical_amount : hint_range(0.0, 0.2) = 0.015;
uniform float grid_horizontal_amount : hint_range(0.0, 0.2) = 0.015;
uniform float grid_softness : hint_range(0.001, 0.25) = 0.10;


// ----------------------------------------------------
// BASSE LUMIÈRE
// ----------------------------------------------------

uniform float low_light_amount : hint_range(0.0, 1.0) = 0.0;
uniform float low_light_threshold : hint_range(0.01, 1.0) = 0.30;

uniform float grain_strength : hint_range(0.0, 0.2) = 0.045;
uniform float color_noise_strength : hint_range(0.0, 0.1) = 0.018;

uniform float banding_strength : hint_range(0.0, 0.1) = 0.008;
uniform float banding_frequency : hint_range(1.0, 50.0) = 12.0;
uniform float banding_speed : hint_range(-5.0, 5.0) = 0.20;

uniform float column_noise_strength : hint_range(0.0, 0.1) = 0.0;
uniform float column_noise_columns : hint_range(8.0, 512.0) = 160.0;
uniform float column_noise_speed : hint_range(0.0, 5.0) = 0.25;

// ----------------------------------------------------
// VIGNETTE
// ----------------------------------------------------

uniform float vignette_amount : hint_range(0.0, 1.0) = 0.06;
uniform float vignette_start : hint_range(0.0, 1.0) = 0.45;


// ----------------------------------------------------
// LENS DIRT / GRAS
// ----------------------------------------------------

uniform sampler2D lens_dirt_texture :
	repeat_disable,
	filter_linear;

uniform float grease_amount : hint_range(0.0, 1.0) = 0.12;
uniform float grease_blur_lod : hint_range(0.0, 6.0) = 3.0;
uniform float grease_distortion : hint_range(0.0, 0.02) = 0.003;
uniform float grease_light_bleed : hint_range(0.0, 2.0) = 0.35;

uniform float grease_mask_low : hint_range(0.0, 1.0) = 0.35;
uniform float grease_mask_high : hint_range(0.0, 1.0) = 0.75;

// ==================================================
// BLOCS NUMÉRIQUES EN BASSE LUMIÈRE
// ==================================================
uniform float iso_hot_amount : hint_range(0.0, 1.0) = 1.0;
uniform float iso_hot_count : hint_range(0.0, 2000.0) = 150.0;
uniform float iso_hot_strength : hint_range(0.0, 1.0) = 1.0;
uniform float iso_hot_size : hint_range(1.0, 4.0) = 2.0;
uniform float iso_hot_darkness : hint_range(0.0, 0.5) = 0.10;
uniform float iso_hot_fps : hint_range(1.0, 30.0) = 10.0;

// ==================================================
// Color quantization
// ==================================================
uniform float color_levels : hint_range(2.0, 256.0) = 32.0;
uniform float color_reduction_amount : hint_range(0.0, 1.0) = 0.0;

uniform float dark_color_reduction : hint_range(0.0, 1.0) = 0.7;
uniform float dark_color_threshold : hint_range(0.0, 1.0) = 0.25;

// ----------------------------------------------------

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);

	return fract(p.x * p.y);
}


float get_luminance(vec3 color) {
	return dot(color, vec3(0.2126, 0.7152, 0.0722));
}

float rand31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float dither2x2(vec2 pixel) {
	int x = int(mod(pixel.x, 2.0));
	int y = int(mod(pixel.y, 2.0));

	if (x == 0 && y == 0) return 0.0;
	if (x == 1 && y == 0) return 0.5;
	if (x == 0 && y == 1) return 0.75;
	return 0.25;
}

void fragment() {
	vec2 uv = SCREEN_UV;

	// Coordonnées centrées avec correction du ratio d'écran.
	vec2 centered = uv - vec2(0.5);
	centered.x *= SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;

	float radius = length(centered);


	// ==================================================
	// PIXEL SAMPLING
	// ==================================================

	vec2 pixel_step = SCREEN_PIXEL_SIZE * pixel_size;

	vec2 pixel_uv =
		(floor(uv / pixel_step) + vec2(0.5))
		* pixel_step;

	uv = mix(uv, pixel_uv, pixel_amount);


	// ==================================================
	// FLOU RADIAL
	// ==================================================

	float radial_mask = smoothstep(
		radial_blur_start,
		0.75,
		radius
	);

	float blur_lod =
		radial_mask
		* radial_blur_amount
		* radial_blur_max_lod;


	// ==================================================
	// ABERRATION CHROMATIQUE
	// ==================================================

float chroma_mask = smoothstep(
	chromatic_start,
	0.75,
	radius
);

vec2 radial_direction = normalize(
	SCREEN_UV - vec2(0.5) + vec2(0.00001)
);

vec2 chroma_offset =
	radial_direction
	* SCREEN_PIXEL_SIZE
	* chromatic_max_pixels
	* chromatic_amount
	* chroma_mask;

float red = textureLod(
	screen_texture,
	uv - chroma_offset,
	blur_lod
).r;

float green = textureLod(
	screen_texture,
	uv,
	blur_lod
).g;

float blue = textureLod(
	screen_texture,
	uv + chroma_offset,
	blur_lod
).b;

vec3 color = vec3(red, green, blue);


// ==================================================
// GRILLE DE CAPTEUR / PIXELS
// ==================================================

vec2 cell = fract(SCREEN_UV / pixel_step);

// Distance aux bords de cellule sur chaque axe.
float dist_x = min(cell.x, 1.0 - cell.x);
float dist_y = min(cell.y, 1.0 - cell.y);

// Ligne verticale = bord selon X
float vertical_grid = 1.0 - smoothstep(
	0.0,
	grid_softness,
	dist_x
);

// Ligne horizontale = bord selon Y
float horizontal_grid = 1.0 - smoothstep(
	0.0,
	grid_softness,
	dist_y
);

// Appliquer séparément
color *= 1.0 - vertical_grid * grid_vertical_amount;
color *= 1.0 - horizontal_grid * grid_horizontal_amount;


	// ==================================================
	// ARTEFACTS BASSE LUMIÈRE
	// ==================================================

	float luminance = get_luminance(color);

	float darkness =
		1.0 - smoothstep(
			0.0,
			low_light_threshold,
			luminance
		);

	darkness *= low_light_amount;


	// Numéro approximatif de frame pour changer le grain.
	float frame = floor(TIME * 30.0);

	vec2 pixel_coord =
		floor(SCREEN_UV / SCREEN_PIXEL_SIZE);


	// Grain monochrome.
	float grain =
		hash(pixel_coord + frame * 17.13)
		* 2.0 - 1.0;

	color +=
		grain
		* grain_strength
		* darkness;


	// Bruit RGB indépendant.
	vec3 color_noise = vec3(
		hash(pixel_coord + frame * 11.7),
		hash(pixel_coord + frame * 23.1 + 70.0),
		hash(pixel_coord + frame * 37.9 + 140.0)
	);

	color_noise = color_noise * 2.0 - 1.0;

	color +=
		color_noise
		* color_noise_strength
		* darkness;


	// Bandes larges horizontales très discrètes.
	float bands = sin(
		(
			SCREEN_UV.y * banding_frequency
			+ TIME * banding_speed
		)
		* 6.283185
	);

	color +=
		bands
		* banding_strength
		* darkness;

	// Bruit par colonnes : ressemble plus à un défaut capteur qu'à une simple grille.
	float column_index = floor(SCREEN_UV.x * column_noise_columns);
	float column_time = floor(TIME * max(column_noise_speed, 0.001) * 30.0);

	float column_noise = hash(vec2(column_index, column_time));
	column_noise = column_noise * 2.0 - 1.0;

	color += column_noise * column_noise_strength * darkness;
	// ==================================================
	// LENS DIRT / GRAS
	// ==================================================

float grease_raw = texture(
	lens_dirt_texture,
	SCREEN_UV
).r;

// Permet de vraiment contrôler les zones affectées.
float grease = smoothstep(
	grease_mask_low,
	grease_mask_high,
	grease_raw
);

grease *= grease_amount;


// --------------------------------------------------
// Gradient du masque -> légère réfraction
// --------------------------------------------------

vec2 grease_texel = vec2(0.002);

float grease_left =
	texture(lens_dirt_texture, SCREEN_UV - vec2(grease_texel.x, 0.0)).r;

float grease_right =
	texture(lens_dirt_texture, SCREEN_UV + vec2(grease_texel.x, 0.0)).r;

float grease_up =
	texture(lens_dirt_texture, SCREEN_UV - vec2(0.0, grease_texel.y)).r;

float grease_down =
	texture(lens_dirt_texture, SCREEN_UV + vec2(0.0, grease_texel.y)).r;

vec2 grease_gradient = vec2(
	grease_right - grease_left,
	grease_down - grease_up
);

vec2 distorted_uv =
	SCREEN_UV
	+ grease_gradient * grease_distortion;


// --------------------------------------------------
// Image localement floutée
// --------------------------------------------------

vec3 greasy_color = textureLod(
	screen_texture,
	distorted_uv,
	grease_blur_lod
).rgb;


// --------------------------------------------------
// Les hautes lumières bavent davantage dans le gras
// --------------------------------------------------

float grease_luminance = get_luminance(greasy_color);

float bright_bleed = smoothstep(
	0.35,
	1.0,
	grease_luminance
);

greasy_color +=
	greasy_color
	* bright_bleed
	* grease_light_bleed;
	

// ==================================================
// RARES PIXELS / PETITS CARRÉS BLANCS ISO
// ==================================================
// Sauvegarde une luminance de référence AVANT les gros artefacts.
float base_luminance = luminance;

// Coordonnées pixel réelles
vec2 real_pixel = floor(SCREEN_UV / SCREEN_PIXEL_SIZE);

// Groupe de pixels si iso_hot_size > 1
vec2 hot_cell = floor(real_pixel / iso_hot_size);

// Taille écran en pixels
vec2 viewport_pixels = vec2(1.0) / SCREEN_PIXEL_SIZE;

// Nombre de cellules possibles
vec2 cell_grid = floor(viewport_pixels / iso_hot_size);
float total_cells = max(cell_grid.x * cell_grid.y, 1.0);

// Convertit un "nombre voulu" en probabilité
float hot_probability = clamp(iso_hot_count / total_cells, 0.0, 1.0);

// Frame logique WRAPPÉE pour éviter les bugs de précision
float hot_frame = mod(floor(TIME * iso_hot_fps), 1024.0);

// Random par cellule et par frame
float hot_rand = rand31(vec3(hot_cell, hot_frame));

// Activation rare
float hot_on = step(1.0 - hot_probability, hot_rand);

// Seulement dans les zones sombres
float hot_dark = step(base_luminance, iso_hot_darkness);

// Valeur finale
float hot = hot_on * hot_dark * iso_hot_amount;

// Applique un vrai blanc fort, pas juste un bruit additionné
if (hot > 0.5) {
	color = mix(color, vec3(1.0), iso_hot_strength);
}


// ==================================================
// Color quantization
// ==================================================

float lum = get_luminance(color);

float dark_mask = 1.0 - smoothstep(
	0.0,
	dark_color_threshold,
	lum
);

float reduction = mix(
	color_reduction_amount,
	dark_color_reduction,
	dark_mask
);

vec2 pixel_pos = floor(SCREEN_UV / SCREEN_PIXEL_SIZE);

float dither =
	(dither2x2(pixel_pos) - 0.5)
	/ color_levels;

vec3 dithered_color = color + vec3(dither);

vec3 quantized =
	floor(dithered_color * color_levels)
	/ color_levels;

color = mix(
	color,
	quantized,
	reduction
);



	// ==================================================
	// VIGNETTE
	// ==================================================

	float vignette = smoothstep(
		vignette_start,
		0.80,
		radius
	);

	color *= 1.0 - vignette * vignette_amount;


	COLOR = vec4(color, 1.0);
}