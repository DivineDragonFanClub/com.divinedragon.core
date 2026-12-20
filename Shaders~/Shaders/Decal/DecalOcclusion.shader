Shader "CustomRP/Decal/DecalOcclusion" {
    // The cubes on a rig's feet that keep decals off the character. The game only draws them in its decal pass
    // (LightMode "Decal"), and they never write color or depth, so they stay invisible everywhere else.
    Properties {
    }

    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "Opaque" "IgnoreProjector" = "True" }
        LOD 100

        Pass
        {
            Name "Decal"
            Tags { "LightMode" = "Decal" }
            ZWrite Off
            ColorMask 0

            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"

            float4 vert(float4 positionOS : POSITION) : SV_POSITION
            {
                return TransformObjectToHClip(positionOS.xyz);
            }

            half4 frag() : SV_Target
            {
                return 0;
            }
            ENDHLSL
        }
    }
    Fallback Off
}
