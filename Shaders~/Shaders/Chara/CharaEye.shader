Shader "CustomRP/Chara/CharaEye"
{
    Properties
    {
        _BaseMap ("Base Texture", 2D) = "white" { }
        _BaseColor ("Color White", Color) = (1,1,1,1)
        _BlackColor ("Color Black", Color) = (0,0,0,0)
        _UvCameraFollowRateX ("UV Camera Follow Rate X", Range(-1, 1)) = 0.05
        _UvCameraFollowRateY ("UV Camera Follow Rate Y", Range(-1, 1)) = 0.05
        _DecalCenterX ("Decal Center X", Float) = 0.5
        _DecalCenterY ("Decal Center Y", Float) = 0.5
        _DecalScale ("Decal Scale", Range(0, 1)) = 0.1
        [Toggle(_USE_UV_NOISE)] _UseBaseNoise ("UV Noise", Float) = 0
        [KeywordEnum(NONE,STD,ADD)] TEX1_OP ("Texture1 Operator", Float) = 0
        _DecalTex1 ("Decal Texture 1", 2D) = "black" { }
        _DecalColor1 ("Decal Color 1", Color) = (1,1,1,1)
        _DecalCenterX1 ("Decal Center X1", Float) = 0.5
        _DecalCenterY1 ("Decal Center Y1", Float) = 0.5
        _DecalScale1 ("Decal Scale1", Range(0, 1)) = 0.1
        [Toggle(_USE_UV_NOISE1)] _UseBaseNoise1 ("UV Noise 1", Float) = 1
        [KeywordEnum(NONE,STD,ADD)] TEX2_OP ("Texture2 Operator", Float) = 0
        _DecalTex2 ("Decal Texture 2", 2D) = "black" { }
        _DecalColor2 ("Decal Color 2", Color) = (1,1,1,1)
        _DecalCenterX2 ("Decal Center X2", Float) = 0.5
        _DecalCenterY2 ("Decal Center Y2", Float) = 0.5
        _DecalScale2 ("Decal Scale2", Range(0, 1)) = 0.1
        [Toggle(_USE_UV_NOISE2)] _UseBaseNoise2 ("UV Noise 2", Float) = 1
        [KeywordEnum(NONE,STD,ADD)] TEX3_OP ("Texture3 Operator", Float) = 0
        _DecalTex3 ("Decal Texture 3", 2D) = "black" { }
        _DecalColor3 ("Decal Color 3", Color) = (1,1,1,1)
        _DecalCenterX3 ("Decal Center X3", Float) = 0.5
        _DecalCenterY3 ("Decal Center Y3", Float) = 0.5
        _DecalScale3 ("Decal Scale3", Range(0, 1)) = 0.1
        [Toggle(_USE_UV_NOISE3)] _UseBaseNoise3 ("UV Noise 3", Float) = 1
        [KeywordEnum(NONE,STD,ADD)] TEX4_OP ("Texture4 Operator", Float) = 0
        _DecalTex4 ("Decal Texture 4", 2D) = "black" { }
        _DecalColor4 ("Decal Color 4", Color) = (1,1,1,1)
        _DecalCenterX4 ("Decal Center X4", Float) = 0.5
        _DecalCenterY4 ("Decal Center Y4", Float) = 0.5
        _DecalScale4 ("Decal Scale4", Range(0, 1)) = 0.1
        [Toggle(_USE_UV_NOISE4)] _UseBaseNoise4 ("UV Noise 4", Float) = 1
        _DecalRate ("Decal Rate", Range(0, 1)) = 0
        _LightColorToWhite ("Light Color To White", Range(0, 1)) = 0
        _LightShadowToWhite ("Light Shadow To White", Range(0, 1)) = 0
        [Toggle(_KEY_DITHER_ALPHA)] _Key_DitherAlpha ("Dither Alpha", Float) = 0
        _DitherAlphaValue ("Dither Alpha Value", Range(0, 1)) = 1
        _Preset ("Preset", Float) = 0
    }
    SubShader
    {
        Tags {"RenderPipeline"="UniversalPipeline" "RenderType"="Opaque" "Queue"="AlphaTest+20" "IgnoreProjector"="True"}

        HLSLINCLUDE
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            #include "Assets/Share/CustomRP/Shaders/Chara/CharaLight.hlsl"
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Shadows.hlsl"

        #if defined(_CUSTOM_SHADOWS)
            #ifndef PC_CHARA_LIGHT_INCLUDED
                float4 _CharaLightColor;
            #endif
            TEXTURE2D_SHADOW(_CustomShadowmapTexture); SAMPLER_CMP(sampler_CustomShadowmapTexture);
            float4x4 _CustomShadowLightWorldToShadow[1];
            float4 _CustomShadowOffset0;
            float4 _CustomShadowOffset1;
            float4 _CustomShadowOffset2;
            float4 _CustomShadowOffset3;
            float4 _CustomShadowParams;

            float CharaCustomShadow(float3 positionWS)
            {
                float3 c = mul(_CustomShadowLightWorldToShadow[0], float4(positionWS, 1.0)).xyz;
                float s = 0.25 * (SAMPLE_TEXTURE2D_SHADOW(_CustomShadowmapTexture, sampler_CustomShadowmapTexture, c + _CustomShadowOffset0.xyz)
                                + SAMPLE_TEXTURE2D_SHADOW(_CustomShadowmapTexture, sampler_CustomShadowmapTexture, c + _CustomShadowOffset1.xyz)
                                + SAMPLE_TEXTURE2D_SHADOW(_CustomShadowmapTexture, sampler_CustomShadowmapTexture, c + _CustomShadowOffset2.xyz)
                                + SAMPLE_TEXTURE2D_SHADOW(_CustomShadowmapTexture, sampler_CustomShadowmapTexture, c + _CustomShadowOffset3.xyz));
                s = (c.z <= 0.0 || c.z >= 1.0) ? 1.0 : lerp(1.0, s, _CustomShadowParams.x);
                float3 d = positionWS - _WorldSpaceCameraPos;
                float fade = saturate(dot(d, d) * _MainLightShadowParams.z + _MainLightShadowParams.w);
                s = lerp(s, 1.0, fade * fade);
                return lerp(s, 1.0, _CharaLightColor.w);
            }
        #endif

        TEXTURE2D(_BaseMap);   SAMPLER(sampler_BaseMap);
        TEXTURE2D(_DecalTex1); SAMPLER(sampler_DecalTex1);
        TEXTURE2D(_DecalTex2); SAMPLER(sampler_DecalTex2);
        TEXTURE2D(_DecalTex3); SAMPLER(sampler_DecalTex3);
        TEXTURE2D(_DecalTex4); SAMPLER(sampler_DecalTex4);
        float4 _CustomExposure;
        uniform real _DitherAlphaValue;

        CBUFFER_START(UnityPerMaterial)
        uniform real4 _BaseColor;
        uniform real4 _BlackColor;
        uniform real4 _DecalColor1;
        uniform real4 _DecalColor2;
        uniform real4 _DecalColor3;
        uniform real4 _DecalColor4;

        uniform real _DecalScale1;
        uniform real _DecalScale2;
        uniform real _DecalScale3;
        uniform real _DecalScale4;

        uniform real _DecalCenterX1;
        uniform real _DecalCenterY1;
        uniform real _DecalCenterX2;
        uniform real _DecalCenterY2;
        uniform real _DecalCenterX3;
        uniform real _DecalCenterY3;
        uniform real _DecalCenterX4;
        uniform real _DecalCenterY4;
        uniform real _DecalRate;

        uniform float4 _BaseMap_ST;
        uniform float _UvCameraFollowRateX;
        uniform float _UvCameraFollowRateY;
        uniform real _LightColorToWhite;
        uniform real _LightShadowToWhite;
        CBUFFER_END

        float2 NoiseUV(float2 uv, float2 center, float scale)
        {
            return (uv - center) * (1.0 + scale * (sin(_Time.w * 9.0) - 1.0)) + center;
        }

        float3 DecalAdd(float3 color, float3 decal, float3 tint)
        {
            return color + decal * tint * _DecalRate;
        }

        float3 DecalStd(float3 color, float3 decal, float3 tint)
        {
            return lerp(color, decal * tint, decal.r * _DecalRate);
        }

        real DitherClip(real ditherAlpha, real2 positionPixel)
        {
            real DITHER_THRESHOLDS[16] =
            {
                1.0 / 17.0,  9.0 / 17.0,  3.0 / 17.0, 11.0 / 17.0,
                13.0 / 17.0,  5.0 / 17.0, 15.0 / 17.0,  7.0 / 17.0,
                4.0 / 17.0, 12.0 / 17.0,  2.0 / 17.0, 10.0 / 17.0,
                16.0 / 17.0,  8.0 / 17.0, 14.0 / 17.0,  6.0 / 17.0
            };
            uint index = (uint(positionPixel.x) % 4) * 4 + uint(positionPixel.y) % 4;
            clip(ditherAlpha - DITHER_THRESHOLDS[index]);
            return 0;
        }

        struct VertexInput
        {
            real3 positionOS  : POSITION;
            real2 uv0         : TEXCOORD0;
        };

        struct VertexOutput
        {
            real4 positionCS  : SV_POSITION;
            float2 uv         : TEXCOORD3;
            float3 positionWS : TEXCOORD0;
            float fogFactor   : TEXCOORD4;
        };

        VertexOutput vert(VertexInput i)
        {
            VertexOutput o = (VertexOutput)0;
            o.positionCS = TransformObjectToHClip(i.positionOS);
            o.positionWS = TransformObjectToWorld(i.positionOS);
            o.uv = i.uv0 * _BaseMap_ST.xy + _BaseMap_ST.zw;
            o.fogFactor = ComputeFogFactor(o.positionCS.z);
            return o;
        }

        real4 frag(VertexOutput i):SV_TARGET
        {
            // 坐标准备
            real2 positionPixel = i.positionCS.xy;
            
            // 向量准备
            Light mainLight = GetCharaLight();

            float3 camOS = normalize(TransformWorldToObject(_WorldSpaceCameraPos));
            float2 uv = i.uv + float2(camOS.x * _UvCameraFollowRateX, -camOS.y * _UvCameraFollowRateY);

            float4 baseMap = SAMPLE_TEXTURE2D(_BaseMap, sampler_BaseMap, uv);
            float4 color = lerp(_BlackColor, _BaseColor, baseMap);

            float2 uv1 = uv, uv2 = uv, uv3 = uv, uv4 = uv;
            #if defined(_USE_UV_NOISE1)
                uv1 = NoiseUV(uv, float2(_DecalCenterX1, _DecalCenterY1), _DecalScale1);
            #endif
            #if defined(_USE_UV_NOISE2)
                uv2 = NoiseUV(uv, float2(_DecalCenterX2, _DecalCenterY2), _DecalScale2);
            #endif
            #if defined(_USE_UV_NOISE3)
                uv3 = NoiseUV(uv, float2(_DecalCenterX3, _DecalCenterY3), _DecalScale3);
            #endif
            #if defined(_USE_UV_NOISE4)
                uv4 = NoiseUV(uv, float2(_DecalCenterX4, _DecalCenterY4), _DecalScale4);
            #endif

            #if defined(TEX1_OP_ADD)
                color.rgb = DecalAdd(color.rgb, SAMPLE_TEXTURE2D(_DecalTex1, sampler_DecalTex1, uv1).rgb, _DecalColor1.rgb);
            #elif defined(TEX1_OP_STD)
                color.rgb = DecalStd(color.rgb, SAMPLE_TEXTURE2D(_DecalTex1, sampler_DecalTex1, uv1).rgb, _DecalColor1.rgb);
            #endif
            #if defined(TEX2_OP_ADD)
                color.rgb = DecalAdd(color.rgb, SAMPLE_TEXTURE2D(_DecalTex2, sampler_DecalTex2, uv2).rgb, _DecalColor2.rgb);
            #elif defined(TEX2_OP_STD)
                color.rgb = DecalStd(color.rgb, SAMPLE_TEXTURE2D(_DecalTex2, sampler_DecalTex2, uv2).rgb, _DecalColor2.rgb);
            #endif
            #if defined(TEX3_OP_STD)
                color.rgb = DecalStd(color.rgb, SAMPLE_TEXTURE2D(_DecalTex3, sampler_DecalTex3, uv3).rgb, _DecalColor3.rgb);
            #endif
            #if defined(TEX4_OP_STD)
                color.rgb = DecalStd(color.rgb, SAMPLE_TEXTURE2D(_DecalTex4, sampler_DecalTex4, uv4).rgb, _DecalColor4.rgb);
            #endif

            float3 lightColor = lerp(mainLight.color, float3(1, 1, 1), _LightColorToWhite);
            #if defined(_CUSTOM_SHADOWS)
                lightColor *= lerp(CharaCustomShadow(i.positionWS), 1.0, _LightShadowToWhite);
            #endif
            real3 finalColor = color.rgb * lightColor;
            finalColor = lerp(MixFog(finalColor, i.fogFactor), finalColor, _DrawObjectPassData.z);

            real finalAlpha = color.a;
            DitherClip(_DitherAlphaValue, positionPixel);
            return real4(finalColor * _CustomExposure.y, finalAlpha);
        }
        ENDHLSL

        pass
        {
            Name "Forward"
            Tags {"LightMode"="UniversalForward"}
            //"LIGHTMODE" = "CharaEyeForward"

            Blend SrcAlpha OneMinusSrcAlpha  //, SrcAlpha OneMinusSrcAlpha //原Shader里额外写了一个混合，不知道原理
            ColorMask RGB 0
            ZWrite Off

            HLSLPROGRAM

            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS_CASCADE
            #pragma multi_compile _ _SHADOWS_SOFT
            #pragma multi_compile_fog
            #pragma multi_compile _ _CUSTOM_SHADOWS
            #pragma shader_feature_local TEX1_OP_NONE TEX1_OP_STD TEX1_OP_ADD
            #pragma shader_feature_local TEX2_OP_NONE TEX2_OP_STD TEX2_OP_ADD
            #pragma shader_feature_local TEX3_OP_NONE TEX3_OP_STD
            #pragma shader_feature_local TEX4_OP_NONE TEX4_OP_STD
            #pragma shader_feature_local _USE_UV_NOISE1
            #pragma shader_feature_local _USE_UV_NOISE2
            #pragma shader_feature_local _USE_UV_NOISE3
            #pragma shader_feature_local _USE_UV_NOISE4

            #pragma vertex vert
            #pragma fragment frag

            ENDHLSL
        }
    }
    
    Fallback "Hidden/Universal Render Pipeline/FallbackError"
}
