varying highp vec3 var_local_pos;
varying highp vec3 var_world_pos;
varying mediump vec3 var_view_normal;
varying mediump vec3 var_world_normal;

uniform lowp vec4 tint;

// Compact 3D value noise + FBM for seamless volumetric cloud wisps
// Safe for WebGL mediump/highp: avoids >65504 overflow in hash3
highp float hash3(highp vec3 p)
{
    p = fract(p * 0.1031);
    p += dot(p, p.zyx + 31.32);
    return fract((p.x + p.y) * p.z);
}

highp float noise3(highp vec3 x)
{
    highp vec3 i = floor(x);
    highp vec3 f = fract(x);
    f = f * f * (3.0 - 2.0 * f);

    return mix(
        mix(mix(hash3(i + vec3(0.0, 0.0, 0.0)), hash3(i + vec3(1.0, 0.0, 0.0)), f.x),
            mix(hash3(i + vec3(0.0, 1.0, 0.0)), hash3(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
        mix(mix(hash3(i + vec3(0.0, 0.0, 1.0)), hash3(i + vec3(1.0, 0.0, 1.0)), f.x),
            mix(hash3(i + vec3(0.0, 1.0, 1.0)), hash3(i + vec3(1.0, 1.0, 1.0)), f.x), f.y),
        f.z
    );
}

highp float fbm(highp vec3 p)
{
    highp float v = 0.0;
    highp float a = 0.5;
    for (int i = 0; i < 4; i++) {
        v += a * noise3(p);
        p = p * 2.03 + vec3(13.1, 7.7, 5.3);
        a *= 0.5;
    }
    return v;
}

void main()
{
    // Seed variation from world position so each puff looks distinct
    vec3 seed = floor(var_world_pos * 0.08) * 1.37;
    vec3 sample_pos = var_local_pos * 2.2 + seed;

    float n = fbm(sample_pos);
    float facing = clamp(abs(normalize(var_view_normal).z), 0.0, 1.0);

    // Volumetric density: soft edge falloff modulated by 3D FBM noise
    float edge_soft = smoothstep(0.08, 0.78, facing);
    float density = smoothstep(0.28, 0.78, n * 0.75 + facing * 0.55) * edge_soft;
    float alpha = clamp(density * 0.92 * tint.a, 0.0, 0.92);
    if (alpha < 0.02) {
        discard;
    }

    // Directional sun lighting with darker shaded underside + fake self-shadowing
    vec3 sun_dir = normalize(vec3(0.45, 0.78, 0.42));
    vec3 wn = normalize(var_world_normal);
    float ndl = clamp(dot(wn, sun_dir) * 0.5 + 0.5, 0.0, 1.0);
    float underside = smoothstep(-0.35, 0.45, wn.y);
    float n_sun = fbm(sample_pos + sun_dir * 0.45);
    float transmittance = exp(-max(0.0, n_sun - 0.35) * 2.4);

    float light = mix(0.18, 1.0, (ndl * 0.55 + underside * 0.30) * 0.78 + transmittance * 0.22);
    // Subtle silver-lining glow near wispy outer edges
    float rim = pow(1.0 - facing, 2.0) * ndl * 0.22;

    vec3 shadow_col = vec3(0.32, 0.38, 0.48);
    vec3 lit_col = vec3(1.0, 0.99, 0.96) * tint.rgb;
    vec3 col = mix(shadow_col, lit_col, clamp(light + rim, 0.0, 1.0));

    gl_FragColor = vec4(col, alpha);
}
