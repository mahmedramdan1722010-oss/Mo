import { useEffect, useLayoutEffect, useMemo, useRef, useState } from 'react';
import { Canvas, useFrame, useThree, type ThreeEvent } from '@react-three/fiber';
import * as THREE from 'three';
import { PROJECTS, type Project } from '../data/projects';
import { tunnelState } from './tunnelState';
import { prefersReducedMotion, type DeviceCaps } from './device';

const SPACING = 3.4;
const RADIUS = 2.75;
const DEPTH = SPACING * (PROJECTS.length - 1);

/* ── helpers ──────────────────────────────────────────────────────── */
function roundRect(c: CanvasRenderingContext2D, x: number, y: number, w: number, h: number, r: number) {
  c.beginPath();
  c.moveTo(x + r, y);
  c.arcTo(x + w, y, x + w, y + h, r);
  c.arcTo(x + w, y + h, x, y + h, r);
  c.arcTo(x, y + h, x, y, r);
  c.arcTo(x, y, x + w, y, r);
  c.closePath();
}
function wrapLines(c: CanvasRenderingContext2D, text: string, maxW: number) {
  const words = text.split(' ');
  const lines: string[] = [];
  let line = '';
  for (const w of words) {
    const t = line ? line + ' ' + w : w;
    if (c.measureText(t).width > maxW && line) { lines.push(line); line = w; }
    else line = t;
  }
  lines.push(line);
  return lines;
}
function hexA(hex: string, a: number) {
  const n = parseInt(hex.slice(1), 16);
  return `rgba(${(n >> 16) & 255},${(n >> 8) & 255},${n & 255},${a})`;
}

/* ── card texture (crisp text, no webfont needed) ─────────────────── */
function makeCardTexture(p: Project): THREE.CanvasTexture {
  const W = 512, H = 640;
  const cv = document.createElement('canvas');
  cv.width = W; cv.height = H;
  const c = cv.getContext('2d')!;

  const g = c.createLinearGradient(0, 0, W, H);
  g.addColorStop(0, 'rgba(255,255,255,0.11)');
  g.addColorStop(0.5, 'rgba(255,255,255,0.05)');
  g.addColorStop(1, 'rgba(255,77,90,0.12)');
  c.fillStyle = g;
  roundRect(c, 8, 8, W - 16, H - 16, 34);
  c.fill();

  c.strokeStyle = 'rgba(255,115,125,0.55)';
  c.lineWidth = 2.5;
  roundRect(c, 14, 14, W - 28, H - 28, 28);
  c.stroke();

  c.fillStyle = 'rgba(255,255,255,0.30)';
  c.font = '800 92px "Segoe UI", Arial, sans-serif';
  c.textAlign = 'right';
  c.fillText(String(p.index).padStart(2, '0'), W - 44, 118);

  const og = c.createRadialGradient(W * 0.5, 250, 10, W * 0.5, 250, 175);
  og.addColorStop(0, hexA(p.accent[0], 0.8));
  og.addColorStop(1, 'rgba(0,0,0,0)');
  c.fillStyle = og;
  c.beginPath(); c.arc(W * 0.5, 250, 175, 0, Math.PI * 2); c.fill();

  c.strokeStyle = hexA(p.accent[0], 0.9);
  c.lineWidth = 3;
  c.beginPath(); c.arc(W * 0.5, 250, 96, 0, Math.PI * 2); c.stroke();
  c.strokeStyle = 'rgba(255,255,255,0.5)';
  c.lineWidth = 1.5;
  c.beginPath(); c.arc(W * 0.5, 250, 120, -0.6, 1.9); c.stroke();

  c.fillStyle = '#ffffff';
  c.textAlign = 'center';
  c.font = '800 44px "Segoe UI", Arial, sans-serif';
  const lines = wrapLines(c, p.title, W - 90);
  lines.forEach((l, i) => c.fillText(l, W / 2, 430 + i * 52));

  c.fillStyle = 'rgba(255,255,255,0.62)';
  c.font = '600 24px "Segoe UI", Arial, sans-serif';
  c.fillText(p.tagline.toUpperCase(), W / 2, 430 + lines.length * 52 + 18);

  const badge = p.concept ? 'CONCEPT' : 'LIVE PROJECT';
  c.font = '800 22px "Segoe UI", Arial, sans-serif';
  const bw = c.measureText(badge).width + 44;
  c.fillStyle = p.concept ? 'rgba(255,77,90,0.22)' : 'rgba(80,220,140,0.18)';
  roundRect(c, W / 2 - bw / 2, 552, bw, 44, 22); c.fill();
  c.strokeStyle = p.concept ? 'rgba(255,115,125,0.8)' : 'rgba(80,220,140,0.7)';
  c.lineWidth = 1.6;
  roundRect(c, W / 2 - bw / 2, 552, bw, 44, 22); c.stroke();
  c.fillStyle = p.concept ? '#ffb3b9' : '#8df0b1';
  c.fillText(badge, W / 2, 582);

  const tex = new THREE.CanvasTexture(cv);
  tex.anisotropy = 4;
  tex.colorSpace = THREE.SRGBColorSpace;
  return tex;
}

/* ── one curved glass card ────────────────────────────────────────── */
function TunnelCard({
  project, i, onOpen, reduced,
}: { project: Project; i: number; onOpen: (p: Project) => void; reduced: boolean }) {
  const grp = useRef<THREE.Group>(null);
  const inner = useRef<THREE.Group>(null);
  const [hovered, setHovered] = useState(false);

  const texture = useMemo(() => makeCardTexture(project), [project]);
  useEffect(() => () => texture.dispose(), [texture]);

  const geo = useMemo(() => {
    const g = new THREE.PlaneGeometry(2.5, 3.15, 26, 1);
    const pos = g.attributes.position;
    const cr = 3.4;
    for (let v = 0; v < pos.count; v++) {
      const x = pos.getX(v);
      pos.setZ(v, cr - Math.cos(x / cr) * cr);
    }
    g.computeVertexNormals();
    return g;
  }, []);
  useEffect(() => () => geo.dispose(), [geo]);

  const frameMat = useMemo(
    () =>
      new THREE.MeshBasicMaterial({
        color: new THREE.Color(project.accent[0]),
        transparent: true,
        opacity: 0.3,
        blending: THREE.AdditiveBlending,
        depthWrite: false,
        side: THREE.DoubleSide,
      }),
    [project.accent]
  );
  useEffect(() => () => frameMat.dispose(), [frameMat]);

  const angle = i * 0.62;
  const z = -i * SPACING;
  const pos = useMemo<[number, number, number]>(
    () => [Math.cos(angle) * RADIUS, Math.sin(angle) * RADIUS * 0.62, z],
    [angle, z]
  );

  useLayoutEffect(() => {
    // face the tunnel axis at the card's depth
    grp.current?.lookAt(0, 0, z);
  }, [z]);

  useFrame((state, delta) => {
    const t = state.clock.elapsedTime;
    if (inner.current) {
      const target = hovered && !reduced ? 1.08 : 1;
      const k = 1 - Math.pow(0.002, delta);
      inner.current.scale.lerp(new THREE.Vector3(target, target, target), k);
      inner.current.rotation.z = reduced ? 0 : Math.sin(t * 0.5 + i) * 0.015;
    }
    const pulse = 0.5 + 0.5 * Math.sin(t * 1.35 + i * 0.65);
    frameMat.opacity = 0.14 + pulse * 0.26 + (hovered ? 0.3 : 0);
  });

  const click = (e: ThreeEvent<MouseEvent>) => { e.stopPropagation(); onOpen(project); };
  const over = (e: ThreeEvent<PointerEvent>) => { e.stopPropagation(); setHovered(true); document.body.style.cursor = 'pointer'; };
  const out = () => { setHovered(false); document.body.style.cursor = ''; };

  return (
    <group ref={grp} position={pos}>
      <group ref={inner}>
        <mesh geometry={geo} material={frameMat} scale={1.06} renderOrder={1} />
        <mesh
          geometry={geo}
          renderOrder={2}
          onClick={click}
          onPointerOver={over}
          onPointerOut={out}
        >
          <meshBasicMaterial map={texture} transparent side={THREE.DoubleSide} depthWrite={false} />
        </mesh>
      </group>
    </group>
  );
}

/* ── camera rig + tunnel atmosphere ───────────────────────────────── */
function Rig({ reduced }: { reduced: boolean }) {
  const { camera } = useThree();
  const look = useMemo(() => new THREE.Vector3(), []);
  useFrame((state) => {
    const t = state.clock.elapsedTime;
    const p = tunnelState.p;
    const z = 5.5 - p * (DEPTH + 7);
    const sway = reduced ? 0 : 1;
    camera.position.set(
      Math.sin(p * 7.5) * 0.55 * sway,
      Math.cos(p * 6.2) * 0.34 * sway + Math.sin(t * 0.5) * 0.03 * sway,
      z
    );
    look.set(Math.sin(p * 7.5 + 0.6) * 0.5, Math.cos(p * 6.2 + 0.5) * 0.3, z - 9);
    camera.lookAt(look);
  });
  return null;
}

function EndLight() {
  const ref = useRef<THREE.Sprite>(null);
  const tex = useMemo(() => {
    const cv = document.createElement('canvas');
    cv.width = cv.height = 128;
    const c = cv.getContext('2d')!;
    const g = c.createRadialGradient(64, 64, 2, 64, 64, 64);
    g.addColorStop(0, 'rgba(255,255,255,1)');
    g.addColorStop(0.25, 'rgba(255,115,125,0.9)');
    g.addColorStop(1, 'rgba(255,38,56,0)');
    c.fillStyle = g;
    c.fillRect(0, 0, 128, 128);
    const t = new THREE.CanvasTexture(cv);
    t.colorSpace = THREE.SRGBColorSpace;
    return t;
  }, []);
  useFrame((state) => {
    if (ref.current) {
      const s = 5 + Math.sin(state.clock.elapsedTime * 1.6) * 0.6;
      ref.current.scale.set(s, s, 1);
    }
  });
  return (
    <sprite ref={ref} position={[0, 0, -DEPTH - 10]}>
      <spriteMaterial map={tex} blending={THREE.AdditiveBlending} depthWrite={false} transparent />
    </sprite>
  );
}

function Dust({ count }: { count: number }) {
  const geo = useMemo(() => {
    const g = new THREE.BufferGeometry();
    const arr = new Float32Array(count * 3);
    for (let i = 0; i < count; i++) {
      const a = Math.random() * Math.PI * 2;
      const r = 1.6 + Math.random() * 2.6;
      arr[i * 3] = Math.cos(a) * r;
      arr[i * 3 + 1] = Math.sin(a) * r * 0.8;
      arr[i * 3 + 2] = -Math.random() * (DEPTH + 12);
    }
    g.setAttribute('position', new THREE.BufferAttribute(arr, 3));
    return g;
  }, [count]);
  useEffect(() => () => geo.dispose(), [geo]);
  const mat = useMemo(
    () =>
      new THREE.PointsMaterial({
        color: new THREE.Color('#ff4d5a'),
        size: 0.045,
        transparent: true,
        opacity: 0.5,
        blending: THREE.AdditiveBlending,
        depthWrite: false,
        sizeAttenuation: true,
      }),
    []
  );
  useEffect(() => () => mat.dispose(), [mat]);
  return <points geometry={geo} material={mat} />;
}

/* ── public section component ─────────────────────────────────────── */
export default function ProjectsTunnel({
  caps,
  onOpen,
}: { caps: DeviceCaps; onOpen: (p: Project) => void }) {
  const wrapRef = useRef<HTMLDivElement>(null);
  const barRef = useRef<HTMLDivElement>(null);
  const [inView, setInView] = useState(true);
  const reduced = prefersReducedMotion();

  useEffect(() => {
    const el = wrapRef.current;
    if (!el) return;
    let raf = 0;
    const update = () => {
      raf = 0;
      const rect = el.getBoundingClientRect();
      const total = rect.height - window.innerHeight;
      const p = THREE.MathUtils.clamp(total > 0 ? -rect.top / total : 0, 0, 1);
      tunnelState.p = p;
      if (barRef.current) barRef.current.style.width = `${(p * 100).toFixed(1)}%`;
    };
    const onScroll = () => { if (!raf) raf = requestAnimationFrame(update); };
    update();
    window.addEventListener('scroll', onScroll, { passive: true });
    window.addEventListener('resize', onScroll);
    return () => {
      window.removeEventListener('scroll', onScroll);
      window.removeEventListener('resize', onScroll);
      if (raf) cancelAnimationFrame(raf);
    };
  }, []);

  useEffect(() => {
    if (!wrapRef.current || !('IntersectionObserver' in window)) return;
    const io = new IntersectionObserver(([e]) => setInView(e.isIntersecting), { threshold: 0.02 });
    io.observe(wrapRef.current);
    return () => io.disconnect();
  }, []);

  const scrollVh = PROJECTS.length * 46 + 60;

  return (
    <div ref={wrapRef} className="tunnel-wrap" style={{ height: `${scrollVh}vh` }} id="tunnel-track">
      <div className="tunnel-sticky">
        <Canvas
          frameloop={inView ? 'always' : 'never'}
          dpr={[1, caps.pixelRatioCap]}
          gl={{ antialias: caps.tier === 'high', alpha: false, powerPreference: 'high-performance' }}
          camera={{ position: [0, 0, 5.5], fov: 58, near: 0.1, far: 120 }}
          onCreated={({ gl, scene }) => {
            gl.setClearColor(new THREE.Color('#08080a'), 1);
            scene.fog = new THREE.Fog('#08080a', 8, 34);
          }}
        >
          <Rig reduced={reduced} />
          <EndLight />
          <Dust count={caps.tier === 'high' ? 900 : caps.tier === 'medium' ? 500 : 260} />
          {PROJECTS.map((p, i) => (
            <TunnelCard key={p.id} project={p} i={i} onOpen={onOpen} reduced={reduced} />
          ))}
        </Canvas>
        <div className="tunnel-title">
          <div className="kicker">Scroll to fly</div>
          <h2 className="title">MY CREATIVE PROJECTS</h2>
        </div>
        <div className="tunnel-hud glass">
          <span>01</span>
          <div className="bar"><i ref={barRef} /></div>
          <span>{String(PROJECTS.length).padStart(2, '0')}</span>
        </div>
      </div>
    </div>
  );
}
