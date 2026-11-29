import { Suspense, lazy } from 'react';
import type { DeviceCaps } from '../three/device';

const AvatarParticles = lazy(() => import('../three/AvatarParticles'));

export default function Hero({ caps }: { caps: DeviceCaps }) {
  const explore = () => document.getElementById('projects')?.scrollIntoView({ behavior: 'smooth' });
  const contact = () => document.getElementById('contact')?.scrollIntoView({ behavior: 'smooth' });

  return (
    <section className="hero" id="home">
      <div className="hero-copy">
        <div className="hello reveal">Hello, I am</div>
        <h1 className="hero-name reveal" data-reveal-delay="80">
          MOHAMED <span className="red">RAMADAN</span>
        </h1>
        <div className="hero-role reveal" data-reveal-delay="160">CREATIVE DESIGNER &amp; WEB DEVELOPER</div>
        <p className="hero-desc reveal" data-reveal-delay="240" dir="rtl">
          أصمم وأطور تجارب رقمية حديثة تجمع بين الإبداع والتقنيات التفاعلية.
        </p>
        <div className="hero-cta reveal" data-reveal-delay="320">
          <button className="btn btn-primary edge-light" data-pulse onClick={explore}>Explore My Work</button>
          <button className="btn edge-light" data-pulse onClick={contact}>Contact Me</button>
        </div>
        <div className="hero-stats reveal" data-reveal-delay="400">
          <div className="stat"><b>14</b><span>Projects Showcased</span></div>
          <div className="stat"><b>8</b><span>Skills &amp; Services</span></div>
          <div className="stat"><b>3D</b><span>Interactive Web</span></div>
        </div>
      </div>

      <div className="avatar-stage edge-light reveal" data-reveal-delay="200" data-pulse>
        {caps.webgl2 ? (
          <Suspense fallback={<div className="avatar-fallback"><span className="spinner" style={{ borderColor: 'var(--red)', borderTopColor: 'transparent' }} /></div>}>
            <AvatarParticles caps={caps} />
          </Suspense>
        ) : (
          <div className="avatar-fallback">
            <img src="assets/mohamed-photo.jpg" alt="Mohamed Ramadan" />
          </div>
        )}
        <div className="stage-badge">3D Particle Avatar · {caps.tier} quality</div>
        <div className="stage-hint">Move · Click · Touch</div>
      </div>
    </section>
  );
}
