Shader "CustomRP/Map/MapWater" {
    Properties {
        [HideInInspector] _Surface ("__surface", Float) = 0
        [HideInInspector] _SrcBlend ("__src", Float) = 5
        [HideInInspector] _DstBlend ("__dst", Float) = 10
        _BaseMap ("Color Map", 2D) = "white" { }
        _BumpMap ("Bump Map", 2D) = "bump" { }
        _ReflectionTexCube ("Reflection Cube", Cube) = "black" { }
        _ShoreTex ("Shore Texture (foam noise)", 2D) = "black" { }
        _FlowMap ("Flow Map", 2D) = "gray" { }
        _FoamColor ("Foam (rgb unused by the game, a = amount added)", Color) = (0.01, 0.01, 0.01, 0.1)
        _ShadowColor ("Shadow Color", Color) = (0, 0, 0, 1)
        _ShadowExp ("Shadow Exponent", Float) = 1
        _ReflectionIntensity ("Reflection Intensity", Range(0, 1)) = 0.25
        _BaseColor ("Base Color", Color) = (0.745, 0.587, 0.552, 0.447)
        _DeepColor ("Deep Color", Color) = (0.102, 0.189, 0.171, 0.325)
        [HDR] _ReflectionColor ("Reflection Color", Color) = (0.877, 0.877, 0.877, 1)
        [HDR] _SpecularColor ("Specular Color", Color) = (0.32, 0.27, 0.27, 1)
        _Shininess ("Shininess", Range(2, 500)) = 199
        _FresnelScale ("Fresnel Scale", Range(0.15, 4)) = 0.15
        _WorldLightDir ("Specular Light Direction", Vector) = (0.314, -0.938, -0.146, 1)
        _DistortParams ("Distortion (BumpAmp, _, FresnelPower, FresnelBias)", Vector) = (4, 1, 0.5, 0.5)
        _InvFadeParameter ("Auto Fade (Edge, Shore, Blend Depth)", Vector) = (0.28, 1.3, 1, 1)
        _BumpTiling ("Bump Tiling (XY=tile1, ZW=tile2)", Vector) = (8, 8, 8, 8)
        _BumpSpeed ("Bump Speed", Range(0, 10)) = 0.12
        _SkySpeed ("Sky Rotation Speed", Range(-1, 1)) = 0.1
        _FlowDir ("Flow Direction (xy=dir, zw=unused)", Vector) = (0.94, 0.34, 0, 1)
        _FoamIntensity ("Foam Intensity", Range(0, 1)) = 0.125
        _FoamInterval ("Shore Interval", Range(0.1, 10)) = 0.55
        _FoamDistortion ("Shore Distortion", Range(0, 16)) = 2.57
        [Toggle(WATER_FLOWMAP)] _UseFlowMap ("Use Flow Map", Float) = 1
        [Toggle(WATER_REFLECTIVE)] _UseReflection ("Use Reflection Cubemap", Float) = 1
        [Toggle(WATER_SPECULAR)] _SpecularEnabled ("Use Specular", Float) = 1
        _Preset ("Preset", Float) = 3
    }

    SubShader
    {
        Tags { "Queue" = "Transparent-10" "RenderPipeline" = "UniversalPipeline" "RenderType" = "Transparent" "IgnoreProjector" = "True" }
        LOD 100

        Pass
        {
            Name "Forward"
            Tags { "LightMode" = "UniversalForward" }
            Blend [_SrcBlend] [_DstBlend]
            ZWrite Off
            Cull Back

            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma shader_feature _ WATER_REFLECTIVE
            #pragma shader_feature _ WATER_SPECULAR
            #pragma shader_feature _ WATER_FLOWMAP
            #pragma multi_compile _ LIGHTMAP_ON
            #pragma multi_compile_fog

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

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
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/DeclareDepthTexture.hlsl"

            TEXTURE2D(_BumpMap);             SAMPLER(sampler_BumpMap);
            TEXTURE2D(_BaseMap);             SAMPLER(sampler_BaseMap);
            TEXTURE2D(_ShoreTex);            SAMPLER(sampler_ShoreTex);
            TEXTURE2D(_FlowMap);             SAMPLER(sampler_FlowMap);
            TEXTURECUBE(_ReflectionTexCube); SAMPLER(sampler_ReflectionTexCube);

            CBUFFER_START(UnityPerMaterial)
                float4 _BaseMap_ST;
                float4 _BumpMap_ST;
                float4 _BaseColor;
                float4 _DeepColor;
                float4 _ReflectionColor;
                float4 _SpecularColor;
                float4 _FoamColor;
                float4 _ShadowColor;
                float4 _WorldLightDir;
                float4 _DistortParams;
                float4 _InvFadeParameter;
                float4 _BumpTiling;
                float4 _FlowDir;
                float _ReflectionIntensity;
                float _Shininess;
                float _FresnelScale;
                float _BumpSpeed;
                float _SkySpeed;
                float _FoamIntensity;
                float _FoamInterval;
                float _FoamDistortion;
                float _ShadowExp;
                float _Preset;
                float _Surface;
                float _SrcBlend;
                float _DstBlend;
            CBUFFER_END

            struct Attributes
            {
                float4 positionOS : POSITION;
                float2 uv         : TEXCOORD0;
                float2 uv2        : TEXCOORD1;
            };

            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                float2 uv         : TEXCOORD0;
                float3 viewDirWS  : TEXCOORD1;
                float4 screenPos  : TEXCOORD2;
                float  fogFactor  : TEXCOORD3;
                float2 lightmapUV : TEXCOORD4;
                float  eyeDepth   : TEXCOORD5;
            };

            Varyings vert(Attributes i)
            {
                Varyings o;
                float3 positionWS = TransformObjectToWorld(i.positionOS.xyz);
                o.positionCS = TransformWorldToHClip(positionWS);
                o.uv         = i.uv;
                o.viewDirWS  = _WorldSpaceCameraPos.xyz - positionWS;
                o.screenPos  = ComputeScreenPos(o.positionCS);
                o.fogFactor  = ComputeFogFactor(o.positionCS.z);
                o.lightmapUV = i.uv2 * unity_LightmapST.xy + unity_LightmapST.zw;
                o.eyeDepth   = -TransformWorldToView(positionWS).z;
                return o;
            }

            float2 SampleBumpXY(float2 uv)
            {
                float4 b = SAMPLE_TEXTURE2D(_BumpMap, sampler_BumpMap, uv);
                return float2(b.x * b.w, b.y) * 2.0 - 1.0;
            }

            float4 frag(Varyings i) : SV_TARGET
            {
                #if defined(WATER_FLOWMAP)
                    float2 flow = SAMPLE_TEXTURE2D(_FlowMap, sampler_FlowMap, i.uv).xy;
                    float2 dir = (0.5 - flow) * 2.0;
                #else
                    float2 dir = _FlowDir.xy;
                #endif

                float ta = _Time.y * _BumpSpeed;
                float p0 = frac(ta);
                float p1 = frac(ta + 0.5);
                float w = cos(p0 * 6.28318548) * 0.5 + 0.5;

                float2 uvA = i.uv * _BumpTiling.xy + p0 * dir;
                float2 uvB = i.uv * _BumpTiling.xy + p1 * dir;
                float2 uvC = i.uv * _BumpTiling.zw + frac(0.5 * _Time.x);

                float2 nAB = lerp(SampleBumpXY(uvA), SampleBumpXY(uvB), w);
                float2 nXY = lerp(nAB, SampleBumpXY(uvC), 0.2);
                nXY *= 0.5 * _DistortParams.x;
                float3 N = normalize(float3(nXY.x, 1.0, nXY.y));

                float3 V = normalize(i.viewDirWS);

                float ndvF = max(0.0, dot(N * float3(_FresnelScale, 1.0, _FresnelScale), V));
                float fres = pow(max(0.0, 1.0 - ndvF), _DistortParams.z);
                fres = saturate(lerp(_DistortParams.w, 1.0, fres));
                float reflectMix = fres * _ReflectionIntensity;

                float ndv = dot(N, V);
                float3 R = normalize(2.0 * ndv * N - V);
                float ang = _Time.y * _SkySpeed;
                float cs = cos(ang);
                float sn = sin(ang);
                float3 Rr = float3(R.x * cs - R.z * sn, R.y, R.x * sn + R.z * cs);
                float3 reflectionRGB = 0;
                #if defined(WATER_REFLECTIVE)
                    reflectionRGB = SAMPLE_TEXTURECUBE(_ReflectionTexCube, sampler_ReflectionTexCube, Rr).rgb
                                  * _ReflectionColor.rgb * _ReflectionColor.rgb;
                #endif

                float2 screenUV = i.screenPos.xy / i.screenPos.w;
                float sceneEye = LinearEyeDepth(SampleSceneDepth(screenUV), _ZBufferParams);
                float delta = sceneEye - i.eyeDepth;

                float depthFade = saturate(delta * _InvFadeParameter.z);
                float edgeFade = saturate(delta * _InvFadeParameter.x);

                float3 mixedColor = lerp(_BaseColor.rgb, _DeepColor.rgb, depthFade);
                float a = lerp(_BaseColor.a, _DeepColor.a, depthFade);
                float3 waterColor = lerp(_DeepColor.rgb, mixedColor, a);
                float3 col = lerp(waterColor, reflectionRGB, reflectMix);

                #if defined(WATER_SPECULAR)
                    float3 H = normalize(V - _WorldLightDir.xyz);
                    col += pow(max(0.0, dot(N, H)), _Shininess) * _SpecularColor.rgb;
                #endif

                float2 uvF = i.uv * _BumpTiling.xy;
                float h0 = SAMPLE_TEXTURE2D(_ShoreTex, sampler_ShoreTex, uvF + p0 * dir).x;
                float h1 = SAMPLE_TEXTURE2D(_ShoreTex, sampler_ShoreTex, uvF + p1 * dir).x;
                float foamH = lerp(h0, h1, w);
                float shore = saturate((delta - _FoamDistortion * foamH) * _InvFadeParameter.y);
                col += (shore < 1.0) ? _FoamColor.a : 0.0;

                col *= _MainLightColor.rgb;
                float shadowTex = 1.0;
                #if defined(LIGHTMAP_ON)
                    shadowTex = SAMPLE_TEXTURE2D(LIGHTMAP_NAME, LIGHTMAP_SAMPLER_NAME, i.lightmapUV).x;
                #endif
                col *= lerp(_ShadowColor.rgb, 1.0, pow(abs(shadowTex), _ShadowExp));

                col = ApplyMapProjection(col, _WorldSpaceCameraPos.xyz - i.viewDirWS);
                col = MixFog(col, i.fogFactor);

                float alpha = edgeFade * (a * (a - _DeepColor.a) + _DeepColor.a);
                return float4(col, alpha);
            }
            ENDHLSL
        }
    }

    Fallback "Hidden/Universal Render Pipeline/FallbackError"
    CustomEditor "MapWaterShaderGUI"
}
