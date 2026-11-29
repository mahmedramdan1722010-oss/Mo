import { useRef, useState } from 'react';
import { sendContact } from '../lib/api';
import { EMAIL, WHATSAPP } from '../data/socials';

interface Errors { name?: string; email?: string; subject?: string; message?: string; }

export default function Contact() {
  const [form, setForm] = useState({ name: '', email: '', subject: '', message: '' });
  const [errors, setErrors] = useState<Errors>({});
  const [status, setStatus] = useState<{ kind: 'ok' | 'warn' | 'bad'; text: string } | null>(null);
  const [sending, setSending] = useState(false);
  const lastSend = useRef(0);

  const set = (k: keyof typeof form) => (e: React.ChangeEvent<HTMLInputElement | HTMLTextAreaElement>) => {
    setForm((f) => ({ ...f, [k]: e.target.value.slice(0, 2000) }));
    setErrors((er) => ({ ...er, [k]: undefined }));
  };

  const validate = (): Errors => {
    const er: Errors = {};
    if (form.name.trim().length < 2) er.name = 'Please enter your full name.';
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(form.email.trim())) er.email = 'Please enter a valid email address.';
    if (form.subject.trim().length < 3) er.subject = 'Subject is too short.';
    if (form.message.trim().length < 10) er.message = 'Message must be at least 10 characters.';
    return er;
  };

  const submit = async (e: React.FormEvent) => {
    e.preventDefault();
    const now = Date.now();
    if (sending || now - lastSend.current < 2500) return; // no duplicate sends
    lastSend.current = now;
    setStatus(null);
    const er = validate();
    setErrors(er);
    if (Object.keys(er).length) return;

    setSending(true);
    try {
      const res = await sendContact(form);
      if (res.mailed) {
        setStatus({ kind: 'ok', text: 'تم إرسال رسالتك بنجاح! سيتم الرد عليك قريبًا. / Your message was sent successfully.' });
        setForm({ name: '', email: '', subject: '', message: '' });
      } else {
        setStatus({
          kind: 'warn',
          text: 'تم التحقق من رسالتك وحفظها على الخادم بنجاح، لكن خدمة إرسال البريد لم تُعَد بعد (تحتاج RESEND_API_KEY). يمكنك التواصل مباشرة عبر واتساب أو البريد أدناه. / Message validated & stored — mail delivery needs setup.',
        });
        setForm({ name: '', email: '', subject: '', message: '' });
      }
    } catch (err) {
      const e2 = err as Error & { status?: number; fields?: Errors };
      if (e2.status === 429) setStatus({ kind: 'bad', text: 'Too many requests — please wait a moment. / محاولات كثيرة، انتظر قليلًا.' });
      else if (e2.fields) { setErrors(e2.fields); setStatus({ kind: 'bad', text: 'Please fix the highlighted fields.' }); }
      else setStatus({ kind: 'bad', text: 'تعذّر الإرسال الآن، تحقق من الاتصال وحاول مجددًا. / Sending failed — check connection and retry.' });
    } finally {
      setSending(false);
    }
  };

  return (
    <section className="section" id="contact">
      <div className="section-head reveal">
        <div className="kicker">Get In Touch</div>
        <h2 className="title">CONTACT</h2>
        <div className="title-line" />
      </div>
      <div className="contact-grid">
        <div className="contact-info glass edge-light reveal" data-pulse>
          <h3>Let's build something great</h3>
          <p dir="rtl">
            عندك فكرة مشروع أو سؤال؟ ابعتلي رسالة وهرد عليك في أقرب وقت. كل الرسائل بتوصل للخادم مباشرة ويتم
            التحقق منها قبل الحفظ.
          </p>
          <div className="contact-lines">
            <a href={`mailto:${EMAIL}`}>
              <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8"><rect x="3" y="5" width="18" height="14" rx="3" /><path d="m4 7 8 6 8-6" /></svg>
              {EMAIL}
            </a>
            <a href={WHATSAPP} target="_blank" rel="noopener noreferrer">
              <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8"><path d="M12 3a9 9 0 0 0-7.8 13.5L3 21l4.6-1.2A9 9 0 1 0 12 3Z" /></svg>
              +20 110 126 8087
            </a>
            <div>
              <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8"><circle cx="12" cy="12" r="9" /><path d="M12 7v5l3 3" /></svg>
              Replies within 24–48h
            </div>
          </div>
        </div>

        <form className="contact-form glass edge-light reveal" data-reveal-delay="120" data-pulse onSubmit={submit} noValidate>
          <div className="form-row">
            <div className="field">
              <label htmlFor="cf-name">Full Name</label>
              <input id="cf-name" value={form.name} onChange={set('name')} placeholder="Your name" autoComplete="name" />
              <span className="err">{errors.name}</span>
            </div>
            <div className="field">
              <label htmlFor="cf-email">Email</label>
              <input id="cf-email" type="email" value={form.email} onChange={set('email')} placeholder="you@example.com" autoComplete="email" />
              <span className="err">{errors.email}</span>
            </div>
          </div>
          <div className="field">
            <label htmlFor="cf-subject">Subject</label>
            <input id="cf-subject" value={form.subject} onChange={set('subject')} placeholder="Project inquiry…" />
            <span className="err">{errors.subject}</span>
          </div>
          <div className="field">
            <label htmlFor="cf-message">Message</label>
            <textarea id="cf-message" value={form.message} onChange={set('message')} placeholder="Tell me about your idea…" />
            <span className="err">{errors.message}</span>
          </div>
          {status && <div className={`form-msg ${status.kind}`} role="status">{status.text}</div>}
          <button className="btn btn-primary edge-light" data-pulse type="submit" disabled={sending}>
            {sending ? <span className="spinner" /> : null}
            {sending ? 'Sending…' : 'Send Message'}
          </button>
        </form>
      </div>
    </section>
  );
}
