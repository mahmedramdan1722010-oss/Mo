import { useEffect, useMemo, useRef, useState } from 'react';
import { Canvas, useFrame, useThree, type ThreeEvent } from '@react-three/fiber';
import * as THREE from 'three';
import { avatarVertex, avatarFragment } from './avatarShaders';
import { prefersReducedMotion, type DeviceCaps } from './device';

const PHOTO_URL = `${import.meta.env.BASE_URL}assets/mohamed-photo.jpg`;

interface Sampled {
  positions: Float32Array;
  colors: Float32Array;
  sizes: Float32Array;
  rands: Float32Array;
  count: number;
}

/** Sample the photo into a 3D point cloud (person only — white bg skipped). */
async function samplePhoto(maxParticles: number): Promise<Sampled> {
  const img = await new Promise<HTMLImageElement>((resolve, reject) => {
    const i = new Image();
    i.onload = () => resolve(i);
    i.onerror = () => reject(new Error('photo load failed'));
    i.src = PHOTO_URL;
  });

  const W = 720;
  const H = Math.round((img.height / img.width) * W);
  const cv = document.createElement('canvas');
  cv.width = W; cv.height = H;
  const ctx = cv.getContext('2d', { willReadFrequently: true })!;
  ctx.drawImage(img, 0, 0, W, H);
  const { data } = ctx.getImageData(0, 0, W, H);

  const isPerson = (x: number, y: number) => {
    const i = (y * W + x) * 4;
    const r = data[i], g = data[i + 1], b = data[i + 2];
    const lum = 0.299 * r + 0.587 * g + 0.114 * b;
    return lum < 236; // white / near-white background is excluded
  };

  // bounding box + per-row centre / half-width (for cylindrical depth)
  let minX = W, maxX = 0, minY = H, maxY = 0;
  const rowCx = new Float32Array(H), rowHw = new Float32Array(H), rowN = new Float32Array(H);
  for (let y = 0; y < H; y++) {
    let sx = 0, n = 0, lo = -1, hi = -1;
    for (let x = 0; x < W; x++) {
      if (isPerson(x, y)) {
        sx += x; n++;
        if (lo < 0) lo = x;
        hi = x;
      }
    }
    rowN[y] = n;
    if (n > 0) {
      rowCx[y] = sx / n;
      rowHw[y] = Math.max(1, (hi - lo) / 2);
      minX = Math.min(minX, lo); maxX = Math.max(maxX, hi);
      minY = Math.min(minY, y); maxY = Math.max(maxY, y);
    }
  }
  // smooth row stats
  for (let y = 1; y < H - 1; y++) {
    if (rowN[y] === 0) { rowCx[y] = rowCx[y - 1]; rowHw[y] = rowHw[y - 1]; }
  }

  // gather candidate pixels
  const cand: number[] = [];
  for (let y = minY; y <= maxY; y++) for (let x = minX; x <= maxX; x++) if (isPerson(x, y)) cand.push(x, y);
  const candCount = cand.length / 2;
  if (candCount === 0) throw new Error('empty silhouette');

  const count = Math.min(maxParticles, candCount);
  const step = candCount / count;

  const positions = new Float32Array(count * 3);
  const colors = new Float32Array(count * 3);
  const sizes = new Float32Array(count);
  const rands = new Float32Array(count * 4);

  const WORLD_H = 3.5;
  const aspect = W / H;
  const worldW = WORLD_H * aspect;
  const headEnd = minY + (maxY - minY) * 0.24;

  const cA = new THREE.Color('#ff2638'); // deep areas
  const cB = new THREE.Color('#ff4d5a'); // mid
  const cC = new THREE.Color('#ff8d95'); // lit areas
  const tmp = new THREE.Color();

  for (let i = 0; i < count; i++) {
    const ci = Math.min(candCount - 1, Math.floor(i * step));
    const x = cand[ci * 2], y = cand[ci * 2 + 1];
    const idx = (y * W + x) * 4;
    const r = data[idx] / 255, g = data[idx + 1] / 255, b = data[idx + 2] / 255;
    const lum = 0.299 * r + 0.587 * g + 0.114 * b;

    // normalised silhouette coords
    const rx = THREE.MathUtils.clamp((x - rowCx[y]) / rowHw[y], -1, 1);
    let z: number;
    if (y < headEnd) {
      // head ≈ sphere cap
      const ry = (y - minY) / Math.max(1, headEnd - minY) - 0.5;
      z = Math.sqrt(Math.max(0, 1 - rx * rx * 0.9 - ry * ry * 0.7)) * 0.5;
    } else {
      // torso ≈ cylinder
      z = Math.cos(rx * Math.PI * 0.5) * 0.42;
    }
    z += (Math.random() - 0.5) * 0.16;

    positions[i * 3] = (x / W - 0.5) * worldW;
    positions[i * 3 + 1] = (0.5 - y / H) * WORLD_H;
    positions[i * 3 + 2] = z;

    // red palette by luminance + faint original tint (keeps facial detail)
    if (lum < 0.34) tmp.copy(cA);
    else if (lum < 0.62) tmp.copy(cA).lerp(cB, (lum - 0.34) / 0.28);
    else tmp.copy(cB).lerp(cC, Math.min(1, (lum - 0.62) / 0.3));
    tmp.lerp(new THREE.Color(r, g, b), 0.10);
    colors[i * 3] = tmp.r; colors[i * 3 + 1] = tmp.g; colors[i * 3 + 2] = tmp.b;

    sizes[i] = 0.7 + Math.random() * 1.1 + (Math.random() < 0.06 ? 1.1 : 0);

    // scatter direction for dissolve
    const th = Math.random() * Math.PI * 2, ph = Math.acos(2 * Math.random() - 1);
    rands[i * 4] = Math.sin(ph) * Math.cos(th);
    rands[i * 4 + 1] = Math.cos(ph);
    rands[i * 4 + 2] = Math.sin(ph) * Math.sin(th);
    rands[i * 4 + 3] = Math.random();
  }
  return { positions, colors, sizes, rands, count };
}

interface PointsProps { caps: DeviceCaps; reduced: boolean; }

function ParticleBody({ caps, reduced }: PointsProps) {
  const [data, setData] = useState<Sampled | null>(null);
  const [failed, setFailed] = useState(false);
  const group = useRef<THREE.Group>(null);
  const pointerLocal = useRef(new THREE.Vector3(99, 99, 99));
  const pointerOn = useRef(0);
  const wave = useRef({ origin: new THREE.Vector3(), start: -10 });
  const { camera, gl } = useThree();

  useEffect(() => {
    let alive = true;
    samplePhoto(caps.maxParticles)
      .then((d) => { if (alive) setData(d); })
      .catch(() => { if (alive) setFailed(true); });
    return () => { alive = false; };
  }, [caps.maxParticles]);

  const geometry = useMemo(() => {
    if (!data) return null;
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.BufferAttribute(data.positions, 3));
    g.setAttribute('aColor', new THREE.BufferAttribute(data.colors, 3));
    g.setAttribute('aSize', new THREE.BufferAttribute(data.sizes, 1));
    g.setAttribute('aRand', new THREE.BufferAttribute(data.rands, 4));
    g.boundingSphere = new THREE.Sphere(new THREE.Vector3(0, 0, 0), 4);
    return g;
  }, [data]);

  const material = useMemo(
    () =>
      new THREE.ShaderMaterial({
        vertexShader: avatarVertex,
        fragmentShader: avatarFragment,
        transparent: true,
        depthWrite: false,
        blending: THREE.NormalBlending,
        uniforms: {
          uTime: { value: 0 },
          uMotion: { value: reduced ? 0 : 1 },
          uPointer: { value: new THREE.Vector3(99, 99, 99) },
          uPointerOn: { value: 0 },
          uWaveOrigin: { value: new THREE.Vector3() },
          uWaveTime: { value: -1 },
          uDissolve: { value: 0 },
          uSizeScale: { value: caps.tier === 'high' ? 1 : 1.25 },
          uPixelRatio: { value: Math.min(window.devicePixelRatio || 1, caps.pixelRatioCap) },
        },
      }),
    [caps.tier, caps.pixelRatioCap, reduced]
  );

  useEffect(() => () => { geometry?.dispose(); material.dispose(); }, [geometry, material]);

  useFrame((state, delta) => {
    const t = state.clock.elapsedTime;
    const u = material.uniforms;
    u.uTime.value = t;

    // head / body follows the cursor (damped, no jitter)
    if (group.current) {
      const px = state.pointer.x, py = state.pointer.y;
      const sway = reduced ? 0 : Math.sin(t * 0.22) * 0.1;
      const ty = px * 0.24 + sway;
      const tx = -py * 0.1;
      const k = 1 - Math.pow(0.0015, delta);
      group.current.rotation.y += (ty - group.current.rotation.y) * k;
      group.current.rotation.x += (tx - group.current.rotation.x) * k;
      group.current.position.y = reduced ? 0 : Math.sin(t * 0.7) * 0.03;
    }

    // pointer proximity (converted into model space)
    const target = pointerOn.current;
    u.uPointerOn.value += (target - u.uPointerOn.value) * Math.min(1, delta * 8);
    (u.uPointer.value as THREE.Vector3).copy(pointerLocal.current);

    // click light-wave
    const wt = t - wave.current.start;
    u.uWaveTime.value = wt > 2.4 ? -1 : wt;
    (u.uWaveOrigin.value as THREE.Vector3).copy(wave.current.origin);

    // periodic dissolve & reassemble
    if (!reduced) {
      const cycle = t % 12;
      const p = THREE.MathUtils.clamp((cycle - 9) / 2.2, 0, 1);
      u.uDissolve.value = Math.sin(p * Math.PI) * 0.9;
    }
    void camera; void gl;
  });

  // current clock time (for click-wave origin timing)
  const nowRef = useRef(0);
  useFrame((s) => { nowRef.current = s.clock.elapsedTime; });

  const onMove = (e: ThreeEvent<PointerEvent>) => {
    e.stopPropagation();
    pointerLocal.current.copy(e.point);
    if (group.current) group.current.worldToLocal(pointerLocal.current);
    pointerOn.current = 1;
  };
  const onLeave = () => { pointerOn.current = 0; pointerLocal.current.set(99, 99, 99); };
  const onDown = (e: ThreeEvent<PointerEvent>) => {
    e.stopPropagation();
    const p = e.point.clone();
    if (group.current) group.current.worldToLocal(p);
    wave.current.origin.copy(p);
    wave.current.start = nowRef.current;
  };

  return (
    <>
      <group ref={group}>
        {geometry && <points geometry={geometry} material={material} />}
      </group>
      {/* invisible interaction plane */}
      <mesh onPointerMove={onMove} onPointerOut={onLeave} onPointerDown={onDown}>
        <planeGeometry args={[6.4, 6.4]} />
        <meshBasicMaterial transparent opacity={0} depthWrite={false} />
      </mesh>
    </>
  );
}

export default function AvatarParticles({ caps }: { caps: DeviceCaps }) {
  const reduced = prefersReducedMotion();
  const [inView, setInView] = useState(true);
  const wrap = useRef<HTMLDivElement>(null);

  useEffect(() => {
    if (!wrap.current || !('IntersectionObserver' in window)) return;
    const io = new IntersectionObserver(([e]) => setInView(e.isIntersecting), { threshold: 0.05 });
    io.observe(wrap.current);
    return () => io.disconnect();
  }, []);

  return (
    <div ref={wrap} style={{ position: 'absolute', inset: 0 }}>
      <Canvas
        frameloop={inView ? 'always' : 'never'}
        dpr={[1, caps.pixelRatioCap]}
        gl={{ antialias: caps.tier === 'high', alpha: true, powerPreference: 'high-performance' }}
        camera={{ position: [0, 0, 4.9], fov: 42 }}
        onCreated={({ gl }) => { gl.setClearColor(0xffffff, 0); }}
      >
        <ParticleBody caps={caps} reduced={reduced} />
      </Canvas>
    </div>
  );
}
