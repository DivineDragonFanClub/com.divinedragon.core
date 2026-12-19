Shader "CustomRP/UI/UI_UnitIcon" {
	Properties {
		[PerRendererData] _MainTex ("Sprite Texture", 2D) = "white" {}
		[PerRendererData] _AlphaTex ("Alpha Texture", 2D) = "white" {}
		_PalleteTexelWidth ("Pallete Texel Width", Float) = 1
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
			float4x4 unity_ObjectToWorld;
			float4x4 unity_MatrixVP;
			float4 _MainTex_ST;
			float4 _MainTex_TexelSize;
			float _PalleteTexelWidth;
			Texture2D<float4> _MainTex;
			SamplerState sampler_MainTex;
			Texture2D<float4> _AlphaTex;
			SamplerState sampler_PointClamp;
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
			float4 frag(Vary i) : SV_TARGET
			{
				uint w, h;
				_MainTex.GetDimensions(w, h);
				int2 t = clamp((int2)floor(i.uv * float2(w, h)), int2(0, 0), int2(w - 1, h - 1));
				float index = _MainTex.Load(int3(t, 0)).r;
				float4 pal = _AlphaTex.SampleLevel(sampler_PointClamp, float2(index * _PalleteTexelWidth + i.pal.x, i.pal.y), 0);
				float opaque = pal.a >= 1.0 ? 1.0 : 0.0;
				float other = 1.0 - opaque;
				float alpha = i.col.a * saturate((opaque + i.col.a * other) * pal.a);
				float3 rgb = (opaque * pal.rgb * i.bright + i.col.rgb * other) * alpha;
				float4 c = float4(rgb, alpha);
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
