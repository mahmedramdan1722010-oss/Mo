extends Node
## Lightweight runtime localization. No network or imported translation files needed.

const LANGUAGES := ["en", "ar"]
const RTL_LANGUAGES := ["ar"]

const TEXT := {
	"en": {
		"tagline": "DRIVE YOUR LEGEND.",
		"play": "PLAY", "world_map": "WORLD MAP", "garage": "GARAGE", "cars": "CARS",
		"career": "CAREER", "championships": "CHAMPIONSHIPS", "time_trial": "TIME TRIAL",
		"settings": "SETTINGS", "profile": "PROFILE", "exit": "EXIT",
		"race_setup": "RACE SETUP", "track": "TRACK", "difficulty": "DIFFICULTY",
		"opponents": "OPPONENTS", "laps": "LAPS", "weather": "WEATHER", "start_race": "START RACE",
		"back": "BACK", "resume": "RESUME", "restart": "RESTART", "quit_to_menu": "QUIT TO MENU",
		"paused": "PAUSED", "results": "RACE RESULTS", "position": "POSITION", "time": "TIME",
		"best_lap": "BEST LAP", "reward": "REWARD", "continue": "CONTINUE", "watch_replay": "WATCH REPLAY",
		"speed": "KM/H", "gear": "GEAR", "lap": "LAP", "wrong_way": "WRONG WAY",
		"drift": "DRIFT", "finished": "FINISHED", "winner": "WINNER", "race_again": "RACE AGAIN",
		"buy": "BUY", "owned": "OWNED", "select": "SELECT", "selected": "SELECTED", "upgrade": "UPGRADE",
		"max_level": "MAX LEVEL", "paint": "PAINT", "wheels": "WHEELS", "performance": "PERFORMANCE",
		"engine": "ENGINE", "turbo": "TURBO", "brakes": "BRAKES", "tires": "TIRES",
		"suspension": "SUSPENSION", "transmission": "TRANSMISSION", "aerodynamics": "AERODYNAMICS",
		"graphics": "GRAPHICS", "audio": "AUDIO", "controls": "CONTROLS", "gameplay": "GAMEPLAY",
		"language": "LANGUAGE", "quality": "QUALITY", "low": "LOW", "medium": "MEDIUM", "high": "HIGH",
		"ultra": "ULTRA", "master": "MASTER", "music": "MUSIC", "sfx": "SFX", "engine_volume": "ENGINE",
		"touch_controls": "TOUCH CONTROLS", "steering_sensitivity": "STEERING SENSITIVITY",
		"speed_unit": "SPEED UNIT", "assists": "DRIVING ASSISTS", "vibration": "VIBRATION",
		"frame_limit": "FRAME LIMIT", "apply": "APPLY", "reset_save": "RESET SAVE",
		"profile_name": "DRIVER NAME", "level": "LEVEL", "coins": "HAMO COINS", "xp": "XP",
		"achievements": "ACHIEVEMENTS", "daily_challenge": "DAILY CHALLENGE",
		"career_progress": "CAREER PROGRESS", "locked": "LOCKED", "unlock_level": "UNLOCK LEVEL",
		"free_roam": "FREE ROAM", "zone": "ZONE", "city": "DOWNTOWN", "highway": "COASTAL HIGHWAY",
		"mountain": "MOUNTAIN PASS", "day": "DAY", "night": "NIGHT", "sunset": "SUNSET", "rain": "RAIN",
		"clear": "CLEAR", "easy": "EASY", "normal": "NORMAL", "hard": "HARD", "pro": "PRO",
		"circuit": "CIRCUIT", "sprint": "SPRINT", "elimination": "ELIMINATION", "championship": "CHAMPIONSHIP",
		"next_checkpoint": "CHECKPOINT", "overtake": "OVERTAKE", "photo_mode": "REPLAY",
		"no_replay": "NO REPLAY AVAILABLE", "loading": "LOADING", "skip": "SKIP",
		"offline": "100% OFFLINE", "original_cars": "ORIGINAL CARS • NO PAID ASSETS",
		"reset_confirm": "Press RESET SAVE again to confirm.",
		"save_reset": "Save data was reset.", "save_recovered": "A backup save was recovered.",
		"not_enough_coins": "NOT ENOUGH HAMO COINS", "purchase_complete": "PURCHASE COMPLETE",
		"upgrade_complete": "UPGRADE INSTALLED", "event_complete": "EVENT COMPLETE",
	},
	"ar": {
		"tagline": "قُد أسطورتك",
		"play": "العب", "world_map": "خريطة العالم", "garage": "المرآب", "cars": "السيارات",
		"career": "المسيرة", "championships": "البطولات", "time_trial": "تجربة الزمن",
		"settings": "الإعدادات", "profile": "الملف الشخصي", "exit": "خروج",
		"race_setup": "إعداد السباق", "track": "الحلبة", "difficulty": "الصعوبة",
		"opponents": "المنافسون", "laps": "اللفات", "weather": "الطقس", "start_race": "ابدأ السباق",
		"back": "رجوع", "resume": "متابعة", "restart": "إعادة", "quit_to_menu": "القائمة الرئيسية",
		"paused": "إيقاف مؤقت", "results": "نتائج السباق", "position": "المركز", "time": "الوقت",
		"best_lap": "أفضل لفة", "reward": "المكافأة", "continue": "متابعة", "watch_replay": "مشاهدة الإعادة",
		"speed": "كم/س", "gear": "الغيار", "lap": "لفة", "wrong_way": "اتجاه خاطئ",
		"drift": "انجراف", "finished": "النهاية", "winner": "الفائز", "race_again": "سباق آخر",
		"buy": "شراء", "owned": "مملوكة", "select": "اختيار", "selected": "مختارة", "upgrade": "تطوير",
		"max_level": "أقصى تطوير", "paint": "الطلاء", "wheels": "الجنوط", "performance": "الأداء",
		"engine": "المحرك", "turbo": "التيربو", "brakes": "الفرامل", "tires": "الإطارات",
		"suspension": "التعليق", "transmission": "ناقل الحركة", "aerodynamics": "الديناميكا الهوائية",
		"graphics": "الرسوميات", "audio": "الصوت", "controls": "التحكم", "gameplay": "اللعب",
		"language": "اللغة", "quality": "الجودة", "low": "منخفضة", "medium": "متوسطة", "high": "عالية",
		"ultra": "فائقة", "master": "عام", "music": "الموسيقى", "sfx": "المؤثرات", "engine_volume": "المحرك",
		"touch_controls": "أزرار اللمس", "steering_sensitivity": "حساسية التوجيه",
		"speed_unit": "وحدة السرعة", "assists": "مساعدات القيادة", "vibration": "الاهتزاز",
		"frame_limit": "حد الإطارات", "apply": "تطبيق", "reset_save": "مسح الحفظ",
		"profile_name": "اسم السائق", "level": "المستوى", "coins": "عملات هامو", "xp": "الخبرة",
		"achievements": "الإنجازات", "daily_challenge": "التحدي اليومي",
		"career_progress": "تقدم المسيرة", "locked": "مقفل", "unlock_level": "يفتح عند المستوى",
		"free_roam": "قيادة حرة", "zone": "المنطقة", "city": "وسط المدينة", "highway": "الطريق الساحلي",
		"mountain": "الممر الجبلي", "day": "نهار", "night": "ليل", "sunset": "غروب", "rain": "مطر",
		"clear": "صافٍ", "easy": "سهل", "normal": "عادي", "hard": "صعب", "pro": "محترف",
		"circuit": "حلبة", "sprint": "سرعة", "elimination": "إقصاء", "championship": "بطولة",
		"next_checkpoint": "نقطة التحقق", "overtake": "تجاوز", "photo_mode": "الإعادة",
		"no_replay": "لا توجد إعادة متاحة", "loading": "جارٍ التحميل", "skip": "تخطي",
		"offline": "يعمل دون إنترنت", "original_cars": "سيارات أصلية • بدون أصول مدفوعة",
		"reset_confirm": "اضغط مسح الحفظ مرة أخرى للتأكيد.",
		"save_reset": "تمت إعادة تعيين بيانات الحفظ.", "save_recovered": "تم استعادة نسخة الحفظ الاحتياطية.",
		"not_enough_coins": "عملات هامو غير كافية", "purchase_complete": "تم الشراء",
		"upgrade_complete": "تم تركيب التطوير", "event_complete": "اكتمل الحدث",
	},
}

var language := "en"

func set_language(code: String) -> void:
	if code in LANGUAGES:
		language = code
		TranslationServer.set_locale(code)

func t(key: String) -> String:
	var table: Dictionary = TEXT.get(language, TEXT["en"])
	if table.has(key):
		return table[key]
	return TEXT["en"].get(key, key.to_upper())

func is_rtl() -> bool:
	return language in RTL_LANGUAGES

func apply_to_control(control: Control) -> void:
	control.layout_direction = Control.LAYOUT_DIRECTION_RTL if is_rtl() else Control.LAYOUT_DIRECTION_LTR