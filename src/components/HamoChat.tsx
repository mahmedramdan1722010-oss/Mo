import { useCallback, useEffect, useRef, useState } from 'react';
import { fetchHealth, sendChat, type HealthState } from '../lib/api';
import { WELCOME, type HamoMessage, type HamoState } from './hamoTypes';

let mid = 1;

export default function HamoChat({
  open, minimized, state, setState, onClose, onMinimize,
}: {
  open: boolean;
  minimized: boolean;
  state: HamoState;
  setState: React.Dispatch<React.SetStateAction<HamoState>>;
  onClose: () => void;
  onMinimize: () => void;
}) {
  const [messages, setMessages] = useState<HamoMessage[]>([{ id: 0, role: 'bot', text: WELCOME }]);
  const [input, setInput] = useState('');
  const [health, setHealth] = useState<HealthState | null>(null);
  const [voiceOn, setVoiceOn] = useState(true);
  const [micOn, setMicOn] = useState(false);
  const bodyRef = useRef<HTMLDivElement>(null);
  const recRef = useRef<any>(null);
  const busy = useRef(false);

  useEffect(() => {
    fetchHealth().then(setHealth).catch(() => setHealth(null));
  }, [open]);

  useEffect(() => {
    bodyRef.current?.scrollTo({ top: bodyRef.current.scrollHeight, behavior: 'smooth' });
  }, [messages]);

  const speak = useCallback((text: string, lang: 'ar' | 'en') => {
    if (!voiceOn || !('speechSynthesis' in window)) return;
    window.speechSynthesis.cancel();
    const u = new SpeechSynthesisUtterance(text);
    u.lang = lang === 'ar' ? 'ar-EG' : 'en-US';
    u.rate = 1.02;
    u.onstart = () => setState('speaking');
    u.onend = () => setState('idle');
    u.onerror = () => setState('idle');
    window.speechSynthesis.speak(u);
  }, [voiceOn, setState]);

  const stopVoice = () => {
    if ('speechSynthesis' in window) window.speechSynthesis.cancel();
    setState('idle');
  };

  const ask = useCallback(async (text: string) => {
    const clean = text.trim().slice(0, 2000);
    if (!clean || busy.current) return;
    busy.current = true;
    setMessages((m) => [...m, { id: mid++, role: 'user', text: clean }]);
    setInput('');
    setState('thinking');
    setMessages((m) => [...m, { id: mid++, role: 'bot', text: '…' , }]);
    const lang: 'ar' | 'en' = /[؀-ۿ]/.test(clean) ? 'ar' : 'en';
    try {
      const history = messages.filter((m) => m.role !== 'sys').slice(-6).map((m) => ({
        role: (m.role === 'user' ? 'user' : 'assistant') as 'user' | 'assistant',
        content: m.text,
      }));
      const res = await sendChat(clean, history, lang);
      setMessages((m) => {
        const copy = [...m];
        const idx = copy.map((x) => x.text).lastIndexOf('…');
        if (idx >= 0) copy[idx] = { id: copy[idx].id, role: 'bot', text: res.reply };
        return copy;
      });
      setState('idle');
      speak(res.reply, lang);
    } catch (err) {
      const status = (err as Error & { status?: number }).status;
      const note =
        status === 429
          ? 'ثواني كده من فضلك، وصلت لحد الاستخدام المسموح دلوقتي. / Rate limit reached, try again in a moment.'
          : 'حصل مشكلة في الاتصال دلوقتي. حاول تاني بعد ثواني. / Connection problem — please retry.';
      setMessages((m) => {
        const copy = [...m];
        const idx = copy.map((x) => x.text).lastIndexOf('…');
        if (idx >= 0) copy[idx] = { id: copy[idx].id, role: 'bot', text: note };
        return copy;
      });
      setState('error');
      window.setTimeout(() => setState('idle'), 2500);
    } finally {
      busy.current = false;
    }
  }, [messages, setState, speak]);

  /* ── microphone (Speech-to-Text) ── */
  const toggleMic = () => {
    const SR = (window as any).SpeechRecognition || (window as any).webkitSpeechRecognition;
    if (!SR) {
      setMessages((m) => [...m, { id: mid++, role: 'sys', text: 'الميكروفون غير مدعوم في المتصفح ده — اكتب رسالتك بدل ما تتكلم. / Speech recognition not supported here.' }]);
      return;
    }
    if (micOn) { recRef.current?.stop(); return; }
    const rec = new SR();
    recRef.current = rec;
    rec.lang = /[a-zA-Z]{3,}/.test(input) ? 'en-US' : 'ar-EG';
    rec.interimResults = false;
    rec.maxAlternatives = 1;
    rec.onstart = () => { setMicOn(true); setState('listening'); };
    rec.onresult = (e: any) => {
      const text = e.results[0][0].transcript;
      setInput(text);
      void ask(text);
    };
    rec.onerror = () => {
      setMessages((m) => [...m, { id: mid++, role: 'sys', text: 'معرفتش أسمع الميكروفون — تأكد من الإذن وحاول تاني. / Mic error — check permission.' }]);
      setState('error');
      window.setTimeout(() => setState('idle'), 2000);
    };
    rec.onend = () => { setMicOn(false); setState((s: HamoState) => (s === 'listening' ? 'idle' : s)); };
    try { rec.start(); } catch { /* already started */ }
  };

  if (!open) return null;

  const statusLabel = !health
    ? 'connecting…'
    : health.ai.mode === 'live'
      ? `LIVE AI · ${health.ai.model ?? ''}`
      : 'KNOWLEDGE BASE · AI key not set';

  return (
    <div className={`hamo-window glass edge-light ${minimized ? 'min' : ''}`} data-pulse role="dialog" aria-label="HAMO AI chat">
      <div className={`hamo-head ${state}`}>
        <div className="h-eyes"><i /><i /></div>
        <div className="h-title">
          <b>HAMO AI</b>
          <span className={health?.ai.mode === 'live' ? 'live' : 'kb'}>{statusLabel}</span>
        </div>
        <div className="h-btns">
          <button title="Minimize" onClick={onMinimize}>{minimized ? '▢' : '—'}</button>
          <button title="Close" onClick={onClose}>✕</button>
        </div>
      </div>

      {!minimized && (
        <>
          <div className="hamo-body" ref={bodyRef}>
            {messages.map((m) =>
              m.text === '…' ? (
                <div key={m.id} className="msg bot"><span className="typing"><i /><i /><i /></span></div>
              ) : (
                <div key={m.id} className={`msg ${m.role}`} dir="auto">{m.text}</div>
              )
            )}
          </div>
          <div className="hamo-foot">
            <button
              className={micOn ? 'on' : ''}
              title="Microphone (Speech-to-Text)"
              aria-label="Microphone"
              onClick={toggleMic}
            >
              <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.9" strokeLinecap="round">
                <rect x="9" y="3" width="6" height="11" rx="3" />
                <path d="M5 11a7 7 0 0 0 14 0M12 18v3" />
              </svg>
            </button>
            <input
              value={input}
              onChange={(e) => setInput(e.target.value.slice(0, 2000))}
              onKeyDown={(e) => { if (e.key === 'Enter') void ask(input); }}
              placeholder="اكتب سؤالك هنا… / Ask me anything"
              aria-label="Message"
            />
            <button
              className={voiceOn ? 'on' : ''}
              title="Stop / enable voice"
              aria-label="Toggle voice"
              onClick={() => { if (voiceOn) { stopVoice(); setVoiceOn(false); } else setVoiceOn(true); }}
            >
              {voiceOn ? (
                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.9" strokeLinecap="round">
                  <path d="M11 5 6 9H3v6h3l5 4V5ZM15.5 8.5a5 5 0 0 1 0 7M18.5 5.5a9 9 0 0 1 0 13" />
                </svg>
              ) : (
                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.9" strokeLinecap="round">
                  <path d="M11 5 6 9H3v6h3l5 4V5ZM22 9l-6 6M16 9l6 6" />
                </svg>
              )}
            </button>
            <button className="send" title="Send" aria-label="Send" onClick={() => void ask(input)}>
              <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.9" strokeLinecap="round" strokeLinejoin="round">
                <path d="M22 2 11 13M22 2l-7 20-4-9-9-4 20-7Z" />
              </svg>
            </button>
          </div>
        </>
      )}
    </div>
  );
}
