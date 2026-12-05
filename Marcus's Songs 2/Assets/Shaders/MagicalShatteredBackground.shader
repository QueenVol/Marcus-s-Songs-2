Shader "Marcus/Dreamcore Particle Sky"
{
    Properties
    {
        _Speed ("Membrane Drift Speed", Float) = 0.10
        _Aspect ("Screen Aspect", Float) = 1.78
    }

    SubShader
    {
        Tags { "Queue"="Geometry-10" "RenderType"="Opaque" }
        Pass
        {
            Cull Off
            ZWrite On
            ZTest LEqual
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.0
            #include "UnityCG.cginc"

            float _Speed, _Aspect;

            struct appdata { float4 vertex : POSITION; float2 uv : TEXCOORD0; };
            struct v2f { float4 vertex : SV_POSITION; float2 uv : TEXCOORD0; };

            v2f vert(appdata v)
            {
                v2f o;
                o.vertex = UnityObjectToClipPos(v.vertex);
                o.uv = v.uv;
                return o;
            }

            float hash21(float2 p)
            {
                p = frac(p * float2(123.34, 456.21));
                p += dot(p, p + 45.32);
                return frac(p.x * p.y);
            }

            fixed4 frag(v2f i) : SV_Target
            {
                float time = _Time.y * _Speed;
                float2 uv = i.uv;
                float2 p = uv * float2(2.8 * _Aspect, 2.8);

                // Slowly deform the whole field; each bubble also drifts at its own pace.
                p.x += 0.11 * sin(uv.y * 7.0 + time * 1.1) + 0.055 * sin(uv.y * 17.0 - time * 0.72 + 2.4);
                p.y += 0.10 * sin(uv.x * 6.0 - time * 0.83 + 1.7) + 0.045 * sin(uv.x * 15.0 + time * 0.9);

                float2 cell = floor(p);
                float2 local = frac(p);
                float nearest = 10.0;
                float second = 10.0;
                float nearestSeed = 0.0;
                float2 nearestCenter = 0.0;

                [unroll] for (int y = -1; y <= 1; y++)
                {
                    [unroll] for (int x = -1; x <= 1; x++)
                    {
                        float2 neighbor = float2(x, y);
                        float2 id = cell + neighbor;
                        float seed = hash21(id);
                        float2 jitter = float2(hash21(id + 11.3), hash21(id + 37.8));
                        float2 center = neighbor + 0.15 + jitter * 0.70;
                        float phase = time * (0.45 + seed * 0.85) + seed * 6.2831;
                        center += 0.11 * float2(sin(phase), cos(phase * (0.65 + seed * 0.5)));

                        float shapeX = 0.84 + 0.42 * hash21(id + 19.1);
                        float shapeY = 0.84 + 0.42 * hash21(id + 53.7);
                        float d = length((local - center) * float2(shapeX, shapeY));
                        d -= 0.08 * hash21(id + 91.4);

                        if (d < nearest)
                        {
                            second = nearest;
                            nearest = d;
                            nearestSeed = seed;
                            nearestCenter = center;
                        }
                        else if (d < second) second = d;
                    }
                }

                float membraneDistance = max(0.0, (second - nearest) * 0.5);
                float softMembrane = exp(-membraneDistance * membraneDistance * 105.0);
                float brightRim = exp(-membraneDistance * membraneDistance * 1350.0);
                float colorFringe = exp(-abs(membraneDistance - 0.052) * 58.0);

                // Dark rose base with subtle, randomly tinted bubble interiors.
                float3 color = float3(0.045, 0.008, 0.032);
                float interiorGlow = 0.5 + 0.5 * sin(nearestSeed * 22.0 + uv.x * 2.5 - uv.y * 2.2);
                float3 interiorTint = lerp(float3(0.055, 0.012, 0.042), float3(0.085, 0.018, 0.065), interiorGlow);
                color += interiorTint;
                float2 centerOffset = local - nearestCenter;
                color += float3(0.045, 0.008, 0.034) * exp(-dot(centerOffset, centerOffset) * 5.0);

                // Pink-led thin-film colors vary with both position and each bubble's random seed.
                float filmPhase = membraneDistance * 112.0 + uv.x * 2.2 + uv.y * 1.5 + nearestSeed * 6.2831 + time * 0.32;
                float3 spectrum = 0.5 + 0.5 * cos(filmPhase + float3(0.0, 2.094, 4.188));
                float3 pinkIridescence = lerp(float3(1.0, 0.36, 0.69), spectrum, 0.42);
                pinkIridescence = lerp(pinkIridescence, float3(0.73, 0.76, 1.0), step(0.78, nearestSeed) * 0.35);
                color += pinkIridescence * softMembrane * 0.39;
                color += pinkIridescence * colorFringe * 0.20;
                color += float3(1.0, 0.72, 0.88) * brightRim * (0.55 + 0.35 * nearestSeed);

                // A few softly glowing motes drift independently over the membrane field.
                float2 particleSpace = uv * float2(22.0 * _Aspect, 22.0);
                float2 particleCell = floor(particleSpace);
                float particleSeed = hash21(particleCell);
                float2 particleLocal = frac(particleSpace);
                float2 particleCenter = float2(hash21(particleCell + 71.2), hash21(particleCell + 29.4));
                particleCenter += 0.05 * float2(sin(time + particleSeed * 6.28), cos(time * 0.8 + particleSeed * 6.28));
                float particleDistance = length(particleLocal - particleCenter);
                float mote = exp(-particleDistance * particleDistance * 180.0) * step(0.95, particleSeed);
                color += float3(1.0, 0.63, 0.84) * mote * 0.65;

                float vignette = smoothstep(0.28, 0.88, length((uv - 0.5) * float2(_Aspect * 0.68, 0.85)));
                color *= 1.0 - vignette * 0.20;
                return fixed4(color, 1.0);
            }
            ENDCG
        }
    }
    FallBack Off
}
