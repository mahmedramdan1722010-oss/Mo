export interface Project {
  id: string;
  index: number;
  title: string;
  tagline: string;
  concept: boolean; // true = concept only, NOT a delivered/real client work
  description: string;
  features: string[];
  tech: string[]; // only confirmed technologies
  link?: string;  // only real, provided links
  accent: [string, string];
}

export const PROJECTS: Project[] = [
  {
    id: 'digital-world',
    index: 1,
    title: 'The Digital World',
    tagline: 'Digital brand space',
    concept: false,
    description:
      'مشروع رقمي شخصي بواجهة عصرية يجمع محتوى وأفكارًا رقمية في تجربة تصفح حديثة. تم تنفيذه فعليًا كتجربة ويب حقيقية.',
    features: [
      'واجهة داكنة فاخرة بإضاءة حمراء متحركة',
      'تصفح سلس ومتجاوب مع الهاتف والكمبيوتر',
      'بنية محتوى منظمة قابلة للتوسعة',
    ],
    tech: ['HTML', 'CSS', 'JavaScript'],
    accent: ['#FF4D5A', '#7a0f18'],
  },
  {
    id: 'mo-baccalaureate',
    index: 2,
    title: 'MO Baccalaureate',
    tagline: 'Educational platform',
    concept: false,
    description:
      'منصة تعليمية موجهة لطلاب الثانوية العامة لتنظيم المذاكرة والمحتوى الدراسي في واجهة بسيطة وواضحة. تم تنفيذها فعليًا.',
    features: [
      'تنظيم المواد والمحتوى الدراسي',
      'واجهة سهلة الاستخدام للطلاب',
      'تصميم متجاوب لجميع الشاشات',
    ],
    tech: ['HTML', 'CSS', 'JavaScript'],
    accent: ['#FF737D', '#5c1020'],
  },
  {
    id: 'hamo',
    index: 3,
    title: '★ HAMO ★',
    tagline: 'Personal brand experience',
    concept: false,
    description:
      'تجربة ويب تحمل الهوية الشخصية بأسلوب بصري جريء، تم تنفيذها فعليًا كمشروع شخصي.',
    features: ['هوية بصرية مميزة', 'تفاعلات حركية ناعمة', 'تصميم متجاوب'],
    tech: ['HTML', 'CSS', 'JavaScript'],
    accent: ['#FF2638', '#400a10'],
  },
  {
    id: 'hamo-ai',
    index: 4,
    title: 'HAMO AI',
    tagline: 'AI assistant bot',
    concept: false,
    description:
      'مساعد ذكي متصل بتليجرام يجيب عن الأسئلة ويتفاعل مع المستخدمين. النسخة المعروضة داخل هذا الموقع (HAMO AI Robot) مبنية على نفس الفكرة وموصولة بنابض معرفي وخادم خلفي آمن.',
    features: [
      'محادثة فورية بالعربية والإنجليزية',
      '-bot متصل فعليًا عبر Telegram',
      'بنية API آمنة بدون كشف المفاتيح في المتصفح',
    ],
    tech: ['Node.js', 'Telegram Bot API', 'REST API'],
    link: 'https://t.me/TheDigitalWorld_HAMO_Bot',
    accent: ['#FF4D5A', '#2b070b'],
  },
  {
    id: 'ai-dashboard',
    index: 5,
    title: 'AI Dashboard Concept',
    tagline: 'Data visualization concept',
    concept: true,
    description:
      'تصوير مفاهيمي للوحة تحكم ذكية تعرض البيانات بأسلوب زجاجي مستقبلية مع مؤشرات حية. هذا العمل فكرة تصميمية وليس منتجًا منفذًا لعميل.',
    features: ['بطاقات زجاجية شفافة', 'مؤشرات بيانات متحركة', 'ثيم داكن بإضاءة حمراء'],
    tech: ['UI Concept', 'Design Systems'],
    accent: ['#FF737D', '#33101c'],
  },
  {
    id: '3d-interactive',
    index: 6,
    title: '3D Interactive Experience',
    tagline: 'WebGL particle experience',
    concept: true,
    description:
      'تجربة مفاهيمية لاستعراض مجسمات نقطية تفاعلية داخل المتصفح باستخدام WebGL وGLSL، نفس التقنية المعروضة في المجسم ثلاثي الأبعاد بهذا الموقع.',
    features: ['نظام نقاط GPU', 'تفاعل مباشر مع المؤشر واللمس', 'مستويات جودة تلقائية'],
    tech: ['Three.js', 'WebGL2', 'GLSL'],
    accent: ['#FF2638', '#1c060a'],
  },
  {
    id: 'creative-web-design',
    index: 7,
    title: 'Creative Web Design',
    tagline: 'Visual design exploration',
    concept: true,
    description:
      'سلسلة تصاميم مفاهيمية لواجهات مواقع إبداعية توازن بين الفخامة والبساطة، مع حركات سينمائية مدروسة.',
    features: ['تكوينات بصرية جريئة', 'تايبوغرافي معبّر', 'حركات دخول سينمائية'],
    tech: ['UI Design', 'Motion Design'],
    accent: ['#FF4D5A', '#4a0d14'],
  },
  {
    id: 'futuristic-ui',
    index: 8,
    title: 'Futuristic UI Concept',
    tagline: 'Next-gen interface concept',
    concept: true,
    description:
      'مفهوم واجهة مستقبلية تعتمد على الزجاج والضوء والعمق ثلاثي الأبعاد كعناصر أساسية للتفاعل.',
    features: ['Glassmorphism متقدم', 'إضاءة حافّية متحركة', 'عمق بصري متعدد الطبقات'],
    tech: ['UI Concept', 'CSS', 'Glassmorphism'],
    accent: ['#FF737D', '#26060c'],
  },
  {
    id: 'digital-brand',
    index: 9,
    title: 'Digital Brand Experience',
    tagline: 'Brand storytelling concept',
    concept: true,
    description:
      'تجربة مفاهيمية لسرد قصة علامة تجارية رقميًا عبر أقسام متتابعة وحركة تمرير سينمائية.',
    features: ['سرد قصصي بالتمرير', 'هوية لونية موحدة', 'انتقالات مشهدية'],
    tech: ['Brand Design', 'Scroll Animation'],
    accent: ['#FF2638', '#3a0a10'],
  },
  {
    id: 'experimental-motion',
    index: 10,
    title: 'Experimental Motion Design',
    tagline: 'Motion lab',
    concept: true,
    description:
      'معمل تجارب حركية: نبضات ضوئية، موجات جسيمات، وانتقالات غير تقليدية لاختبار حدود الحركة على الويب.',
    features: ['نبضات ضوئية دورية', 'موجات تفاعلية', 'منحنيات حركة مخصصة'],
    tech: ['Motion Design', 'CSS Keyframes', 'Web Animations API'],
    accent: ['#FF4D5A', '#20050a'],
  },
  {
    id: 'interactive-web-app',
    index: 11,
    title: 'Interactive Web Application',
    tagline: 'App-like web concept',
    concept: true,
    description:
      'مفهوم تطبيق ويب تفاعلي بواجهة تشبه التطبيقات الأصلية: حالات تحميل، تغذية راجعة فورية، وتنقل سلس.',
    features: ['حالات تحميل واضحة', 'تغذية راجعة فورية', 'تنقل بدون إعادة تحميل'],
    tech: ['React', 'TypeScript', 'SPA Architecture'],
    accent: ['#FF737D', '#40101a'],
  },
  {
    id: 'creative-portfolio',
    index: 12,
    title: 'Creative Portfolio Concept',
    tagline: 'Portfolio exploration',
    concept: true,
    description:
      'دراسة مفاهيمية لهياكل بورتفوليو إبداعية بديلة عن الشكل التقليدي، ومنها فكرة نفق المشروعات الحلزوني المعروضة هنا.',
    features: ['تنقل غير خطي', 'عرض مشروعات غامر', 'هوية شخصية قوية'],
    tech: ['UX Research', '3D Navigation'],
    accent: ['#FF2638', '#2b070d'],
  },
  {
    id: 'smart-platform',
    index: 13,
    title: 'Smart Digital Platform',
    tagline: 'Platform architecture concept',
    concept: true,
    description:
      'تصور معماري لمنصة رقمية ذكية تجمع المحتوى والأدوات والخدمات في نقطة دخول واحدة واضحة.',
    features: ['بنية وحدات قابلة للتوسع', 'لوحة تحكم موحدة', 'تكاملات API'],
    tech: ['System Design', 'Node.js', 'REST API'],
    accent: ['#FF4D5A', '#331016'],
  },
  {
    id: 'immersive-3d',
    index: 14,
    title: 'Immersive 3D Experience',
    tagline: 'Full immersion concept',
    concept: true,
    description:
      'مفهوم تجربة غامرة كاملة: عالم نقطی ثلاثي الأبعاد يستجيب للحركة واللمس والصوت، كخطوة تالية لتقنية المجسم النقطي الحالية.',
    features: ['عوالم نقطية ضخمة', 'استجابة صوتية', 'كاميرا سينمائية'],
    tech: ['Three.js', 'WebGL2', 'Web Audio API'],
    accent: ['#FF737D', '#1a0409'],
  },
];
