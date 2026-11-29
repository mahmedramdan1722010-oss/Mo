import { useEffect, useRef, useState } from 'react';
import { prefersReducedMotion } from '../three/device';

interface P { x: number; y: number; tx: number; ty: number; vx: number; vy: number; s: number; c: string; d: number; }

/** Cinematic intro: thousands of red dots converge into MOHAMED RAMADAN. */
export default function Intro({ onDone }: { onDone: () => void }) {
  const canvasRef = useRef<HTMLCanvasElement>(null);
  const [subOn, setSubOn] = useState(false);
  const [lineOn, setLineOn] = useState(false);
  const [leaving, setLeaving] = useState(false);
  const finishRef = useRef(() => {});
  const skipped = useRef(false);

  useEffect(() => {
    const cv = canvasRef.current!;
    const ctx = cv.getContext('2d')!;
    let W = (cv.width = window.innerWidth);
    let H = (cv.height = window.innerHeight);
    const DPR = Math.min(window.devicePixelRatio || 1, 2);
    cv.width = W * DPR; cv.height = H * DPR;
    ctx.scale(DPR, DPR);

    // sample the name into target pixels
    const off = document.createElement('canvas');
    off.width = W; off.height = H;
    const oc = off.getContext('2d', { willReadFrequently: true })!;
    const fontSize = Math.min(W * 0.115, 120);
    oc.fillStyle = '#fff';
    oc.textAlign = 'center';
    oc.font = `900 ${fontSize}px "Segoe UI", Arial, sans-serif`;
    oc.fillText('MOHAMED', W / 2, H / 2 - fontSize * 0.18);
    oc.fillText('RAMADAN', W / 2, H / 2 + fontSize * 0.92);
    const img = oc.getImageData(0, 0, W, H).data;

    const parts: P[] = [];
    const stride = W < 640 ? 4 : 3;
    const palette = ['#ff2638', '#ff4d5a', '#ff737d', '#ff9aa2'];
    for (let y = 0; y < H; y += stride) {
      for (let x = 0; x < W; x += stride) {
        if (img[(y * W + x) * 4 + 3] > 120) {
          const edge = Math.floor(Math.random() * 4);
          const sx = edge === 0 ? -40 : edge === 1 ? W + 40 : Math.random() * W;
          const sy = edge === 2 ? -40 : edge === 3 ? H + 40 : Math.random() * H;
          parts.push({
            x: sx, y: sy, tx: x, ty: y, vx: 0, vy: 0,
            s: Math.random() < 0.12 ? 2.4 : 1.4,
            c: palette[(Math.random() * palette.length) | 0],
            d: Math.random() * 0.55,
          });
        }
      }
    }

    const t0 = performance.now();
    let raf = 0;
    let ended = false;

    const finish = (immediate = false) => {
      if (ended) return;
      ended = true;
      setSubOn(true); setLineOn(true);
      window.setTimeout(() => setLeaving(true), immediate ? 250 : 650);
      window.setTimeout(() => {
        try { sessionStorage.setItem('mr-intro', '1'); } catch { /* ignore */ }
        onDone();
      }, immediate ? 700 : 1500);
    };
    finishRef.current = () => finish(true);

    const loop = (now: number) => {
      const t = (now - t0) / 1000;
      ctx.clearRect(0, 0, W, H);
      const ease = Math.min(1, Math.max(0, (t - 0.15) / 1.9));
      for (const p of parts) {
        const k = Math.min(1, Math.max(0, (ease - p.d) / (1 - p.d || 1)));
        const e = 1 - Math.pow(1 - k, 3);
        p.x += (p.tx - p.x) * (0.06 + e * 0.16);
        p.y += (p.ty - p.y) * (0.06 + e * 0.16);
        const jx = e > 0.98 ? Math.sin(now / 300 + p.tx) * 0.4 : 0;
        ctx.fillStyle = p.c;
        ctx.globalAlpha = 0.35 + e * 0.65;
        ctx.fillRect(p.x + jx, p.y, p.s, p.s);
      }
      ctx.globalAlpha = 1;
      if (t > 2.1 && !subOn) setSubOn(true);
      if (t > 2.35 && !lineOn) setLineOn(true);
      if (t > 3.4) { finish(false); return; }
      raf = requestAnimationFrame(loop);
    };
    raf = requestAnimationFrame(loop);

    const onResize = () => {
      W = window.innerWidth; H = window.innerHeight;
      cv.width = W * DPR; cv.height = H * DPR;
      ctx.scale(DPR, DPR);
    };
    window.addEventListener('resize', onResize);
    return () => {
      cancelAnimationFrame(raf);
      window.removeEventListener('resize', onResize);
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  return (
    <div className={`intro ${leaving ? 'leaving' : ''}`} aria-hidden="true">
      <canvas ref={canvasRef} />
      <div className={`i-line ${lineOn ? 'on' : ''}`} />
      <div className={`i-sub ${subOn ? 'on' : ''}`}>CREATIVE DESIGNER &amp; WEB DEVELOPER</div>
      <button className="i-skip" onClick={() => { skipped.current = true; finishRef.current(); }}>
        Skip Intro
      </button>
    </div>
  );
}

export function shouldShowIntro() {
  if (prefersReducedMotion()) return false;
  try { return sessionStorage.getItem('mr-intro') !== '1'; } catch { return true; }
}
