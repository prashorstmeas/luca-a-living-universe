shader_type spatial;
uniform vec4 mineral_color : source_color = vec4(0.12,0.23,0.24,1.0);
uniform float chimney = 0.0;
varying vec3 local_position;
void vertex(){
    local_position=VERTEX;
    if(chimney>0.5){
        float ridge=sin(VERTEX.y*13.0+VERTEX.x*17.0)*sin(VERTEX.z*18.0+VERTEX.y*5.0);
        VERTEX.xz*=1.0+ridge*0.055;
    }
}
void fragment(){
    float grain=sin(local_position.x*27.0+sin(local_position.z*31.0))*sin(local_position.y*32.0+local_position.z*13.0);
    float bands=0.5+0.5*sin(local_position.y*21.0+local_position.x*8.0);
    ALBEDO=mineral_color.rgb*(0.7+grain*0.12+bands*0.35);
    ROUGHNESS=0.94;
}
