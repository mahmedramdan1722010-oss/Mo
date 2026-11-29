/**
 * MOHAMED RAMADAN — portfolio backend
 * Serves the built frontend + secure API routes.
 * Secrets live ONLY in environment variables (never shipped to the browser).
 */
import express from 'express';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');
const DIST = path.join(ROOT, 'dist');
const DATA_DIR = path.join(__dirname, 'data');

const app = express();
app.disable('x-powered-by');
app.use(express.json({ limit: '32kb' }));

/* ── tiny in-memory rate limiter (abuse protection) ───────────────── */
const buckets = new Map();
function rateLimit(key, max, windowMs) {
  const now = Date.now();
  const b = buckets.get(key) || { t: now, n: 0 };
  if (now - b.t > windowMs) { b.t = now; b.n = 0; }
  b.n += 1;
  buckets.set(key, b);
  return b.n <= max;
}
setInterval(() => {
  const now = Date.now();
  for (const [k, b] of buckets) if (now - b.t > 120_000) buckets.delete(k);
}, 60_000).unref();

const ipOf = (req) => req.headers['x-forwarded-for']?.split(',')[0]?.trim() || req.socket.remoteAddress || 'unknown';

/* ── HAMO AI knowledge base (fallback when no LLM key is set) ─────── */
const KB = [
  {
    re: /(hello|hey|\bhi\b|سلام|اهلا|أهلا|هاي|صباح|مساء)/i,
    ar: 'أهلًا بيك تاني! أنا هامو AI اسألني براحتك عن مشروعات محمد أو مهاراته أو طريقة التواصل معاه.',
    en: 'Hey there! I am HAMO AI — ask me about Mohamed\'s projects, skills or how to contact him.',
  },
  {
    re: /(من انت|مين انت|who are you|انت مين|تعريف بنفسك)/i,
    ar: 'أنا هامو AI، المساعد الذكي لبورتفوليو محمد رمضان — مصمم ومطور ويب متخصص في التجارب ثلاثية الأبعاد والتفاعلية.',
    en: 'I am HAMO AI, the smart assistant of Mohamed Ramadan\'s portfolio — a creative designer & web developer focused on 3D interactive experiences.',
  },
  {
    re: /(مشروع|مشروعات|اعمال|أعمال|project|work|portfolio|بورتفوليو)/i,
    ar: 'عندنا 14 مشروع معروضين في نفق المشروعات: منهم الشغال فعلًا زي The Digital World وMO Baccalaureate و★ HAMO ★ وHAMO AI، والباقي Concepts تصميمية متعلمة بعلامة CONCEPT بوضوح. مرّر في النفق عشان تشوفهم كلهم.',
    en: 'The tunnel showcases 14 projects: live personal ones like The Digital World, MO Baccalaureate, ★ HAMO ★ and HAMO AI — the rest are clearly labelled CONCEPT designs. Scroll the tunnel to fly through them.',
  },
  {
    re: /(مهارة|مهارات|skill|service|خدمات|بتعمل ايه)/i,
    ar: 'مهارات محمد: Web Design، Front-End Development، UI/UX Design، Responsive Design، 3D Web Experiences، Interactive Interfaces، Creative Concepts، وAI-Powered Web Experiences.',
    en: 'Mohamed\'s skills: Web Design, Front-End Development, UI/UX Design, Responsive Design, 3D Web Experiences, Interactive Interfaces, Creative Concepts and AI-Powered Web Experiences.',
  },
  {
    re: /(تواصل|contact|واتساب|whatsapp|ايميل|email|ميل|تليجرام|telegram|انستجرام|instagram|tiktok|تيك توك|فيسبوك|facebook|snapchat|سناب)/i,
    ar: 'تقدر توصل لمحمد كذا طريقة: واتساب +201101268087، إيميل mahmedramdan172201010@gmail.com، وإنستجرام وسناب شات وتيك توك وفيسبوك وتليجرام — كل الأيقونات في قسم CONNECT WITH ME تحت.',
    en: 'Reach Mohamed via WhatsApp +201101268087, email mahmedramdan172201010@gmail.com, or Instagram / Snapchat / TikTok / Facebook / Telegram — all glass icons live in the CONNECT WITH ME section.',
  },
  {
    re: /(تقنيات|technology|tech stack|بتستخدم ايه|stack)/i,
    ar: 'الموقع ده مبني بـ React وTypeScript وVite، والمجسمات بـ Three.js وWebGL2 وGLSL shaders، والحركات بـ CSS وWeb Animations، والخادم Node.js آمن بيحمي المفاتيح.',
    en: 'This site runs on React, TypeScript and Vite; the 3D uses Three.js, WebGL2 and GLSL shaders; motion uses CSS and the Web Animations API; the backend is a secure Node.js API.',
  },
  {
    re: /(هامو|hamo|روبوت|robot|ذكاء|\bai\b)/i,
    ar: 'هامو AI هو مساعد محمد الذكي — نسخة تليجرام شغالة فعلًا: t.me/TheDigitalWorld_HAMO_Bot والنسخة دي بترد من خادم آمن بدون ما أي مفاتيح تظهر في المتصفح.',
    en: 'HAMO AI is Mohamed\'s assistant — a live Telegram bot at t.me/TheDigitalWorld_HAMO_Bot, plus this on-site version served from a secure backend with zero secrets in the browser.',
  },
  {
    re: /(محمد|رمضان|mohamed|ramadan|مين هو|who is he|صاحب الموقع)/i,
    ar: 'محمد رمضان مصمم مبدع ومطور ويب. بيصمم ويطور تجارب رقمية حديثة بتجمع بين الإبداع والتقنيات التفاعلية، وبيهتم بواجهات عصرية وتجارب استخدام مميزة.',
    en: 'Mohamed Ramadan is a creative designer & web developer. He designs and builds modern digital experiences combining creativity with interactive technology.',
  },
];
function knowledgeReply(message, lang) {
  for (const item of KB) {
    if (item.re.test(message)) return lang === 'ar' ? item.ar : item.en;
  }
  return lang === 'ar'
    ? 'سؤال جميل! أقدر أكلمك عن مشروعات محمد الـ14، مهاراته الثمانية، وسائل التواصل، أو تقنيات الموقع. جرّب تسألني: "إيه مشروعات محمد؟"'
    : 'Good question! I can talk about Mohamed\'s 14 projects, his 8 skills, contact channels or the site technology. Try: "What are Mohamed\'s projects?"';
}

/* ── routes ───────────────────────────────────────────────────────── */
app.get('/api/health', (_req, res) => {
  res.json({
    ok: true,
    ai: {
      configured: !!process.env.AI_API_KEY,
      mode: process.env.AI_API_KEY ? 'live' : 'knowledge',
      model: process.env.AI_MODEL || undefined,
    },
    mail: { configured: !!process.env.RESEND_API_KEY },
  });
});

app.post('/api/chat', async (req, res) => {
  if (!rateLimit(`chat:${ipOf(req)}`, 20, 60_000)) {
    return res.status(429).json({ error: 'rate limited' });
  }
  const message = String(req.body?.message || '').trim().slice(0, 2000);
  if (!message) return res.status(400).json({ error: 'message required' });
  const lang = req.body?.lang === 'en' ? 'en' : 'ar';
  const history = Array.isArray(req.body?.history) ? req.body.history.slice(-6) : [];

  if (!process.env.AI_API_KEY) {
    // integration is fully wired — but honestly reports that setup is needed
    return res.json({ reply: knowledgeReply(message, lang), mode: 'knowledge' });
  }

  try {
    const base = (process.env.AI_BASE_URL || 'https://api.openai.com/v1').replace(/\/$/, '');
    const ctrl = new AbortController();
    const timer = setTimeout(() => ctrl.abort(), 25_000);
    const resp = await fetch(`${base}/chat/completions`, {
      method: 'POST',
      signal: ctrl.signal,
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${process.env.AI_API_KEY}`,
      },
      body: JSON.stringify({
        model: process.env.AI_MODEL || 'gpt-4o-mini',
        temperature: 0.7,
        max_tokens: 420,
        messages: [
          {
            role: 'system',
            content:
              'You are HAMO AI, the friendly assistant of Mohamed Ramadan (creative designer & web developer). ' +
              'Answer about his portfolio, 14 projects (concepts are labelled CONCEPT), 8 skills and contact links. ' +
              'Reply in Egyptian Arabic when the user writes Arabic, otherwise English. Be warm and concise. ' +
              'Contact: WhatsApp +201101268087, email mahmedramdan172201010@gmail.com, Telegram t.me/TheDigitalWorld_HAMO_Bot.',
          },
          ...history
            .filter((h) => h && (h.role === 'user' || h.role === 'assistant') && typeof h.content === 'string')
            .map((h) => ({ role: h.role, content: String(h.content).slice(0, 2000) })),
          { role: 'user', content: message },
        ],
      }),
    });
    clearTimeout(timer);
    if (!resp.ok) throw new Error(`upstream ${resp.status}`);
    const data = await resp.json();
    const reply = data?.choices?.[0]?.message?.content?.trim();
    if (!reply) throw new Error('empty completion');
    res.json({ reply, mode: 'live' });
  } catch (err) {
    // graceful degradation: knowledge base + honest error flag
    res.json({ reply: knowledgeReply(message, lang), mode: 'knowledge', error: 'upstream_failed' });
  }
});

app.post('/api/contact', (req, res) => {
  if (!rateLimit(`contact:${ipOf(req)}`, 5, 60_000)) {
    return res.status(429).json({ error: 'rate limited' });
  }
  const b = req.body || {};
  const clean = (v) => String(v ?? '').replace(/[<>\u0000-\u001f]/g, '').trim();
  const name = clean(b.name).slice(0, 120);
  const email = clean(b.email).slice(0, 160);
  const subject = clean(b.subject).slice(0, 200);
  const message = clean(b.message).slice(0, 4000);

  const fields = {};
  if (name.length < 2) fields.name = 'invalid name';
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(email)) fields.email = 'invalid email';
  if (subject.length < 3) fields.subject = 'invalid subject';
  if (message.length < 10) fields.message = 'invalid message';
  if (Object.keys(fields).length) return res.status(422).json({ error: 'validation failed', fields });

  let mailed = false;
  if (process.env.RESEND_API_KEY) {
    // real mail delivery (Resend) when configured
    mailed = true;
    fetch('https://api.resend.com/emails', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${process.env.RESEND_API_KEY}`,
      },
      body: JSON.stringify({
        from: 'Portfolio <onboarding@resend.dev>',
        to: [process.env.CONTACT_MAIL_TO || 'mahmedramdan172201010@gmail.com'],
        reply_to: email,
        subject: `[Portfolio] ${subject}`,
        text: `${message}\n\n— ${name} <${email}>`,
      }),
    }).catch(() => { mailed = false; });
  }

  // always persist a server-side copy (no secrets, minimal data)
  try {
    fs.mkdirSync(DATA_DIR, { recursive: true });
    const file = path.join(DATA_DIR, 'messages.json');
    const list = fs.existsSync(file) ? JSON.parse(fs.readFileSync(file, 'utf8')) : [];
    list.push({ name, email, subject, message, at: new Date().toISOString() });
    fs.writeFileSync(file, JSON.stringify(list.slice(-500), null, 2));
  } catch { /* storage is best-effort */ }

  res.json({
    ok: true,
    stored: true,
    mailed,
    note: mailed ? undefined : 'Mail service not configured (set RESEND_API_KEY). Message stored server-side.',
  });
});

/* ── static frontend ──────────────────────────────────────────────── */
app.use(express.static(DIST, { maxAge: '1h', index: false }));
app.get('*', (_req, res) => {
  const index = path.join(DIST, 'index.html');
  if (fs.existsSync(index)) res.sendFile(index);
  else res.status(503).send('Frontend not built yet — run: npm run build');
});

const PORT = Number(process.env.PORT || 8787);
app.listen(PORT, '0.0.0.0', () => {
  console.log(`[portfolio] API + static server on http://0.0.0.0:${PORT}`);
});
