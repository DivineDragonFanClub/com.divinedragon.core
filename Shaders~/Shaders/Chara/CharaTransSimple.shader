Shader "CustomRP/Chara/CharaTransSimple" {
    Properties {
        _BaseColor ("Color", Color) = (0.7,0.7,0.7,1)
        _RimLightColor ("RimLightColor", Color) = (0.2,0.2,0.2,1)
        _RimLightPower ("RimLightPower", Float) = 0.25
        _Matcap1 ("Matcap1", 2D) = "black" { }
        _Matcap2 ("Matcap2", 2D) = "black" { }
        _Matcap1Scale ("Matcap1Scale", Float) = 1
        _Matcap2Scale ("Matcap2Scale", Float) = 1
        _ReflectionPower ("ReflectionPower", Float) = 3
        _Transparency ("Transparency", Range(0, 1)) = 0.25
        _GradationColor ("GradationColor", Color) = (1,1,1,1)
        _LightColorToWhite ("Light Color To White", Range(0, 1)) = 0
        _LightShadowToWhite ("Light Shadow To White", Range(0, 1)) = 0
        [Toggle(_KEY_DITHER_ALPHA)] _Key_DitherAlpha ("Dither Alpha", Float) = 0
        _DitherAlphaValue ("Dither Alpha Value", Range(0, 1)) = 1
    }
    SubShader
    {
        Tags {"RenderPipeline"="UniversalPipeline" "RenderType"="Opaque" "IgnoreProjector"="True" "Queue"="Transparent"}
        LOD 300

        HLSLINCLUDE
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            #include "Assets/Share/CustomRP/Shaders/Chara/CharaLight.hlsl"

        TEXTURE2D(_Matcap1);              SAMPLER(sampler_Matcap1);
        TEXTURE2D(_Matcap2);              SAMPLER(sampler_Matcap2);
        TEXTURE2D(_CameraOpaqueTexture);  SAMPLER(sampler_CameraOpaqueTexture);
        float4 _CustomExposure;

        CBUFFER_START(UnityPerMaterial)
        float4 _BaseColor;
        float4 _RimLightColor;
        float4 _GradationColor;
        float _RimLightPower;
        float _Matcap1Scale;
        float _Matcap2Scale;
        float _ReflectionPower;
        float _Transparency;
        float _LightColorToWhite;
        float _LightShadowToWhite;
        float _DitherAlphaValue;
        CBUFFER_END

        void DitherClip(float ditherAlpha, float2 positionPixel)
        {
            float DITHER_THRESHOLDS[16] =
            {
                1.0 / 17.0,  9.0 / 17.0,  3.0 / 17.0, 11.0 / 17.0,
                13.0 / 17.0,  5.0 / 17.0, 15.0 / 17.0,  7.0 / 17.0,
                4.0 / 17.0, 12.0 / 17.0,  2.0 / 17.0, 10.0 / 17.0,
                16.0 / 17.0,  8.0 / 17.0, 14.0 / 17.0,  6.0 / 17.0
            };
            uint index = (uint(positionPixel.x) % 4) * 4 + uint(positionPixel.y) % 4;
            clip(ditherAlpha - DITHER_THRESHOLDS[index]);
        }

        struct VertexInput
        {
            float3 positionOS : POSITION;
            float3 normalOS   : NORMAL;
        };

        struct VertexOutput
        {
            float4 positionCS : SV_POSITION;
            float3 normalWS   : TEXCOORD0;
            float3 viewWS     : TEXCOORD1;
            float4 screenPos  : TEXCOORD2;
            float  fogFactor  : TEXCOORD3;
        };

        VertexOutput vert(VertexInput i)
        {
            VertexOutput o = (VertexOutput)0;
            float3 positionWS = TransformObjectToWorld(i.positionOS);
            o.positionCS = TransformWorldToHClip(positionWS);
            o.normalWS = TransformObjectToWorldNormal(i.normalOS);
            o.viewWS = _WorldSpaceCameraPos - positionWS;
            o.screenPos = float4(o.positionCS.x, o.positionCS.y * _ProjectionParams.x, o.positionCS.z, o.positionCS.w);
            o.fogFactor = ComputeFogFactor(o.positionCS.z);
            return o;
        }

        float4 frag(VertexOutput i) : SV_TARGET
        {
            #if defined(_KEY_DITHER_ALPHA)
                DitherClip(_DitherAlphaValue, i.positionCS.xy);
            #endif

            float3 N = normalize(i.normalWS);
            float3 V = i.viewWS * rsqrt(max(dot(i.viewWS, i.viewWS), FLT_MIN));

            float3 nV = mul((float3x3)UNITY_MATRIX_V, N);
            float3 vV = mul((float3x3)UNITY_MATRIX_V, V);
            float k = (dot(nV, vV) + nV.z) / (vV.z + 1.0);
            float2 matcapUV = float2(nV.x - vV.x * k, nV.y - vV.y * k) * 0.5 + 0.5;
            float3 matcap1 = SAMPLE_TEXTURE2D(_Matcap1, sampler_Matcap1, matcapUV).rgb;
            float3 matcap2 = SAMPLE_TEXTURE2D(_Matcap2, sampler_Matcap2, matcapUV).rgb;

            float2 screenUV = i.screenPos.xy / i.screenPos.w * 0.5 + 0.5;
            float3 behind = SAMPLE_TEXTURE2D(_CameraOpaqueTexture, sampler_CameraOpaqueTexture, screenUV).rgb;

            float NdotV = saturate(dot(V, N));
            float facing = pow(NdotV * NdotV, _ReflectionPower);
            float edge = pow(1.0 - NdotV * NdotV, 1.0 / _RimLightPower);

            float3 reflection = facing * (_Matcap1Scale * matcap1 + _Matcap2Scale * matcap2);
            float3 glass = lerp(behind, float3(1.0, 1.0, 1.0), _Transparency * (1.0 - facing));
            float3 tint = lerp(_BaseColor.rgb, _RimLightColor.rgb, edge);
            float3 color = tint * glass + reflection;

            Light charaLight = GetCharaLight();
            color *= lerp(charaLight.color, float3(1.0, 1.0, 1.0), _LightColorToWhite);

            color = lerp(MixFog(color, i.fogFactor), color, _DrawObjectPassData.z);
            color *= _CustomExposure.y;
            return float4(color, 1.0);
        }
        ENDHLSL

        pass
        {
            Name "Forward"
            Tags {"LightMode"="UniversalForward"}

            Blend One Zero
            ZWrite On
            ZTest LEqual
            Cull Back

            HLSLPROGRAM
            #pragma multi_compile_fog
            #pragma shader_feature _ _KEY_DITHER_ALPHA
            #pragma vertex vert
            #pragma fragment frag
            ENDHLSL
        }
    }

    Fallback "Hidden/Universal Render Pipeline/FallbackError"
}
