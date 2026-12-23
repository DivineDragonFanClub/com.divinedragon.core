Shader "CustomRP/Decal/DecalOcclusion" {
	Properties {
	}
	SubShader {
		LOD 100
		Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "Opaque" "IgnoreProjector" = "True" }
		Pass {
			Name "Decal"
			Tags { "LightMode" = "Decal" }
			Blend SrcAlpha OneMinusSrcAlpha
			ZTest LEqual
			ZWrite Off
			Cull Back

			HLSLPROGRAM
			#pragma vertex vert
			#pragma fragment frag
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"

			TEXTURE2D_FLOAT(_Depth); SAMPLER(sampler_Depth);

			struct Varyings
			{
				float4 positionCS : SV_POSITION;
				float4 screenPos  : TEXCOORD0;
			};

			Varyings vert(float4 positionOS : POSITION)
			{
				Varyings o;
				o.positionCS = TransformWorldToHClip(TransformObjectToWorld(positionOS.xyz));
				o.screenPos = float4(o.positionCS.x, o.positionCS.y * _ProjectionParams.x, o.positionCS.zw);
				return o;
			}

			float4 frag(Varyings i) : SV_TARGET
			{
				float2 uv = i.screenPos.xy / i.screenPos.w * 0.5 + 0.5;
				float depth = SAMPLE_TEXTURE2D_LOD(_Depth, sampler_Depth, uv, 0).r;
				float3 positionWS = ComputeWorldSpacePosition(uv, depth, UNITY_MATRIX_I_VP);
				float3 p = TransformWorldToObject(positionWS);

				clip(0.5 - max(abs(p.x), max(abs(p.y), abs(p.z))));
				float r = 2.0 * sqrt(max(dot(p, p), 0.01));
				clip(1.0 - r);

				float fade = 1.0 - r * r;
				return float4(0.0, 0.0, 0.0, fade * fade);
			}
			ENDHLSL
		}
	}
	Fallback Off
}
