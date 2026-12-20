Shader "CustomRP/Special/RideTarget" {
    Properties {
        _BaseMap ("Albedo", 2D) = "white" { }
        _BaseColor ("Base Color", Color) = (0.7,0.7,0.7,1)
        _RimLightColor ("RimLight Color", Color) = (0.2,0.2,0.2,1)
        _RimLightPower ("RimLight Power", Range(0.1, 1)) = 0.25
        [HDR] _EmissionColor ("Emission Color", Color) = (0,0,0,1)
        _Matcap1 ("Matcap1", 2D) = "black" { }
        _Matcap2 ("Matcap2", 2D) = "black" { }
        _Matcap1Scale ("Matcap1 Scale", Range(0, 2)) = 1
        _Matcap2Scale ("Matcap2 Scale", Range(0, 2)) = 1
        _ReflectionPower ("Reflection Power", Range(0.1, 16)) = 3
        _Refraction ("Refraction", Range(0, 1)) = 0.5
        _Transparency ("Transparency", Range(0, 1)) = 0.25
    }

    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "Opaque" "Queue" = "Transparent" "IgnoreProjector" = "True" }

        Pass
        {
            Name "Forward"
            Tags { "LightMode" = "UniversalForward" }
            Blend SrcAlpha OneMinusSrcAlpha
            ZWrite Off

            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile _ FOG_LINEAR

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"

            TEXTURE2D(_BaseMap); SAMPLER(sampler_BaseMap);
            TEXTURE2D(_Matcap1); SAMPLER(sampler_Matcap1);
            TEXTURE2D(_Matcap2); SAMPLER(sampler_Matcap2);

            CBUFFER_START(UnityPerMaterial)
                float4 _BaseMap_ST;
                float4 _BaseColor;
                float4 _RimLightColor;
                float4 _EmissionColor;
                float _RimLightPower;
                float _Matcap1Scale;
                float _Matcap2Scale;
                float _ReflectionPower;
            CBUFFER_END

            struct Attributes { float4 positionOS : POSITION; float3 normalOS : NORMAL; float2 uv : TEXCOORD0; };
            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                float2 uv         : TEXCOORD0;
                float3 normalWS   : TEXCOORD1;
                float3 viewWS     : TEXCOORD2;
                float  fogFactor  : TEXCOORD3;
            };

            Varyings vert(Attributes i)
            {
                Varyings o;
                float3 positionWS = TransformObjectToWorld(i.positionOS.xyz);
                o.positionCS = TransformWorldToHClip(positionWS);
                o.uv         = TRANSFORM_TEX(i.uv, _BaseMap);
                o.normalWS   = TransformObjectToWorldNormal(i.normalOS);
                o.viewWS     = _WorldSpaceCameraPos - positionWS;
                o.fogFactor  = ComputeFogFactor(o.positionCS.z);
                return o;
            }

            float4 frag(Varyings i) : SV_TARGET
            {
                float3 N = normalize(i.normalWS);
                float3 V = SafeNormalize(i.viewWS);
                float3 n = mul((float3x3)UNITY_MATRIX_V, N);
                float3 t = mul((float3x3)UNITY_MATRIX_V, V) + float3(0, 0, 1);
                float2 matcapUV = (n.xy - t.xy * (dot(t, n) / t.z)) * 0.5 + 0.5;

                float NdotV = saturate(dot(N, V));
                float facing = NdotV * NdotV;
                float shine = pow(facing, _ReflectionPower);
                float rim = pow(max(1.0 - facing, 0.0), 1.0 / _RimLightPower);

                float4 baseMap = SAMPLE_TEXTURE2D(_BaseMap, sampler_BaseMap, i.uv);
                float3 color = lerp(_BaseColor.rgb, _RimLightColor.rgb, rim) * baseMap.rgb;
                color += SAMPLE_TEXTURE2D(_Matcap1, sampler_Matcap1, matcapUV).rgb * (_Matcap1Scale * shine);
                color += SAMPLE_TEXTURE2D(_Matcap2, sampler_Matcap2, matcapUV).rgb * (_Matcap2Scale * shine);
                color += _EmissionColor.rgb;
                color = lerp(MixFog(color, i.fogFactor), color, _DrawObjectPassData.z);
                return float4(color, baseMap.a * _BaseColor.a);
            }
            ENDHLSL
        }
    }

    Fallback "Hidden/Universal Render Pipeline/FallbackError"
}
