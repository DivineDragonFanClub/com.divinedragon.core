Shader "CustomRP/Map/MapStandard" {
    Properties {
        _BaseColor ("Color", Color) = (1,1,1,1)
        _BaseMap ("Albedo", 2D) = "white" { }
        _BumpMap ("Normal Map", 2D) = "bump" { }
        _BumpScale ("BumpScale", Range(0.01, 2)) = 1
        _MultiMap ("Multi Map (R=Rough G=Metal B=AO A=FaceMask)", 2D) = "black" { }
        _ToonRamp ("Toon Ramp", 2D) = "white" { }
        _Standard_To_Ramp ("Standard_To_Ramp", Range(0, 1)) = 0.025
        [Toggle(_S_KEY_TOON_SHADOW)] _S_Key_ToonShadow ("ApplyToonShadow", Float) = 0
        _ToonShadowRate ("ToonShadowRate", Range(0, 1)) = 0.5
        _EmissionMap ("Emission Map", 2D) = "white" { }
        _EmissionColor ("Emission Color", Color) = (0,0,0,1)
        _Cutoff ("Alpha Cutoff", Range(0, 1)) = 0.5
        [Toggle(_S_KEY_DETAIL)] _S_Key_Detail ("Detail", Float) = 0
        _DetailBumpMap ("Detail Normal Map", 2D) = "bump" { }
        _DetailBumpScale ("DetailScale", Range(0.01, 2)) = 1
        [Toggle(_S_KEY_RIM_LIGHT)] _S_Key_RimLight ("Use Rim Light", Float) = 0
        _RimLightColorLight ("RimLightColorLight", Color) = (1,1,1,1)
        _RimLightColorShadow ("RimLightColorShadow", Color) = (1,1,1,1)
        _RimLightBlend ("RimLightBlend", Range(0, 1)) = 0
        _RimLightScale ("RimLightScale", Range(0, 1)) = 0
        [Toggle(_S_KEY_MUL_VERTEX_COLOR)] _S_Key_MulVertexColor ("Use Vertex Color", Float) = 0
        [Toggle(_KEY_DITHER_ALPHA)] _Key_DitherAlpha ("Dither Alpha", Float) = 0
        _DitherAlphaValue ("Dither Alpha Value", Range(0, 1)) = 1
        [Toggle(_S_KEY_MASK_COLOR)] _S_Key_MaskColor ("Mask Color", Float) = 0
        _MaskColorMain ("Mask Color Main", Color) = (1,1,1,0)
        _MaskColorSub ("Mask Color Sub", Color) = (1,1,1,0)
        [Toggle(_S_KEY_MAP_SKIP_SPECULAR)] _S_Key_MapSkipSpecular ("Skip Specular", Float) = 0
        [Toggle(_S_KEY_SKIP_FOG)] _S_Key_SkipFog ("Skip Fog", Float) = 0
        _Surface ("__surface", Float) = 0
        _AlphaClip ("__clip", Float) = 0
        _SrcBlend ("__src", Float) = 1
        _DstBlend ("__dst", Float) = 0
        _ZWrite ("__zw", Float) = 1
        _Cull ("__cull", Float) = 2
        _MainTex ("BaseMap", 2D) = "white" { }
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

        TEXTURE2D(_BaseMap);            SAMPLER(sampler_BaseMap);
        TEXTURE2D(_BumpMap);            SAMPLER(sampler_BumpMap);
        TEXTURE2D(_MultiMap);           SAMPLER(sampler_MultiMap);
        TEXTURE2D(_ToonRamp);           SAMPLER(sampler_ToonRamp);
        TEXTURE2D(_EmissionMap);        SAMPLER(sampler_EmissionMap);
        TEXTURE2D(_DetailBumpMap);      SAMPLER(sampler_DetailBumpMap);

        TEXTURE2D(_DecalOcclusionBuffer); SAMPLER(sampler_DecalOcclusionBuffer);
        float4 _DecalOcclusionParams;


        CBUFFER_START(UnityPerMaterial)
            float4 _BaseMap_ST;
            float4 _BumpMap_ST;
            float4 _MultiMap_ST;
            float4 _ToonRamp_ST;
            float4 _EmissionMap_ST;
            float4 _DetailBumpMap_ST;
            float4 _BaseColor;
            float4 _EmissionColor;
            float4 _RimLightColorLight;
            float4 _RimLightColorShadow;
            float4 _MaskColorMain;
            float4 _MaskColorSub;
            float _BumpScale;
            float _DetailBumpScale;
            float _Standard_To_Ramp;
            float _ToonShadowRate;
            float _RimLightBlend;
            float _RimLightScale;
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
            float4 positionOS : POSITION;
            float3 normalOS  : NORMAL;
            float4 tangentOS : TANGENT;
            float4 color     : COLOR;
            float2 uv        : TEXCOORD0;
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
            float4 color       : TEXCOORD5;
            float4 shadowCoord : TEXCOORD6;
            float  fogFactor   : TEXCOORD7;


            DECLARE_LIGHTMAP_OR_SH(lightmapUV, vertexSH, 8);
        };

        Varyings vert(Attributes i)
        {
            Varyings o = (Varyings)0;
            o.positionWS = TransformObjectToWorld(i.positionOS.xyz);
            o.positionCS = TransformWorldToHClip(o.positionWS);
            o.normalWS   = TransformObjectToWorldNormal(i.normalOS);
            o.tangentWS  = TransformObjectToWorldDir(i.tangentOS.xyz);
            o.bitangentWS = cross(o.normalWS, o.tangentWS) * i.tangentOS.w * unity_WorldTransformParams.w;
            o.uv         = TRANSFORM_TEX(i.uv, _BaseMap);
            o.color      = i.color;
            o.shadowCoord = TransformWorldToShadowCoord(o.positionWS);
            o.fogFactor  = ComputeFogFactor(o.positionCS.z);


            OUTPUT_LIGHTMAP_UV(i.lightmapUV, unity_LightmapST, o.lightmapUV);
            OUTPUT_SH(o.normalWS, o.vertexSH);
            return o;
        }


        float4 frag(Varyings i) : SV_TARGET
        {
            float4 baseMap   = SAMPLE_TEXTURE2D(_BaseMap, sampler_BaseMap, i.uv);


            #if defined(_ALPHATEST_ON)
                clip(baseMap.a * _BaseColor.a - _Cutoff);
            #else
                if (_AlphaClip > 0.5) clip(baseMap.a * _BaseColor.a - _Cutoff);
            #endif

            #if defined(_KEY_DITHER_ALPHA)
                int2 px = int2(i.positionCS.xy) & 3;
                float bayer = (px.y * 4 + px.x) * (1.0 / 16.0);
                clip(_DitherAlphaValue - bayer);
            #endif

            float4 bumpRaw   = SAMPLE_TEXTURE2D(_BumpMap, sampler_BumpMap, i.uv);
            float4 multiMap  = SAMPLE_TEXTURE2D(_MultiMap, sampler_MultiMap, i.uv);


            float occlusion = 1.0;


            float3 N_geo = normalize(i.normalWS);
            float3 T     = normalize(i.tangentWS);
            float3 B     = SafeNormalize(i.bitangentWS);
            float3x3 TBN = float3x3(T, B, N_geo);

            float nx = 2.0 * bumpRaw.r * bumpRaw.a - 1.0;
            float ny = 2.0 * bumpRaw.g - 1.0;
            float nz = sqrt(max(0.0, 1.0 - min(nx * nx + ny * ny, 1.0)));
            float3 N = T * (nx * _BumpScale) + B * (ny * _BumpScale) + N_geo * nz;

            float3 V = SafeNormalize(GetWorldSpaceViewDir(i.positionWS));

            Light mainLight = GetMainLight(i.shadowCoord);
            float mapShadow = mainLight.shadowAttenuation;
            #if defined(_MAIN_LIGHT_SHADOWS) || defined(_MAIN_LIGHT_SHADOWS_CASCADE)
                float shadowFade = GetShadowFade(i.positionWS);
                #if defined(_MAIN_LIGHT_SHADOWS_CASCADE)
                    if (i.shadowCoord.w > 3.5) shadowFade = 1.0;
                #endif
                mapShadow = lerp(mapShadow, 1.0, shadowFade);
            #endif
            #if defined(SHADOWS_SHADOWMASK) && defined(LIGHTMAP_ON)
                mapShadow = min(mapShadow, 1.0 + dot(SAMPLE_TEXTURE2D(unity_ShadowMask, samplerunity_Lightmap, i.lightmapUV) - 1.0, _MainLightOcclusionProbes));
            #endif
            float3 L = SafeNormalize(mainLight.direction);
            float NdotL   = saturate(dot(N, L));
            float NdotL01 = dot(N, L) * 0.5 + 0.5;
            float NdotV   = saturate(dot(N, V));


            float rampV = _DrawObjectPassData.y;
            float3 rampLit  = SAMPLE_TEXTURE2D_LOD(_ToonRamp, sampler_ToonRamp, float2(saturate(NdotL01), rampV), 0).rgb;
            float3 rampDark = SAMPLE_TEXTURE2D_LOD(_ToonRamp, sampler_ToonRamp, float2(0.0, rampV), 0).rgb;
            float toonT = 0.0;
            #if defined(_S_KEY_TOON_SHADOW)
                toonT = (1.0 - mapShadow) * _ToonShadowRate;
            #endif

            float3 albedo = baseMap.rgb * _BaseColor.rgb;

            float3 decalAO = float3(1, 1, 1);
            if (_DecalOcclusionParams.y > 0.0)
            {
                float2 aoSize;
                _DecalOcclusionBuffer.GetDimensions(aoSize.x, aoSize.y);
                float2 aoUV = i.positionCS.xy / aoSize;
                float ao = SAMPLE_TEXTURE2D_LOD(_DecalOcclusionBuffer, sampler_DecalOcclusionBuffer, aoUV, 0).r;
                float3 lit = lerp(ao.xxx, float3(1, 1, 1), albedo * _DecalOcclusionParams.x);
                decalAO = lerp(float3(1, 1, 1), lit, _DecalOcclusionParams.y * _DrawObjectPassData.w);
            }
            float metallic = multiMap.g;
            float roughness = multiMap.r;


            float3 rim = 0;
            #if defined(_S_KEY_RIM_LIGHT)
                if (_RimLightScale > 0.0)
                {
                    float blend     = max(_RimLightBlend, 1e-5);
                    float rimEdge   = smoothstep(1.0 - blend, 1.0, 1.0 - NdotV) * _RimLightScale;
                    float3 rimColor = dot(N, L) >= 0.0 ? _RimLightColorLight.rgb : _RimLightColorShadow.rgb;
                    rim = rimColor * rimEdge;
                }
            #endif


            float3 emission = float3(0, 0, 0);
            #if defined(_EMISSION)
                emission = SAMPLE_TEXTURE2D(_EmissionMap, sampler_EmissionMap, i.uv).rgb * _EmissionColor.rgb;
            #endif


            float3 bakedGI;
            #if defined(LIGHTMAP_ON)
                {
                    float4 lmc = SAMPLE_TEXTURE2D(unity_Lightmap, samplerunity_Lightmap, i.lightmapUV);
                    bakedGI = lmc.rgb / max(lmc.a, 0.01);
                    #if defined(DIRLIGHTMAP_COMBINED)
                        float4 lmd = SAMPLE_TEXTURE2D(unity_LightmapInd, samplerunity_Lightmap, i.lightmapUV);
                        bakedGI *= (dot(N, lmd.xyz - 0.5) + 0.5) / max(lmd.w, 1e-4);
                    #endif
                }
            #else
                bakedGI = SAMPLE_GI(i.lightmapUV, i.vertexSH, N);
            #endif


            float  omr = 0.96 * (1.0 - metallic);
            float3 F0  = lerp(float3(0.04, 0.04, 0.04), albedo, metallic);
            float  rough = max(roughness * roughness, 0.0078125);
            float3 directLight = NdotL * mapShadow * mainLight.color;
            float3 specular = float3(0, 0, 0);
            #if !defined(_S_KEY_MAP_SKIP_SPECULAR)
                float3 R          = reflect(-V, N);
                float mipLevel    = PerceptualRoughnessToMipmapLevel(roughness);
                float4 probeRaw   = SAMPLE_TEXTURECUBE_LOD(unity_SpecCube0, samplerunity_SpecCube0, R, mipLevel);
                float3 probeColor = DecodeHDREnvironment(probeRaw, unity_SpecCube0_HDR);
                float grazing     = saturate(1.0 - roughness + 1.0 - omr);
                float fres        = pow(1.0 - NdotV, 4.0);
                specular = probeColor * (1.0 / (rough * rough + 1.0)) * lerp(F0, grazing.xxx, fres) * occlusion * decalAO;
                float3 H = SafeNormalize(L + V);
                float NoH = saturate(dot(N, H));
                float LoH = saturate(dot(L, H));
                float d = NoH * NoH * (rough * rough - 1.0) + 1.00001;
                float spec = rough * rough / (d * d * max(0.1, LoH * LoH) * (rough * 4.0 + 2.0)) - 6.1e-5;
                specular += F0 * min(max(spec, 0.0), 100.0) * directLight;
            #endif

            float3 addLight = float3(0, 0, 0);
            uint addCount = GetAdditionalLightsCount();
            for (uint li = 0u; li < addCount; li++)
            {
                Light al = GetAdditionalLight(li, i.positionWS);
                float3 rad = al.color * (al.distanceAttenuation * saturate(dot(N, al.direction)));
                addLight += rad;
                #if !defined(_S_KEY_MAP_SKIP_SPECULAR)
                    float3 aH = SafeNormalize(al.direction + V);
                    float aNoH = saturate(dot(N, aH));
                    float aLoH = saturate(dot(al.direction, aH));
                    float ad = aNoH * aNoH * (rough * rough - 1.0) + 1.00001;
                    float aSpec = rough * rough / (ad * ad * max(0.1, aLoH * aLoH) * (rough * 4.0 + 2.0)) - 6.1e-5;
                    specular += F0 * min(max(aSpec, 0.0), 100.0) * rad;
                #endif
            }

            float3 diffuseLight = bakedGI * occlusion * decalAO + directLight + addLight;
            float3 diffuse = albedo * omr * diffuseLight;
            float3 rampDiffuse = albedo * lerp(rampLit, rampDark, toonT);
            diffuse = lerp(diffuse, rampDiffuse, _Standard_To_Ramp);
            float3 finalColor  = diffuse + specular + rim + emission;

            #if defined(_S_KEY_MASK_COLOR)
                float faceMask = multiMap.a;
                finalColor *= lerp(_MaskColorSub.rgb, _MaskColorMain.rgb, faceMask);
            #endif

            #if defined(_S_KEY_MUL_VERTEX_COLOR)
                finalColor *= i.color.rgb;
            #endif

            finalColor = ApplyMapProjection(finalColor, i.positionWS);

            #if !defined(_S_KEY_SKIP_FOG)
                finalColor = MixFog(finalColor, i.fogFactor);
            #endif

            float outA = baseMap.a * _BaseColor.a;
            if (_Surface > 0.5)
            {
                clip(outA - 0.002);
                if (any(isnan(finalColor)) || any(isinf(finalColor))) finalColor = 0;
            }
            #if defined(_ALPHAPREMULTIPLY_ON)
                finalColor *= outA;
            #endif
            return float4(finalColor, outA);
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
            #pragma shader_feature _ _ALPHATEST_ON
            #pragma shader_feature _ _ALPHAPREMULTIPLY_ON
            #pragma shader_feature _ _KEY_DITHER_ALPHA
            #pragma shader_feature _ _S_KEY_RIM_LIGHT
            #pragma shader_feature _ _S_KEY_TOON_SHADOW
            #pragma shader_feature _ _S_KEY_DETAIL
            #pragma shader_feature _ _S_KEY_MUL_VERTEX_COLOR
            #pragma shader_feature _ _S_KEY_MASK_COLOR
            #pragma shader_feature _ _S_KEY_MAP_SKIP_SPECULAR
            #pragma shader_feature _ _S_KEY_SKIP_FOG
            #pragma shader_feature _ _EMISSION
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
            #pragma shader_feature _ _ALPHATEST_ON

            struct ShadowV2F { float4 positionCS : SV_POSITION; float2 uv : TEXCOORD0; };

            ShadowV2F shadowVert(Attributes i)
            {
                ShadowV2F o;
                o.positionCS = TransformWorldToHClip(TransformObjectToWorld(i.positionOS.xyz));
                o.uv = TRANSFORM_TEX(i.uv, _BaseMap);
                return o;
            }
            half4 shadowFrag(ShadowV2F i) : SV_TARGET
            {
                #if defined(_ALPHATEST_ON)
                    float a = SAMPLE_TEXTURE2D(_BaseMap, sampler_BaseMap, i.uv).a * _BaseColor.a;
                    clip(a - _Cutoff);
                #endif
                return 0;
            }
            ENDHLSL
        }


        Pass
        {
            Name "DepthOnly"
            Tags { "LightMode" = "DepthOnly" }
            ZWrite [_ZWrite]
            ColorMask 0
            Cull [_Cull]

            HLSLPROGRAM
            #pragma vertex depthVert
            #pragma fragment depthFrag
            #pragma shader_feature _ _ALPHATEST_ON

            struct DepthV2F { float4 positionCS : SV_POSITION; float2 uv : TEXCOORD0; };

            DepthV2F depthVert(Attributes i)
            {
                DepthV2F o;
                o.positionCS = TransformWorldToHClip(TransformObjectToWorld(i.positionOS.xyz));
                o.uv = TRANSFORM_TEX(i.uv, _BaseMap);
                return o;
            }
            half4 depthFrag(DepthV2F i) : SV_TARGET
            {
                clip(_ZWrite - 0.5);
                #if defined(_ALPHATEST_ON)
                    float a = SAMPLE_TEXTURE2D(_BaseMap, sampler_BaseMap, i.uv).a * _BaseColor.a;
                    clip(a - _Cutoff);
                #endif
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
            #pragma shader_feature _ _ALPHATEST_ON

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
                clip(_ZWrite - 0.5);
                #if defined(_ALPHATEST_ON)
                    float a = SAMPLE_TEXTURE2D(_BaseMap, sampler_BaseMap, i.uv).a * _BaseColor.a;
                    clip(a - _Cutoff);
                #endif
                return half4(normalize(i.normalWS) * 0.5 + 0.5, 0);
            }
            ENDHLSL
        }
    }

    Fallback "Hidden/Universal Render Pipeline/FallbackError"
}
