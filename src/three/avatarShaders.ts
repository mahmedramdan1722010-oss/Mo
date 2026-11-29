export const avatarVertex = /* glsl */ `
  uniform float uTime;
  uniform float uMotion;      // 0 = reduced motion, 1 = full
  uniform vec3  uPointer;     // pointer position in model space
  uniform float uPointerOn;   // pointer inside stage?
  uniform vec3  uWaveOrigin;
  uniform float uWaveTime;    // seconds since click (-1 = idle)
  uniform float uDissolve;    // 0..1 scatter amount
  uniform float uSizeScale;
  uniform float uPixelRatio;

  attribute vec3  aColor;
  attribute float aSize;
  attribute vec4  aRand;      // xyz = scatter direction, w = seed

  varying vec3  vColor;
  varying float vGlow;
  varying float vAlpha;

  void main() {
    vec3 pos = position;
    float seed = aRand.w;

    // ── organic idle breathing ─────────────────────────────────────
    float t = uTime * 0.6;
    pos.x += sin(t * 1.1 + seed * 6.2831) * 0.016 * uMotion;
    pos.y += sin(t * 0.9 + seed * 12.566) * 0.014 * uMotion;
    pos.z += cos(t * 1.3 + seed * 9.4248) * 0.020 * uMotion;

    // ── dissolve / reassemble ──────────────────────────────────────
    float dis = uDissolve;
    pos += aRand.xyz * dis * (1.6 + seed * 1.8);
    pos.y += dis * sin(seed * 40.0) * 0.6;

    vec4 mv = modelViewMatrix * vec4(pos, 1.0);

    // ── pointer proximity glow ─────────────────────────────────────
    float pd = distance(pos, uPointer);
    float glow = exp(-pd * pd * 5.5) * uPointerOn;
    pos += normalize(pos - uPointer + 0.0001) * glow * 0.035 * uMotion;

    // ── click light wave ───────────────────────────────────────────
    float wave = 0.0;
    if (uWaveTime >= 0.0) {
      float radius = uWaveTime * 2.6;
      float d = distance(pos, uWaveOrigin);
      wave = exp(-pow((d - radius) * 3.2, 2.0)) * clamp(1.0 - uWaveTime * 0.55, 0.0, 1.0);
      pos += normalize(pos - uWaveOrigin + 0.0001) * wave * 0.12;
    }

    mv = modelViewMatrix * vec4(pos, 1.0);
    gl_Position = projectionMatrix * mv;

    float size = aSize * uSizeScale * uPixelRatio * (1.0 + glow * 0.9 + wave * 1.1);
    gl_PointSize = size * (7.0 / -mv.z);

    vGlow  = glow + wave * 1.4 + dis * 0.5;
    vColor = aColor;
    vAlpha = mix(1.0, 0.35, dis);
  }
`;

export const avatarFragment = /* glsl */ `
  precision highp float;
  varying vec3  vColor;
  varying float vGlow;
  varying float vAlpha;

  void main() {
    vec2 uv = gl_PointCoord - 0.5;
    float d = length(uv);
    if (d > 0.5) discard;
    float alpha = smoothstep(0.5, 0.08, d) * vAlpha;
    float core  = smoothstep(0.22, 0.0, d);
    // hot white core inside a red glowing dot (reads on pure white bg)
    vec3 col = mix(vColor, vec3(1.0), core * 0.55 + vGlow * 0.25);
    col += vColor * vGlow * 0.8;
    gl_FragColor = vec4(col, alpha);
  }
`;
