Shader "CustomRP/Map/MapStandardExRefl" {
    Properties {
        _BaseColor ("Color", Color) = (1,1,1,1)
        _BaseMap ("Albedo", 2D) = "white" { }
        _BumpMap ("Normal Map", 2D) = "bump" { }
        _BumpScale ("BumpScale", Range(0.01, 2)) = 1
        _MultiMap ("Multi Map", 2D) = "black" { }
        _ToonRamp ("Toon Ramp", 2D) = "white" { }
        _Standard_To_Ramp ("Standard_To_Ramp", Range(0, 1)) = 0.025
        _ToonShadowRate ("ToonShadowRate", Range(0, 1)) = 0.5
        _EmissionMap ("Emission Map", 2D) = "white" { }
        _EmissionColor ("Emission Color", Color) = (0,0,0,1)
        _Cutoff ("Alpha Cutoff", Range(0, 1)) = 0.5
        _RimLightColorLight ("RimLightColorLight", Color) = (1,1,1,1)
        _RimLightColorShadow ("RimLightColorShadow", Color) = (1,1,1,1)
        _RimLightBlend ("RimLightBlend", Range(0, 1)) = 0
        _RimLightScale ("RimLightScale", Range(0, 1)) = 0
        [Toggle(_KEY_DITHER_ALPHA)] _Key_DitherAlpha ("Dither Alpha", Float) = 0
        _DitherAlphaValue ("Dither Alpha Value", Range(0, 1)) = 1
        [Toggle(_S_KEY_SKIP_FOG)] _S_Key_SkipFog ("Skip Fog", Float) = 0
        _DetailBumpMap ("Detail Normal Map", 2D) = "bump" { }
        _DetailBumpScale ("DetailScale", Range(0.01, 2)) = 1
        _MaskColorMain ("Mask Color Main", Color) = (1,1,1,0)
        _MaskColorSub ("Mask Color Sub", Color) = (1,1,1,0)
        [KeywordEnum(Set0, Set1)] _Key_Custom_SpecCube ("Reflection Probe Set", Float) = 0
        [Toggle(_S_KEY_BATCH_SIMPLE_LIGHTS)] _S_Key_BatchSimpleLights ("Use Batch Lights (Experimental)", Float) = 0
        _Surface ("__surface", Float) = 0
        _AlphaClip ("__clip", Float) = 0
        _SrcBlend ("__src", Float) = 1
        _DstBlend ("__dst", Float) = 0
        _ZWrite ("__zw", Float) = 1
        _Cull ("__cull", Float) = 2
        _MainTex ("BaseMap", 2D) = "white" { }
    }

    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "Opaque" "IgnoreProjector" = "True" }

        HLSLINCLUDE
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Shadows.hlsl"

        TEXTURE2D(_BaseMap);              SAMPLER(sampler_BaseMap);
        TEXTURE2D(_BumpMap);              SAMPLER(sampler_BumpMap);
        TEXTURE2D(_MultiMap);             SAMPLER(sampler_MultiMap);
        TEXTURE2D(_ToonRamp);             SAMPLER(sampler_ToonRamp);
        TEXTURE2D(_DecalOcclusionBuffer); SAMPLER(sampler_DecalOcclusionBuffer);
        TEXTURE2D(_MapProjectionTex);     SAMPLER(sampler_MapProjectionTex);

        float4 _DecalOcclusionParams;
        float2 _MapProjectionOffset;
        float2 _MapProjectionSpeed;
        float _MapProjectionScale;
        float _MapProjectionAlpha;

        TEXTURECUBE(_Custom_SpecCube1);   SAMPLER(sampler_Custom_SpecCube1);
        float4 _Custom_SpecCube_BoxMax1;
        float4 _Custom_SpecCube_BoxMin1;
        float4 _Custom_SpecCube_Pos1;
        float4 _BatchSimpleLightsPosition[16];
        float4 _BatchSimpleLightsColor[16];
        float4 _BatchSimpleLightsAttenuation[16];

        CBUFFER_START(UnityPerMaterial)
            float4 _BaseMap_ST;
            float4 _BaseColor;
            float4 _RimLightColorLight;
            float4 _RimLightColorShadow;
            float _BumpScale;
            float _Standard_To_Ramp;
            float _ToonShadowRate;
            float _RimLightBlend;
            float _RimLightScale;
            float _DitherAlphaValue;
            float _Cutoff;
        CBUFFER_END

        struct Attributes
        {
            float4 positionOS : POSITION;
            float3 normalOS   : NORMAL;
            float4 tangentOS  : TANGENT;
            float2 uv         : TEXCOORD0;
            float2 lightmapUV : TEXCOORD1;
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
            float3 screenPos   : TEXCOORD7;
            DECLARE_LIGHTMAP_OR_SH(lightmapUV, vertexSH, 8);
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
            o.screenPos   = float3(o.positionCS.x, o.positionCS.y * _ProjectionParams.x, o.positionCS.w);
            OUTPUT_LIGHTMAP_UV(i.lightmapUV, unity_LightmapST, o.lightmapUV);
            OUTPUT_SH(o.normalWS, o.vertexSH);
            return o;
        }

        float Ggx(float3 N, float3 V, float3 L, float rough)
        {
            float3 H = SafeNormalize(L + V);
            float NoH = saturate(dot(N, H));
            float LoH = saturate(dot(L, H));
            float d = NoH * NoH * (rough * rough - 1.0) + 1.00001;
            return min(max(rough * rough / (d * d * max(0.1, LoH * LoH) * (rough * 4.0 + 2.0)) - 6.1e-5, 0.0), 100.0);
        }

        float4 frag(Varyings i) : SV_TARGET
        {
            float4 baseMap  = SAMPLE_TEXTURE2D(_BaseMap, sampler_BaseMap, i.uv);
            float4 bump     = SAMPLE_TEXTURE2D(_BumpMap, sampler_BumpMap, i.uv);
            float2 multi    = SAMPLE_TEXTURE2D(_MultiMap, sampler_MultiMap, i.uv).rg;
            float roughness = multi.r, metallic = multi.g;
            float3 albedo   = baseMap.rgb * _BaseColor.rgb;

            float nx = 2.0 * bump.r * bump.a - 1.0;
            float ny = 2.0 * bump.g - 1.0;
            float nz = sqrt(max(0.0, 1.0 - min(nx * nx + ny * ny, 1.0)));
            float3 N = normalize(i.tangentWS) * (nx * _BumpScale) + SafeNormalize(i.bitangentWS) * (ny * _BumpScale) + normalize(i.normalWS) * nz;
            float3 V = SafeNormalize(GetWorldSpaceViewDir(i.positionWS));
            float NdotV = saturate(dot(N, V));

            #if defined(_MAIN_LIGHT_SHADOWS_CASCADE)
                float4 shadowCoord = TransformWorldToShadowCoord(i.positionWS);
            #else
                float4 shadowCoord = i.shadowCoord;
            #endif
            Light sun = GetMainLight(shadowCoord);
            float shadow = sun.shadowAttenuation;
            #if defined(_MAIN_LIGHT_SHADOWS) || defined(_MAIN_LIGHT_SHADOWS_CASCADE)
                shadow = lerp(shadow, 1.0, GetShadowFade(i.positionWS));
            #endif
            #if defined(SHADOWS_SHADOWMASK) && defined(LIGHTMAP_ON)
                shadow = min(shadow, 1.0 + dot(SAMPLE_TEXTURE2D(unity_ShadowMask, samplerunity_Lightmap, i.lightmapUV) - 1.0, _MainLightOcclusionProbes));
            #endif
            float3 L = sun.direction;
            float NdotL = dot(N, L);
            float3 sunLight = saturate(NdotL) * shadow * unity_LightData.z * _MainLightColor.rgb;

            float3 bakedGI;
            #if defined(LIGHTMAP_ON)
                float4 lm = SAMPLE_TEXTURE2D(unity_Lightmap, samplerunity_Lightmap, i.lightmapUV);
                bakedGI = lm.rgb / max(lm.a, 0.01);
                #if defined(DIRLIGHTMAP_COMBINED)
                    float4 lmd = SAMPLE_TEXTURE2D(unity_LightmapInd, samplerunity_Lightmap, i.lightmapUV);
                    bakedGI *= (dot(N, lmd.xyz - 0.5) + 0.5) / max(lmd.w, 1e-4);
                #endif
            #else
                bakedGI = SampleSH(N);
            #endif

            float2 screenUV = i.screenPos.xy / i.screenPos.z * 0.5 + 0.5;
            float3 decalAO = float3(1, 1, 1);
            if (_DecalOcclusionParams.y > 0.0)
            {
                float2 aoSize;
                _DecalOcclusionBuffer.GetDimensions(aoSize.x, aoSize.y);
                float2 aoUV = i.positionCS.xy / aoSize;
                float ao = SAMPLE_TEXTURE2D_LOD(_DecalOcclusionBuffer, sampler_DecalOcclusionBuffer, aoUV, 0).r;
                decalAO = 1.0 + _DecalOcclusionParams.y * _DrawObjectPassData.w * (lerp(ao.xxx, float3(1, 1, 1), albedo * _DecalOcclusionParams.x) - 1.0);
            }

            float  omr   = 0.96 * (1.0 - metallic);
            float3 F0    = lerp(float3(0.04, 0.04, 0.04), albedo, metallic);
            float  rough = max(roughness * roughness, 0.0078125);

            float3 direct = sunLight;
            float3 highlight = float3(0, 0, 0);
            highlight = F0 * Ggx(N, V, L, rough) * sunLight;
            #if defined(_S_KEY_BATCH_SIMPLE_LIGHTS)
                uint lamps = min((uint)_AdditionalLightsCount.z, 16u);
                for (uint bi = 0u; bi < lamps; bi++)
                {
                    float3 toLamp = _BatchSimpleLightsPosition[bi].xyz - i.positionWS;
                    float d2 = max(dot(toLamp, toLamp), HALF_MIN);
                    if (d2 < _BatchSimpleLightsAttenuation[bi].z)
                    {
                        float3 dir = toLamp * rsqrt(d2);
                        float reach = d2 * _BatchSimpleLightsAttenuation[bi].x;
                        float fall = max(0.0, 1.0 - reach * reach);
                        float3 rad = _BatchSimpleLightsColor[bi].rgb * (fall * fall / d2 * saturate(dot(N, dir)));
                        direct += rad;
                        highlight += F0 * Ggx(N, V, dir, rough) * rad;
                    }
                }
            #else
                uint lights = GetAdditionalLightsCount();
                for (uint li = 0u; li < lights; li++)
                {
                    Light al = GetAdditionalLight(li, i.positionWS);
                    float3 rad = al.color * (al.distanceAttenuation * saturate(dot(N, al.direction)));
                    direct += rad;
                    highlight += F0 * Ggx(N, V, al.direction, rough) * rad;
                }
            #endif

            float3 diffuse = albedo * omr * (bakedGI * decalAO + direct);
            float rampV = _DrawObjectPassData.y;
            float3 ramp = SAMPLE_TEXTURE2D_LOD(_ToonRamp, sampler_ToonRamp, float2(saturate(NdotL * 0.5 + 0.5), rampV), 0).rgb;
            float3 rampDark = SAMPLE_TEXTURE2D_LOD(_ToonRamp, sampler_ToonRamp, float2(0.0, rampV), 0).rgb;
            ramp = lerp(ramp, rampDark, (1.0 - shadow) * _ToonShadowRate);
            float3 color = lerp(diffuse, albedo * ramp, _Standard_To_Ramp);

            float3 R = reflect(-V, N);
            float probeLod = PerceptualRoughnessToMipmapLevel(roughness);
            #if defined(_KEY_CUSTOM_SPECCUBE_SET1)
                float3 wall = max((_Custom_SpecCube_BoxMax1.xyz - i.positionWS) / R, (_Custom_SpecCube_BoxMin1.xyz - i.positionWS) / R);
                R = R * min(min(wall.x, wall.y), wall.z) + i.positionWS - _Custom_SpecCube_Pos1.xyz;
                float3 mirror = SAMPLE_TEXTURECUBE_LOD(_Custom_SpecCube1, sampler_Custom_SpecCube1, R, probeLod).rgb;
            #else
                float3 mirror = DecodeHDREnvironment(SAMPLE_TEXTURECUBE_LOD(unity_SpecCube0, samplerunity_SpecCube0, R, probeLod), unity_SpecCube0_HDR);
            #endif
            float grazing = saturate(2.0 - roughness - omr);
            float edge = 1.0 - NdotV;
            color += decalAO * mirror * (1.0 / (rough * rough + 1.0)) * lerp(F0, grazing.xxx, edge * edge * edge * edge);
            color += highlight;

            float blend = max(_RimLightBlend, 1e-5);
            color += (NdotL >= 0.0 ? _RimLightColorLight.rgb : _RimLightColorShadow.rgb) * (smoothstep(1.0 - blend, 1.0, edge) * _RimLightScale);

            float2 mapUV = (i.positionWS.xz - _MapProjectionOffset) / max(_MapProjectionScale, 1e-5) + frac(_Time.x * _MapProjectionSpeed);
            float4 projected = SAMPLE_TEXTURE2D(_MapProjectionTex, sampler_MapProjectionTex, mapUV);
            color = lerp(color, projected.rgb, projected.a * _MapProjectionAlpha);

            color = MixFog(color, i.fogFactor);
            return float4(color, baseMap.a * _BaseColor.a);
        }

        struct PassV2F { float4 positionCS : SV_POSITION; float2 uv : TEXCOORD0; };

        PassV2F passVert(Attributes i)
        {
            PassV2F o;
            o.positionCS = TransformWorldToHClip(TransformObjectToWorld(i.positionOS.xyz));
            o.uv = TRANSFORM_TEX(i.uv, _BaseMap);
            return o;
        }

        void DitherClip(float2 positionCS)
        {
            #if defined(_KEY_DITHER_ALPHA)
                static const float4x4 steps = float4x4(0.06, 0.54, 0.18, 0.66,  0.78, 0.30, 0.90, 0.42,  0.24, 0.72, 0.12, 0.60,  0.96, 0.48, 0.84, 0.36);
                uint2 px = (uint2(positionCS) >> 1) & 3;
                clip(_DitherAlphaValue - steps[px.y][px.x]);
            #endif
        }
        ENDHLSL

        Pass
        {
            Name "Forward"
            Tags { "LightMode" = "UniversalForward" }
            Blend [_SrcBlend] [_DstBlend]
            Cull [_Cull]
            ZWrite [_ZWrite]

            HLSLPROGRAM
            #pragma shader_feature _KEY_CUSTOM_SPECCUBE_SET0 _KEY_CUSTOM_SPECCUBE_SET1
            #pragma shader_feature _ _S_KEY_BATCH_SIMPLE_LIGHTS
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
            #pragma fragment shadowCasterFrag

            float3 _LightDirection;

            PassV2F shadowVert(Attributes i)
            {
                PassV2F o;
                o.positionCS = TransformWorldToHClip(ApplyShadowBias(TransformObjectToWorld(i.positionOS.xyz), TransformObjectToWorldNormal(i.normalOS), _LightDirection));
                #if UNITY_REVERSED_Z
                    o.positionCS.z = min(o.positionCS.z, o.positionCS.w * UNITY_NEAR_CLIP_VALUE);
                #else
                    o.positionCS.z = max(o.positionCS.z, o.positionCS.w * UNITY_NEAR_CLIP_VALUE);
                #endif
                o.uv = TRANSFORM_TEX(i.uv, _BaseMap);
                return o;
            }

            half4 shadowCasterFrag(PassV2F i) : SV_TARGET
            {
                return 0;
            }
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
            #pragma vertex passVert
            #pragma fragment depthOnlyFrag
            #pragma shader_feature _ _KEY_DITHER_ALPHA

            half4 depthOnlyFrag(PassV2F i) : SV_TARGET
            {
                DitherClip(i.positionCS.xy);
                return 0;
            }
            ENDHLSL
        }

        Pass
        {
            Name "DepthNormals"
            Tags { "LightMode" = "DepthNormals" }
            ZWrite [_ZWrite]
            Cull [_Cull]

            HLSLPROGRAM
            #pragma vertex dnVert
            #pragma fragment dnFrag

            struct DnVaryings
            {
                float4 positionCS : SV_POSITION;
                float3 normalWS   : TEXCOORD0;
                float2 uv         : TEXCOORD1;
            };

            DnVaryings dnVert(Attributes i)
            {
                DnVaryings o;
                o.positionCS = TransformWorldToHClip(TransformObjectToWorld(i.positionOS.xyz));
                o.normalWS   = TransformObjectToWorldNormal(i.normalOS);
                o.uv         = TRANSFORM_TEX(i.uv, _BaseMap);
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
