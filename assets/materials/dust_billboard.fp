varying mediump vec2 var_texcoord0;

uniform lowp sampler2D tex0;
uniform lowp vec4 tint;

void main()
{
    vec4 tex_color = texture2D(tex0, var_texcoord0.xy);
    float alpha = tex_color.a * tint.a;
    if (alpha < 0.01) {
        discard;
    }
    gl_FragColor = vec4(tex_color.rgb * tint.rgb, alpha);
}
