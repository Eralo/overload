shader_type canvas_item;


// ====================================================
// CURRENT FRAME
// ====================================================

uniform sampler2D screen_texture :
	hint_screen_texture,
	repeat_disable,
	filter_linear;


// ====================================================
// TEMPORAL BUFFERS
// ====================================================

uniform sampler2D history_texture :
	repeat_disable,
	filter_linear;

uniform sampler2D rollback_texture :
	repeat_disable,
	filter_linear;


// ====================================================
// PERSISTENCE
// ====================================================

uniform float persistence_amount :
	hint_range(0.0, 1.0) = 0.0;

uniform float persistence_brightness :
	hint_range(0.0, 2.0) = 1.0;


// ====================================================
// MELT
// ====================================================

uniform float melt_amount :
	hint_range(0.0, 1.0) = 0.0;

uniform float melt_distance :
	hint_range(0.0, 0.2) = 0.04;

uniform float melt_columns :
	hint_range(1.0, 200.0) = 45.0;

uniform float melt_speed :
	hint_range(0.0, 10.0) = 1.0;


// ====================================================
// ROLLBACK / FREEZE
// ====================================================

uniform float rollback_amount :
	hint_range(0.0, 1.0) = 0.0;

uniform float rollback_flicker_amount :
	hint_range(0.0, 1.0) = 0.0;

uniform float rollback_flicker_speed :
	hint_range(0.0, 60.0) = 10.0;

uniform float rollback_flicker_randomness :
	hint_range(0.0, 1.0) = 0.5;

uniform float rollback_flicker_duty :
	hint_range(0.0, 1.0) = 0.5;

// ====================================================
// RGB CHANNEL SHIFT
// ====================================================

uniform float channel_shift_amount :
	hint_range(0.0, 1.0) = 0.0;

uniform float channel_shift_pixels :
	hint_range(0.0, 30.0) = 4.0;


// ====================================================
// DIGITAL NOISE
// ====================================================

uniform float noise_amount :
	hint_range(0.0, 1.0) = 0.0;

uniform float noise_strength :
	hint_range(0.0, 1.0) = 0.25;

uniform float noise_block_size :
	hint_range(1.0, 64.0) = 8.0;

uniform float noise_density :
	hint_range(0.0, 0.5) = 0.08;

uniform float noise_fps :
	hint_range(1.0, 60.0) = 16.0;


// ====================================================
// LIQUID MELT / DRIP MELT
// ====================================================

uniform float liquid_melt_amount :
	hint_range(0.0, 1.0) = 0.0;

uniform float liquid_melt_columns :
	hint_range(1.0, 200.0) = 55.0;

uniform float liquid_melt_density :
	hint_range(0.0, 1.0) = 0.45;

uniform float liquid_melt_length :
	hint_range(0.0, 1.0) = 0.22;

uniform float liquid_melt_pull :
	hint_range(0.0, 0.5) = 0.08;

uniform float liquid_melt_width_jitter :
	hint_range(0.0, 3.0) = 1.0;

uniform float liquid_melt_speed :
	hint_range(0.0, 10.0) = 0.8;

uniform float liquid_melt_smear :
	hint_range(1.0, 16.0) = 5.0;


// ====================================================
// TEMPORAL BLEED / DIRTY SMEAR
// ====================================================

uniform float bleed_amount :
	hint_range(0.0, 1.0) = 0.0;

uniform float bleed_length :
	hint_range(0.0, 0.3) = 0.08;

uniform float bleed_distortion :
	hint_range(0.0, 0.1) = 0.025;

uniform float bleed_noise_scale :
	hint_range(1.0, 100.0) = 18.0;

uniform float bleed_noise_speed :
	hint_range(0.0, 10.0) = 1.2;

uniform float bleed_difference_threshold :
	hint_range(0.0, 1.0) = 0.06;

uniform float bleed_difference_softness :
	hint_range(0.001, 0.5) = 0.20;

uniform float bleed_static :
	hint_range(0.0, 1.0) = 0.12;

uniform float bleed_vertical_bias :
	hint_range(-1.0, 1.0) = 0.35;

// ====================================================


float hash(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);

	return fract(
		(p.x + p.y) * p.z
	);
}
float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);

	f = f * f * (3.0 - 2.0 * f);

	float a = hash(vec3(i, 11.0));
	float b = hash(vec3(i + vec2(1.0, 0.0), 11.0));
	float c = hash(vec3(i + vec2(0.0, 1.0), 11.0));
	float d = hash(vec3(i + vec2(1.0, 1.0), 11.0));

	return mix(
		mix(a, b, f.x),
		mix(c, d, f.x),
		f.y
	);
}


float get_luminance(vec3 c) {
	return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

void fragment() {
	vec2 uv = SCREEN_UV;

	vec3 current = texture(
		screen_texture,
		uv
	).rgb;

	vec3 color = current;


	// ==================================================
	// 1. REMANENCE
	// ==================================================

	if (persistence_amount > 0.0) {
		vec3 history = texture(
			history_texture,
			uv
		).rgb;

		history *= persistence_brightness;

		color = mix(
			color,
			history,
			persistence_amount
		);
	}


	// ==================================================
	// 2. MELT
	// ==================================================

	if (melt_amount > 0.0) {
		// Une valeur différente par colonne.
		float column = floor(
			uv.x * melt_columns
		);

		float time_frame = mod(
			floor(TIME * melt_speed * 12.0),
			512.0
		);

		float random_column = hash(
			vec3(
				column,
				time_frame,
				17.0
			)
		);

		float offset =
			random_column
			* melt_distance
			* melt_amount;

		vec2 melt_uv = uv;

		// Ancienne image qui "coule" verticalement.
		melt_uv.y -= offset;


		// Plusieurs samples = petite trainée verticale.
		vec3 melt_color = vec3(0.0);

		melt_color += texture(
			history_texture,
			melt_uv
		).rgb;

		melt_color += texture(
			history_texture,
			melt_uv + vec2(0.0, offset * 0.35)
		).rgb;

		melt_color += texture(
			history_texture,
			melt_uv + vec2(0.0, offset * 0.70)
		).rgb;

		melt_color /= 3.0;


		color = mix(
			color,
			melt_color,
			melt_amount
		);
	}

	// ==================================================
	// 2b. LIQUID MELT / DRIP MELT
	// ==================================================

	if (liquid_melt_amount > 0.0) {
		float column_base = floor(uv.x * liquid_melt_columns);

		// Permet des colonnes un peu irrégulières.
		float width_noise = hash(vec3(column_base, 91.0, 17.0));
		float column = floor(
			uv.x * (
				liquid_melt_columns
				+ (width_noise - 0.5) * liquid_melt_width_jitter
			)
		);

		// Chaque colonne a sa propre "timeline".
		float time_frame = mod(
			floor(TIME * liquid_melt_speed * 20.0),
			512.0
		);

		float col_seed = hash(vec3(column, 13.0, 41.0));
		float active_seed = hash(vec3(column, time_frame, 73.0));

		// Certaines colonnes seulement deviennent liquides.
		float active = step(
			1.0 - liquid_melt_density,
			active_seed
		);

		// Position de la tête de coulure.
		float drip_head = fract(
			TIME * liquid_melt_speed * (0.35 + col_seed * 0.9)
			+ col_seed * 3.7
		);

		// Longueur de la coulure.
		float drip_length =
			liquid_melt_length
			* (0.5 + col_seed * 0.8);

		// Zone affectée : sous la tête, sur une certaine longueur.
		float local_y = uv.y - drip_head;

		float in_drip = step(0.0, local_y) * step(local_y, drip_length);

		float drip_mask = active * in_drip * liquid_melt_amount;

		if (drip_mask > 0.0) {
			// Progression dans la coulure.
			float t = clamp(local_y / max(drip_length, 0.0001), 0.0, 1.0);

			// Plus on descend, plus l'image est tirée vers le bas.
			float pull = t * liquid_melt_pull * liquid_melt_amount;

			// On remonte l'UV source pour "étirer" l'image.
			vec2 melt_uv = uv;
			melt_uv.y -= pull;

			// On smear verticalement la source.
			vec3 drip_color = vec3(0.0);

			float smear_strength = liquid_melt_smear;

			for (int i = 0; i < 5; i++) {
				float fi = float(i) / 4.0;

				vec2 sample_uv = melt_uv;
				sample_uv.y -= fi * pull * smear_strength * 0.2;

				drip_color += texture(
					history_texture,
					sample_uv
				).rgb;
			}

			drip_color /= 5.0;

			// Bord doux, plus organique.
			float soft_mask = smoothstep(0.0, 0.15, t)
				* (1.0 - smoothstep(0.75, 1.0, t));

			// En fin de coulure, on garde plus de traînée.
			soft_mask = max(soft_mask, t * 0.35);

			color = mix(
				color,
				drip_color,
				drip_mask * soft_mask
			);
		}
	}
// ==================================================
// TEMPORAL BLEED / OLD IMAGE BLEEDING THROUGH
// ==================================================

if (bleed_amount > 0.0) {

	vec3 old_frame = texture(
		history_texture,
		uv
	).rgb;


	// --------------------------------------------------
	// Détecte ce qui a changé depuis l'ancienne image
	// --------------------------------------------------

	float difference = length(
		color - old_frame
	);

	float difference_mask = smoothstep(
		bleed_difference_threshold,
		bleed_difference_threshold + bleed_difference_softness,
		difference
	);


	// --------------------------------------------------
	// Champ de déformation lent et crade
	// --------------------------------------------------

	float wrapped_time = mod(
		TIME * bleed_noise_speed,
		256.0
	);

	float n1 = value_noise(
		uv * bleed_noise_scale
		+ vec2(0.0, wrapped_time)
	);

	float n2 = value_noise(
		uv * bleed_noise_scale * 0.61
		+ vec2(wrapped_time * 0.37, 41.7)
	);


	vec2 flow = vec2(
		n1 - 0.5,
		(n2 - 0.5) + bleed_vertical_bias
	);

	flow *= bleed_distortion;


	// --------------------------------------------------
	// Ancienne image étirée / saignée
	// --------------------------------------------------

	vec3 smear = vec3(0.0);

	smear += texture(
		history_texture,
		uv + flow
	).rgb;

	smear += texture(
		history_texture,
		uv + flow * 1.8
	).rgb;

	smear += texture(
		history_texture,
		uv + flow * 2.8
	).rgb;

	smear += texture(
		history_texture,
		uv + flow * 4.2
	).rgb;

	smear += texture(
		history_texture,
		uv + flow * 6.0
	).rgb;

	smear /= 5.0;


	// --------------------------------------------------
	// Longues traînées supplémentaires
	// --------------------------------------------------

	vec2 stretch_direction = normalize(
		flow + vec2(0.0001)
	);

	vec2 stretch =
		stretch_direction
		* bleed_length;

	vec3 long_bleed = vec3(0.0);

	long_bleed += texture(
		history_texture,
		uv + stretch * 0.15
	).rgb;

	long_bleed += texture(
		history_texture,
		uv + stretch * 0.35
	).rgb;

	long_bleed += texture(
		history_texture,
		uv + stretch * 0.60
	).rgb;

	long_bleed += texture(
		history_texture,
		uv + stretch
	).rgb;

	long_bleed *= 0.25;


	// --------------------------------------------------
	// Friture irrégulière dans le bleed
	// --------------------------------------------------

	vec2 pixel = floor(
		uv / SCREEN_PIXEL_SIZE
	);

	float frame = mod(
		floor(TIME * 18.0),
		512.0
	);

	float static_noise = hash(
		vec3(pixel, frame)
	);

	static_noise =
		static_noise * 2.0 - 1.0;


	// --------------------------------------------------
	// Mélange final
	// --------------------------------------------------

	vec3 bleeding = mix(
		smear,
		long_bleed,
		0.55
	);

	bleeding +=
		static_noise
		* bleed_static
		* difference_mask;


	float mask =
		difference_mask
		* bleed_amount;


	color = mix(
		color,
		bleeding,
		mask
	);
}
	// ==================================================
	// 3. ROLLBACK / FREEZE
	// ==================================================

	if (rollback_amount > 0.0) {
		vec3 rollback = texture(
			rollback_texture,
			uv
		).rgb;

		float rollback_mix_value = rollback_amount;

		if (rollback_flicker_amount > 0.0) {
			float flicker_frame = mod(
				floor(TIME * rollback_flicker_speed),
				512.0
			);

			// Blink régulier
			float regular_wave =
				0.5 + 0.5 * sin(
					TIME * rollback_flicker_speed * 6.283185
				);

			float regular_blink = step(
				1.0 - rollback_flicker_duty,
				regular_wave
			);

			// Blink irrégulier / sale
			float random_blink = step(
				1.0 - rollback_flicker_duty,
				hash(vec3(
					flicker_frame,
					19.0,
					51.0
				))
			);

			// 0 = régulier
			// 1 = aléatoire
			float blink = mix(
				regular_blink,
				random_blink,
				rollback_flicker_randomness
			);

			// Quand blink = 0 -> image actuelle
			// Quand blink = 1 -> rollback
			rollback_mix_value *= mix(
				1.0,
				blink,
				rollback_flicker_amount
			);
		}

		color = mix(
			color,
			rollback,
			rollback_mix_value
		);
	}

	// ==================================================
	// 4. RGB CHANNEL SHIFT
	// ==================================================

	if (channel_shift_amount > 0.0) {
		vec2 offset =
			vec2(SCREEN_PIXEL_SIZE.x, 0.0)
			* channel_shift_pixels
			* channel_shift_amount;

		float r = texture(
			screen_texture,
			uv + offset
		).r;

		float g = color.g;

		float b = texture(
			screen_texture,
			uv - offset
		).b;

		vec3 shifted = vec3(
			r,
			g,
			b
		);

		color = mix(
			color,
			shifted,
			channel_shift_amount
		);
	}


	// ==================================================
	// 5. DIGITAL BLOCK NOISE
	// ==================================================

	if (noise_amount > 0.0) {
		vec2 pixel_coord =
			floor(uv / SCREEN_PIXEL_SIZE);

		vec2 block_coord =
			floor(pixel_coord / noise_block_size);

		float frame = mod(
			floor(TIME * noise_fps),
			512.0
		);

		float random_value = hash(
			vec3(
				block_coord,
				frame
			)
		);

		float active = step(
			1.0 - noise_density,
			random_value
		);

		vec3 random_color = vec3(
			hash(vec3(block_coord, frame + 11.0)),
			hash(vec3(block_coord, frame + 37.0)),
			hash(vec3(block_coord, frame + 73.0))
		);

		random_color =
			random_color * 2.0 - 1.0;

		color +=
			random_color
			* active
			* noise_strength
			* noise_amount;
	}


	COLOR = vec4(color, 1.0);
}