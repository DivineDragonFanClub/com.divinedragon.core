Shader "CustomRP/UI/UI_UnitIcon" {
	Properties {
		[PerRendererData] _MainTex ("Sprite Texture", 2D) = "white" {}
		[PerRendererData] _AlphaTex ("Alpha Texture", 2D) = "white" {}
		_PalleteTexelWidth ("Pallete Texel Width", Float) = 1
		[Toggle(UNIT_ICON_BILINEAR)] _UseBilinear ("Use Bilinear", Float) = 0
		[Space] _StencilComp ("Stencil Comparison", Float) = 8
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
		Blend SrcAlpha OneMinusSrcAlpha
		ColorMask [_ColorMask]
		Pass
		{
			HLSLPROGRAM
			#pragma vertex vert
			#pragma fragment frag
			#pragma multi_compile_local _ UNITY_UI_ALPHACLIP
			#pragma multi_compile_local _ UNIT_ICON_BILINEAR
			float4x4 unity_ObjectToWorld;
			float4x4 unity_MatrixVP;
			float4 _MainTex_ST;
			float4 _MainTex_TexelSize;
			float4 _AlphaTex_TexelSize;
			float _PalleteTexelWidth;
			Texture2D<float4> _MainTex;
			SamplerState sampler_MainTex;
			Texture2D<float4> _AlphaTex;
			SamplerState sampler_AlphaTex;
			struct Attr { float4 pos : POSITION; float4 col : COLOR; float3 nrm : NORMAL; float2 uv : TEXCOORD0; float2 uv1 : TEXCOORD1; };
			struct Vary { float4 pos : SV_POSITION; float4 col : COLOR; float2 uv : TEXCOORD0; float2 pal : TEXCOORD1; float bright : TEXCOORD2; };
			Vary vert(Attr i)
			{
				Vary o;
				o.pos = mul(unity_MatrixVP, mul(unity_ObjectToWorld, i.pos));
				o.col = i.col;
				o.uv = i.uv * _MainTex_ST.xy + _MainTex_ST.zw;
				o.pal = i.uv1;
				o.bright = i.nrm.z > 0.0 ? i.nrm.z : 1.0;
				return o;
			}
			float4 palette(float index, float2 pal)
			{
				float u = pal.x + (index + 0.5) * _AlphaTex_TexelSize.x;
				float v = pal.y + 0.5 * _AlphaTex_TexelSize.y;
				return _AlphaTex.SampleLevel(sampler_AlphaTex, float2(u, v), 0);
			}
			float4 fetch(int2 t, float2 pal)
			{
				uint w, h;
				_MainTex.GetDimensions(w, h);
				t = clamp(t, int2(0, 0), int2(w - 1, h - 1));
				float4 idx = _MainTex.Load(int3(t, 0));
				float4 c = palette(round(idx.r * 255.0), pal);
				c.a *= idx.a;
				return c;
			}
			float4 frag(Vary i) : SV_TARGET
			{
				uint w, h;
				_MainTex.GetDimensions(w, h);
				float2 size = float2(w, h);
				float4 c;
				#ifdef UNIT_ICON_BILINEAR
				float2 p = i.uv * size - 0.5;
				int2 t0 = (int2)floor(p);
				float2 f = frac(p);
				float4 a = lerp(fetch(t0, i.pal), fetch(t0 + int2(1, 0), i.pal), f.x);
				float4 b = lerp(fetch(t0 + int2(0, 1), i.pal), fetch(t0 + int2(1, 1), i.pal), f.x);
				c = lerp(a, b, f.y);
				#else
				c = fetch((int2)floor(i.uv * size), i.pal);
				#endif
				c.rgb *= i.bright;
				c *= i.col;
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
