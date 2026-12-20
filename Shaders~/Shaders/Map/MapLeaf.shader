Shader "CustomRP/Map/MapLeaf" {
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
        _EmissionMap ("Emission Map", 2D) = "black" { }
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
        [Toggle(_S_KEY_MAP_SKIP_SPECULAR)] _S_Key_MapSkipSpecular ("Skip Specular", Float) = 0
        [HideInInspector] _Cull ("__cull", Float) = 0
        [HideInInspector] _MainTex ("BaseMap", 2D) = "white" { }
        _Preset ("Preset", Float) = 0
        _WindVector ("Wind Vector (xyz=dir, w=phase frequency)", Vector) = (1, 0, 0, 1)
        _WindPower ("Wind Power", Range(0, 1)) = 0.1
        _WindSpeed ("Wind Speed", Range(0, 500)) = 50
        _TranslucentRange ("Translucent Range", Range(0, 1)) = 0.5
        _LambertScale ("Lambert Scale", Range(0, 10)) = 2
        _LightEmmision ("Light Emmision", Range(0, 5)) = 1
        [Toggle(_S_KEY_VERTEX_COLOR_WEIGHT)] _VertexColorWeight ("Vertex Color Wind Weight", Float) = 0
    }

    SubShader
    {
        Tags { "Queue" = "AlphaTest" "RenderPipeline" = "UniversalPipeline" "RenderType" = "TransparentCutout" "IgnoreProjector" = "True" }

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
            float4 _WindVector;
            float _BumpScale;
            float _DetailBumpScale;
            float _Standard_To_Ramp;
            float _ToonShadowRate;
            float _RimLightBlend;
            float _RimLightScale;
            float _DitherAlphaValue;
            float _Cutoff;
            float _WindPower;
            float _WindSpeed;
            float _TranslucentRange;
            float _LambertScale;
            float _LightEmmision;
            float _Preset;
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
            float4 shadowCoord : TEXCOORD6;
            float  fogFactor   : TEXCOORD7;
            DECLARE_LIGHTMAP_OR_SH(lightmapUV, vertexSH, 8);
            float4 transl      : TEXCOORD9;
        };


        float3 ApplyWind(float3 positionWS, float2 uv)
        {
            float phase      = positionWS.x + positionWS.y + positionWS.z + _Time.x * _WindSpeed;
            float swayFactor = sin(phase) + _WindPower;
            float weight     = uv.y * uv.y * _WindPower;
            return positionWS + _WindVector.xyz * (weight * swayFactor);
        }

        Varyings vert(Attributes i)
        {
            Varyings o = (Varyings)0;
            float3 positionWS = TransformObjectToWorld(i.positionOS.xyz);
            positionWS = ApplyWind(positionWS, i.uv);

            o.positionWS  = positionWS;
            o.positionCS  = TransformWorldToHClip(positionWS);
            o.normalWS    = TransformObjectToWorldNormal(i.normalOS);
            o.tangentWS   = TransformObjectToWorldDir(i.tangentOS.xyz);
            o.bitangentWS = cross(o.normalWS, o.tangentWS) * i.tangentOS.w * unity_WorldTransformParams.w;
            o.uv          = TRANSFORM_TEX(i.uv, _BaseMap);
            o.shadowCoord = TransformWorldToShadowCoord(positionWS);
            o.fogFactor   = ComputeFogFactor(o.positionCS.z);
            OUTPUT_LIGHTMAP_UV(i.lightmapUV, unity_LightmapST, o.lightmapUV);
            OUTPUT_SH(o.normalWS, o.vertexSH);

            float3 Lv = normalize(_MainLightPosition.xyz);
            float3 Vv = SafeNormalize(GetWorldSpaceViewDir(positionWS));
            float b = saturate((-dot(Lv, Vv) - (1.0 - 2.0 * _TranslucentRange)) / max(2.0 * _TranslucentRange, 1e-5));
            b = b * b * (3.0 - 2.0 * b) * i.uv.y;
            o.transl = float4(b * _LightEmmision * _MainLightColor.rgb, 1.0 + b * _LambertScale);
            return o;
        }

        float4 frag(Varyings i) : SV_TARGET
        {
            float4 baseMap = SAMPLE_TEXTURE2D(_BaseMap, sampler_BaseMap, i.uv);
            clip(baseMap.a * _BaseColor.a - _Cutoff);

            float4 bumpRaw  = SAMPLE_TEXTURE2D(_BumpMap, sampler_BumpMap, i.uv);
            float4 multiMap = SAMPLE_TEXTURE2D(_MultiMap, sampler_MultiMap, i.uv);
            float roughness = multiMap.r;
            float metallic  = multiMap.g;
            #if defined(_S_KEY_MAP_SKIP_SPECULAR)
                metallic = 0.0;
            #endif

            float nx = 2.0 * bumpRaw.r * bumpRaw.a - 1.0;
            float ny = 2.0 * bumpRaw.g - 1.0;
            float nz = sqrt(max(0.0, 1.0 - min(nx * nx + ny * ny, 1.0)));
            float3 N = normalize(i.tangentWS) * (nx * _BumpScale) + SafeNormalize(i.bitangentWS) * (ny * _BumpScale) + normalize(i.normalWS) * nz;

            float3 V = SafeNormalize(GetWorldSpaceViewDir(i.positionWS));
            Light mainLight = GetMainLight(i.shadowCoord);
            float mapShadow = mainLight.shadowAttenuation;
            #if defined(SHADOWS_SHADOWMASK) && defined(LIGHTMAP_ON)
                mapShadow = min(mapShadow, 1.0 + dot(SAMPLE_TEXTURE2D(unity_ShadowMask, samplerunity_Lightmap, i.lightmapUV) - 1.0, _MainLightOcclusionProbes));
            #endif
            float3 L = SafeNormalize(mainLight.direction);
            float ndlRaw = dot(N, L);
            float NdotL  = saturate(ndlRaw);
            float NdotV  = saturate(dot(N, V));

            float3 albedo = baseMap.rgb * _BaseColor.rgb;
            float omr = 0.96 * (1.0 - metallic);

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
                bakedGI = SampleSH(N);
            #endif

            float3 directLight = NdotL * mapShadow * unity_LightData.z * mainLight.color;
            float3 pbr = (bakedGI + directLight) * (albedo * omr) * i.transl.w + i.transl.rgb;

            float rampV = _DrawObjectPassData.y;
            float3 rampLit  = SAMPLE_TEXTURE2D_LOD(_ToonRamp, sampler_ToonRamp, float2(saturate(ndlRaw * 0.5 + 0.5), rampV), 0).rgb;
            float3 rampDark = SAMPLE_TEXTURE2D_LOD(_ToonRamp, sampler_ToonRamp, float2(0.0, rampV), 0).rgb;
            float3 toon = albedo * lerp(rampLit, rampDark, (1.0 - mapShadow) * _ToonShadowRate);
            float3 finalColor = lerp(pbr, toon, _Standard_To_Ramp);

            #if !defined(_S_KEY_MAP_SKIP_SPECULAR)
                float rough = max(roughness * roughness, 0.0078125);
                float3 F0 = lerp(float3(0.04, 0.04, 0.04), albedo, metallic);
                float3 R = reflect(-V, N);
                float4 probeRaw = SAMPLE_TEXTURECUBE_LOD(unity_SpecCube0, samplerunity_SpecCube0, R, PerceptualRoughnessToMipmapLevel(roughness));
                float3 probeColor = DecodeHDREnvironment(probeRaw, unity_SpecCube0_HDR);
                float grazing = saturate(1.0 - roughness + 1.0 - omr);
                float fres = pow(1.0 - NdotV, 4.0);
                finalColor += probeColor * (1.0 / (rough * rough + 1.0)) * lerp(F0, grazing.xxx, fres);
                float3 H = SafeNormalize(L + V);
                float NoH = saturate(dot(N, H));
                float LoH = saturate(dot(L, H));
                float d = NoH * NoH * (rough * rough - 1.0) + 1.00001;
                float spec = rough * rough / (d * d * max(0.1, LoH * LoH) * (rough * 4.0 + 2.0)) - 6.1e-5;
                finalColor += F0 * min(max(spec, 0.0), 100.0) * directLight;
            #else
                finalColor += (bakedGI + directLight) * albedo * 0.04;
            #endif

            #if defined(_S_KEY_RIM_LIGHT)
                if (_RimLightScale > 0.0 && _RimLightBlend > 0.0)
                {
                    float x = saturate(1.0 - NdotV / _RimLightBlend);
                    finalColor += x * x * (3.0 - 2.0 * x) * (ndlRaw >= 0.0 ? _RimLightColorLight.rgb : _RimLightColorShadow.rgb) * _RimLightScale;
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
            Cull Off
            ZWrite On

            HLSLPROGRAM
            #pragma shader_feature _ _S_KEY_RIM_LIGHT
            #pragma shader_feature _ _S_KEY_TOON_SHADOW
            #pragma shader_feature _ _S_KEY_MAP_SKIP_SPECULAR
            #pragma shader_feature _ _S_KEY_VERTEX_COLOR_WEIGHT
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
            Cull Off

            HLSLPROGRAM
            #pragma shader_feature _ _S_KEY_VERTEX_COLOR_WEIGHT
            #pragma vertex shadowVert
            #pragma fragment shadowFrag

            struct ShadowVaryings { float4 positionCS : SV_POSITION; float2 uv : TEXCOORD0; };

            ShadowVaryings shadowVert(Attributes i)
            {
                ShadowVaryings o;
                float3 positionWS = TransformObjectToWorld(i.positionOS.xyz);
                positionWS = ApplyWind(positionWS, i.uv);
                o.positionCS = TransformWorldToHClip(positionWS);
                o.uv = TRANSFORM_TEX(i.uv, _BaseMap);
                return o;
            }
            half4 shadowFrag(ShadowVaryings i) : SV_TARGET
            {
                float a = SAMPLE_TEXTURE2D(_BaseMap, sampler_BaseMap, i.uv).a * _BaseColor.a;
                clip(a - _Cutoff);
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
            Cull Off

            HLSLPROGRAM
            #pragma shader_feature _ _S_KEY_VERTEX_COLOR_WEIGHT
            #pragma vertex depthVert
            #pragma fragment depthFrag

            struct DepthVaryings { float4 positionCS : SV_POSITION; float2 uv : TEXCOORD0; };

            DepthVaryings depthVert(Attributes i)
            {
                DepthVaryings o;
                float3 positionWS = TransformObjectToWorld(i.positionOS.xyz);
                positionWS = ApplyWind(positionWS, i.uv);
                o.positionCS = TransformWorldToHClip(positionWS);
                o.uv = TRANSFORM_TEX(i.uv, _BaseMap);
                return o;
            }
            half4 depthFrag(DepthVaryings i) : SV_TARGET
            {
                float a = SAMPLE_TEXTURE2D(_BaseMap, sampler_BaseMap, i.uv).a * _BaseColor.a;
                clip(a - _Cutoff);
                return 0;
            }
            ENDHLSL
        }


        Pass
        {
            Name "DepthNormals"
            Tags { "LightMode" = "DepthNormals" }
            ZWrite On
            Cull Off

            HLSLPROGRAM
            #pragma shader_feature _ _S_KEY_VERTEX_COLOR_WEIGHT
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
                float3 positionWS = TransformObjectToWorld(i.positionOS.xyz);
                positionWS = ApplyWind(positionWS, i.uv);
                o.positionCS = TransformWorldToHClip(positionWS);
                o.normalWS   = TransformObjectToWorldNormal(i.normalOS);
                o.uv         = TRANSFORM_TEX(i.uv, _BaseMap);
                return o;
            }
            half4 dnFrag(DnVaryings i) : SV_TARGET
            {
                float a = SAMPLE_TEXTURE2D(_BaseMap, sampler_BaseMap, i.uv).a * _BaseColor.a;
                clip(a - _Cutoff);
                return half4(normalize(i.normalWS) * 0.5 + 0.5, 0);
            }
            ENDHLSL
        }
    }

    Fallback "Hidden/Universal Render Pipeline/FallbackError"
}
