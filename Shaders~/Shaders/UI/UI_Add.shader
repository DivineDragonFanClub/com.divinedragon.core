Shader "CustomRP/UI/UI_Add" {
	Properties {
		[PerRendererData] _MainTex ("Sprite Texture", 2D) = "white" {}
		_ColorTL ("Top Left Color", Vector) = (1,1,1,1)
		_ColorTR ("Top Right Color", Vector) = (1,1,1,1)
		_ColorBL ("Bottom Left Color", Vector) = (1,1,1,1)
		_ColorBR ("Bottom Right Color", Vector) = (1,1,1,1)
		_Strength ("Strength", Float) = 1
		_StencilComp ("Stencil Comparison", Float) = 8
		_Stencil ("Stencil ID", Float) = 0
		_StencilOp ("Stencil Operation", Float) = 0
		_StencilWriteMask ("Stencil Write Mask", Float) = 255
		_StencilReadMask ("Stencil Read Mask", Float) = 255
		_ColorMask ("Color Mask", Float) = 15
		[Toggle(UNITY_UI_ALPHACLIP)] _UseUIAlphaClip ("Use Alpha Clip", Float) = 0
	}
	SubShader {
		Tags { "RenderType" = "Transparent" "Queue" = "Transparent" "IgnoreProjector" = "True" "CanUseSpriteAtlas" = "True" }
		Stencil { Ref [_Stencil] Comp [_StencilComp] Pass [_StencilOp] ReadMask [_StencilReadMask] WriteMask [_StencilWriteMask] }
		Cull Off
		Lighting Off
		ZWrite Off
		ZTest Always
		Blend SrcAlpha One
		ColorMask [_ColorMask]
		Pass
		{
			HLSLPROGRAM
			#pragma vertex vert
			#pragma fragment frag
			#pragma multi_compile_local _ UNITY_UI_ALPHACLIP
			float4x4 unity_ObjectToWorld;
			float4x4 unity_MatrixVP;
			float4 _MainTex_ST;
			float4 _ColorTL; float4 _ColorTR; float4 _ColorBL; float4 _ColorBR;
			float _Strength;
			Texture2D<float4> _MainTex;
			SamplerState sampler_MainTex;
			struct Attr { float4 pos : POSITION; float4 col : COLOR; float2 uv : TEXCOORD0; };
			struct Vary { float4 pos : SV_POSITION; float4 col : COLOR; float2 uv : TEXCOORD0; };
			Vary vert(Attr i)
			{
				Vary o;
				o.pos = mul(unity_MatrixVP, mul(unity_ObjectToWorld, i.pos));
				o.col = i.col;
				o.uv = i.uv * _MainTex_ST.xy + _MainTex_ST.zw;
				return o;
			}
			float4 frag(Vary i) : SV_TARGET
			{
				float4 top = lerp(_ColorTL, _ColorTR, i.uv.x);
				float4 bottom = lerp(_ColorBL, _ColorBR, i.uv.x);
				float4 grad = lerp(bottom, top, i.uv.y);
				float4 c = _MainTex.Sample(sampler_MainTex, i.uv) * i.col * grad;
				c.rgb *= _Strength;
				#ifdef UNITY_UI_ALPHACLIP
				clip(c.a - 0.001);
				#endif
				return c;
			}
			ENDHLSL
		}
	}
	Fallback "Hidden/Universal Render Pipeline/FallbackError"
}
