Shader "CustomRP/Chara/CharaTrans" {
    Properties {
        _BaseColor ("Color", Color) = (1,1,1,1)
        _BaseMap ("Albedo", 2D) = "white" { }
        _BumpMap ("Normal Map", 2D) = "bump" { }
        _BumpScale ("BumpScale", Range(0.01, 2)) = 1
        _MultiMap ("Multi Map", 2D) = "black" { }
        _LitDiffuse_To_Simple ("LitDiffuse_To_Simple", Range(0, 1)) = 0.5
        _OutlineColor ("OutlineColor", Color) = (0.5,0.5,0.5,1)
        _OutlineScale ("OutlineScale", Range(0, 10)) = 5
        _OutlineTexMipLevel ("OutlineTexMipLevel", Range(0, 12)) = 4
        _OutlineOriginalColorRate ("OutlineOriginalColorRate", Range(0, 1)) = 0
        _OutlineGameScale ("OutlineGameScale", Range(0, 1)) = 1
        _RimLightColorLight ("RimLightColorLight", Color) = (1,1,1,1)
        _RimLightColorShadow ("RimLightColorShadow", Color) = (1,1,1,1)
        _RimLightBlend ("RimLightBlend", Range(0, 1)) = 0
        _RimLightScale ("RimLightScale", Range(0, 1)) = 0
        [Toggle(_KEY_DITHER_ALPHA)] _Key_DitherAlpha ("Dither Alpha", Float) = 0
        _DitherAlphaValue ("Dither Alpha Value", Range(0, 1)) = 1
        _Cull ("__cull", Float) = 2
    }
    SubShader
    {
        Tags {"RenderPipeline"="UniversalPipeline" "RenderType"="Opaque" "IgnoreProjector"="True" "Queue"="AlphaTest+40"}
        LOD 300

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

        SAMPLER(sampler_LinearClamp);

        TEXTURE2D(_BaseMap);    SAMPLER(sampler_BaseMap);
        TEXTURE2D(_BumpMap);    SAMPLER(sampler_BumpMap);
        TEXTURE2D(_MultiMap);   SAMPLER(sampler_MultiMap);
        uniform real _DitherAlphaValue;
        float4 _CustomExposure;

        CBUFFER_START(UnityPerMaterial)
        uniform float4 _BaseMap_ST;
        uniform real4 _BaseColor;
        uniform real4 _RimLightColorLight;
        uniform real4 _RimLightColorShadow;
        uniform real4 _OutlineColor;
        uniform real _BumpScale;
        uniform real _LitDiffuse_To_Simple;
        uniform real _RimLightBlend;
        uniform real _RimLightScale;
        uniform real _OutlineScale;
        uniform real _OutlineGameScale;
        uniform real _OutlineOriginalColorRate;
        uniform real _OutlineTexMipLevel;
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
            float3 positionOS   : POSITION;
            float3 normalDirOS  : NORMAL;
            float4 tangentDirOS : TANGENT;
            real4 color         : COLOR;
            float2 uv0          : TEXCOORD0;
        };

        struct VertexOutput
        {
            float4 positionCS : SV_POSITION;
            float2 uv         : TEXCOORD0;
            float3 positionWS : TEXCOORD1;
            float4 normalWS    : TEXCOORD2;
            float4 tangentWS   : TEXCOORD3;
            float4 bitangentWS : TEXCOORD4;
            float  fogFactor   : TEXCOORD5;
        };

        struct OutlineOutput
        {
            float4 positionCS : SV_POSITION;
            float2 uv         : TEXCOORD0;
        };

        VertexOutput vert(VertexInput i)
        {
            VertexOutput o = (VertexOutput)0;
            float3 positionWS = TransformObjectToWorld(i.positionOS);
            o.positionCS = TransformWorldToHClip(positionWS);
            o.positionWS = positionWS;
            o.uv = i.uv0 * _BaseMap_ST.xy + _BaseMap_ST.zw;
            float3 viewWS = _WorldSpaceCameraPos - positionWS;
            float3 normalWS = TransformObjectToWorldNormal(i.normalDirOS);
            float3 tangentWS = TransformObjectToWorldDir(i.tangentDirOS.xyz);
            float3 bitangentWS = cross(normalWS, tangentWS) * (i.tangentDirOS.w * GetOddNegativeScale());
            o.normalWS = float4(normalWS, viewWS.x);
            o.tangentWS = float4(tangentWS, viewWS.y);
            o.bitangentWS = float4(bitangentWS, viewWS.z);
            o.fogFactor = ComputeFogFactor(o.positionCS.z);
            return o;
        }

        real4 frag(VertexOutput i) : SV_TARGET
        {
            #if defined(_KEY_DITHER_ALPHA)
                DitherClip(_DitherAlphaValue, i.positionCS.xy);
            #endif

            float4 baseMap  = SAMPLE_TEXTURE2D(_BaseMap, sampler_BaseMap, i.uv);
            float4 bumpRaw  = SAMPLE_TEXTURE2D(_BumpMap, sampler_BumpMap, i.uv);
            float4 multiMap = SAMPLE_TEXTURE2D(_MultiMap, sampler_MultiMap, i.uv);

            float nx = 2.0 * bumpRaw.r * bumpRaw.a - 1.0;
            float ny = 2.0 * bumpRaw.g - 1.0;
            float nz = sqrt(max(0.0, 1.0 - min(nx * nx + ny * ny, 1.0)));
            float3 T = normalize(i.tangentWS.xyz);
            float3 B = i.bitangentWS.xyz * rsqrt(max(dot(i.bitangentWS.xyz, i.bitangentWS.xyz), FLT_MIN));
            float3 N = T * (nx * _BumpScale) + B * (ny * _BumpScale) + normalize(i.normalWS.xyz) * nz;
            float3 viewWS = float3(i.normalWS.w, i.tangentWS.w, i.bitangentWS.w);
            float3 V = viewWS * rsqrt(max(dot(viewWS, viewWS), FLT_MIN));

            Light charaLight = GetCharaLight();
            float3 L = charaLight.direction;
            float3 lightColor = charaLight.color;
            float NdotL = dot(N, L);
            float NdotLsat = saturate(NdotL);
            float NdotV = saturate(dot(N, V));
            float3 H = SafeNormalize(V + L);
            float NdotH = saturate(dot(N, H));
            float LdotH = saturate(dot(H, L));

            float perceptualRoughness = multiMap.r;
            float metallic = multiMap.g;
            float roughness = max(perceptualRoughness * perceptualRoughness, 0.0078125);
            float roughness2 = roughness * roughness;

            float3 albedo = baseMap.rgb * _BaseColor.rgb;
            float oneMinusReflectivity = 0.96 - metallic * 0.96;
            float3 diffuseColor = albedo * oneMinusReflectivity;
            float3 specColor = lerp(float3(0.04, 0.04, 0.04), albedo, metallic);
            float grazing = saturate(2.0 - perceptualRoughness - oneMinusReflectivity);

            float3 R = reflect(-V, N);
            float mip = perceptualRoughness * (1.7 - 0.7 * perceptualRoughness) * 6.0;
            float3 env = DecodeHDREnvironment(SAMPLE_TEXTURECUBE_LOD(unity_SpecCube0, samplerunity_SpecCube0, R, mip), unity_SpecCube0_HDR);

            float3 diffuse = diffuseColor * (SampleSH(N) + NdotLsat * lightColor);
            diffuse = lerp(diffuse, albedo * lightColor, _LitDiffuse_To_Simple);

            float d = NdotH * NdotH * (roughness2 - 1.0) + 1.00001;
            float specTerm = roughness2 / (d * d * max(0.1, LdotH * LdotH) * (roughness * 4.0 + 2.0)) - 6.1e-5;
            specTerm = clamp(specTerm, 0.0, 100.0);
            float fresnel = Pow4(1.0 - NdotV);
            float3 envSpecular = env * (1.0 / (roughness2 + 1.0)) * lerp(specColor, grazing.xxx, fresnel);

            float3 color = diffuse + envSpecular + specColor * specTerm * NdotLsat * lightColor;

            float edge = saturate((_RimLightBlend - NdotV) / _RimLightBlend);
            float3 rimColor = NdotL >= 0.0 ? _RimLightColorLight.rgb : _RimLightColorShadow.rgb;
            color += rimColor * (edge * edge * (3.0 - 2.0 * edge)) * _RimLightScale;

            #if defined(_CUSTOM_SHADOWS)
                float customShadow = CharaCustomShadow(i.positionWS);
                color *= customShadow;
            #endif

            color *= multiMap.b;
            color = lerp(MixFog(color, i.fogFactor), color, _DrawObjectPassData.z);
            color *= _CustomExposure.y;
            return real4(color, baseMap.a * _BaseColor.a);
        }

        OutlineOutput vertOutline(VertexInput i)
        {
            OutlineOutput o = (OutlineOutput)0;
            float distToCam = length(TransformObjectToWorld(i.positionOS) - _WorldSpaceCameraPos);
            float distFactor = max(min(distToCam * unity_CameraInvProjection._m11, 1.16577) / ((1.5 - 0.6499 * _DrawObjectPassData.z) * 0.46631), 1.0);
            real3 outline = i.normalDirOS * 0.001 * _OutlineScale * _OutlineGameScale * distFactor * i.color.r;  // 放大100倍的模型缩放因子为0.00001，默认为0.001
            o.positionCS = TransformObjectToHClip(i.positionOS + outline);
            o.uv = i.uv0 * _BaseMap_ST.xy + _BaseMap_ST.zw;
            return o;
        }

        real4 fragOutline(OutlineOutput i): SV_TARGET
        {
            #if defined(_KEY_ENGAGE)
                return real4(real3(0.223022, 0.223022, 1.0) * _CustomExposure.y, _OutlineColor.a);
            #endif

            real4 output;
    
            float3 temp_2 = SAMPLE_TEXTURE2D_LOD(_BaseMap, sampler_LinearClamp, i.uv, _OutlineTexMipLevel);

            float temp_3 = temp_2.r;
            float temp_4 = temp_2.g;
            float temp_5 = temp_2.b;
    
            float temp_8 = 0.0 - _BaseColor.r;
            float temp_6 = 0.0 - _BaseColor.g;
            float temp_10 = 0.0 - _BaseColor.b;
            
            float temp_9 = temp_3 * temp_8;
            float temp_7 = temp_4 * temp_6;
            float temp_11 = temp_5 * temp_10;
    
            float temp_13 = mad(temp_9, _OutlineOriginalColorRate, _OutlineOriginalColorRate);
            float temp_12 = mad(temp_7, _OutlineOriginalColorRate, _OutlineOriginalColorRate);
            float temp_14 = mad(temp_11, _OutlineOriginalColorRate, _OutlineOriginalColorRate);
    
            float temp_16 = mad(temp_3, _BaseColor.r, temp_13);
            float temp_17 = mad(temp_4, _BaseColor.g, temp_12);
            float temp_15 = mad(temp_5, _BaseColor.b, temp_14);
    
            float temp_19 = temp_16 * _OutlineColor.r;
            float temp_20 = temp_17 * _OutlineColor.g;
            float temp_18 = temp_15 * _OutlineColor.b;

            float temp_22 = temp_19 * _CustomExposure.y;
            float temp_23 = temp_20 * _CustomExposure.y;
            float temp_21 = temp_18 * _CustomExposure.y;
    
            output.x = temp_22;
            output.y = temp_23;
            output.z = temp_21;
            output.w = _OutlineColor.a;
    
            return output;
        }
        ENDHLSL

        pass
        {
            Name "Forward"
            Tags {"LightMode"="UniversalForward"}

            Blend SrcAlpha OneMinusSrcAlpha
            ZWrite On
            ZTest LEqual
            Cull [_Cull]

            HLSLPROGRAM
            #pragma multi_compile_fog
            #pragma multi_compile _ _CUSTOM_SHADOWS
            #pragma shader_feature _ _KEY_DITHER_ALPHA
            #pragma vertex vert
            #pragma fragment frag
            ENDHLSL
        }
        pass
        {
            Name "Outline"
            Tags {"LightMode"="SRPDefaultUnlit"}
            //"LIGHTMODE" = "Outline"
            Cull Front

            HLSLPROGRAM
            #pragma shader_feature _ _KEY_ENGAGE
            #pragma vertex vertOutline
            #pragma fragment fragOutline

            ENDHLSL
        }
    }

    Fallback "Hidden/Universal Render Pipeline/FallbackError"
}