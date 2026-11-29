import { useEffect, useState } from 'react';
import ThemeToggle from './ThemeToggle';

const LINKS = [
  { id: 'home', label: 'Home' },
  { id: 'about', label: 'About' },
  { id: 'projects', label: 'Projects' },
  { id: 'skills', label: 'Skills' },
  { id: 'hamo', label: 'HAMO AI' },
  { id: 'contact', label: 'Contact' },
];

export default function Navbar({ onOpenHamo }: { onOpenHamo: () => void }) {
  const [active, setActive] = useState('home');
  const [scrolled, setScrolled] = useState(false);
  const [open, setOpen] = useState(false);

  useEffect(() => {
    const onScroll = () => setScrolled(window.scrollY > 30);
    onScroll();
    window.addEventListener('scroll', onScroll, { passive: true });
    return () => window.removeEventListener('scroll', onScroll);
  }, []);

  useEffect(() => {
    const ids = LINKS.filter((l) => l.id !== 'hamo').map((l) => l.id);
    const io = new IntersectionObserver(
      (entries) => {
        entries.forEach((e) => { if (e.isIntersecting) setActive(e.target.id); });
      },
      { rootMargin: '-42% 0px -52% 0px' }
    );
    ids.forEach((id) => {
      const el = document.getElementById(id);
      if (el) io.observe(el);
    });
    return () => io.disconnect();
  }, []);

  const go = (id: string) => (e: React.MouseEvent) => {
    e.preventDefault();
    setOpen(false);
    if (id === 'hamo') { onOpenHamo(); return; }
    document.getElementById(id)?.scrollIntoView({ behavior: 'smooth', block: 'start' });
  };

  return (
    <>
      <nav className={`nav glass edge-light ${scrolled ? 'scrolled' : ''}`} data-pulse>
        <a href="#home" className="nav-logo" onClick={go('home')}>
          <span className="dot" /> MOHAMED<span style={{ color: 'var(--red)' }}>.</span>RAMADAN
        </a>
        <ul className="nav-links">
          {LINKS.map((l) => (
            <li key={l.id}>
              <a href={`#${l.id}`} className={active === l.id ? 'active' : ''} onClick={go(l.id)}>
                {l.label}
              </a>
            </li>
          ))}
        </ul>
        <div className="nav-right">
          <ThemeToggle />
          <button className={`nav-burger ${open ? 'open' : ''}`} aria-label="menu" onClick={() => setOpen((o) => !o)}>
            <span /><span /><span />
          </button>
        </div>
      </nav>
      <div className={`nav-mobile glass edge-light ${open ? 'open' : ''}`}>
        {LINKS.map((l) => (
          <a key={l.id} href={`#${l.id}`} className={active === l.id ? 'active' : ''} onClick={go(l.id)}>
            {l.label}
          </a>
        ))}
      </div>
    </>
  );
}
