Shader "CustomRP/Map/MapLava" {
    Properties {
        [HideInInspector] _Surface ("__surface", Float) = 1
        [HideInInspector] _SrcBlend ("__src", Float) = 5
        [HideInInspector] _DstBlend ("__dst", Float) = 10
        [HDR] _BaseColor ("Base Color", Color) = (0.95,0.2,0.1,1)
        _DeepColor ("Deep color", Color) = (0.54,0.1,0.05,1)
        _EmissionMap ("Emission Map", 2D) = "white" { }
        _EmissionCycleMap ("Emission Cycle Map", 2D) = "black" { }
        [HDR] _EmissionColor ("Emission Color", Color) = (1,1,0,1)
        _EmissionScrollSpeed ("Scroll Speed", Range(0, 1)) = 0.1
        _EmissionCycleSpeed1 ("Cycle Speed 1", Range(0, 1)) = 0.3
        _EmissionCycleSpeed2 ("Cycle Speed 2", Range(0, 1)) = 0.5
        _EmissionCyclePower ("Cycle Power", Range(0.1, 10)) = 2
        _EmissionIntensity ("Emission Intensity", Range(0.1, 64)) = 1
        _EmissionDarkness ("Emission Darkness", Range(0, 1)) = 0.1
        _Preset ("Preset", Float) = 0
        _DepthMap ("Depth Map", 2D) = "white" { }
        _EdgePatternMap ("Edge Pattern Map", 2D) = "white" { }
        _FlowDir ("Flow Dir", Vector) = (0,1,0,0)
        _EdgeColor ("Edge Color", Color) = (0.1,0.1,0.1,1)
        _EdgeClip ("Edge Clip", Range(0, 1)) = 0.5
        _EdgeScale ("Edge Scale", Range(0, 16)) = 2
        _EdgeScrollSpeed ("Edge Scroll Speed", Range(0, 16)) = 2
    }

    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "Opaque" "Queue" = "Geometry" "IgnoreProjector" = "True" }

        HLSLINCLUDE
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"

        TEXTURE2D(_EmissionMap);      SAMPLER(sampler_EmissionMap);
        TEXTURE2D(_EmissionCycleMap); SAMPLER(sampler_EmissionCycleMap);
        TEXTURE2D(_DepthMap);         SAMPLER(sampler_DepthMap);
        TEXTURE2D(_EdgePatternMap);   SAMPLER(sampler_EdgePatternMap);

        CBUFFER_START(UnityPerMaterial)
            float4 _BaseColor;
            float4 _DeepColor;
            float4 _EmissionColor;
            float4 _EmissionMap_ST;
            float4 _EmissionCycleMap_ST;
            float4 _EdgePatternMap_ST;
            float4 _FlowDir;
            float4 _EdgeColor;
            float _EmissionScrollSpeed;
            float _EmissionCycleSpeed1;
            float _EmissionCycleSpeed2;
            float _EmissionCyclePower;
            float _EmissionIntensity;
            float _EmissionDarkness;
            float _EdgeClip;
            float _EdgeScale;
            float _EdgeScrollSpeed;
        CBUFFER_END

        struct Attributes { float4 positionOS : POSITION; float3 normalOS : NORMAL; float2 uv : TEXCOORD0; };
        ENDHLSL

        Pass
        {
            Name "Forward"
            Tags { "LightMode" = "UniversalForward" }
            ColorMask RGB

            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma shader_feature _ _S_KEY_TYPE_POOL
            #pragma multi_compile _ FOG_LINEAR

            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                float4 uv         : TEXCOORD0;
                float4 edgeUV     : TEXCOORD1;
                float  fogFactor  : TEXCOORD2;
            };

            Varyings vert(Attributes i)
            {
                Varyings o;
                o.positionCS = TransformWorldToHClip(TransformObjectToWorld(i.positionOS.xyz));
                o.uv         = float4(TRANSFORM_TEX(i.uv, _EmissionMap), TRANSFORM_TEX(i.uv, _EmissionCycleMap));
                o.edgeUV     = float4(i.uv, TRANSFORM_TEX(i.uv, _EdgePatternMap));
                o.fogFactor  = ComputeFogFactor(o.positionCS.z);
                return o;
            }

            float Pulse(float speed, float spot)
            {
                float a = 0.5 + 0.5 * cos(TWO_PI * frac(_Time.y * speed));
                return lerp(lerp(a, 1.0 - a, spot), 1.0, _EmissionDarkness);
            }

            float4 frag(Varyings i) : SV_TARGET
            {
                #if defined(_S_KEY_TYPE_POOL)
                    float2 flow = _FlowDir.xy;
                #else
                    float2 flow = float2(0.0, -1.0);
                #endif
                float scroll = _Time.y * _EmissionScrollSpeed;
                float p1 = frac(scroll), p2 = frac(scroll + 0.5);
                float3 a = SAMPLE_TEXTURE2D(_EmissionMap, sampler_EmissionMap, i.uv.xy + p1 * flow).rgb;
                float3 b = SAMPLE_TEXTURE2D(_EmissionMap, sampler_EmissionMap, i.uv.xy + p2 * flow).rgb;
                float3 glow = lerp(a, b, 0.5 + 0.5 * cos(TWO_PI * p1));

                float spot = SAMPLE_TEXTURE2D(_EmissionCycleMap, sampler_EmissionCycleMap, i.uv.zw).r;
                float pulse = saturate(0.5 * (Pulse(_EmissionCycleSpeed1, spot) + Pulse(_EmissionCycleSpeed2, spot)));
                glow *= pow(pulse, _EmissionCyclePower) * _EmissionIntensity;

                float3 color = saturate(lerp(_DeepColor.rgb, _BaseColor.rgb, glow));
                float3 emission = glow * _EmissionColor.rgb;
                #if defined(_S_KEY_TYPE_POOL)
                    float depth = SAMPLE_TEXTURE2D(_DepthMap, sampler_DepthMap, i.edgeUV.xy).r;
                    float pattern = SAMPLE_TEXTURE2D(_EdgePatternMap, sampler_EdgePatternMap, i.edgeUV.zw + p1 * flow * _EdgeScrollSpeed).r;
                    float crust = 1.0 - saturate(depth * (depth + pattern) * _EdgeScale / _EdgeClip);
                    color = lerp(color, _EdgeColor.rgb, crust);
                    emission = pow(max(emission, 0.0), 1.0 + crust);
                #endif
                color += emission;
                return float4(MixFog(color, i.fogFactor), _BaseColor.a);
            }
            ENDHLSL
        }

        Pass
        {
            Name "DepthOnly"
            Tags { "LightMode" = "DepthOnly" }
            ColorMask 0

            HLSLPROGRAM
            #pragma vertex depthVert
            #pragma fragment depthFrag

            float4 depthVert(Attributes i) : SV_POSITION
            {
                return TransformWorldToHClip(TransformObjectToWorld(i.positionOS.xyz));
            }

            half4 depthFrag() : SV_TARGET
            {
                return 0;
            }
            ENDHLSL
        }

        Pass
        {
            Name "DepthNormals"
            Tags { "LightMode" = "DepthNormals" }

            HLSLPROGRAM
            #pragma vertex dnVert
            #pragma fragment dnFrag

            struct DnVaryings { float4 positionCS : SV_POSITION; float3 normalWS : TEXCOORD0; };

            DnVaryings dnVert(Attributes i)
            {
                DnVaryings o;
                o.positionCS = TransformWorldToHClip(TransformObjectToWorld(i.positionOS.xyz));
                o.normalWS   = TransformObjectToWorldNormal(i.normalOS);
                return o;
            }

            half4 dnFrag(DnVaryings i) : SV_TARGET
            {
                return half4(normalize(i.normalWS) * 0.5 + 0.5, 0);
            }
            ENDHLSL
        }
    }

    Fallback "Hidden/Universal Render Pipeline/FallbackError"
}
