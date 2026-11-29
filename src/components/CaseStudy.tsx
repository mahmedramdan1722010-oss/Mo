import { useEffect } from 'react';
import type { Project } from '../data/projects';

export default function CaseStudy({ project, onClose }: { project: Project; onClose: () => void }) {
  useEffect(() => {
    const prev = document.body.style.overflow;
    document.body.style.overflow = 'hidden'; // scroll & camera position are restored on close
    const onKey = (e: KeyboardEvent) => { if (e.key === 'Escape') onClose(); };
    window.addEventListener('keydown', onKey);
    return () => { document.body.style.overflow = prev; window.removeEventListener('keydown', onKey); };
  }, [onClose]);

  return (
    <div className="case-overlay" onClick={onClose} role="dialog" aria-modal="true" aria-label={project.title}>
      <div className="case-panel edge-light" data-pulse onClick={(e) => e.stopPropagation()}>
        <div className="case-head">
          <div>
            <div className="kicker">Case Study · {String(project.index).padStart(2, '0')}</div>
            <h3>{project.title}</h3>
          </div>
          <button className="case-close" onClick={onClose} aria-label="Close">✕</button>
        </div>

        <div className="case-badges">
          <span className={`badge ${project.concept ? 'concept' : 'real'}`}>
            {project.concept ? 'CONCEPT — not a delivered client work' : 'Live personal project'}
          </span>
          {project.tech.map((t) => (
            <span key={t} className="badge tech">{t}</span>
          ))}
        </div>

        <div
          className="case-visual"
          style={{ background: `radial-gradient(ellipse at 30% 20%, ${project.accent[0]}33, transparent 60%), linear-gradient(140deg, #101014, ${project.accent[1]})` }}
        >
          <div className="cv-grid" />
          <div className="cv-orb" />
          <span className="cv-label">
            {project.concept ? 'Concept visual — ليس لقطة حقيقية' : 'Abstract visual — ليس لقطة حقيقية'}
          </span>
        </div>

        <div className="case-body">
          <p dir="rtl">{project.description}</p>
          <h4>Features</h4>
          <ul>
            {project.features.map((f) => (
              <li key={f} dir="rtl">{f}</li>
            ))}
          </ul>
          <h4>Technologies</h4>
          <p>{project.tech.join(' · ')}</p>
          {project.concept && (
            <p className="case-note" dir="rtl">
              هذا العمل فكرة تصميمية (Concept) وليس مشروعًا منفذًا لعميل حقيقي — لا توجد روابط أو لقطات حقيقية له حتى الآن.
            </p>
          )}
        </div>

        <div className="case-actions">
          {project.link && (
            <a className="btn btn-primary edge-light" data-pulse href={project.link} target="_blank" rel="noopener noreferrer">
              Open Real Project
            </a>
          )}
          <button className="btn edge-light" data-pulse onClick={onClose}>Back To Tunnel</button>
        </div>
      </div>
    </div>
  );
}
