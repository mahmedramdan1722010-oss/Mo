import { lazy, Suspense, useEffect, useMemo, useState } from 'react';
import Navbar from './components/Navbar';
import Hero from './components/Hero';
import About from './components/About';
import Skills from './components/Skills';
import Connect from './components/Connect';
import Contact from './components/Contact';
import Footer from './components/Footer';
import CaseStudy from './components/CaseStudy';
import Intro, { shouldShowIntro } from './components/Intro';
import HamoChat from './components/HamoChat';
import { useGlobalPulse } from './hooks/useGlobalPulse';
import { useReveal } from './hooks/useReveal';
import { detectCaps, type DeviceCaps } from './three/device';
import type { Project } from './data/projects';
import type { HamoState } from './components/hamoTypes';

const ProjectsTunnel = lazy(() => import('./three/ProjectsTunnel'));
const HamoRobot = lazy(() => import('./three/HamoRobot'));

export default function App() {
  const caps = useMemo<DetectResult>(() => detectCaps(), []);
  const [intro, setIntro] = useState(shouldShowIntro);
  const [caseProject, setCaseProject] = useState<Project | null>(null);
  const [hamoOpen, setHamoOpen] = useState(false);
  const [hamoMin, setHamoMin] = useState(false);
  const [hamoState, setHamoState] = useState<HamoState>('idle');

  useGlobalPulse();
  useReveal();

  useEffect(() => {
    document.body.style.overflow = intro ? 'hidden' : '';
    return () => { document.body.style.overflow = ''; };
  }, [intro]);

  return (
    <>
      {intro && <Intro onDone={() => setIntro(false)} />}
      <div className="ambient" aria-hidden="true" />
      <Navbar onOpenHamo={() => { setHamoOpen(true); setHamoMin(false); }} />

      <main>
        <Hero caps={caps} />
        <About />
        <section id="projects" aria-label="Projects">
          <Suspense fallback={<div style={{ height: '100svh' }} />}>
            <ProjectsTunnel caps={caps} onOpen={setCaseProject} />
          </Suspense>
        </section>
        <Skills />
        <Connect />
        <Contact />
      </main>

      <Footer />

      {caseProject && <CaseStudy project={caseProject} onClose={() => setCaseProject(null)} />}

      {/* HAMO AI floating robot */}
      {!hamoOpen && (
        <button
          className="hamo-fab"
          aria-label="Open HAMO AI assistant"
          onClick={() => { setHamoOpen(true); setHamoMin(false); }}
        >
          <Suspense fallback={null}>
            <HamoRobot state={hamoState} />
          </Suspense>
          <span className="fab-label">HAMO AI</span>
        </button>
      )}
      <HamoChat
        open={hamoOpen}
        minimized={hamoMin}
        state={hamoState}
        setState={setHamoState}
        onClose={() => { setHamoOpen(false); setHamoMin(false); }}
        onMinimize={() => setHamoMin((m) => !m)}
      />
    </>
  );
}

type DetectResult = DeviceCaps;
