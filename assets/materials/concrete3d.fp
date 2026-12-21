varying highp vec4 var_position;
varying mediump vec3 var_normal;
varying mediump vec2 var_texcoord0;

uniform lowp sampler2D tex0;
uniform lowp vec4 tint;

void main()
{
    vec2 uv = var_texcoord0.xy * 1.5;
    vec3 tex_col = texture2D(tex0, uv).rgb;

    // Derive crisp bump normals & crevice AO from the high-res mipmapped concrete texture
    float eps = 0.004;
    float h0 = dot(tex_col, vec3(0.30, 0.59, 0.11));
    float hx = dot(texture2D(tex0, uv + vec2(eps, 0.0)).rgb, vec3(0.30, 0.59, 0.11));
    float hy = dot(texture2D(tex0, uv + vec2(0.0, eps)).rgb, vec3(0.30, 0.59, 0.11));

    vec3 n = normalize(var_normal + vec3((h0 - hx) * 6.5, (h0 - hy) * 6.5, 0.0));
    vec3 light_dir = normalize(vec3(0.45, 0.85, 0.55));
    float ndl = dot(n, light_dir);
    float diff = max(ndl, 0.0);
    float shadow = smoothstep(-0.18, 0.25, ndl);
    float ao = clamp(0.76 + h0 * 0.45, 0.65, 1.05);

    // Subtle dirt/grime weathering near the bottom of the barrier
    float grime = smoothstep(0.38, 0.0, var_texcoord0.y);
    vec3 albedo = mix(tex_col, tex_col * vec3(0.68, 0.64, 0.56), grime * 0.55) * tint.rgb;

    vec3 ambient = mix(vec3(0.26, 0.29, 0.34), vec3(0.44, 0.46, 0.48), clamp(n.y * 0.5 + 0.5, 0.0, 1.0));
    vec3 sun = vec3(0.82, 0.79, 0.72) * diff * shadow;
    vec3 shade = clamp(ambient + sun, vec3(0.22), vec3(1.15)) * ao;

    gl_FragColor = vec4(albedo * shade, 1.0);
}
