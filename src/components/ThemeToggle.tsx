import { useTheme } from '../hooks/useTheme';

/**
 * Glass light/dark switch — sun & moon glide inside a blurred pill.
 * (Built to the written spec: glassmorphism, smooth glide, full re-theme
 *  with no reload; persisted in localStorage; dark by default.)
 */
export default function ThemeToggle() {
  const { theme, toggle } = useTheme();
  return (
    <button
      className="theme-toggle edge-light"
      data-pulse
      role="switch"
      aria-checked={theme === 'light'}
      aria-label="Toggle light / dark mode"
      title={theme === 'dark' ? 'Switch to Light Mode' : 'Switch to Dark Mode'}
      onClick={toggle}
    >
      <span className="track-glow" />
      <span className="knob">
        <svg className="icon-moon" width="15" height="15" viewBox="0 0 24 24" fill="currentColor">
          <path d="M21 12.8A9 9 0 1 1 11.2 3a7 7 0 0 0 9.8 9.8Z" />
        </svg>
        <svg className="icon-sun" width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round">
          <circle cx="12" cy="12" r="4" fill="currentColor" stroke="none" />
          <path d="M12 2v2.5M12 19.5V22M2 12h2.5M19.5 12H22M4.9 4.9l1.8 1.8M17.3 17.3l1.8 1.8M19.1 4.9l-1.8 1.8M6.7 17.3l-1.8 1.8" />
        </svg>
      </span>
    </button>
  );
}
