varying highp vec4 var_position;
varying mediump vec3 var_normal;
varying mediump vec2 var_texcoord0;

uniform lowp sampler2D tex0;
uniform lowp vec4 tint;

void main()
{
    vec4 tex_color = texture2D(tex0, var_texcoord0.xy);
    if (tex_color.a < 0.1)
    {
        discard;
    }
    vec3 final_rgb;
    if (tint.r > 1.2 || tint.g > 1.2 || tint.b > 1.2)
    {
        // Self-illuminated emissive tint (for tracers)
        final_rgb = tex_color.rgb * tint.rgb;
    }
    else
    {
        vec3 n = normalize(var_normal);
        // Fixed directional sunlight in view space approximation using world-ish up-front vector
        vec3 light_dir = normalize(vec3(0.45, 0.85, 0.55));
        float diff = max(dot(n, light_dir), 0.0);
        float ambient = 0.52;
        float shade = min(ambient + diff * 0.55, 1.0);
        final_rgb = tex_color.rgb * tint.rgb * shade;
    }
    gl_FragColor = vec4(final_rgb, tex_color.a * min(tint.a, 1.0));
}
