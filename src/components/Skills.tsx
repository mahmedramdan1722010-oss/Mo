const ICONS: Record<string, JSX.Element> = {
  web: <path d="M3 5h18v12H3zM3 17l2 3h14l2-3M9 20h6" />,
  code: <path d="M8 6 3 12l5 6M16 6l5 6-5 6M13 4l-2 16" />,
  uiux: <path d="M12 3 3 8l9 5 9-5-9-5ZM3 13l9 5 9-5M7 10.5V15c0 1.5 2.2 3 5 3s5-1.5 5-3v-4.5" />,
  responsive: <path d="M2 5h13v9H2zM17 8h5v11h-5zM5 18h7" />,
  cube: <path d="M12 2 3 7v10l9 5 9-5V7l-9-5ZM12 22V12M3 7l9 5 9-5" />,
  touch: <path d="M9 11V4a2 2 0 1 1 4 0v6M13 10v-1a2 2 0 1 1 4 0v3M17 12v-1a2 2 0 1 1 4 0v5a6 6 0 0 1-6 6h-3a6 6 0 0 1-5-3l-3-5a2 2 0 0 1 3.4-2L9 14" />,
  spark: <path d="M12 2v5M12 17v5M2 12h5M17 12h5M5 5l3.5 3.5M15.5 15.5 19 19M19 5l-3.5 3.5M8.5 15.5 5 19" />,
  ai: <path d="M12 3a4 4 0 0 1 4 4v1h1a4 4 0 0 1 0 8h-1v1a4 4 0 0 1-8 0v-1H7a4 4 0 0 1 0-8h1V7a4 4 0 0 1 4-4ZM10 11h.01M14 11h.01M10 15h4" />,
};

const SKILLS = [
  { id: 'web', title: 'Web Design', desc: 'تصميم مواقع عصرية بهوية بصرية قوية وتوازن بصري دقيق.' },
  { id: 'code', title: 'Front-End Development', desc: 'بناء واجهات سريعة ومنظمة بكود نظيف وقابل للتوسع.' },
  { id: 'uiux', title: 'UI/UX Design', desc: 'تجارب استخدام مدروسة من الفكرة حتى آخر تفصيلة.' },
  { id: 'responsive', title: 'Responsive Design', desc: 'واجهات تعمل بسلاسة على الهاتف والتابلت والكمبيوتر.' },
  { id: 'cube', title: '3D Web Experiences', desc: 'مجسمات ونظم نقاط تفاعلية داخل المتصفح عبر WebGL.' },
  { id: 'touch', title: 'Interactive Interfaces', desc: 'تفاعلات حية تستجيب للمؤشر واللمس والحركة.' },
  { id: 'spark', title: 'Creative Concepts', desc: 'أفكار بصرية غير تقليدية تُنفَّذ بدقة وحِرفية.' },
  { id: 'ai', title: 'AI-Powered Web Experiences', desc: 'دمج المساعدات الذكية في تجارب الويب بشكل آمن.' },
];

export default function Skills() {
  return (
    <section className="section" id="skills">
      <div className="section-head reveal">
        <div className="kicker">What I Do</div>
        <h2 className="title">MY SKILLS &amp; SERVICES</h2>
        <div className="title-line" />
      </div>
      <div className="skills-grid">
        {SKILLS.map((s, i) => (
          <div key={s.id} className="skill-card glass edge-light reveal" data-pulse data-reveal-delay={i * 70}>
            <div className="skill-icon">
              <svg width="26" height="26" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.7" strokeLinecap="round" strokeLinejoin="round">
                {ICONS[s.id]}
              </svg>
            </div>
            <h3>{s.title}</h3>
            <p dir="rtl">{s.desc}</p>
          </div>
        ))}
      </div>
    </section>
  );
}
