import { SOCIALS } from '../data/socials';

export default function Footer() {
  return (
    <footer className="footer">
      <div className="footer-in">
        <div>
          <div className="f-name">MOHAMED RAMADAN</div>
          <div className="f-role">CREATIVE DESIGNER &amp; WEB DEVELOPER</div>
        </div>
        <div className="footer-social">
          {SOCIALS.map((s) => (
            <a key={s.id} href={s.href} target={s.id === 'email' ? '_self' : '_blank'} rel="noopener noreferrer" aria-label={s.label} title={s.label}>
              <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round">
                {s.id === 'email' ? (
                  <><rect x="3" y="5" width="18" height="14" rx="3" /><path d="m4 7 8 6 8-6" /></>
                ) : s.id === 'whatsapp' ? (
                  <path d="M12 3a9 9 0 0 0-7.8 13.5L3 21l4.6-1.2A9 9 0 1 0 12 3Zm0 0v.01" />
                ) : s.id === 'instagram' ? (
                  <><rect x="3" y="3" width="18" height="18" rx="5" /><circle cx="12" cy="12" r="4" /></>
                ) : s.id === 'facebook' ? (
                  <path d="M14 8h3V4.5h-3c-2.5 0-4.5 2-4.5 4.5v2.5H7V15h2.5v6H13v-6h3l.5-3.5H13V9c0-.6.4-1 1-1Z" />
                ) : s.id === 'tiktok' ? (
                  <path d="M16.5 3c.4 2.2 1.9 3.8 4.2 4v3c-1.6 0-3-.5-4.2-1.3v6.6a6 6 0 1 1-6-6c.3 0 .7 0 1 .1v3.1a3 3 0 1 0 2 2.8V3h3Z" />
                ) : s.id === 'snapchat' ? (
                  <circle cx="12" cy="12" r="8" />
                ) : (
                  <path d="M21.5 4.5 2.8 11.7l4.7 1.5 1.8 5.5 2.3-2.2 4.7 3.5 3-14.1Z" />
                )}
              </svg>
            </a>
          ))}
        </div>
        <div className="copy">Copyright © 2026 Mohamed Ramadan.</div>
      </div>
    </footer>
  );
}
