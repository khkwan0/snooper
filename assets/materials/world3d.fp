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
        // Directional sunlight with stronger shadow contrast + cool ambient fill
        vec3 light_dir = normalize(vec3(0.45, 0.85, 0.55));
        float ndl = dot(n, light_dir);
        float diff = max(ndl, 0.0);
        // Soft terminator shadow wrap
        float shadow = smoothstep(-0.18, 0.25, ndl);
        float hemi = clamp(n.y * 0.5 + 0.5, 0.0, 1.0);
        vec3 ambient = mix(vec3(0.24, 0.28, 0.36), vec3(0.40, 0.44, 0.50), hemi);
        vec3 sun = vec3(0.76, 0.73, 0.66) * diff * shadow;
        vec3 shade = clamp(ambient + sun, vec3(0.22), vec3(1.12));
        final_rgb = tex_color.rgb * tint.rgb * shade;
    }
    gl_FragColor = vec4(final_rgb, tex_color.a * min(tint.a, 1.0));
}
