import { SOCIALS } from '../data/socials';

const ICONS: Record<string, JSX.Element> = {
  instagram: (
    <>
      <rect x="3" y="3" width="18" height="18" rx="5" />
      <circle cx="12" cy="12" r="4" />
      <circle cx="17.2" cy="6.8" r="0.6" fill="currentColor" />
    </>
  ),
  snapchat: (
    <path d="M12 3c3 0 5 2.2 5 5.2 0 .8-.1 1.5-.2 2.1.6.3 1.4.2 1.9.5.6.4.1 1.2-.7 1.7-.6.4-1.4.6-1.6 1.1-.2.4.1.9.5 1.4.8 1 2 1.6 3.1 1.8-.3.9-1.6 1.4-3 1.6-.2.3-.2.8-.5 1-.5.3-1.6-.3-2.9-.3-1.1 0-2 .9-3.6.9s-2.5-.9-3.6-.9c-1.3 0-2.4.6-2.9.3-.3-.2-.3-.7-.5-1-1.4-.2-2.7-.7-3-1.6 1.1-.2 2.3-.8 3.1-1.8.4-.5.7-1 .5-1.4-.2-.5-1-.7-1.6-1.1-.8-.5-1.3-1.3-.7-1.7.5-.3 1.3-.2 1.9-.5-.1-.6-.2-1.3-.2-2.1C7 5.2 9 3 12 3Z" />
  ),
  tiktok: (
    <path d="M16.5 3c.4 2.2 1.9 3.8 4.2 4v3c-1.6 0-3-.5-4.2-1.3v6.6a6 6 0 1 1-6-6c.3 0 .7 0 1 .1v3.1a3 3 0 1 0 2 2.8V3h3Z" />
  ),
  facebook: <path d="M14 8h3V4.5h-3c-2.5 0-4.5 2-4.5 4.5v2.5H7V15h2.5v6H13v-6h3l.5-3.5H13V9c0-.6.4-1 1-1Z" />,
  whatsapp: (
    <path d="M12 3a9 9 0 0 0-7.8 13.5L3 21l4.6-1.2A9 9 0 1 0 12 3Zm4.2 12.6c-.2.6-1.2 1.1-1.7 1.2-.4.1-1 .1-1.6-.1-.4-.1-.9-.3-1.5-.6-2.6-1.1-4.3-3.8-4.4-4-.1-.2-1.1-1.4-1.1-2.7 0-1.3.7-1.9.9-2.2.2-.3.5-.3.7-.3h.5c.2 0 .4 0 .6.4.2.5.7 1.8.8 1.9.1.1.1.3 0 .5-.3.6-.7.9-.5 1.2.7 1.2 1.6 2 2.8 2.6.3.2.5.1.7-.1.2-.2.8-.9 1-1.2.2-.3.4-.2.6-.1.3.1 1.6.8 1.9.9.3.2.5.3.5.4.1.2.1.7-.2 1.2Z" />
  ),
  telegram: <path d="M21.5 4.5 2.8 11.7c-.9.4-.9 1.1-.1 1.3l4.7 1.5 1.8 5.5c.2.6.4.8.9.8.4 0 .6-.2.9-.5l2.3-2.2 4.7 3.5c.9.5 1.5.2 1.7-.8l3-14.1c.3-1.2-.4-1.8-1.2-1.4ZM7.9 14.2l9.6-6.1c.5-.3.9-.1.5.2l-8.2 7.4-.3 3.3-1.6-4.8Z" />,
  email: (
    <>
      <rect x="3" y="5" width="18" height="14" rx="3" />
      <path d="m4 7 8 6 8-6" />
    </>
  ),
};

export default function Connect() {
  const ripple = (e: React.MouseEvent<HTMLAnchorElement>) => {
    const el = e.currentTarget;
    const r = document.createElement('span');
    const rect = el.getBoundingClientRect();
    const size = Math.max(rect.width, rect.height);
    r.className = 'ripple';
    r.style.width = r.style.height = `${size}px`;
    r.style.left = `${e.clientX - rect.left - size / 2}px`;
    r.style.top = `${e.clientY - rect.top - size / 2}px`;
    el.appendChild(r);
    window.setTimeout(() => r.remove(), 750);
  };

  return (
    <section className="section" id="connect">
      <div className="section-head reveal">
        <div className="kicker">Let's Talk</div>
        <h2 className="title">CONNECT WITH ME</h2>
        <div className="title-line" />
      </div>
      <div className="connect-grid">
        {SOCIALS.map((s, i) => (
          <a
            key={s.id}
            className="sphere-link reveal"
            data-reveal-delay={i * 70}
            href={s.href}
            target={s.id === 'email' ? '_self' : '_blank'}
            rel="noopener noreferrer"
            onClick={ripple}
            aria-label={s.label}
          >
            <span
              className="sphere edge-light"
              data-pulse
              style={{
                ['--s1' as string]: s.colors[0],
                ['--s2' as string]: s.colors[1],
                ['--s3' as string]: s.colors[2],
                ['--s-glow' as string]: s.glow,
              }}
            >
              <svg viewBox="0 0 24 24" fill={s.id === 'facebook' || s.id === 'snapchat' || s.id === 'tiktok' || s.id === 'whatsapp' || s.id === 'telegram' ? 'currentColor' : 'none'} stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round">
                {ICONS[s.id]}
              </svg>
            </span>
            <span>{s.label}</span>
          </a>
        ))}
      </div>
    </section>
  );
}
