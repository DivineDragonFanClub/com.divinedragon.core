Shader "CustomRP/Map/MapBakedTerrain" {
    Properties {
        _BaseColor ("Color", Color) = (1, 1, 1, 1)
        _BaseMap ("Albedo", 2D) = "white" { }
        _BumpMap ("Normal Map", 2D) = "bump" { }
        _BumpScale ("BumpScale", Range(0.01, 2)) = 1
        _ToonRamp ("Toon Ramp", 2D) = "white" { }
        _Standard_To_Ramp ("Standard_To_Ramp", Range(0, 1)) = 0.025
        [Toggle(_S_KEY_TOON_SHADOW)] _S_Key_ToonShadow ("ApplyToonShadow", Float) = 0
        _ToonShadowRate ("ToonShadowRate", Range(0, 1)) = 0.5
        _Cutoff ("Alpha Cutoff", Range(0, 1)) = 0.5
        [Toggle(_S_KEY_DETAIL)] _S_Key_Detail ("Detail", Float) = 0
        _DetailBumpMap ("Detail Normal Map", 2D) = "bump" { }
        _DetailBumpScale ("DetailScale", Range(0.01, 2)) = 1
        _DetailAlbedoMap ("Detail Albedo Map", 2D) = "white" { }
        [Toggle(_S_KEY_RIM_LIGHT)] _S_Key_RimLight ("Use Rim Light", Float) = 0
        _RimLightColorLight ("RimLightColorLight", Color) = (1, 1, 1, 1)
        _RimLightColorShadow ("RimLightColorShadow", Color) = (1, 1, 1, 1)
        _RimLightBlend ("RimLightBlend", Range(0, 1)) = 0
        _RimLightScale ("RimLightScale", Range(0, 1)) = 0
        [Toggle(_S_KEY_ROUGHNESS)] _S_Key_Roughness ("Use Roughness", Float) = 0
        _RoughnessToWhite ("Roughness To White", Range(0, 1)) = 0
        [Toggle(_KEY_DITHER_ALPHA)] _Key_DitherAlpha ("Dither Alpha", Float) = 0
        _DitherAlphaValue ("Dither Alpha Value", Range(0, 1)) = 1
        [Toggle(_S_KEY_MAP_SKIP_SPECULAR)] _S_Key_MapSkipSpecular ("Skip Specular", Float) = 0
        [Toggle(_S_KEY_DETAIL_ALBEDO)] _S_Key_DetailAlbedo ("Use Detail Albedo", Float) = 0
        [HideInInspector] _Surface ("__surface", Float) = 0
        [HideInInspector] _AlphaClip ("__clip", Float) = 0
        [HideInInspector] _SrcBlend ("__src", Float) = 1
        [HideInInspector] _DstBlend ("__dst", Float) = 0
        [HideInInspector] _ZWrite ("__zw", Float) = 1
        [HideInInspector] _Cull ("__cull", Float) = 2
        _Preset ("Preset", Float) = 0
    }

    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "Opaque" "IgnoreProjector" = "True" }

        HLSLINCLUDE
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Shadows.hlsl"

        TEXTURE2D(_MapProjectionTex);   SAMPLER(sampler_MapProjectionTex);
        float4 _MapProjectionOffset;
        float4 _MapProjectionSpeed;
        float _MapProjectionScale;
        float _MapProjectionAlpha;

        float3 ApplyMapProjection(float3 color, float3 positionWS)
        {
            [branch] if (_MapProjectionAlpha > 0.0)
            {
                float2 uv = (positionWS.xz - _MapProjectionOffset.xy) / _MapProjectionScale + frac(_Time.x * _MapProjectionSpeed.xy);
                float4 p = SAMPLE_TEXTURE2D(_MapProjectionTex, sampler_MapProjectionTex, uv);
                color = lerp(color, p.rgb, p.a * _MapProjectionAlpha);
            }
            return color;
        }

        TEXTURE2D(_BaseMap);          SAMPLER(sampler_BaseMap);
        TEXTURE2D(_BumpMap);          SAMPLER(sampler_BumpMap);
        TEXTURE2D(_ToonRamp);         SAMPLER(sampler_ToonRamp);
        TEXTURE2D(_DetailBumpMap);    SAMPLER(sampler_DetailBumpMap);
        TEXTURE2D(_DetailAlbedoMap);  SAMPLER(sampler_DetailAlbedoMap);

        TEXTURE2D(_DecalOcclusionBuffer); SAMPLER(sampler_DecalOcclusionBuffer);
        float4 _DecalOcclusionParams;

        float3 DecalAO(float4 positionCS, float3 albedo)
        {
            float3 mask = float3(1, 1, 1);
            if (_DecalOcclusionParams.y > 0.0)
            {
                float2 size;
                _DecalOcclusionBuffer.GetDimensions(size.x, size.y);
                float ao = SAMPLE_TEXTURE2D_LOD(_DecalOcclusionBuffer, sampler_DecalOcclusionBuffer, positionCS.xy / size, 0).r;
                float3 lit = lerp(ao.xxx, float3(1, 1, 1), albedo * _DecalOcclusionParams.x);
                mask = lerp(float3(1, 1, 1), lit, _DecalOcclusionParams.y * _DrawObjectPassData.w);
            }
            return mask;
        }

        CBUFFER_START(UnityPerMaterial)
            float4 _BaseMap_ST;
            float4 _BumpMap_ST;
            float4 _ToonRamp_ST;
            float4 _DetailBumpMap_ST;
            float4 _DetailAlbedoMap_ST;
            float4 _BaseColor;
            float4 _RimLightColorLight;
            float4 _RimLightColorShadow;
            float _BumpScale;
            float _DetailBumpScale;
            float _Standard_To_Ramp;
            float _ToonShadowRate;
            float _RimLightBlend;
            float _RimLightScale;
            float _RoughnessToWhite;
            float _DitherAlphaValue;
            float _Cutoff;
            float _Preset;
            float _Surface;
            float _AlphaClip;
            float _SrcBlend;
            float _DstBlend;
            float _ZWrite;
            float _Cull;
        CBUFFER_END

        struct Attributes
        {
            float4 positionOS  : POSITION;
            float3 normalOS    : NORMAL;
            float4 tangentOS   : TANGENT;
            float2 uv          : TEXCOORD0;
            float2 lightmapUV  : TEXCOORD1;
        };

        struct Varyings
        {
            float4 positionCS  : SV_POSITION;
            float3 positionWS  : TEXCOORD0;
            float3 normalWS    : TEXCOORD1;
            float3 tangentWS   : TEXCOORD2;
            float3 bitangentWS : TEXCOORD3;
            float2 uv          : TEXCOORD4;
            float4 shadowCoord : TEXCOORD5;
            float  fogFactor   : TEXCOORD6;
            DECLARE_LIGHTMAP_OR_SH(lightmapUV, vertexSH, 7);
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
            o.shadowCoord = TransformWorldToShadowCoord(o.positionWS);
            o.fogFactor   = ComputeFogFactor(o.positionCS.z);
            OUTPUT_LIGHTMAP_UV(i.lightmapUV, unity_LightmapST, o.lightmapUV);
            OUTPUT_SH(o.normalWS, o.vertexSH);
            return o;
        }

        float3 GameNormal(float4 raw)
        {
            float x = 2.0 * raw.r * raw.a - 1.0;
            float y = 2.0 * raw.g - 1.0;
            return float3(x, y, sqrt(max(0.0, 1.0 - min(x * x + y * y, 1.0))));
        }

        float4 frag(Varyings i) : SV_TARGET
        {
            float4 baseMap = SAMPLE_TEXTURE2D(_BaseMap, sampler_BaseMap, i.uv);
            float3 albedo = baseMap.rgb * _BaseColor.rgb;

            #if defined(_S_KEY_DETAIL_ALBEDO)
                float3 detailAlbedo = SAMPLE_TEXTURE2D(_DetailAlbedoMap, sampler_DetailAlbedoMap,
                    i.uv * _DetailAlbedoMap_ST.xy + _DetailAlbedoMap_ST.zw).rgb;
                albedo *= detailAlbedo * 2.0;
            #endif

            float3 nb = GameNormal(SAMPLE_TEXTURE2D(_BumpMap, sampler_BumpMap, i.uv));
            float3 nts = float3(nb.xy * _BumpScale, nb.z);
            #if defined(_S_KEY_DETAIL)
                float3 nd = GameNormal(SAMPLE_TEXTURE2D(_DetailBumpMap, sampler_DetailBumpMap, i.uv * _DetailBumpMap_ST.xy + _DetailBumpMap_ST.zw));
                nts = float3(nb.xy * _BumpScale + nd.xy * _DetailBumpScale, nb.z * nd.z);
            #endif
            nts.z += 0.0100021362;
            nts = normalize(nts);
            float3 N = normalize(i.tangentWS) * nts.x + SafeNormalize(i.bitangentWS) * nts.y + normalize(i.normalWS) * nts.z;

            float3 V = SafeNormalize(GetWorldSpaceViewDir(i.positionWS));
            Light mainLight = GetMainLight(i.shadowCoord);
            float mapShadow = mainLight.shadowAttenuation;
            #if defined(SHADOWS_SHADOWMASK) && defined(LIGHTMAP_ON)
                mapShadow = min(mapShadow, 1.0 + dot(SAMPLE_TEXTURE2D(unity_ShadowMask, samplerunity_Lightmap, i.lightmapUV) - 1.0, _MainLightOcclusionProbes));
            #endif
            float3 L = SafeNormalize(mainLight.direction);
            float ndl = dot(N, L);
            float NdotV = saturate(dot(N, V));

            float3 bakedGI;
            #if defined(LIGHTMAP_ON)
                {
                    float4 lmc = SAMPLE_TEXTURE2D(unity_Lightmap, samplerunity_Lightmap, i.lightmapUV);
                    bakedGI = lmc.rgb / max(lmc.a, 0.0100021362);
                    #if defined(DIRLIGHTMAP_COMBINED)
                        float4 lmd = SAMPLE_TEXTURE2D(unity_LightmapInd, samplerunity_Lightmap, i.lightmapUV);
                        bakedGI *= (dot(N, lmd.xyz - 0.5) + 0.5) / max(lmd.w, 0.000100016594);
                    #endif
                }
            #else
                bakedGI = SAMPLE_GI(i.lightmapUV, i.vertexSH, N);
                bakedGI = max(bakedGI, float3(0.18, 0.18, 0.21));
            #endif

            float3 directLight = saturate(ndl) * mapShadow * mainLight.color;
            float3 decalAO = DecalAO(i.positionCS, albedo);
            float3 diffuse = (bakedGI * decalAO + directLight) * (albedo * 0.959960938);

            float rampV = _DrawObjectPassData.y;
            float3 rampLit  = SAMPLE_TEXTURE2D_LOD(_ToonRamp, sampler_ToonRamp, float2(saturate(ndl * 0.5 + 0.5), rampV), 0).rgb;
            float3 rampDark = SAMPLE_TEXTURE2D_LOD(_ToonRamp, sampler_ToonRamp, float2(0.0, rampV), 0).rgb;
            float3 toon = albedo * lerp(rampLit, rampDark, (1.0 - mapShadow) * _ToonShadowRate);
            float3 finalColor = lerp(diffuse, toon, _Standard_To_Ramp);

            #if !defined(_S_KEY_MAP_SKIP_SPECULAR)
                float3 R = reflect(-V, N);
                float3 env = DecodeHDREnvironment(SAMPLE_TEXTURECUBE_LOD(unity_SpecCube0, samplerunity_SpecCube0, R, 6.0), unity_SpecCube0_HDR);
                finalColor += env * decalAO * 0.5 * 0.0400085449;
                float LoH = saturate(dot(SafeNormalize(V + L), L));
                finalColor += (0.166663334 / max(LoH * LoH, 0.0999755859) - 6.10351562e-05) * 0.0400085449 * directLight;
            #endif

            #if defined(_S_KEY_RIM_LIGHT)
                if (_RimLightScale > 0.0 && _RimLightBlend > 0.0)
                {
                    float x = saturate((1.0 - NdotV) / _RimLightBlend);
                    finalColor += x * x * (3.0 - 2.0 * x) * (ndl >= 0.0 ? _RimLightColorLight.rgb : _RimLightColorShadow.rgb) * _RimLightScale;
                }
            #endif

            finalColor = ApplyMapProjection(finalColor, i.positionWS);
            finalColor = MixFog(finalColor, i.fogFactor);
            return float4(finalColor, baseMap.a * _BaseColor.a);
        }
        ENDHLSL

        Pass
        {
            Name "Forward"
            Tags { "LightMode" = "UniversalForward" }
            Cull [_Cull]
            ZWrite [_ZWrite]

            HLSLPROGRAM
            #pragma shader_feature _ _S_KEY_TOON_SHADOW
            #pragma shader_feature _ _S_KEY_DETAIL
            #pragma shader_feature _ _S_KEY_DETAIL_ALBEDO
            #pragma shader_feature _ _S_KEY_RIM_LIGHT
            #pragma shader_feature _ _S_KEY_ROUGHNESS
            #pragma shader_feature _ _S_KEY_MAP_SKIP_SPECULAR
            #pragma multi_compile _ FOG_LINEAR
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
            #pragma multi_compile _ SHADOWS_SHADOWMASK
            #pragma multi_compile _ _SHADOWS_SOFT
            #pragma multi_compile _ LIGHTMAP_ON
            #pragma multi_compile _ DIRLIGHTMAP_COMBINED
            #pragma vertex vert
            #pragma fragment frag
            ENDHLSL
        }

        Pass
        {
            Name "ShadowCaster"
            Tags { "LightMode" = "ShadowCaster" }
            ZWrite On
            ColorMask 0
            Cull [_Cull]

            HLSLPROGRAM
            #pragma vertex shadowVert
            #pragma fragment shadowFrag

            float4 shadowVert(Attributes i) : SV_POSITION
            {
                return TransformWorldToHClip(TransformObjectToWorld(i.positionOS.xyz));
            }
            half4 shadowFrag() : SV_TARGET { return 0; }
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

        Pass
        {
            Name "DepthNormals"
            Tags { "LightMode" = "DepthNormals" }
            ZWrite On
            Cull [_Cull]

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
