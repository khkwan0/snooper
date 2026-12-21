varying mediump vec2 var_texcoord0;
varying mediump float var_height;

uniform lowp sampler2D tex0;
uniform lowp vec4 tint;

void main()
{
    vec4 tex_color = texture2D(tex0, var_texcoord0.xy);
    if (tex_color.a < 0.35)
    {
        discard;
    }
    // Natural ambient occlusion: darker near the roots, sunlit at the tips
    float ao = mix(0.55, 1.08, var_height);
    gl_FragColor = vec4(tex_color.rgb * tint.rgb * ao, tex_color.a);
}
