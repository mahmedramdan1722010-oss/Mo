import { useEffect } from 'react';

/**
 * GLOBAL RED LIGHT PULSE — every 4.5s all [data-pulse] elements breathe a
 * red light wave. Each element carries its own --pulse-delay (assigned once
 * at mount) so the wave feels organic instead of mechanical.
 */
export function useGlobalPulse() {
  useEffect(() => {
    const reduced = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    if (reduced) return;

    const assignDelay = (el: Element) => {
      if (!(el as HTMLElement).style.getPropertyValue('--pulse-delay')) {
        (el as HTMLElement).style.setProperty('--pulse-delay', `${Math.round(Math.random() * 600)}ms`);
      }
    };

    let alive = true;
    const tick = () => {
      if (!alive) return;
      const els = Array.from(document.querySelectorAll('[data-pulse]'));
      els.forEach(assignDelay);
      els.forEach((el) => {
        el.classList.remove('is-pulsing');
        // force reflow so the animation can restart
        void (el as HTMLElement).offsetWidth;
        el.classList.add('is-pulsing');
      });
      window.setTimeout(() => els.forEach((el) => el.classList.remove('is-pulsing')), 2600);
      window.setTimeout(tick, 4500 + Math.random() * 500); // 4–5s cadence
    };

    const first = window.setTimeout(tick, 1800);
    return () => {
      alive = false;
      window.clearTimeout(first);
    };
  }, []);
}
