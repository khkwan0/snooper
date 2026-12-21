varying highp vec4 var_position;
varying mediump vec3 var_normal;
varying mediump vec2 var_texcoord0;
varying mediump vec2 var_wave_params;

uniform lowp sampler2D tex0;
uniform lowp vec4 tint;

void main()
{
    vec4 tex_color = texture2D(tex0, var_texcoord0.xy);
    if (tex_color.a < 0.1)
    {
        discard;
    }

    float t = var_wave_params.x;
    float wind = var_wave_params.y;
    float u = var_texcoord0.x;
    float v = var_texcoord0.y;
    float speed = 3.5 + wind * 14.0;

    // Per-pixel analytical cloth fold normal & self-shadowing from traveling waves
    float d1 = cos(u * 10.0 - t * speed + v * 2.5);
    float d2 = cos(u * 18.0 - t * speed * 1.45 - v * 1.8) * 0.45;
    float slope = (d1 + d2) * (0.35 + wind * 0.65) * u;

    // Crests catch bright sunlight, troughs self-shadow
    float wave_height = (sin(u * 10.0 - t * speed + v * 2.5) + sin(u * 18.0 - t * speed * 1.45 - v * 1.8) * 0.35) * u;
    float self_shadow = clamp(0.72 + wave_height * 0.24, 0.42, 1.0);

    vec3 n = normalize(var_normal + vec3(slope * 0.65, slope * 0.15, 0.0));
    vec3 light_dir = normalize(vec3(0.45, 0.85, 0.55));
    // Double-sided lighting so the flag looks shaded from both sides
    float diff = abs(dot(n, light_dir));
    float shade = clamp((0.36 + diff * 0.72) * self_shadow, 0.28, 1.05);

    vec3 shadow_tint = vec3(0.82, 0.86, 0.96);
    vec3 final_rgb = tex_color.rgb * tint.rgb * mix(shadow_tint, vec3(1.0), shade) * shade;
    gl_FragColor = vec4(final_rgb, tex_color.a * min(tint.a, 1.0));
}
