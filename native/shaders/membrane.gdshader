shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;
uniform vec4 tint : source_color = vec4(0.45,0.9,0.7,1.0);
uniform float thickness = 0.22;
uniform float motion = 1.0;
void vertex(){ VERTEX += NORMAL * sin(VERTEX.y*12.0 + TIME*1.6*motion)*0.004*motion; }
void fragment(){
    float rim=pow(1.0-abs(dot(normalize(NORMAL),normalize(VIEW))),2.2);
    ALBEDO=tint.rgb*0.55;
    EMISSION=tint.rgb*(0.12+rim*0.8);
    ROUGHNESS=0.3;
    ALPHA=clamp(thickness+rim*0.55,0.08,0.85);
}
