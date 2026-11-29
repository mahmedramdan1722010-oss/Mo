export default function About() {
  return (
    <section className="section" id="about">
      <div className="section-head reveal">
        <div className="kicker">Who I Am</div>
        <h2 className="title">ABOUT ME</h2>
        <div className="title-line" />
      </div>
      <div className="about-grid">
        <div className="about-visual edge-light reveal" data-pulse>
          <img src="assets/mohamed-photo.jpg" alt="Mohamed Ramadan — portrait" loading="lazy" />
          <div className="scan" />
        </div>
        <div className="about-card glass edge-light reveal" data-reveal-delay="120" data-pulse>
          <h3 style={{ letterSpacing: '0.18em', textTransform: 'uppercase', marginBottom: 8 }}>MOHAMED RAMADAN</h3>
          <div className="kicker" style={{ margin: 0 }}>CREATIVE DESIGNER &amp; WEB DEVELOPER</div>
          <p dir="rtl" style={{ marginTop: 18 }}>
            أهتم بتصميم وتطوير تجارب رقمية حديثة تجمع بين الإبداع والتقنيات التفاعلية، وأعمل على بناء أفكار
            ومشروعات رقمية بواجهات عصرية وتجارب استخدام مميزة.
          </p>
          <div className="about-meta">
            <div><b>Focus</b>Interactive 3D Web Experiences</div>
            <div><b>Style</b>Dark Luxury · Red Light · Glass</div>
            <div><b>Approach</b>Design → Prototype → Ship</div>
            <div><b>Languages</b>Arabic · English</div>
          </div>
        </div>
      </div>
    </section>
  );
}
