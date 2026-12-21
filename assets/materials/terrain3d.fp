varying highp vec4 var_position;
varying highp vec3 var_world_pos;
varying mediump vec3 var_normal;
varying mediump vec2 var_texcoord0;

uniform lowp sampler2D tex0; // ground_grass.png (mipmapped)
uniform lowp sampler2D tex1; // dirt_path.png (mipmapped)
uniform lowp vec4 tint;

float hash21(vec2 p)
{
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float vnoise(vec2 p)
{
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash21(i);
    float b = hash21(i + vec2(1.0, 0.0));
    float c = hash21(i + vec2(0.0, 1.0));
    float d = hash21(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void main()
{
    vec2 wp = var_world_pos.xz;
    mat2 rot = mat2(0.766, -0.643, 0.643, 0.766);

    // Hardware-mipmapped grass texture sampled at two rotated scales (sharp at all distances, zero flicker)
    float g_macro = vnoise(wp * 0.09);
    vec3 g1 = texture2D(tex0, wp * 0.22).rgb;
    vec3 g2 = texture2D(tex0, (rot * wp) * 0.085 + vec2(0.37, 0.71)).rgb;
    vec3 grass_albedo = mix(g1, g2, smoothstep(0.28, 0.72, g_macro)) * tint.rgb;

    // Gentle winding forest dirt path with soft shoulders and two subtle wheel ruts
    float sway = (vnoise(vec2(wp.y * 0.035, 1.7)) - 0.5) * 1.4;
    float px = wp.x + sway;
    float edge_noise = (vnoise(wp * 0.35 + vec2(2.1, 5.4)) - 0.5) * 0.9;
    float dist_center = abs(px + edge_noise);
    float path_mask = 1.0 - smoothstep(2.0, 3.6, dist_center);
    // Disable the forest dirt path when tint.w < 0.5 (e.g., level 2 urban environment)
    if (tint.w < 0.5) {
        path_mask = 0.0;
    }

    float rut_l = exp(-pow((px + 1.15) * 1.65, 2.0));
    float rut_r = exp(-pow((px - 1.15) * 1.65, 2.0));
    float ruts = clamp(rut_l + rut_r, 0.0, 1.0);

    // Hardware-mipmapped dirt texture sampled at two rotated scales (sharp at all distances, zero flicker)
    float d_macro = vnoise(wp * 0.16 + vec2(3.1, 7.3));
    vec2 duv1 = wp * 0.30;
    vec2 duv2 = (rot * wp) * 0.11 + vec2(0.51, 0.23);
    vec3 d1 = texture2D(tex1, duv1).rgb;
    vec3 d2 = texture2D(tex1, duv2).rgb;
    vec3 dirt_tex = mix(d1, d2, smoothstep(0.25, 0.75, d_macro));

    // Derive bump normals and micro self-shadowing from mipmapped dirt luminance (no flicker!)
    float eps = 0.012;
    float h0 = dot(dirt_tex, vec3(0.30, 0.59, 0.11));
    float hx = dot(mix(texture2D(tex1, duv1 + vec2(eps, 0.0)).rgb, texture2D(tex1, duv2 + vec2(eps, 0.0)).rgb, smoothstep(0.25, 0.75, d_macro)), vec3(0.30, 0.59, 0.11));
    float hz = dot(mix(texture2D(tex1, duv1 + vec2(0.0, eps)).rgb, texture2D(tex1, duv2 + vec2(0.0, eps)).rgb, smoothstep(0.25, 0.75, d_macro)), vec3(0.30, 0.59, 0.11));
    vec3 bump_n = normalize(vec3((h0 - hx) * 7.5, 1.0, (h0 - hz) * 7.5));

    // Pine-needle shoulders + slightly darker wheel ruts + subtle pebble crevice AO
    float shoulder_mask = smoothstep(1.3, 2.9, dist_center);
    vec3 pine_shoulder = vec3(0.49, 0.37, 0.25);
    vec3 dirt_albedo = mix(dirt_tex, dirt_tex * pine_shoulder * 2.05, shoulder_mask * 0.72);
    float ao = clamp(0.72 + h0 * 0.55, 0.62, 1.05);
    dirt_albedo *= (1.0 - ruts * 0.16) * ao;

    // Directional sunlight + mipmapped pebble/bump self-shadowing + subtle sheen on bright pebbles
    vec3 light_dir = normalize(vec3(0.48, 0.72, 0.50));
    float h_sun = dot(mix(texture2D(tex1, duv1 + light_dir.xz * 0.025).rgb, texture2D(tex1, duv2 + light_dir.xz * 0.025).rgb, smoothstep(0.25, 0.75, d_macro)), vec3(0.30, 0.59, 0.11));
    float self_shadow = clamp(1.0 - max(0.0, h_sun - h0) * 3.8, 0.48, 1.0);

    vec3 n = normalize(mix(var_normal, bump_n, path_mask));
    float ndl = dot(n, light_dir);
    float diff = max(ndl, 0.0);
    float shadow = smoothstep(-0.15, 0.28, ndl) * mix(1.0, self_shadow, path_mask);
    float spec = pow(max(dot(n, normalize(light_dir + vec3(0.0, 0.35, 0.9))), 0.0), 18.0) * 0.10 * smoothstep(0.55, 0.80, h0) * path_mask;
    vec3 ambient = mix(vec3(0.28, 0.31, 0.34), vec3(0.46, 0.48, 0.46), clamp(n.y * 0.5 + 0.5, 0.0, 1.0));
    vec3 sun = vec3(0.84, 0.80, 0.72) * diff * shadow;
    vec3 shade = clamp(ambient + sun, vec3(0.26), vec3(1.15));

    // Disable the forest dirt path & grass on urban levels (tint.w < 0.5)
    vec3 ground_albedo = mix(grass_albedo, dirt_albedo, path_mask);
    if (tint.w < 0.5) {
        // Dark weathered urban asphalt using mipmapped dirt luminance for subtle grain
        float asp_luma = dot(dirt_tex, vec3(0.30, 0.59, 0.11));
        ground_albedo = vec3(0.18, 0.19, 0.21) * (0.78 + asp_luma * 0.65);
    }
    gl_FragColor = vec4(ground_albedo * shade + vec3(spec) * path_mask, 1.0);
}
