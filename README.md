# MOHAMED RAMADAN — Premium 3D Interactive Portfolio

> **★ HAMO RACING ★** is now included as a separate Godot 4 project in [`HAMO_RACING/`](HAMO_RACING/).
> Open `HAMO_RACING/project.godot` in Godot 4.3+ to run the offline 3D racing game.
> The web portfolio below remains independent and unchanged in purpose.

فاخر · تفاعلي · ثلاثي الأبعاد — React + TypeScript + Vite + Three.js/WebGL2/GLSL + Node.js backend.

## Run

```bash
npm install
npm run build      # frontend → dist/
npm start          # API + static server (PORT env, default 8787)
# dev mode:
PORT=8787 node server/index.js &   # API only
npm run dev                        # Vite on :3000, proxies /api → :8787
```

## Features map

| Section | Where |
|---|---|
| Cinematic intro (particles → name) | `src/components/Intro.tsx` |
| 3D particle avatar from the real photo (WebGL2 + GLSL GPU points, white stage) | `src/three/AvatarParticles.tsx`, `src/three/avatarShaders.ts` |
| Spiral projects tunnel (14 curved glass cards, scroll-driven camera) | `src/three/ProjectsTunnel.tsx` |
| Global animated red edge lighting + 4–5s red pulse | `src/styles/global.css` (`.edge-light`, `[data-pulse]`), `src/hooks/useGlobalPulse.ts` |
| HAMO AI robot + chat (STT/TTS, states, secure backend) | `src/three/HamoRobot.tsx`, `src/components/HamoChat.tsx`, `server/index.js` |
| Glass light/dark toggle (localStorage, no reload) | `src/components/ThemeToggle.tsx` |
| Contact form (validation, rate-limit, server storage) | `src/components/Contact.tsx`, `server/index.js` |

## Environment (optional, secrets stay server-side)

Copy `.env.example` → `.env`:

- `AI_API_KEY` + `AI_BASE_URL` + `AI_MODEL` — enables **live** HAMO AI (OpenAI-compatible).
  Without it HAMO honestly runs in **knowledge-base mode** (UI shows `KNOWLEDGE BASE · AI key not set`).
- `RESEND_API_KEY` + `CONTACT_MAIL_TO` — enables real mail delivery for the contact form.
  Without it messages are validated and stored in `server/data/messages.json` and the UI says mail needs setup.

## Honesty notes

- Projects 5–14 are labelled **CONCEPT** everywhere (cards, badges, case studies, assistant answers).
- Case-study visuals are abstract and explicitly labelled “ليس لقطة حقيقية”.
- No background video was provided → none is used. The light/dark toggle reference video was not
  provided either → the toggle is built to the written spec (glass pill, sun/moon glide).
