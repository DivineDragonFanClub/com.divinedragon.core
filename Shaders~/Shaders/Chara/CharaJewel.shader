Shader "CustomRP/Chara/CharaJewel" {
	Properties {
		_BaseColor ("Base Color", Color) = (0.7,0.7,0.7,1)
		_RimLightColor ("RimLight Color", Color) = (0.2,0.2,0.2,1)
		_RimLightPower ("RimLight Power", Range(0.1, 1)) = 0.25
		[HDR] _EmissionColor ("Emission Color", Color) = (0,0,0,1)
		_Matcap1 ("Matcap1", 2D) = "black" {}
		_Matcap2 ("Matcap2", 2D) = "black" {}
		_Matcap1Scale ("Matcap1 Scale", Range(0, 2)) = 1
		_Matcap2Scale ("Matcap2 Scale", Range(0, 2)) = 1
		_ReflectionPower ("Reflection Power", Range(0.1, 16)) = 3
		_Refraction ("Refraction", Range(0, 1)) = 0.5
		_Transparency ("Transparency", Range(0, 1)) = 0.25
		[Toggle(_KEY_DITHER_ALPHA)] _Key_DitherAlpha ("Dither Alpha", Float) = 0
		_DitherAlphaValue ("Dither Alpha Value", Range(0, 1)) = 1
		[Toggle(_KEY_DIRTY_MODE)] _Key_DirtyMode ("Dirty Mode", Float) = 0
		_DirtToBeauty ("Dirty To Beauty", Range(0, 1)) = 0
		_DirtScale ("Dirty Scale", Range(0, 1)) = 0.5
	}
	SubShader{
		Tags {"RenderPipeline"="UniversalPipeline" "RenderType"="Opaque" "IgnoreProjector"="True" "Queue"="Transparent"}
		LOD 300

		HLSLINCLUDE
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

        TEXTURE2D(_Matcap1);              SAMPLER(sampler_Matcap1);
        TEXTURE2D(_Matcap2);              SAMPLER(sampler_Matcap2);
        TEXTURE2D(_CameraOpaqueTexture);  SAMPLER(sampler_CameraOpaqueTexture);
		float4 _CustomExposure;

        CBUFFER_START(UnityPerMaterial)
        float4 _BaseColor;
        float4 _RimLightColor;
        float _RimLightPower;
        float4 _EmissionColor;
        float _Matcap1Scale;
        float _Matcap2Scale;
        float _ReflectionPower;
        float _Refraction;
        float _Transparency;
        float _DitherAlphaValue;
        float _DirtToBeauty;
        float _DirtScale;
        CBUFFER_END

        void DitherClip(float ditherAlpha, float2 positionPixel)
        {
            const float DITHER_THRESHOLDS[16] =
            {
                 1.0 * 0.06,  9.0 * 0.06,  3.0 * 0.06, 11.0 * 0.06,
                13.0 * 0.06,  5.0 * 0.06, 15.0 * 0.06,  7.0 * 0.06,
                 4.0 * 0.06, 12.0 * 0.06,  2.0 * 0.06, 10.0 * 0.06,
                16.0 * 0.06,  8.0 * 0.06, 14.0 * 0.06,  6.0 * 0.06
            };
            uint index = (uint(positionPixel.y) % 4) * 4 + uint(positionPixel.x) % 4;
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
            float3 positionWS : TEXCOORD0;
            float3 normalWS   : TEXCOORD1;
            float3 viewWS     : TEXCOORD2;
            float  fogFactor  : TEXCOORD3;
        };

		VertexOutput vert(VertexInput i)
        {
            VertexOutput o = (VertexOutput)0;
            o.positionWS = TransformObjectToWorld(i.positionOS);
            o.positionCS = TransformWorldToHClip(o.positionWS);
            o.normalWS = TransformObjectToWorldNormal(i.normalOS);
            o.viewWS = _WorldSpaceCameraPos - o.positionWS;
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
            float NdotV = dot(V, N);

            float3 bent = refract(V, N, _Refraction) * _Refraction;
            float4 bentCS = TransformWorldToHClip(i.positionWS + bent);
            float2 screenUV = float2(bentCS.x, bentCS.y * _ProjectionParams.x) / bentCS.w * 0.5 + 0.5;
            float3 behind = SAMPLE_TEXTURE2D(_CameraOpaqueTexture, sampler_CameraOpaqueTexture, screenUV).rgb;

            float3 nV = mul((float3x3)UNITY_MATRIX_V, N);
            float3 vV = mul((float3x3)UNITY_MATRIX_V, V);
            float k = (dot(nV, vV) + nV.z) / (vV.z + 1.0);
            float2 matcapUV = float2(nV.x - vV.x * k, nV.y - vV.y * k) * 0.5 + 0.5;
            float3 matcap1 = SAMPLE_TEXTURE2D(_Matcap1, sampler_Matcap1, matcapUV).rgb;
            float3 matcap2 = SAMPLE_TEXTURE2D(_Matcap2, sampler_Matcap2, matcapUV).rgb;

            float NdotV01 = saturate(NdotV);
            float facing = pow(NdotV01 * NdotV01, _ReflectionPower);
            float edge = pow(1.0 - NdotV01 * NdotV01, 1.0 / _RimLightPower);

            float3 tint = lerp(_BaseColor.rgb, _RimLightColor.rgb, edge);
            float3 glass = lerp(float3(1.0, 1.0, 1.0), behind, lerp(1.0, facing, _Transparency));
            float3 color = tint * glass + facing * (_Matcap1Scale * matcap1 + _Matcap2Scale * matcap2);

            #if defined(_KEY_DIRTY_MODE)
                color *= lerp(_DirtScale, 1.0, _DirtToBeauty);
            #endif
            color += _EmissionColor.rgb;

			color = lerp(MixFog(color, i.fogFactor), color, _DrawObjectPassData.z);
			return float4(color * _CustomExposure.y, 1.0);
		}

        float4 vertMask(VertexInput i) : SV_POSITION
        {
            return TransformObjectToHClip(i.positionOS);
        }

        float4 fragMask(float4 positionCS : SV_POSITION) : SV_TARGET
        {
            #if defined(_KEY_DITHER_ALPHA)
                DitherClip(_DitherAlphaValue, positionCS.xy * 0.5);
            #endif
            return 0;
        }
		ENDHLSL

		pass
        {
            Name "Forward"
            Tags {"LightMode"="CharaForward"}

            Blend One Zero
            ZWrite On
            ZTest LEqual
            Cull Back

            HLSLPROGRAM
            #pragma multi_compile_fog
            #pragma multi_compile _ _KEY_DITHER_ALPHA
            #pragma multi_compile _ _KEY_DIRTY_MODE
            #pragma vertex vert
            #pragma fragment frag
            ENDHLSL
        }

        pass
        {
            Name "TransCharaMask"
            Tags {"LightMode"="TransCharaMask"}

            ZWrite On
            ZTest LEqual
            ColorMask 0
            Cull Back

            HLSLPROGRAM
            #pragma multi_compile _ _KEY_DITHER_ALPHA
            #pragma vertex vertMask
            #pragma fragment fragMask
            ENDHLSL
        }
	}
	Fallback "Hidden/Universal Render Pipeline/FallbackError"
	//CustomEditor "UnityEditor.CustomRP.CharaJewelShaderGUI"
}