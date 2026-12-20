Shader "CustomRP/Map/MapGrass" {
	Properties {
		[Space(20)] [Header(Texture Settings)] _GroundTex ("GroundTexture", 2D) = "white" {}
		_GroundLightmap ("GroundLightmap", 2D) = "white" {}
		_GroundShadowMask ("GroundShadowMask", 2D) = "white" {}
		_Cutoff ("CutoffThreshold", Range(0, 1)) = 0.5
		[Space(20)] [Header(Grass Settings)] _DrawDistanceSq ("DrawDistanceSq", Float) = 10
		_WavingTint ("WaveColor", Vector) = (0.7,0.6,0.5,0)
		_WaveSpeed ("WaveSpeed", Float) = 1
		_WaveSize ("WaveSize", Float) = 0.5
		_WaveBending ("WaveBending", Float) = 1
		_GrassBrightness ("GrassBrightness", Float) = 1
		_GrassTintColor ("GrassColor", Vector) = (1,1,1,1)
		_BaseColor ("GrassColor", Vector) = (1,1,1,1)
		_GroundColorCoefficient ("GroundColorCoefficient", Float) = 1
		_GroundColorAttenuation ("GroundColorAttenuation", Float) = 1
		_DistanceClipScale ("DistanceClipScale", Vector) = (0,0,0,0)
		_NearClipDistanceSq ("NearClipDistanceSq", Float) = 0
		_NearDownDistance ("NearDownDistance", Float) = 3
		_NearDownOffset ("NearDownOffset", Float) = 0.1
		_RandomOffset ("RandomOffset", Float) = 0
		_RandomScale ("RandomScale", Float) = 1
		_LightingMin ("LightingMin", Float) = 0
		_InteractionCenter ("Interaction Center", Vector) = (0,0,0,1)
		_InteractionRadiusSqR ("Interaction Radius Square R", Float) = 1
		_InteractionAngle ("Interaction Angle", Float) = 0.2
		_InteractionHeightCorrection ("Interaction Height Correction", Float) = 1
		[HideInInspector] _GroundLightmapScaleOffset ("GroundLightmapST", Vector) = (1,1,0,0)
		[HideInInspector] _TerrainSize ("Terrain Size", Vector) = (1,1,1,1)
		[HideInInspector] _TerrainOffset ("Terrain Offset", Vector) = (0,0,0,1)
	}
	SubShader {
		Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "TransparentCutout" "Queue" = "AlphaTest" }
		Cull Off
		ZWrite On
		Pass
		{
			Name "Forward"
			Tags { "LightMode" = "UniversalForward" }
			HLSLPROGRAM
			#pragma multi_compile _ FOG_LINEAR
			#pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
			#pragma multi_compile _ SHADOWS_SHADOWMASK
			#pragma multi_compile _ _SHADOWS_SOFT
			#pragma shader_feature _ _KEY_GROUND_LIGHTMAP
			#pragma shader_feature _ _KEY_GROUND_UV_FROM_MESH
			#pragma vertex vert
			#pragma fragment frag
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

			float4 _GrassTintColor;
			float4 _BaseColor;
			float _GrassBrightness;
			float _LightingMin;
			float _Cutoff;
			float4 _GroundLightmapScaleOffset;
			float4 _TerrainSize;
			float4 _TerrainOffset;
			TEXTURE2D(_GroundTex);        SAMPLER(sampler_GroundTex);
			TEXTURE2D(_GroundLightmap);   SAMPLER(sampler_GroundLightmap);
			TEXTURE2D(_GroundShadowMask); SAMPLER(sampler_GroundShadowMask);

			struct Attr { float4 pos : POSITION; float2 uv : TEXCOORD0; };
			struct Vary
			{
				float4 pos : SV_POSITION;
				float2 uv : TEXCOORD0;
				float3 posWS : TEXCOORD1;
				float4 shadowCoord : TEXCOORD2;
				float fogFactor : TEXCOORD3;
			};
			Vary vert(Attr i)
			{
				Vary o;
				o.posWS = TransformObjectToWorld(i.pos.xyz);
				o.pos = TransformWorldToHClip(o.posWS);
				o.uv = i.uv;
				o.shadowCoord = TransformWorldToShadowCoord(o.posWS);
				o.fogFactor = ComputeFogFactor(o.pos.z);
				return o;
			}
			float4 frag(Vary i) : SV_TARGET
			{
				float4 c = SAMPLE_TEXTURE2D(_GroundTex, sampler_GroundTex, i.uv);
				clip(c.a * _BaseColor.a - _Cutoff);

				Light mainLight = GetMainLight(i.shadowCoord);
				float shadow = mainLight.shadowAttenuation;
				float3 gi = float3(0.18, 0.18, 0.21);
				#if defined(_KEY_GROUND_LIGHTMAP)
					#if defined(_KEY_GROUND_UV_FROM_MESH)
						float2 lmUV = i.uv * _GroundLightmapScaleOffset.xy + _GroundLightmapScaleOffset.zw;
					#else
						float2 tuv = (i.posWS.xz - _TerrainOffset.xz) / max(_TerrainSize.xz, float2(0.001, 0.001));
						float2 lmUV = tuv * _GroundLightmapScaleOffset.xy + _GroundLightmapScaleOffset.zw;
					#endif
					float4 lmc = SAMPLE_TEXTURE2D(_GroundLightmap, sampler_GroundLightmap, lmUV);
					gi = lmc.rgb / max(lmc.a, 0.01);
					#if defined(SHADOWS_SHADOWMASK)
						float4 sm = SAMPLE_TEXTURE2D(_GroundShadowMask, sampler_GroundShadowMask, lmUV);
						shadow = min(shadow, 1.0 + dot(sm - 1.0, _MainLightOcclusionProbes));
					#endif
				#endif
				float nl = saturate(mainLight.direction.y);
				float3 light = gi + nl * shadow * mainLight.color;
				light = max(light, _LightingMin.xxx);

				float3 col = c.rgb * _GrassTintColor.rgb * _BaseColor.rgb * _GrassBrightness * light;
				col = ApplyMapProjection(col, i.posWS);
				col = MixFog(col, i.fogFactor);
				return float4(col, 1);
			}
			ENDHLSL
		}
	}
	Fallback "Hidden/Universal Render Pipeline/FallbackError"
}
