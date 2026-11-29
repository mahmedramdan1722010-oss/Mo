export interface ChatReply {
  reply: string;
  mode: 'live' | 'knowledge';
  error?: string;
}

export interface HealthState {
  ok: boolean;
  ai: { configured: boolean; mode: 'live' | 'knowledge'; model?: string };
  mail: { configured: boolean };
}

export async function fetchHealth(): Promise<HealthState> {
  const res = await fetch('/api/health');
  if (!res.ok) throw new Error('health failed');
  return (await res.json()) as HealthState;
}

export async function sendChat(
  message: string,
  history: { role: 'user' | 'assistant'; content: string }[],
  lang: 'ar' | 'en'
): Promise<ChatReply> {
  const res = await fetch('/api/chat', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ message, history: history.slice(-6), lang }),
  });
  const data = await res.json().catch(() => null);
  if (!res.ok) {
    const err = new Error(data?.error || `request failed (${res.status})`) as Error & { status?: number };
    err.status = res.status;
    throw err;
  }
  return data as ChatReply;
}

export interface ContactPayload {
  name: string;
  email: string;
  subject: string;
  message: string;
}

export interface ContactResult {
  ok: true;
  stored: boolean;
  mailed: boolean;
  note?: string;
}

export async function sendContact(payload: ContactPayload): Promise<ContactResult> {
  const res = await fetch('/api/contact', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(payload),
  });
  const data = await res.json().catch(() => null);
  if (!res.ok) {
    const err = new Error(data?.error || `request failed (${res.status})`) as Error & { status?: number; fields?: Record<string, string> };
    err.status = res.status;
    err.fields = data?.fields;
    throw err;
  }
  return data as ContactResult;
}
