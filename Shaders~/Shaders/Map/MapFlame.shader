Shader "CustomRP/Map/MapFlame" {
	Properties {
		_BaseColor ("Color", Vector) = (1,1,1,1)
		_BaseMap ("Albedo", 2D) = "white" {}
		_EmissionMap ("Emission Map", 2D) = "white" {}
		[HDR] _EmissionColor ("Emission Color", Vector) = (0,0,0,1)
		_AnimationSpeed ("Animation Speed", Range(0, 100)) = 1
		_AnimationScale ("Animation Scale", Range(0, 10)) = 1
		_AnimationCenter ("Animation Center", Range(0, 1)) = 0.5
		_RandomScale ("Random Scale", Range(0, 10)) = 1
		[Toggle(_KEY_DITHER_ALPHA)] _Key_DitherAlpha ("Dither Alpha", Float) = 0
		[HideInInspector] _MainTex ("BaseMap", 2D) = "white" {}
	}
	SubShader {
		Tags { "RenderType" = "Transparent" "Queue" = "Transparent" "IgnoreProjector" = "True" }
		Blend SrcAlpha OneMinusSrcAlpha
		ZWrite Off
		Cull Off
		Pass
		{
			HLSLPROGRAM
			#pragma vertex vert
			#pragma fragment frag
			float4x4 unity_ObjectToWorld;
			float4x4 unity_MatrixVP;
			float4 _BaseColor;
			float4 _EmissionColor;
			float4 _BaseMap_ST;
			Texture2D<float4> _BaseMap;
			SamplerState sampler_BaseMap;
			Texture2D<float4> _EmissionMap;
			SamplerState sampler_EmissionMap;
			struct Attr { float4 pos : POSITION; float2 uv : TEXCOORD0; };
			struct Vary { float4 pos : SV_POSITION; float2 uv : TEXCOORD0; };
			Vary vert(Attr i)
			{
				Vary o;
				o.pos = mul(unity_MatrixVP, mul(unity_ObjectToWorld, i.pos));
				o.uv = i.uv * _BaseMap_ST.xy + _BaseMap_ST.zw;
				return o;
			}
			float4 frag(Vary i) : SV_TARGET
			{
				float4 c = _BaseMap.Sample(sampler_BaseMap, i.uv) * _BaseColor;
				float3 e = _EmissionMap.Sample(sampler_EmissionMap, i.uv).rgb * _EmissionColor.rgb;
				return float4(c.rgb + e, c.a);
			}
			ENDHLSL
		}
	}
	Fallback "Hidden/Universal Render Pipeline/FallbackError"
}
