export type HamoState = 'idle' | 'listening' | 'thinking' | 'speaking' | 'error' | 'offline';

export interface HamoMessage {
  id: number;
  role: 'user' | 'bot' | 'sys';
  text: string;
}

export const WELCOME =
  'أهلًا بيك! أنا هامو AI، المساعد الذكي الخاص ببورتفوليو محمد رمضان. اسألني عن مشروعاته أو مهاراته أو طريقة التواصل معاه.';
