Shader "CustomRP/Chara/CharaBrow"
{
    Properties
    {
        _BaseMap ("Texture", 2D) = "white" { }
		_BaseColor ("BaseColor", Color) = (1,1,1,1)
		[HDR] _EmissionColor ("Emission Color", Color) = (0,0,0,1)
		_ShadowColor ("ShadowColor", Color) = (1,1,1,1)
		_ShadowAddColor ("Shadow Add Color", Color) = (0,0,0,1)
		_LightColorToWhite ("Light Color To White", Range(0, 1)) = 0
		_LightShadowToWhite ("Light Shadow To White", Range(0, 1)) = 0
		[Toggle(_KEY_ENGAGE)] _Key_Engage ("Engage", Float) = 0
		_EngageEmissionColor ("Engage Emission Color", Color) = (0.314,0.314,0.47,1)
		[Toggle(_KEY_DITHER_ALPHA)] _Key_DitherAlpha ("Dither Alpha", Float) = 0
		_DitherAlphaValue ("Dither Alpha Value", Range(0, 1)) = 1
		_StencilGroup ("Stencil Group", Float) = 1
		_Preset ("Preset", Float) = 0
    }
    SubShader
    {
        Tags {"RenderPipeline"="UniversalPipeline" "RenderType"="Opaque" "IgnoreProjector"="True"}

        HLSLINCLUDE
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            #include "Assets/Share/CustomRP/Shaders/Chara/CharaLight.hlsl"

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

        // 公共寄存器
        SAMPLER(sampler_LinearClamp);
        SAMPLER(sampler_LinearRepeat);
        SAMPLER(sampler_PointClamp);
        SAMPLER(sampler_PointRepeat);

        TEXTURE2D(_BaseMap);
        uniform real _DitherAlphaValue;

        float4 _CustomExposure;

        CBUFFER_START(UnityPerMaterial)
        uniform real4 _BaseColor;
        uniform real4 _GradationColor;
        uniform real _OcclusionIntensity;
        uniform real4 _AngelRingColor;
        uniform real4 _AngelRingMap_ST;
        uniform real _AngelRingOffsetU;
        uniform real _AngelRingOffsetV;
        uniform real4 _RimLightColorLight;
        uniform real4 _RimLightColorShadow;
        uniform real _RimLightBlend;
        uniform real _RimLightScale;
        uniform real _LightColorToWhite;
        uniform real _LightShadowToWhite;

        uniform float _Key_Engage;
        uniform real4 _EngageEmissionColor;
        CBUFFER_END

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
            real3 normalDirOS : NORMAL;
            real4 color       : COLOR;
            real2 uv0         : TEXCOORD0;
            real2 uv1         : TEXCOORD1;
        };

        struct VertexOutput
        {
            real4 positionCS  : SV_POSITION;
            real3 positionWS  : TEXCOORD0;
            real3 normalDirWS : TEXCOORD1;
            real4 color       : TEXCOORD2;
            real4 uv          : TEXCOORD3;
            float fogFactor   : TEXCOORD4;
        };

        VertexOutput vert(VertexInput i)
        {
            VertexOutput o = (VertexOutput)0;
            o.positionCS = TransformObjectToHClip(i.positionOS);
            o.positionWS = TransformObjectToWorld(i.positionOS);
            o.normalDirWS = TransformObjectToWorldNormal(i.normalDirOS);
            o.color = i.color;
            o.uv.xy = i.uv0;
            o.uv.zw = i.uv1;
            o.fogFactor = ComputeFogFactor(o.positionCS.z);
            return o;
        }

        real4 frag(VertexOutput i):SV_TARGET
        {
            // 坐标准备
            real3 positionWS = i.positionWS;
            real2 positionPixel = i.positionCS.xy;
            
            // 向量准备
            real3 normalDirWS = normalize(i.normalDirWS);
            real3 normalDirVS = TransformWorldToViewDir(normalDirWS, true);
            real3 viewDirWS = GetWorldSpaceNormalizeViewDir(positionWS);
            Light mainLight = GetCharaLight();
            real3 lightDirWS = normalize(mainLight.direction);

            // 向量计算
            real NL01 = dot(normalDirWS, lightDirWS) * 0.5+ 0.5;
            real NV01 = max(0.0, dot(normalDirWS, viewDirWS));

            // 贴图采样
            real4 baseMap = SAMPLE_TEXTURE2D(_BaseMap, sampler_LinearClamp, i.uv);

            // 最终混合
            real3 finalColor = baseMap.rgb * _BaseColor.rgb;
            real3 lightColor = lerp(mainLight.color, real3(1, 1, 1), _LightColorToWhite);
            #if defined(_CUSTOM_SHADOWS)
                float customShadow = CharaCustomShadow(positionWS);
                lightColor *= lerp(customShadow, 1.0, _LightShadowToWhite);
            #endif
            finalColor *= lightColor;

            if (_Key_Engage > 0.5) finalColor += _EngageEmissionColor.rgb;


            finalColor = lerp(MixFog(finalColor, i.fogFactor), finalColor, _DrawObjectPassData.z);

            real finalAlpha = 1;
            DitherClip(_DitherAlphaValue, positionPixel);
            return real4(finalColor * _CustomExposure.y, finalAlpha);
        }

        ENDHLSL

        pass
        {
            Name "Forward"
            Tags {"LightMode"="UniversalForward"}
            //"LIGHTMODE" = "CharaHairForward"

            Stencil
            {
                Comp Always
                Pass Replace
                Fail Keep
                ZFail Keep
            }

            HLSLPROGRAM

            #pragma multi_compile_fog
            #pragma multi_compile _ _CUSTOM_SHADOWS
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS_CASCADE
            #pragma multi_compile _ _SHADOWS_SOFT

            #pragma vertex vert
            #pragma fragment frag

            ENDHLSL
        }

        pass
        {
            Name "DepthOnly"
            Tags {"LightMode"="DepthOnly"}
            //"LIGHTMODE" = "CharaDepth"

            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag

            ENDHLSL
        }
    }
    
    Fallback "Hidden/Universal Render Pipeline/FallbackError"
}
