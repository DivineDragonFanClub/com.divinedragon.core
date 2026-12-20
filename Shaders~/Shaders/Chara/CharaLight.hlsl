#ifndef PC_CHARA_LIGHT_INCLUDED
#define PC_CHARA_LIGHT_INCLUDED
float4 _CharaLightPosition;
float4 _CharaLightColor;
Light GetCharaLight(float4 shadowCoord)
{
    Light l = GetMainLight(shadowCoord);
    l.direction = _CharaLightPosition.xyz;
    l.color = _CharaLightColor.rgb;
    return l;
}
Light GetCharaLight()
{
    Light l = GetMainLight();
    l.direction = _CharaLightPosition.xyz;
    l.color = _CharaLightColor.rgb;
    return l;
}
#endif
