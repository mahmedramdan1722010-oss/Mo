export type Tier = 'high' | 'medium' | 'low';

export interface DeviceCaps {
  tier: Tier;
  webgl2: boolean;
  mobile: boolean;
  maxParticles: number;
  pixelRatioCap: number;
}

export function detectCaps(): DeviceCaps {
  const canvas = document.createElement('canvas');
  let webgl2 = false;
  try {
    const gl = canvas.getContext('webgl2');
    webgl2 = !!gl;
    if (gl) gl.getExtension('WEBGL_lose_context')?.loseContext();
  } catch { webgl2 = false; }

  const mobile =
    /Android|iPhone|iPad|iPod|Mobile/i.test(navigator.userAgent) ||
    (navigator.maxTouchPoints > 1 && Math.min(screen.width, screen.height) < 900);
  const cores = navigator.hardwareConcurrency || 4;
  const mem = (navigator as Navigator & { deviceMemory?: number }).deviceMemory || 4;

  let tier: Tier = 'high';
  if (mobile || cores <= 4 || mem <= 4) tier = 'medium';
  if ((mobile && cores <= 4) || mem <= 2) tier = 'low';
  if (!webgl2) tier = 'low';

  const maxParticles = tier === 'high' ? 160000 : tier === 'medium' ? 80000 : 36000;
  const pixelRatioCap = tier === 'high' ? 2 : tier === 'medium' ? 1.75 : 1.25;
  return { tier, webgl2, mobile, maxParticles, pixelRatioCap };
}

export const prefersReducedMotion = () =>
  typeof window !== 'undefined' && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
