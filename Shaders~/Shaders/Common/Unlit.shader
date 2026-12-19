Shader "CustomRP/Unlit" {
	Properties {
		_BaseMap ("Texture", 2D) = "white" {}
		_BaseColor ("Color", Vector) = (1,1,1,1)
		_Cutoff ("AlphaCutout", Range(0, 1)) = 0.5
		[Toggle(_S_KEY_MUL_VERTEX_COLOR)] _S_Key_MulVertexColor ("Vertex Color", Float) = 0
		[Toggle(_EMISSION)] _Emission ("Emission", Float) = 0
		_EmissionMap ("Emission Map", 2D) = "white" {}
		[HDR] _EmissionColor ("Emission Color", Vector) = (0,0,0,1)
		[HideInInspector] _Surface ("__surface", Float) = 0
		[HideInInspector] _Blend ("__blend", Float) = 0
		[HideInInspector] _AlphaClip ("__clip", Float) = 0
		[HideInInspector] _SrcBlend ("Src", Float) = 1
		[HideInInspector] _DstBlend ("Dst", Float) = 0
		[HideInInspector] _ZWrite ("ZWrite", Float) = 1
		[HideInInspector] _Cull ("__cull", Float) = 2
		[HideInInspector] _QueueOffset ("Queue offset", Float) = 0
		[HideInInspector] _MainTex ("BaseMap", 2D) = "white" {}
		[HideInInspector] _Color ("Base Color", Vector) = (0.5,0.5,0.5,1)
		[HideInInspector] _SampleGI ("SampleGI", Float) = 0
	}
	SubShader{
		Tags { "RenderType"="Opaque" "Queue"="Geometry" }
		LOD 100
		Pass
		{
			Tags { "LightMode"="UniversalForward" }
			Blend [_SrcBlend] [_DstBlend]
			ZWrite [_ZWrite]
			Cull [_Cull]
			HLSLPROGRAM
			#pragma vertex vert
			#pragma fragment frag
			#pragma shader_feature_local _ALPHATEST_ON
			#pragma shader_feature_local _EMISSION
			#pragma shader_feature_local _S_KEY_MUL_VERTEX_COLOR
			float4x4 unity_ObjectToWorld;
			float4x4 unity_MatrixVP;
			float4 _BaseMap_ST;
			float4 _BaseColor;
			float4 _EmissionColor;
			float _Cutoff;
			float _AlphaClip;
			Texture2D<float4> _BaseMap;
			SamplerState sampler_BaseMap;
			Texture2D<float4> _EmissionMap;
			SamplerState sampler_EmissionMap;
			struct Attr { float4 pos : POSITION; float4 col : COLOR; float2 uv : TEXCOORD0; };
			struct Vary { float4 pos : SV_POSITION; float4 col : COLOR; float2 uv : TEXCOORD0; };
			Vary vert(Attr i)
			{
				Vary o;
				o.pos = mul(unity_MatrixVP, mul(unity_ObjectToWorld, i.pos));
				o.col = i.col;
				o.uv = i.uv * _BaseMap_ST.xy + _BaseMap_ST.zw;
				return o;
			}
			float4 frag(Vary i) : SV_TARGET
			{
				float4 c = _BaseMap.Sample(sampler_BaseMap, i.uv) * _BaseColor;
				#if defined(_S_KEY_MUL_VERTEX_COLOR)
					c *= i.col;
				#endif
				#if defined(_ALPHATEST_ON)
					clip(c.a - _Cutoff);
				#else
					if (_AlphaClip > 0.5) clip(c.a - _Cutoff);
				#endif
				#if defined(_EMISSION)
					c.rgb += _EmissionMap.Sample(sampler_EmissionMap, i.uv).rgb * _EmissionColor.rgb;
				#endif
				return c;
			}
			ENDHLSL
		}
	}
	Fallback "Hidden/Universal Render Pipeline/FallbackError"
}
