Shader "CustomRP/Map/MapCloud" {
    Properties {
        _BaseColor ("Color", Color) = (1, 1, 1, 1)
        _BaseMap ("Albedo", 2D) = "white" { }
        _BumpMap ("Normal Map", 2D) = "bump" { }
        _BumpScale ("BumpScale", Range(0.01, 2)) = 1
        _MultiMap ("Multi Map", 2D) = "black" { }
        _ToonRamp ("Toon Ramp", 2D) = "white" { }
        _Standard_To_Ramp ("Standard_To_Ramp", Range(0, 1)) = 0.025
        [Toggle(_S_KEY_TOON_SHADOW)] _S_Key_ToonShadow ("ApplyToonShadow", Float) = 0
        _ToonShadowRate ("ToonShadowRate", Range(0, 1)) = 0.5
        [Toggle(_S_KEY_RIM_LIGHT)] _S_Key_RimLight ("Use Rim Light", Float) = 0
        _RimLightColorLight ("RimLightColorLight", Color) = (1, 1, 1, 1)
        _RimLightColorShadow ("RimLightColorShadow", Color) = (1, 1, 1, 1)
        _RimLightBlend ("RimLightBlend", Range(0, 1)) = 0
        _RimLightScale ("RimLightScale", Range(0, 1)) = 0
        [Toggle(_S_KEY_MUL_VERTEX_COLOR)] _S_Key_MulVertexColor ("Use Vertex Color", Float) = 0
        [Toggle(_S_KEY_MAP_SKIP_SPECULAR)] _S_Key_MapSkipSpecular ("Skip Specular", Float) = 0
        _DepthFadeNearDistance ("DepthFade Near", Range(0, 200)) = 0
        _DepthFadeFarDistance ("DepthFade Far", Range(0, 200)) = 10
        [HideInInspector] _Surface ("__surface", Float) = 0
        [HideInInspector] _AlphaClip ("__clip", Float) = 0
        [HideInInspector] _SrcBlend ("__src", Float) = 1
        [HideInInspector] _DstBlend ("__dst", Float) = 0
        [HideInInspector] _ZWrite ("__zw", Float) = 1
        [HideInInspector] _Cull ("__cull", Float) = 2
        [HideInInspector] _MainTex ("BaseMap", 2D) = "white" { }
        _Preset ("Preset", Float) = 0
    }

    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "Opaque" "IgnoreProjector" = "True" }
        LOD 300

        HLSLINCLUDE
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/DeclareDepthTexture.hlsl"

        TEXTURE2D(_BaseMap);   SAMPLER(sampler_BaseMap);
        TEXTURE2D(_BumpMap);   SAMPLER(sampler_BumpMap);
        TEXTURE2D(_MultiMap);  SAMPLER(sampler_MultiMap);
        TEXTURE2D(_ToonRamp);  SAMPLER(sampler_ToonRamp);

        CBUFFER_START(UnityPerMaterial)
            float4 _BaseMap_ST;
            float4 _BaseColor;
            float4 _RimLightColorLight;
            float4 _RimLightColorShadow;
            float _BumpScale;
            float _Standard_To_Ramp;
            float _RimLightBlend;
            float _RimLightScale;
            float _DepthFadeNearDistance;
            float _DepthFadeFarDistance;
        CBUFFER_END

        struct Attributes
        {
            float4 positionOS : POSITION;
            float3 normalOS   : NORMAL;
            float4 tangentOS  : TANGENT;
            float4 color      : COLOR;
            float2 uv         : TEXCOORD0;
        };

        struct Varyings
        {
            float4 positionCS  : SV_POSITION;
            float3 positionWS  : TEXCOORD0;
            float3 normalWS    : TEXCOORD1;
            float3 tangentWS   : TEXCOORD2;
            float3 bitangentWS : TEXCOORD3;
            float2 uv          : TEXCOORD4;
            float4 color       : TEXCOORD5;
            float4 screenPos   : TEXCOORD6;
            float  fogFactor   : TEXCOORD7;
        };

        Varyings vert(Attributes i)
        {
            Varyings o = (Varyings)0;
            o.positionWS  = TransformObjectToWorld(i.positionOS.xyz);
            o.positionCS  = TransformWorldToHClip(o.positionWS);
            o.normalWS    = TransformObjectToWorldNormal(i.normalOS);
            o.tangentWS   = TransformObjectToWorldDir(i.tangentOS.xyz);
            o.bitangentWS = cross(o.normalWS, o.tangentWS) * i.tangentOS.w * unity_WorldTransformParams.w;
            o.uv          = TRANSFORM_TEX(i.uv, _BaseMap);
            o.color       = i.color;
            o.screenPos   = ComputeScreenPos(o.positionCS);
            o.fogFactor   = ComputeFogFactor(o.positionCS.z);
            return o;
        }

        float4 frag(Varyings i) : SV_TARGET
        {
            float4 baseMap  = SAMPLE_TEXTURE2D(_BaseMap, sampler_BaseMap, i.uv);
            float4 bumpRaw  = SAMPLE_TEXTURE2D(_BumpMap, sampler_BumpMap, i.uv);
            float2 multiMap = SAMPLE_TEXTURE2D(_MultiMap, sampler_MultiMap, i.uv).rg;

            float2 nxy = float2(bumpRaw.r * bumpRaw.a, bumpRaw.g) * 2.0 - 1.0;
            float nz = sqrt(max(0.0, 1.0 - min(dot(nxy, nxy), 1.0)));
            nxy *= _BumpScale;
            float3 N = normalize(i.tangentWS) * nxy.x + SafeNormalize(i.bitangentWS) * nxy.y + normalize(i.normalWS) * nz;

            float3 V = SafeNormalize(_WorldSpaceCameraPos.xyz - i.positionWS);
            float3 L = _MainLightPosition.xyz;
            float NL = dot(N, L);
            float NdotV = saturate(dot(N, V));

            float roughness = multiMap.r;
            float metallic  = multiMap.g;
            float rough  = max(roughness * roughness, 0.0078125);
            float rough2 = rough * rough;
            float omr    = 0.96 * (1.0 - metallic);
            float3 albedo = baseMap.rgb * _BaseColor.rgb;
            float3 F0     = lerp(float3(0.04, 0.04, 0.04), albedo, metallic);

            float3 sun     = _MainLightColor.rgb * (saturate(NL) * unity_LightData.z);
            float3 diffuse = albedo * omr * (SampleSH(N) + sun);
            float3 ramp    = SAMPLE_TEXTURE2D_LOD(_ToonRamp, sampler_ToonRamp, float2(saturate(NL * 0.5 + 0.5), _DrawObjectPassData.y), 0).rgb;
            float3 color   = lerp(diffuse, albedo * ramp, _Standard_To_Ramp);

            float3 R       = reflect(-V, N);
            float4 probe   = SAMPLE_TEXTURECUBE_LOD(unity_SpecCube0, samplerunity_SpecCube0, R, PerceptualRoughnessToMipmapLevel(roughness));
            float grazing  = saturate(2.0 - roughness - omr);
            float fresnel  = pow(1.0 - NdotV, 4.0);
            color += DecodeHDREnvironment(probe, unity_SpecCube0_HDR) / (rough2 + 1.0) * lerp(F0, grazing.xxx, fresnel);

            float3 H   = SafeNormalize(L + V);
            float NoH  = saturate(dot(N, H));
            float LoH  = saturate(dot(L, H));
            float d    = NoH * NoH * (rough2 - 1.0) + 1.00001;
            float spec = rough2 / (d * d * max(0.1, LoH * LoH) * (rough * 4.0 + 2.0)) - 6.1e-5;
            color += F0 * min(max(spec, 0.0), 100.0) * sun;

            #if defined(_S_KEY_RIM_LIGHT)
                float rimEdge = smoothstep(1.0 - max(_RimLightBlend, 1e-5), 1.0, 1.0 - NdotV);
                color += (NL >= 0.0 ? _RimLightColorLight.rgb : _RimLightColorShadow.rgb) * rimEdge * _RimLightScale;
            #endif

            float alpha = baseMap.a * _BaseColor.a;
            #if defined(_S_KEY_MUL_VERTEX_COLOR)
                color *= i.color.rgb;
                alpha *= i.color.a;
            #endif

            color = MixFog(color, i.fogFactor);

            float nearDist = min(_DepthFadeNearDistance, _DepthFadeFarDistance - 0.01);
            float sceneEye = LinearEyeDepth(SampleSceneDepth(i.screenPos.xy / i.screenPos.w), _ZBufferParams);
            float thisEye  = LinearEyeDepth(i.positionCS.z, _ZBufferParams);
            alpha *= saturate((sceneEye - nearDist - thisEye) / (_DepthFadeFarDistance - nearDist));

            return float4(color, alpha);
        }
        ENDHLSL

        Pass
        {
            Name "Forward"
            Tags { "LightMode" = "UniversalForward" }
            Blend [_SrcBlend] [_DstBlend]
            ZWrite [_ZWrite]
            Cull [_Cull]

            HLSLPROGRAM
            #pragma shader_feature _ _S_KEY_RIM_LIGHT
            #pragma shader_feature _ _S_KEY_MUL_VERTEX_COLOR
            #pragma multi_compile _ FOG_LINEAR
            #pragma vertex vert
            #pragma fragment frag
            ENDHLSL
        }

        Pass
        {
            Name "DepthOnly"
            Tags { "LightMode" = "DepthOnly" }
            ZWrite On
            ColorMask 0
            Cull [_Cull]

            HLSLPROGRAM
            #pragma vertex depthVert
            #pragma fragment depthFrag

            float4 depthVert(Attributes i) : SV_POSITION
            {
                return TransformWorldToHClip(TransformObjectToWorld(i.positionOS.xyz));
            }
            half4 depthFrag() : SV_TARGET { return 0; }
            ENDHLSL
        }
    }

    Fallback "Hidden/Universal Render Pipeline/FallbackError"
}
