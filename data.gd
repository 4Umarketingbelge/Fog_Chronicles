# Игровые данные: стихии, монстры, заклинания, предметы.
extends RefCounted

# id: [название, прилагательное, цвет]
const ELEM := {
	"fire": ["Огонь", "Огненный", "#e8622c"],
	"water": ["Вода", "Водяной", "#3d8fe0"],
	"nature": ["Природа", "Лесной", "#5cb848"],
	"storm": ["Гроза", "Грозовой", "#e8c43a"],
	"stone": ["Камень", "Каменный", "#9a8a72"],
	"dark": ["Тьма", "Тёмный", "#7a4ab0"],
	"light": ["Свет", "Светлый", "#f4e8a0"],
	"none": ["—", "", "#c0c0c0"],
}
const STRONG := {"fire": ["nature"], "water": ["fire", "stone"], "nature": ["water", "stone"],
	"storm": ["water"], "stone": ["storm", "fire"], "light": ["dark"], "dark": [], "none": []}

const SPECIES := {
	"slime": {"name": "Багник", "art": "bagnik", "lore": "Багник — дух трясины. Сидит в болотном окне и утягивает в топь неосторожных.", "hp": 14, "str": 4, "agi": 3, "def": 1, "xp": 5, "gold": 3, "elems": ["water", "nature", "fire"], "skill": "spit", "mat": "gel", "soft": true},
	"shroom": {"name": "Аука", "art": "auka", "lore": "Аука — лесной пересмешник. Откликается «ау!» и заводит путников в самую чащу.", "hp": 17, "str": 5, "agi": 2, "def": 2, "xp": 6, "gold": 4, "elems": ["nature", "dark", "fire"], "skill": "spores", "mat": "cap", "soft": true},
	"flower": {"name": "Полевик", "art": "polevik", "lore": "Полевик — хозяин полей. В полдень бродит по межам и путает пахарям дорогу.", "hp": 19, "str": 5, "agi": 4, "def": 2, "xp": 7, "gold": 4, "elems": ["nature", "fire", "storm"], "skill": "pollen", "mat": "petal", "soft": true},
	"beetle": {"name": "Кадук", "art": "kaduk", "lore": "Кадук — злой дух хвори. Забирается в щели и насылает падучую.", "hp": 20, "str": 6, "agi": 3, "def": 5, "xp": 8, "gold": 5, "elems": ["stone", "storm", "nature"], "skill": "shell", "mat": "chitin"},
	"owl": {"name": "Пущевик", "art": "puschevik", "lore": "Пущевик — старший хозяин пущи: то ростом с траву, то выше самого высокого дуба.", "hp": 19, "str": 6, "agi": 7, "def": 3, "xp": 8, "gold": 5, "elems": ["storm", "dark", "nature"], "skill": "hypno", "mat": "plume"},
	"fox": {"name": "Лешук", "art": "leshuk", "lore": "Лешук — проказник из свиты Лешего. Уводит скотину и путает следы.", "hp": 20, "str": 7, "agi": 9, "def": 2, "xp": 9, "gold": 6, "elems": ["fire", "dark", "storm"], "skill": "double", "mat": "fur", "soft": true},
	"bat": {"name": "Упырь", "art": "upyr", "lore": "Упырь — ночной кровопийца из старых могил. Боится осины и петушиного крика.", "hp": 16, "str": 6, "agi": 10, "def": 1, "xp": 8, "gold": 5, "elems": ["dark", "storm"], "skill": "drain", "mat": "wing", "soft": true},
	"wisp": {"name": "Блуд", "art": "blud", "lore": "Блуд — дух, что сбивает с пути. Встретишь его — будешь кружить до рассвета.", "hp": 15, "str": 5, "agi": 8, "def": 2, "xp": 9, "gold": 7, "elems": ["fire", "water", "storm", "dark"], "skill": "cast", "mat": "ember"},
	"snake": {"name": "Цмочёнок", "art": "cmochonok", "lore": "Цмочёнок — детёныш Цмока, великого змея. Говорят, растёт, питаясь кладами.", "hp": 22, "str": 7, "agi": 6, "def": 3, "xp": 10, "gold": 6, "elems": ["nature", "water", "dark"], "skill": "venom", "mat": "scale"},
	"golem": {"name": "Волат", "art": "volat", "lore": "Волаты — древние великаны. От их забав по Беларуси остались огромные валуны.", "hp": 32, "str": 9, "agi": 1, "def": 7, "xp": 13, "gold": 9, "elems": ["stone", "fire"], "skill": "smash", "mat": "stone"},
	"cslime": {"name": "Кладник", "art": "kladnik", "lore": "Кладник — сторож подземных кладов. Отдаёт сокровища лишь тому, кто знает слово.", "hp": 24, "str": 7, "agi": 4, "def": 6, "xp": 11, "gold": 7, "elems": ["stone", "water"], "skill": "shell", "mat": "crystal"},
	"gargoyle": {"name": "Чёрт", "art": "chort", "lore": "Черти водятся в старых мельницах и замках и любят заключать хитрые сделки.", "hp": 28, "str": 9, "agi": 6, "def": 5, "xp": 13, "gold": 8, "elems": ["stone", "dark"], "skill": "smash", "mat": "stone"},
	"imp": {"name": "Анчутка", "art": "anchutka", "lore": "Анчутка — беспятый бесёнок: мелкий, шустрый и до смерти любит пакостить.", "hp": 22, "str": 8, "agi": 11, "def": 3, "xp": 13, "gold": 9, "elems": ["fire", "dark", "storm"], "skill": "double", "mat": "hornmat", "soft": true},
	"cgolem": {"name": "Кристальный волат", "art": "cvolat", "lore": "Последний волат, окаменевший в недрах копей. Кристаллы проросли сквозь его кожу.", "hp": 240, "str": 13, "agi": 3, "def": 9, "xp": 160, "gold": 120, "elems": ["stone"], "skill": "smash", "mini": true, "color": "#7ad0f0"},
	"sguard": {"name": "Перунов страж", "art": "perun", "lore": "Слуга громовержца Перуна. Его крылья высекают молнии над Гольшанским замком.", "hp": 280, "str": 14, "agi": 10, "def": 7, "xp": 220, "gold": 150, "elems": ["storm"], "skill": "cast", "mini": true, "color": "#f0d040"},
	"ashwolf": {"name": "Волколак", "art": "volkolak", "lore": "Волколак — человек, обращённый колдуном в волка. Тоскует и воет на пепелищах.", "hp": 24, "str": 8, "agi": 9, "def": 3, "xp": 10, "gold": 7, "elems": ["fire", "dark"], "skill": "double", "mat": "ash", "soft": true, "color": "#8a5a4a"},
	"cinder": {"name": "Жиж", "art": "zhizh", "lore": "Жиж — дух огня. Где пройдёт, там пожар; хозяйки задабривают его угольком.", "hp": 18, "str": 7, "agi": 8, "def": 2, "xp": 10, "gold": 8, "elems": ["fire"], "skill": "cast", "mat": "ash", "color": "#ff6a30"},
	"emberbeetle": {"name": "Хапун", "art": "hapun", "lore": "Хапун хватает и уносит всё, что плохо лежит. Панцирь твёрд, как печной камень.", "hp": 26, "str": 8, "agi": 3, "def": 7, "xp": 11, "gold": 7, "elems": ["fire", "stone"], "skill": "shell", "mat": "ash", "color": "#c04a2a"},
	"ashslime": {"name": "Шатан", "art": "shatan", "lore": "Шатаны — болотные бесы. Живут в трясине и шатают кочки под ногами.", "hp": 22, "str": 7, "agi": 3, "def": 3, "xp": 9, "gold": 6, "elems": ["fire", "dark"], "skill": "spit", "mat": "gel", "soft": true, "color": "#6a6060"},
	"ashgolem": {"name": "Асилок", "art": "asilok", "lore": "Асилки — великаны-богатыри былых времён. Пепел обратил их души во тьму.", "hp": 38, "str": 10, "agi": 1, "def": 9, "xp": 14, "gold": 10, "elems": ["stone", "fire"], "skill": "smash", "mat": "stone", "color": "#3a3040"},
	"magmasnake": {"name": "Летун", "art": "letun", "lore": "Летун — огненный змей. Ночью влетает в печную трубу и сыплет искрами.", "hp": 26, "str": 9, "agi": 6, "def": 4, "xp": 12, "gold": 8, "elems": ["fire"], "skill": "venom", "mat": "scale", "color": "#e04020"},
	"frostowl": {"name": "Подвей", "art": "podvei", "lore": "Подвей — дух вихря. Крутит метель на перекрёстках и срывает шапки с прохожих.", "hp": 24, "str": 8, "agi": 8, "def": 4, "xp": 12, "gold": 8, "elems": ["water", "storm"], "skill": "hypno", "mat": "frost", "color": "#d8e8f8"},
	"iceslime": {"name": "Лойма", "art": "loima", "lore": "Лойма — речная дева. Зимой спит подо льдом, и лёд звенит её голосом.", "g": "f", "hp": 28, "str": 8, "agi": 4, "def": 7, "xp": 12, "gold": 8, "elems": ["water"], "skill": "shell", "mat": "frost", "color": "#9ad8f0"},
	"yeti": {"name": "Зюзя", "art": "ziuzia", "lore": "Зюзя — дед зимы. Бродит босым, стучит посохом — и трещит мороз.", "hp": 42, "str": 11, "agi": 3, "def": 7, "xp": 15, "gold": 11, "elems": ["water", "stone"], "skill": "smash", "mat": "fur", "color": "#f0f4f8"},
	"frostfox": {"name": "Хохлик", "art": "hohlik", "lore": "Хохлик — косматый водяной чертёнок. Зимой прячется в полыньях.", "hp": 24, "str": 9, "agi": 11, "def": 3, "xp": 13, "gold": 9, "elems": ["water", "storm"], "skill": "double", "mat": "fur", "soft": true, "color": "#e0f0ff"},
	"starimp": {"name": "Злыдень", "art": "zlyden", "lore": "Злыдни — крошечные духи нужды. Поселятся за печью — и пропадёт весь достаток.", "hp": 26, "str": 10, "agi": 12, "def": 4, "xp": 14, "gold": 10, "elems": ["light", "dark"], "skill": "double", "mat": "starshard", "soft": true, "color": "#f0e070"},
	"wraith": {"name": "Начница", "art": "nachnica", "lore": "Начница — ночная дева, что не даёт спать детям. Её гонят полынью и железом.", "g": "f", "hp": 24, "str": 10, "agi": 12, "def": 3, "xp": 14, "gold": 10, "elems": ["dark"], "skill": "drain", "mat": "starshard", "soft": true, "color": "#5a4a8a"},
	"starguard": {"name": "Ведьмак", "art": "vedmak", "lore": "Ведьмак — колдун, продавший душу. В Руинах Крево он сторожит падающие звёзды.", "hp": 34, "str": 11, "agi": 7, "def": 8, "xp": 16, "gold": 12, "elems": ["light", "stone"], "skill": "smash", "mat": "starshard", "color": "#c0b0f0"},
	"voidwisp": {"name": "Морок", "art": "morok", "lore": "Морок — тень сна и наваждения. Кто долго в него глядит, теряет дорогу домой.", "hp": 22, "str": 10, "agi": 10, "def": 3, "xp": 14, "gold": 10, "elems": ["dark", "storm"], "skill": "cast", "mat": "ember", "color": "#3a1a6a"},
	"ashlord": {"name": "Цмок", "art": "cmok", "lore": "Цмок — великий змей Беларуси, хранитель пущ и вод. Пепел разбудил его ярость.", "hp": 5200, "str": 70, "agi": 22, "def": 40, "xp": 0, "gold": 0, "elems": ["fire"], "skill": "boss", "color": "#e05020"},
	"boss": {"name": "Мара", "art": "mara", "lore": "Мара — дух тьмы, морока и тумана. Её дыхание гасит солнце над пущей.", "g": "f", "hp": 680, "str": 25, "agi": 8, "def": 11, "xp": 0, "gold": 0, "elems": ["dark"], "skill": "boss"},
}
const ZONES := {
	"route": {"pool": ["slime", "shroom", "flower", "beetle", "owl"], "lv": [1, 3]},
	"forest": {"pool": ["fox", "bat", "wisp", "snake", "golem", "owl", "shroom"], "lv": [4, 7]},
	"cave": {"pool": ["bat", "cslime", "golem", "snake", "gargoyle"], "lv": [7, 10]},
	"tower": {"pool": ["owl", "wisp", "imp", "gargoyle", "fox"], "lv": [10, 13]},
	"ash1": {"pool": ["ashwolf", "cinder", "emberbeetle", "ashslime"], "lv": [14, 20]},
	"ash2": {"pool": ["ashwolf", "cinder", "ashgolem", "magmasnake", "emberbeetle"], "lv": [20, 28]},
	"snow": {"pool": ["frostowl", "iceslime", "yeti", "frostfox"], "lv": [28, 35]},
	"ruins": {"pool": ["starimp", "wraith", "starguard", "voidwisp"], "lv": [35, 45]},
}

const SCHOOLS := {
	"fire": {"name": "Агонь", "el": "fire", "desc": "Огонь Жижа: жжёт и поджигает врагов."},
	"water": {"name": "Вода и лёд", "el": "water", "desc": "Сила рек и Зюзи: сковывает холодом."},
	"storm": {"name": "Гроза Перуна", "el": "storm", "desc": "Молнии и гром: быстрые, оглушающие удары."},
	"stone": {"name": "Земля", "el": "stone", "desc": "Камень волатов: ломает защиту врага."},
	"nature": {"name": "Зелле", "el": "nature", "desc": "Травы и пуща: яды и шипы."},
	"dark": {"name": "Навь", "el": "dark", "desc": "Тьма и порча: проклятия и кража жизни."},
	"light": {"name": "Явь", "el": "light", "desc": "Свет Ярилы: слепит и оглушает нечисть."},
	"heal": {"name": "Знахарство", "el": "light", "desc": "Лечение, обереги и сила рода. Почти без атак."},
}
const SCHOOL_ORDER := ["fire", "water", "storm", "stone", "nature", "dark", "light", "heal"]
const SPELLS := {
	"spark": {"name": "Искра", "mp": 3, "el": "fire", "kind": "dmg", "pow": 8, "int": 0, "sp": 0, "desc": "Огненный удар. Силён против Природы.", "school": "fire", "basic": true},
	"water_0": {"name": "Капля", "mp": 3, "el": "water", "kind": "dmg", "int": 0, "sp": 1, "school": "water", "pow": 8, "desc": "Вода: урон стихией."},
	"storm_0": {"name": "Разряд", "mp": 3, "el": "storm", "kind": "dmg", "int": 0, "sp": 1, "school": "storm", "pow": 8, "desc": "Гроза: урон стихией."},
	"stone_0": {"name": "Камешек", "mp": 3, "el": "stone", "kind": "dmg", "int": 0, "sp": 1, "school": "stone", "pow": 8, "desc": "Камень: урон стихией."},
	"nature_0": {"name": "Шип", "mp": 3, "el": "nature", "kind": "dmg", "int": 0, "sp": 1, "school": "nature", "pow": 8, "desc": "Природа: урон стихией."},
	"dark_0": {"name": "Тень", "mp": 3, "el": "dark", "kind": "dmg", "int": 0, "sp": 1, "school": "dark", "pow": 8, "desc": "Тьма: урон стихией."},
	"light_0": {"name": "Луч", "mp": 3, "el": "light", "kind": "dmg", "int": 0, "sp": 1, "school": "light", "pow": 8, "desc": "Свет: урон стихией."},
	"fire_1": {"name": "Головня", "mp": 4, "el": "fire", "kind": "dmg", "int": 2, "sp": 1, "school": "fire", "pow": 12, "burn": true, "desc": "Огонь: урон, поджигает."},
	"water_1": {"name": "Ледяная игла", "mp": 4, "el": "water", "kind": "dmg", "int": 2, "sp": 1, "school": "water", "pow": 12, "stun": 0.3, "desc": "Вода: урон, может оглушить."},
	"storm_1": {"name": "Громовой щелчок", "mp": 4, "el": "storm", "kind": "dmg", "int": 2, "sp": 1, "school": "storm", "pow": 12, "stun": 0.45, "desc": "Гроза: урон, может оглушить."},
	"stone_1": {"name": "Песок в глаза", "mp": 4, "el": "stone", "kind": "dmg", "int": 2, "sp": 1, "school": "stone", "pow": 12, "hex": true, "desc": "Камень: урон, ослабляет защиту врага."},
	"dark_1": {"name": "Сглаз", "mp": 4, "el": "dark", "kind": "dmg", "int": 2, "sp": 1, "school": "dark", "pow": 12, "hex": true, "desc": "Тьма: урон, ослабляет защиту врага."},
	"heal_1": {"name": "Полынная горечь", "kind": "cure", "pow": 12, "int": 2, "mp": 3, "desc": "Выводит яд и лечит немного.", "el": "light", "school": "heal", "sp": 1},
	"heal": {"name": "Лечение", "mp": 4, "el": "light", "kind": "heal", "pow": 22, "int": 3, "sp": 1, "desc": "Восстанавливает HP. Можно и вне боя.", "school": "heal", "basic": true},
	"fire_2": {"name": "Жаркий уголь", "mp": 5, "el": "fire", "kind": "dmg", "int": 4, "sp": 1, "school": "fire", "pow": 20, "desc": "Огонь: урон стихией."},
	"wave": {"name": "Волна", "mp": 4, "el": "water", "kind": "dmg", "pow": 10, "int": 4, "sp": 1, "desc": "Водяной удар. Силён против Огня и Камня.", "school": "water"},
	"storm_2": {"name": "Грозовой ветер", "mp": 5, "el": "storm", "kind": "dmg", "int": 4, "sp": 1, "school": "storm", "pow": 20, "desc": "Гроза: урон стихией."},
	"stone_2": {"name": "Булыжник", "mp": 5, "el": "stone", "kind": "dmg", "int": 4, "sp": 1, "school": "stone", "pow": 20, "desc": "Камень: урон стихией."},
	"vine": {"name": "Лоза", "mp": 4, "el": "nature", "kind": "dmg", "pow": 7, "int": 4, "sp": 1, "poison": true, "desc": "Урон Природой и отравление.", "school": "nature"},
	"nature_2": {"name": "Крапива", "mp": 5, "el": "nature", "kind": "dmg", "int": 4, "sp": 1, "school": "nature", "pow": 20, "desc": "Природа: урон стихией."},
	"dark_2": {"name": "Холод могилы", "mp": 5, "el": "dark", "kind": "dmg", "int": 4, "sp": 1, "school": "dark", "pow": 20, "desc": "Тьма: урон стихией."},
	"light_2": {"name": "Солнечный зайчик", "mp": 5, "el": "light", "kind": "dmg", "int": 4, "sp": 1, "school": "light", "pow": 20, "desc": "Свет: урон стихией."},
	"heal_3": {"name": "Ясный ум", "kind": "mana", "pow": 10, "int": 4, "mp": 0, "desc": "Восстанавливает 10 MP. Тратит 15% здоровья.", "el": "light", "school": "heal", "sp": 1},
	"fire_3": {"name": "Пепельная пелена", "mp": 5, "el": "fire", "kind": "hex", "int": 5, "sp": 1, "school": "fire", "pow": 0, "desc": "Порча: защита врага ×0.5 на 3 хода. Пробивает панцирь."},
	"water_3": {"name": "Туман над рекой", "mp": 5, "el": "water", "kind": "hex", "int": 5, "sp": 1, "school": "water", "pow": 0, "desc": "Порча: защита врага ×0.5 на 3 хода. Пробивает панцирь."},
	"storm_3": {"name": "Духота", "mp": 5, "el": "storm", "kind": "hex", "int": 5, "sp": 1, "school": "storm", "pow": 0, "desc": "Порча: защита врага ×0.5 на 3 хода. Пробивает панцирь."},
	"stone_3": {"name": "Ржавчина", "mp": 5, "el": "stone", "kind": "hex", "int": 5, "sp": 1, "school": "stone", "pow": 0, "desc": "Порча: защита врага ×0.5 на 3 хода. Пробивает панцирь."},
	"nature_3": {"name": "Дурман", "mp": 5, "el": "nature", "kind": "hex", "int": 5, "sp": 1, "school": "nature", "pow": 0, "desc": "Порча: защита врага ×0.5 на 3 хода. Пробивает панцирь."},
	"dark_3": {"name": "Порча", "mp": 5, "el": "dark", "kind": "hex", "int": 5, "sp": 1, "school": "dark", "pow": 0, "desc": "Порча: защита врага ×0.5 на 3 хода. Пробивает панцирь."},
	"flash": {"name": "Вспышка", "mp": 5, "el": "light", "kind": "dmg", "pow": 9, "int": 5, "sp": 1, "stun": 0.5, "desc": "Свет: силён против Тьмы, может оглушить.", "school": "light"},
	"light_3": {"name": "Слепящий свет", "mp": 5, "el": "light", "kind": "hex", "int": 5, "sp": 1, "school": "light", "pow": 0, "desc": "Порча: защита врага ×0.5 на 3 хода. Пробивает панцирь."},
	"shield": {"name": "Щит", "mp": 5, "el": "light", "kind": "shield", "pow": 0, "int": 5, "sp": 1, "desc": "Получаемый урон ×0.5 на 3 хода.", "school": "heal"},
	"fire_4": {"name": "Пара искр", "mp": 7, "el": "fire", "kind": "dmg", "int": 6, "sp": 1, "school": "fire", "pow": 29, "hits": 2, "desc": "Огонь: 2 удара подряд (суммарно сильнее обычного)."},
	"water_4": {"name": "Двойной всплеск", "mp": 7, "el": "water", "kind": "dmg", "int": 6, "sp": 1, "school": "water", "pow": 29, "hits": 2, "desc": "Вода: 2 удара подряд (суммарно сильнее обычного)."},
	"storm_4": {"name": "Двойной разряд", "mp": 7, "el": "storm", "kind": "dmg", "int": 6, "sp": 1, "school": "storm", "pow": 29, "hits": 2, "desc": "Гроза: 2 удара подряд (суммарно сильнее обычного)."},
	"stone_4": {"name": "Пара валунов", "mp": 7, "el": "stone", "kind": "dmg", "int": 6, "sp": 1, "school": "stone", "pow": 29, "hits": 2, "desc": "Камень: 2 удара подряд (суммарно сильнее обычного)."},
	"nature_4": {"name": "Пара шипов", "mp": 7, "el": "nature", "kind": "dmg", "int": 6, "sp": 1, "school": "nature", "pow": 29, "hits": 2, "desc": "Природа: 2 удара подряд (суммарно сильнее обычного)."},
	"dark_4": {"name": "Двойная тень", "mp": 7, "el": "dark", "kind": "dmg", "int": 6, "sp": 1, "school": "dark", "pow": 29, "hits": 2, "desc": "Тьма: 2 удара подряд (суммарно сильнее обычного)."},
	"light_4": {"name": "Двойной луч", "mp": 7, "el": "light", "kind": "dmg", "int": 6, "sp": 1, "school": "light", "pow": 29, "hits": 2, "desc": "Свет: 2 удара подряд (суммарно сильнее обычного)."},
	"heal_4": {"name": "Богатырская сила", "kind": "might", "pow": 30, "turns": 3, "int": 6, "mp": 5, "desc": "Атака и магия +30% на 3 хода.", "el": "light", "school": "heal", "sp": 1},
	"bolt": {"name": "Молния", "mp": 7, "el": "storm", "kind": "dmg", "pow": 20, "int": 7, "sp": 2, "desc": "Мощный удар грозы. Силён против Воды.", "school": "storm"},
	"fire_5": {"name": "Огневица", "mp": 7, "el": "fire", "kind": "dmg", "int": 8, "sp": 1, "school": "fire", "pow": 31, "desc": "Огонь: урон стихией."},
	"water_5": {"name": "Водоворот", "mp": 7, "el": "water", "kind": "dmg", "int": 8, "sp": 1, "school": "water", "pow": 31, "desc": "Вода: урон стихией."},
	"stone_5": {"name": "Каменный кулак", "mp": 7, "el": "stone", "kind": "dmg", "int": 8, "sp": 1, "school": "stone", "pow": 31, "desc": "Камень: урон стихией."},
	"nature_5": {"name": "Корни", "mp": 7, "el": "nature", "kind": "dmg", "int": 8, "sp": 1, "school": "nature", "pow": 31, "desc": "Природа: урон стихией."},
	"dark_5": {"name": "Морок", "mp": 7, "el": "dark", "kind": "dmg", "int": 8, "sp": 1, "school": "dark", "pow": 31, "desc": "Тьма: урон стихией."},
	"light_5": {"name": "Ярило", "mp": 7, "el": "light", "kind": "dmg", "int": 8, "sp": 1, "school": "light", "pow": 31, "desc": "Свет: урон стихией."},
	"heal_5": {"name": "Живая вода", "kind": "heal", "pow": 45, "int": 8, "mp": 7, "desc": "Хорошо восстанавливает здоровье.", "el": "light", "school": "heal", "sp": 1},
	"fire_6": {"name": "Огненная жажда", "mp": 8, "el": "fire", "kind": "dmg", "int": 9, "sp": 1, "school": "fire", "pow": 29, "drain": 0.5, "desc": "Огонь: урон, половина уходит герою в здоровье."},
	"water_6": {"name": "Жажда Лоймы", "mp": 8, "el": "water", "kind": "dmg", "int": 9, "sp": 1, "school": "water", "pow": 29, "drain": 0.5, "desc": "Вода: урон, половина уходит герою в здоровье."},
	"storm_6": {"name": "Громовая жажда", "mp": 8, "el": "storm", "kind": "dmg", "int": 9, "sp": 1, "school": "storm", "pow": 29, "drain": 0.5, "desc": "Гроза: урон, половина уходит герою в здоровье."},
	"stone_6": {"name": "Тяга земли", "mp": 8, "el": "stone", "kind": "dmg", "int": 9, "sp": 1, "school": "stone", "pow": 29, "drain": 0.5, "desc": "Камень: урон, половина уходит герою в здоровье."},
	"nature_6": {"name": "Берёзовый сок", "mp": 8, "el": "nature", "kind": "dmg", "int": 9, "sp": 1, "school": "nature", "pow": 29, "drain": 0.5, "desc": "Природа: урон, половина уходит герою в здоровье."},
	"dark_6": {"name": "Упырья жажда", "mp": 8, "el": "dark", "kind": "dmg", "int": 9, "sp": 1, "school": "dark", "pow": 29, "drain": 0.5, "desc": "Тьма: урон, половина уходит герою в здоровье."},
	"light_6": {"name": "Причастие света", "mp": 8, "el": "light", "kind": "dmg", "int": 9, "sp": 1, "school": "light", "pow": 29, "drain": 0.5, "desc": "Свет: урон, половина уходит герою в здоровье."},
	"heal_6": {"name": "Отвар знахарки", "kind": "cure", "pow": 35, "int": 9, "mp": 6, "desc": "Выводит яд и лечит.", "el": "light", "school": "heal", "sp": 1},
	"inferno": {"name": "Огненный шторм", "mp": 12, "el": "fire", "kind": "dmg", "pow": 36, "int": 10, "sp": 3, "need": "spark", "desc": "Сильнейшая магия огня.", "school": "fire"},
	"water_7": {"name": "Ледяное копьё", "mp": 8, "el": "water", "kind": "dmg", "int": 10, "sp": 2, "school": "water", "pow": 37, "desc": "Вода: урон стихией."},
	"storm_7": {"name": "Шаровая молния", "mp": 8, "el": "storm", "kind": "dmg", "int": 10, "sp": 2, "school": "storm", "pow": 37, "desc": "Гроза: урон стихией."},
	"stone_7": {"name": "Обвал", "mp": 8, "el": "stone", "kind": "dmg", "int": 10, "sp": 2, "school": "stone", "pow": 37, "desc": "Камень: урон стихией."},
	"nature_7": {"name": "Чертополох", "mp": 8, "el": "nature", "kind": "dmg", "int": 10, "sp": 2, "school": "nature", "pow": 37, "desc": "Природа: урон стихией."},
	"dark_7": {"name": "Чёрный ветер", "mp": 8, "el": "dark", "kind": "dmg", "int": 10, "sp": 2, "school": "dark", "pow": 37, "desc": "Тьма: урон стихией."},
	"light_7": {"name": "Сияние", "mp": 8, "el": "light", "kind": "dmg", "int": 10, "sp": 2, "school": "light", "pow": 37, "desc": "Свет: урон стихией."},
	"heal_7": {"name": "Росная свежесть", "kind": "mana", "pow": 20, "int": 10, "mp": 0, "desc": "Восстанавливает 20 MP. Тратит 15% здоровья.", "el": "light", "school": "heal", "sp": 2},
	"fire_8": {"name": "Купальский костёр", "mp": 10, "el": "fire", "kind": "dmg", "int": 12, "sp": 2, "school": "fire", "pow": 36, "burn": true, "desc": "Огонь: урон, поджигает."},
	"water_8": {"name": "Скованность", "mp": 10, "el": "water", "kind": "dmg", "int": 12, "sp": 2, "school": "water", "pow": 36, "stun": 0.3, "desc": "Вода: урон, может оглушить."},
	"storm_8": {"name": "Оглушающий гром", "mp": 10, "el": "storm", "kind": "dmg", "int": 12, "sp": 2, "school": "storm", "pow": 36, "stun": 0.45, "desc": "Гроза: урон, может оглушить."},
	"stone_8": {"name": "Зыбун", "mp": 10, "el": "stone", "kind": "dmg", "int": 12, "sp": 2, "school": "stone", "pow": 36, "hex": true, "desc": "Камень: урон, ослабляет защиту врага."},
	"nature_8": {"name": "Болиголов", "mp": 10, "el": "nature", "kind": "dmg", "int": 12, "sp": 2, "school": "nature", "pow": 36, "poison": true, "desc": "Природа: урон, отравляет."},
	"dark_8": {"name": "Проклятие", "mp": 10, "el": "dark", "kind": "dmg", "int": 12, "sp": 2, "school": "dark", "pow": 36, "hex": true, "desc": "Тьма: урон, ослабляет защиту врага."},
	"light_8": {"name": "Громница", "mp": 10, "el": "light", "kind": "dmg", "int": 12, "sp": 2, "school": "light", "pow": 36, "stun": 0.35, "desc": "Свет: урон, может оглушить."},
	"heal_8": {"name": "Оберег рода", "kind": "shield", "turns": 4, "int": 12, "mp": 8, "desc": "Урон по герою ×0.5 на 4 хода.", "el": "light", "school": "heal", "sp": 2},
	"fire_9": {"name": "Пламенный дух", "mp": 10, "el": "fire", "kind": "might", "int": 13, "sp": 2, "school": "fire", "pow": 38, "turns": 3, "desc": "Сила стихии: атака и магия героя +38% на 3 хода."},
	"water_9": {"name": "Сила половодья", "mp": 10, "el": "water", "kind": "might", "int": 13, "sp": 2, "school": "water", "pow": 38, "turns": 3, "desc": "Сила стихии: атака и магия героя +38% на 3 хода."},
	"storm_9": {"name": "Гнев Перуна", "mp": 10, "el": "storm", "kind": "might", "int": 13, "sp": 2, "school": "storm", "pow": 38, "turns": 3, "desc": "Сила стихии: атака и магия героя +38% на 3 хода."},
	"stone_9": {"name": "Сила волата", "mp": 10, "el": "stone", "kind": "might", "int": 13, "sp": 2, "school": "stone", "pow": 38, "turns": 3, "desc": "Сила стихии: атака и магия героя +38% на 3 хода."},
	"nature_9": {"name": "Сила пущи", "mp": 10, "el": "nature", "kind": "might", "int": 13, "sp": 2, "school": "nature", "pow": 38, "turns": 3, "desc": "Сила стихии: атака и магия героя +38% на 3 хода."},
	"dark_9": {"name": "Сила Нави", "mp": 10, "el": "dark", "kind": "might", "int": 13, "sp": 2, "school": "dark", "pow": 38, "turns": 3, "desc": "Сила стихии: атака и магия героя +38% на 3 хода."},
	"light_9": {"name": "Благословение", "mp": 10, "el": "light", "kind": "might", "int": 13, "sp": 2, "school": "light", "pow": 38, "turns": 3, "desc": "Сила стихии: атака и магия героя +38% на 3 хода."},
	"heal_9": {"name": "Медвежья ярость", "kind": "might", "pow": 40, "turns": 3, "int": 13, "mp": 9, "desc": "Атака и магия +40% на 3 хода.", "el": "light", "school": "heal", "sp": 2},
	"fire_10": {"name": "Град угольков", "mp": 12, "el": "fire", "kind": "dmg", "int": 15, "sp": 2, "school": "fire", "pow": 59, "hits": 3, "desc": "Огонь: 3 удара подряд (суммарно сильнее обычного)."},
	"water_10": {"name": "Град", "mp": 12, "el": "water", "kind": "dmg", "int": 15, "sp": 2, "school": "water", "pow": 59, "hits": 3, "desc": "Вода: 3 удара подряд (суммарно сильнее обычного)."},
	"storm_10": {"name": "Цепная молния", "mp": 12, "el": "storm", "kind": "dmg", "int": 15, "sp": 2, "school": "storm", "pow": 59, "hits": 3, "desc": "Гроза: 3 удара подряд (суммарно сильнее обычного)."},
	"stone_10": {"name": "Каменный град", "mp": 12, "el": "stone", "kind": "dmg", "int": 15, "sp": 2, "school": "stone", "pow": 59, "hits": 3, "desc": "Камень: 3 удара подряд (суммарно сильнее обычного)."},
	"nature_10": {"name": "Рой ос", "mp": 12, "el": "nature", "kind": "dmg", "int": 15, "sp": 2, "school": "nature", "pow": 59, "hits": 3, "desc": "Природа: 3 удара подряд (суммарно сильнее обычного)."},
	"dark_10": {"name": "Стая теней", "mp": 12, "el": "dark", "kind": "dmg", "int": 15, "sp": 2, "school": "dark", "pow": 59, "hits": 3, "desc": "Тьма: 3 удара подряд (суммарно сильнее обычного)."},
	"light_10": {"name": "Звёздная россыпь", "mp": 12, "el": "light", "kind": "dmg", "int": 15, "sp": 2, "school": "light", "pow": 59, "hits": 3, "desc": "Свет: 3 удара подряд (суммарно сильнее обычного)."},
	"heal_10": {"name": "Купальский цвет", "kind": "heal", "pow": 70, "int": 15, "mp": 10, "desc": "Сильно восстанавливает здоровье.", "el": "light", "school": "heal", "sp": 2},
	"fire_11": {"name": "Огненный змей", "mp": 12, "el": "fire", "kind": "dmg", "int": 16, "sp": 2, "school": "fire", "pow": 54, "adv": true, "desc": "Огонь: урон стихией."},
	"water_11": {"name": "Полынья", "mp": 12, "el": "water", "kind": "dmg", "int": 16, "sp": 2, "school": "water", "pow": 54, "adv": true, "desc": "Вода: урон стихией."},
	"storm_11": {"name": "Подвеев вихрь", "mp": 12, "el": "storm", "kind": "dmg", "int": 16, "sp": 2, "school": "storm", "pow": 54, "adv": true, "desc": "Гроза: урон стихией."},
	"quake": {"name": "Землетрясение", "mp": 14, "el": "stone", "kind": "dmg", "pow": 55, "int": 16, "sp": 3, "adv": true, "desc": "Камень: удар из-под земли. Силён против Грозы и Огня.", "school": "stone"},
	"nature_11": {"name": "Дубовый удар", "mp": 12, "el": "nature", "kind": "dmg", "int": 16, "sp": 2, "school": "nature", "pow": 54, "adv": true, "desc": "Природа: урон стихией."},
	"dark_11": {"name": "Навий огонь", "mp": 12, "el": "dark", "kind": "dmg", "int": 16, "sp": 2, "school": "dark", "pow": 54, "adv": true, "desc": "Тьма: урон стихией."},
	"light_11": {"name": "Купальский рассвет", "mp": 12, "el": "light", "kind": "dmg", "int": 16, "sp": 2, "school": "light", "pow": 54, "adv": true, "desc": "Свет: урон стихией."},
	"heal_12": {"name": "Слово заступы", "kind": "shield", "turns": 5, "int": 16, "mp": 12, "desc": "Урон по герою ×0.5 на 5 ходов.", "el": "light", "school": "heal", "sp": 2, "adv": true},
	"fire_12": {"name": "Жажда Жижа", "mp": 13, "el": "fire", "kind": "dmg", "int": 18, "sp": 2, "school": "fire", "pow": 51, "drain": 0.5, "adv": true, "desc": "Огонь: урон, половина уходит герою в здоровье."},
	"water_12": {"name": "Холод омута", "mp": 13, "el": "water", "kind": "dmg", "int": 18, "sp": 2, "school": "water", "pow": 51, "drain": 0.5, "adv": true, "desc": "Вода: урон, половина уходит герою в здоровье."},
	"storm_12": {"name": "Небесный ток", "mp": 13, "el": "storm", "kind": "dmg", "int": 18, "sp": 2, "school": "storm", "pow": 51, "drain": 0.5, "adv": true, "desc": "Гроза: урон, половина уходит герою в здоровье."},
	"stone_12": {"name": "Соль земли", "mp": 13, "el": "stone", "kind": "dmg", "int": 18, "sp": 2, "school": "stone", "pow": 51, "drain": 0.5, "adv": true, "desc": "Камень: урон, половина уходит герою в здоровье."},
	"nature_12": {"name": "Папараць-кветка", "mp": 13, "el": "nature", "kind": "dmg", "int": 18, "sp": 2, "school": "nature", "pow": 51, "drain": 0.5, "adv": true, "desc": "Природа: урон, половина уходит герою в здоровье."},
	"dark_12": {"name": "Кровопийца", "mp": 13, "el": "dark", "kind": "dmg", "int": 18, "sp": 2, "school": "dark", "pow": 51, "drain": 0.5, "adv": true, "desc": "Тьма: урон, половина уходит герою в здоровье."},
	"light_12": {"name": "Свет зари", "mp": 13, "el": "light", "kind": "dmg", "int": 18, "sp": 2, "school": "light", "pow": 51, "drain": 0.5, "adv": true, "desc": "Свет: урон, половина уходит герою в здоровье."},
	"heal_13": {"name": "Мёд богатырский", "kind": "might", "pow": 45, "turns": 4, "int": 18, "mp": 13, "desc": "Атака и магия +45% на 4 хода.", "el": "light", "school": "heal", "sp": 2, "adv": true},
	"fire_13": {"name": "Палящий вихрь", "mp": 14, "el": "fire", "kind": "dmg", "int": 20, "sp": 3, "school": "fire", "pow": 56, "burn": true, "adv": true, "desc": "Огонь: урон, поджигает."},
	"water_13": {"name": "Зюзин посох", "mp": 14, "el": "water", "kind": "dmg", "int": 20, "sp": 3, "school": "water", "pow": 56, "stun": 0.3, "adv": true, "desc": "Вода: урон, может оглушить."},
	"storm_13": {"name": "Громовая стрела", "mp": 14, "el": "storm", "kind": "dmg", "int": 20, "sp": 3, "school": "storm", "pow": 56, "stun": 0.45, "adv": true, "desc": "Гроза: урон, может оглушить."},
	"stone_13": {"name": "Трясина", "mp": 14, "el": "stone", "kind": "dmg", "int": 20, "sp": 3, "school": "stone", "pow": 56, "hex": true, "adv": true, "desc": "Камень: урон, ослабляет защиту врага."},
	"nature_13": {"name": "Ядовитый плющ", "mp": 14, "el": "nature", "kind": "dmg", "int": 20, "sp": 3, "school": "nature", "pow": 56, "poison": true, "adv": true, "desc": "Природа: урон, отравляет."},
	"dark_13": {"name": "Чёрная метка", "mp": 14, "el": "dark", "kind": "dmg", "int": 20, "sp": 3, "school": "dark", "pow": 56, "hex": true, "adv": true, "desc": "Тьма: урон, ослабляет защиту врага."},
	"light_13": {"name": "Вспышка-оберег", "mp": 14, "el": "light", "kind": "dmg", "int": 20, "sp": 3, "school": "light", "pow": 56, "stun": 0.35, "adv": true, "desc": "Свет: урон, может оглушить."},
	"regen": {"name": "Великое лечение", "mp": 12, "el": "light", "kind": "heal", "pow": 90, "int": 20, "sp": 3, "adv": true, "desc": "Мощное восстановление HP.", "school": "heal"},
	"fire_14": {"name": "Перунов горн", "mp": 15, "el": "fire", "kind": "dmg", "int": 22, "sp": 3, "school": "fire", "pow": 72, "adv": true, "desc": "Огонь: урон стихией."},
	"frost": {"name": "Ледяной шторм", "mp": 16, "el": "water", "kind": "dmg", "pow": 70, "int": 22, "sp": 3, "adv": true, "stun": 0.3, "desc": "Вода и лёд, может оглушить.", "school": "water"},
	"storm_14": {"name": "Буря", "mp": 15, "el": "storm", "kind": "dmg", "int": 22, "sp": 3, "school": "storm", "pow": 72, "adv": true, "desc": "Гроза: урон стихией."},
	"stone_14": {"name": "Курган", "mp": 15, "el": "stone", "kind": "dmg", "int": 22, "sp": 3, "school": "stone", "pow": 72, "adv": true, "desc": "Камень: урон стихией."},
	"nature_14": {"name": "Гнев пущевика", "mp": 15, "el": "nature", "kind": "dmg", "int": 22, "sp": 3, "school": "nature", "pow": 72, "adv": true, "desc": "Природа: урон стихией."},
	"dark_14": {"name": "Бездонный омут", "mp": 15, "el": "dark", "kind": "dmg", "int": 22, "sp": 3, "school": "dark", "pow": 72, "adv": true, "desc": "Тьма: урон стихией."},
	"light_14": {"name": "Солнечное копьё", "mp": 15, "el": "light", "kind": "dmg", "int": 22, "sp": 3, "school": "light", "pow": 72, "adv": true, "desc": "Свет: урон стихией."},
	"heal_14": {"name": "Сила рода", "kind": "cure", "pow": 130, "int": 22, "mp": 15, "desc": "Мощное лечение и снятие яда.", "el": "light", "school": "heal", "sp": 3, "adv": true},
	"fire_15": {"name": "Сто искр", "mp": 17, "el": "fire", "kind": "dmg", "int": 24, "sp": 3, "school": "fire", "pow": 89, "hits": 4, "adv": true, "desc": "Огонь: 4 удара подряд (суммарно сильнее обычного)."},
	"water_15": {"name": "Ледяной дождь", "mp": 17, "el": "water", "kind": "dmg", "int": 24, "sp": 3, "school": "water", "pow": 89, "hits": 4, "adv": true, "desc": "Вода: 4 удара подряд (суммарно сильнее обычного)."},
	"storm_15": {"name": "Ливень молний", "mp": 17, "el": "storm", "kind": "dmg", "int": 24, "sp": 3, "school": "storm", "pow": 89, "hits": 4, "adv": true, "desc": "Гроза: 4 удара подряд (суммарно сильнее обычного)."},
	"stone_15": {"name": "Камнепад", "mp": 17, "el": "stone", "kind": "dmg", "int": 24, "sp": 3, "school": "stone", "pow": 89, "hits": 4, "adv": true, "desc": "Камень: 4 удара подряд (суммарно сильнее обычного)."},
	"nature_15": {"name": "Лесной рой", "mp": 17, "el": "nature", "kind": "dmg", "int": 24, "sp": 3, "school": "nature", "pow": 89, "hits": 4, "adv": true, "desc": "Природа: 4 удара подряд (суммарно сильнее обычного)."},
	"dark_15": {"name": "Пляска теней", "mp": 17, "el": "dark", "kind": "dmg", "int": 24, "sp": 3, "school": "dark", "pow": 89, "hits": 4, "adv": true, "desc": "Тьма: 4 удара подряд (суммарно сильнее обычного)."},
	"light_15": {"name": "Звездопад искр", "mp": 17, "el": "light", "kind": "dmg", "int": 24, "sp": 3, "school": "light", "pow": 89, "hits": 4, "adv": true, "desc": "Свет: 4 удара подряд (суммарно сильнее обычного)."},
	"heal_15": {"name": "Колыбельная", "kind": "charm", "pow": 0, "stun": 0.7, "int": 24, "mp": 10, "desc": "Усыпляет врага на ход (70%).", "el": "light", "school": "heal", "sp": 3, "adv": true},
	"fire_16": {"name": "Солнцеворот", "mp": 18, "el": "fire", "kind": "dmg", "int": 27, "sp": 3, "school": "fire", "pow": 86, "adv": true, "desc": "Огонь: урон стихией."},
	"water_16": {"name": "Половодье", "mp": 18, "el": "water", "kind": "dmg", "int": 27, "sp": 3, "school": "water", "pow": 86, "adv": true, "desc": "Вода: урон стихией."},
	"storm_16": {"name": "Перунов молот", "mp": 18, "el": "storm", "kind": "dmg", "int": 27, "sp": 3, "school": "storm", "pow": 86, "adv": true, "desc": "Гроза: урон стихией."},
	"stone_16": {"name": "Разлом", "mp": 18, "el": "stone", "kind": "dmg", "int": 27, "sp": 3, "school": "stone", "pow": 86, "adv": true, "desc": "Камень: урон стихией."},
	"nature_16": {"name": "Дикая чаща", "mp": 18, "el": "nature", "kind": "dmg", "int": 27, "sp": 3, "school": "nature", "pow": 86, "adv": true, "desc": "Природа: урон стихией."},
	"light_16": {"name": "Полуденное солнце", "mp": 18, "el": "light", "kind": "dmg", "int": 27, "sp": 3, "school": "light", "pow": 86, "adv": true, "desc": "Свет: урон стихией."},
	"heal_16": {"name": "Вещий сон", "kind": "mana", "pow": 45, "int": 27, "mp": 0, "desc": "Восстанавливает 45 MP. Тратит 15% здоровья.", "el": "light", "school": "heal", "sp": 3, "adv": true},
	"void": {"name": "Бездна", "mp": 18, "el": "dark", "kind": "dmg", "pow": 85, "int": 28, "sp": 4, "adv": true, "desc": "Тьма: силён против Света.", "school": "dark"},
	"fire_17": {"name": "Пожар-пал", "mp": 20, "el": "fire", "kind": "dmg", "int": 30, "sp": 4, "school": "fire", "pow": 81, "burn": true, "adv": true, "desc": "Огонь: урон, поджигает."},
	"water_17": {"name": "Крещенский мороз", "mp": 20, "el": "water", "kind": "dmg", "int": 30, "sp": 4, "school": "water", "pow": 81, "stun": 0.3, "adv": true, "desc": "Вода: урон, может оглушить."},
	"storm_17": {"name": "Небесный гром", "mp": 20, "el": "storm", "kind": "dmg", "int": 30, "sp": 4, "school": "storm", "pow": 81, "stun": 0.45, "adv": true, "desc": "Гроза: урон, может оглушить."},
	"stone_17": {"name": "Солигорская соль", "mp": 20, "el": "stone", "kind": "dmg", "int": 30, "sp": 4, "school": "stone", "pow": 81, "hex": true, "adv": true, "desc": "Камень: урон, ослабляет защиту врага."},
	"nature_17": {"name": "Белена", "mp": 20, "el": "nature", "kind": "dmg", "int": 30, "sp": 4, "school": "nature", "pow": 81, "poison": true, "adv": true, "desc": "Природа: урон, отравляет."},
	"dark_17": {"name": "Марино дыхание", "mp": 20, "el": "dark", "kind": "dmg", "int": 30, "sp": 4, "school": "dark", "pow": 81, "hex": true, "adv": true, "desc": "Тьма: урон, ослабляет защиту врага."},
	"light_17": {"name": "Свет Святой горы", "mp": 20, "el": "light", "kind": "dmg", "int": 30, "sp": 4, "school": "light", "pow": 81, "stun": 0.35, "adv": true, "desc": "Свет: урон, может оглушить."},
	"heal_17": {"name": "Чарка жизни", "kind": "heal", "pow": 200, "int": 30, "mp": 18, "desc": "Огромное восстановление здоровья.", "el": "light", "school": "heal", "sp": 4, "adv": true},
	"fire_18": {"name": "Огненное колесо", "mp": 21, "el": "fire", "kind": "dmg", "int": 33, "sp": 4, "school": "fire", "pow": 104, "adv": true, "desc": "Огонь: урон стихией."},
	"water_18": {"name": "Нарочь-волна", "mp": 21, "el": "water", "kind": "dmg", "int": 33, "sp": 4, "school": "water", "pow": 104, "adv": true, "desc": "Вода: урон стихией."},
	"storm_18": {"name": "Ураган", "mp": 21, "el": "storm", "kind": "dmg", "int": 33, "sp": 4, "school": "storm", "pow": 104, "adv": true, "desc": "Гроза: урон стихией."},
	"stone_18": {"name": "Гора-волат", "mp": 21, "el": "stone", "kind": "dmg", "int": 33, "sp": 4, "school": "stone", "pow": 104, "adv": true, "desc": "Камень: урон стихией."},
	"nature_18": {"name": "Зубр", "mp": 21, "el": "nature", "kind": "dmg", "int": 33, "sp": 4, "school": "nature", "pow": 104, "adv": true, "desc": "Природа: урон стихией."},
	"dark_18": {"name": "Затмение", "mp": 21, "el": "dark", "kind": "dmg", "int": 33, "sp": 4, "school": "dark", "pow": 104, "adv": true, "desc": "Тьма: урон стихией."},
	"heal_18": {"name": "Волотова стать", "kind": "might", "pow": 55, "turns": 5, "int": 33, "mp": 22, "shield": true, "desc": "Атака и магия +55% и щит на 5 ходов.", "el": "light", "school": "heal", "sp": 4, "adv": true},
	"starfall": {"name": "Звездопад", "mp": 24, "el": "light", "kind": "dmg", "pow": 115, "int": 34, "sp": 5, "adv": true, "desc": "Сильнейшая магия света.", "school": "light"},
	"fire_19": {"name": "Сердце Цмока", "mp": 27, "el": "fire", "kind": "dmg", "int": 37, "sp": 5, "school": "fire", "pow": 150, "burn": true, "adv": true, "desc": "Огонь: сильнейшее заклинание школы, поджигает."},
	"water_19": {"name": "Вечная зима", "mp": 27, "el": "water", "kind": "dmg", "int": 37, "sp": 5, "school": "water", "pow": 150, "stun": 0.5, "adv": true, "desc": "Вода: сильнейшее заклинание школы, может оглушить."},
	"storm_19": {"name": "Колесница Перуна", "mp": 27, "el": "storm", "kind": "dmg", "int": 37, "sp": 5, "school": "storm", "pow": 150, "stun": 0.5, "adv": true, "desc": "Гроза: сильнейшее заклинание школы, может оглушить."},
	"stone_19": {"name": "Пробуждение асилков", "mp": 27, "el": "stone", "kind": "dmg", "int": 37, "sp": 5, "school": "stone", "pow": 150, "hex": true, "adv": true, "desc": "Камень: сильнейшее заклинание школы, ослабляет защиту врага."},
	"nature_19": {"name": "Сердце Беловежья", "mp": 27, "el": "nature", "kind": "dmg", "int": 37, "sp": 5, "school": "nature", "pow": 150, "poison": true, "adv": true, "desc": "Природа: сильнейшее заклинание школы, отравляет."},
	"dark_19": {"name": "Врата Нави", "mp": 27, "el": "dark", "kind": "dmg", "int": 37, "sp": 5, "school": "dark", "pow": 150, "hex": true, "adv": true, "desc": "Тьма: сильнейшее заклинание школы, ослабляет защиту врага."},
	"light_19": {"name": "Явь-Ярило", "mp": 27, "el": "light", "kind": "dmg", "int": 37, "sp": 5, "school": "light", "pow": 150, "stun": 0.5, "adv": true, "desc": "Свет: сильнейшее заклинание школы, может оглушить."},
	"heal_19": {"name": "Жар-цвет", "kind": "cure", "pow": 9999, "int": 37, "mp": 30, "desc": "Полностью исцеляет и снимает яд.", "el": "light", "school": "heal", "sp": 4, "adv": true},
}
const SPELL_ORDER := ["spark", "water_0", "storm_0", "stone_0", "nature_0", "dark_0", "light_0", "fire_1", "water_1", "storm_1", "stone_1", "dark_1", "heal_1", "heal", "fire_2", "wave", "storm_2", "stone_2", "vine", "nature_2", "dark_2", "light_2", "heal_3", "fire_3", "water_3", "storm_3", "stone_3", "nature_3", "dark_3", "flash", "light_3", "shield", "fire_4", "water_4", "storm_4", "stone_4", "nature_4", "dark_4", "light_4", "heal_4", "bolt", "fire_5", "water_5", "stone_5", "nature_5", "dark_5", "light_5", "heal_5", "fire_6", "water_6", "storm_6", "stone_6", "nature_6", "dark_6", "light_6", "heal_6", "inferno", "water_7", "storm_7", "stone_7", "nature_7", "dark_7", "light_7", "heal_7", "fire_8", "water_8", "storm_8", "stone_8", "nature_8", "dark_8", "light_8", "heal_8", "fire_9", "water_9", "storm_9", "stone_9", "nature_9", "dark_9", "light_9", "heal_9", "fire_10", "water_10", "storm_10", "stone_10", "nature_10", "dark_10", "light_10", "heal_10", "fire_11", "water_11", "storm_11", "quake", "nature_11", "dark_11", "light_11", "heal_12", "fire_12", "water_12", "storm_12", "stone_12", "nature_12", "dark_12", "light_12", "heal_13", "fire_13", "water_13", "storm_13", "stone_13", "nature_13", "dark_13", "light_13", "regen", "fire_14", "frost", "storm_14", "stone_14", "nature_14", "dark_14", "light_14", "heal_14", "fire_15", "water_15", "storm_15", "stone_15", "nature_15", "dark_15", "light_15", "heal_15", "fire_16", "water_16", "storm_16", "stone_16", "nature_16", "light_16", "heal_16", "void", "fire_17", "water_17", "storm_17", "stone_17", "nature_17", "dark_17", "light_17", "heal_17", "fire_18", "water_18", "storm_18", "stone_18", "nature_18", "dark_18", "heal_18", "starfall", "fire_19", "water_19", "storm_19", "stone_19", "nature_19", "dark_19", "light_19", "heal_19"]

const ITEMS := {
	"potion": {"name": "Зелье", "kind": "heal", "pow": 40, "price": 15, "desc": "Восстанавливает 40 HP."},
	"hipotion": {"name": "Большое зелье", "kind": "heal", "pow": 100, "price": 45, "desc": "Восстанавливает 100 HP."},
	"ether": {"name": "Эфир", "kind": "mana", "pow": 15, "price": 25, "desc": "Восстанавливает 15 MP."},
	"antidote": {"name": "Противоядие", "kind": "cure", "pow": 0, "price": 10, "desc": "Излечивает яд."},
	"bomb": {"name": "Огненная бомба", "kind": "bomb", "pow": 35, "price": 30, "desc": "35 урона огнём. Только в бою."},
	"feather": {"name": "Перо побега", "kind": "escape", "pow": 0, "price": 20, "desc": "Гарантированный побег из боя."},
	"elixir": {"name": "Эликсир", "kind": "full", "pow": 0, "price": 0, "desc": "Полностью восстанавливает HP и MP."},
	"stew": {"name": "Уха", "kind": "heal", "pow": 70, "price": 0, "desc": "Восстанавливает 70 HP. Вкусно!"},
	"treat": {"name": "Лакомство", "kind": "tame", "pow": 0, "price": 25, "desc": "Дай раненому врагу — может стать питомцем. Чем меньше у него HP, тем выше шанс (после пробития — ещё выше)."},
	"stick": {"name": "Палка", "slot": "weapon", "base": "sword", "r": 1, "atk": 1, "price": 0},
	"dagger": {"name": "Кинжал", "slot": "weapon", "base": "dagger", "r": 1, "atk": 3, "price": 60},
	"sword": {"name": "Меч", "slot": "weapon", "base": "sword", "r": 1, "atk": 6, "price": 160},
	"rune": {"name": "Рунный клинок", "slot": "weapon", "base": "sword", "r": 2, "atk": 10, "price": 420},
	"jacket": {"name": "Куртка", "slot": "chest", "base": "jerkin", "r": 1, "def": 1, "price": 0},
	"leather": {"name": "Кожанка", "slot": "chest", "base": "jerkin", "r": 1, "def": 3, "price": 80},
	"chain": {"name": "Кольчуга", "slot": "chest", "base": "mail", "r": 2, "def": 6, "price": 220},
	"belt": {"name": "Пояс силы", "slot": "belt", "base": "belt", "r": 2, "str": 2, "price": 140},
	"ring": {"name": "Кольцо ветра", "slot": "ring", "base": "ring", "r": 2, "agi": 2, "price": 140},
	"amulet": {"name": "Амулет мудреца", "slot": "neck", "base": "amulet", "r": 2, "int": 2, "price": 140},
	"flame": {"name": "Клинок пламени", "slot": "weapon", "base": "sword", "r": 3, "atk": 9, "el": "fire", "price": 300},
	"tide": {"name": "Трезубец прилива", "slot": "weapon", "base": "staff", "r": 3, "atk": 9, "el": "water", "price": 300},
	"pike": {"name": "Грозовая пика", "slot": "weapon", "base": "axe", "r": 3, "atk": 10, "el": "storm", "price": 340},
	"thorn": {"name": "Терновый посох", "slot": "weapon", "base": "staff", "r": 3, "atk": 6, "el": "nature", "int": 3, "price": 260},
	"dusk": {"name": "Клинок сумрака", "slot": "weapon", "base": "sword", "r": 3, "atk": 12, "el": "dark", "str": 1, "price": 420},
	"dawn": {"name": "Клинок рассвета", "slot": "weapon", "base": "sword", "r": 4, "atk": 14, "el": "light", "price": 600},
	"cmail": {"name": "Хитиновый доспех", "slot": "chest", "base": "mail", "r": 3, "def": 5, "agi": 1, "price": 160},
	"smail": {"name": "Чешуйчатый доспех", "slot": "chest", "base": "mail", "r": 3, "def": 8, "price": 300},
	"robe": {"name": "Мантия из перьев", "slot": "chest", "base": "robe", "r": 3, "def": 4, "int": 3, "price": 240},
	"plate": {"name": "Кристальные латы", "slot": "chest", "base": "mail", "r": 3, "def": 11, "price": 480},
	"furcharm": {"name": "Меховой оберег", "slot": "ring", "base": "ring", "r": 3, "str": 2, "agi": 2, "price": 220},
	"horn": {"name": "Рог силы", "slot": "neck", "base": "amulet", "r": 3, "int": 3, "str": 1, "price": 220},
	"charm": {"name": "Счастливый талисман", "slot": "ring", "base": "ring", "r": 3, "str": 1, "agi": 1, "int": 1, "price": 200},
	"heart": {"name": "Кристальное сердце", "slot": "neck", "base": "amulet", "r": 4, "str": 2, "agi": 2, "int": 2, "price": 500},
	"pouch": {"name": "Мешочек", "kind": "bag", "size": 4, "price": 40, "desc": "Сумка на 4 ячейки. Z — повесить на пояс."},
	"satchel": {"name": "Кожаная сумка", "kind": "bag", "size": 6, "price": 120, "desc": "Сумка на 6 ячеек. Z — повесить на пояс."},
	"pack": {"name": "Дорожный рюкзак", "kind": "bag", "size": 8, "price": 300, "desc": "Сумка на 8 ячеек. Z — повесить на пояс."},
	"silkbag": {"name": "Шёлковая сума", "kind": "bag", "size": 10, "price": 400, "desc": "Редкая сумка на 10 ячеек. Z — повесить на пояс."},
	"megapotion": {"name": "Целебный бальзам", "kind": "heal", "pow": 320, "price": 120, "desc": "Восстанавливает 320 HP."},
	"hiether": {"name": "Большой эфир", "kind": "mana", "pow": 45, "price": 80, "desc": "Восстанавливает 45 MP."},
	"ash": {"name": "Пепел", "kind": "mat", "price": 16},
	"frost": {"name": "Иней", "kind": "mat", "price": 22},
	"starshard": {"name": "Осколок звезды", "kind": "mat", "price": 30},
	"parcel": {"name": "Посылка", "kind": "key", "price": 0, "desc": "Чужая посылка. Отнеси её адресату (см. Журнал)."},
	"branch": {"name": "Крепкий сук", "kind": "mat", "price": 3},
	"berry": {"name": "Брусника", "kind": "mat", "price": 4},
	"flax": {"name": "Лён", "kind": "mat", "price": 5},
	"honey": {"name": "Мёд", "kind": "mat", "price": 10},
	"wax": {"name": "Воск", "kind": "mat", "price": 6},
	"egg": {"name": "Яйцо", "kind": "mat", "price": 4},
	"tea": {"name": "Травяной чай", "kind": "goods", "price": 16, "desc": "Товар мастера. Душистый сбор из трав и брусники."},
	"candle": {"name": "Восковая свеча", "kind": "goods", "price": 14, "desc": "Товар мастера. Свечи нужны в каждом доме — и для Сторожевых огней."},
	"jam": {"name": "Брусничное варенье", "kind": "goods", "price": 38, "desc": "Товар мастера. Сладкое, на меду."},
	"pie": {"name": "Грибной пирог", "kind": "goods", "price": 30, "desc": "Товар мастера. Сытный пирог с грибами и яйцом."},
	"basket": {"name": "Плетёная корзина", "kind": "goods", "price": 34, "desc": "Товар мастера. Крепкая корзина из сука и льна."},
	"linen": {"name": "Льняное полотно", "kind": "goods", "price": 48, "desc": "Товар мастера. Белёное полотно — основа вышивки."},
	"oil": {"name": "Светлое масло", "kind": "goods", "price": 40, "desc": "Товар мастера. Горит ровно и долго — топливо для Сторожевых огней."},
	"mead": {"name": "Медовуха", "kind": "goods", "price": 75, "desc": "Товар мастера. Пенная, на лепестках."},
	"fogcharm": {"name": "Оберег от тумана", "kind": "goods", "price": 120, "desc": "Товар мастера. Воск с кристаллом: туман сторонится его."},
	"sash": {"name": "Слуцкий пояс", "kind": "goods", "price": 180, "desc": "Товар мастера. Шитый пояс тонкой работы — гордость мастера."},
	"sinew": {"name": "Жила", "kind": "mat", "price": 8},
	"ore": {"name": "Железная руда", "kind": "mat", "price": 14},
	"herb": {"name": "Целебная трава", "kind": "mat", "price": 5},
	"leather_mat": {"name": "Выделанная кожа", "kind": "mat", "price": 18},
	"arrow": {"name": "Стрела", "kind": "ammo", "price": 2, "desc": "Боеприпас для лука. Выстрел тратит одну стрелу."},
	"firearrow": {"name": "Огненная стрела", "kind": "ammo", "el": "fire", "price": 7, "desc": "Стрела с огнём: выстрел наносит урон Огнём."},
	"homestone": {"name": "Камень возврата", "kind": "home", "price": 40, "desc": "Сожми в руке вне боя — и окажешься дома, у своей кровати."},
	"rscroll": {"name": "Записка ремесленника", "kind": "recipe", "price": 70, "desc": "Прочти вне боя: в книгу рецептов запишется случайный неизвестный рецепт."},
	"repairkit": {"name": "Ремнабор", "kind": "repair", "price": 60, "desc": "Положи в Крафт вместе с вещью — вернёт ей полную прочность."},
	"crude_spear": {"name": "Самодельное копьё", "slot": "weapon", "base": "spear", "r": 1, "atk": 4, "str": 1, "price": 30},
	"spear_i": {"name": "Копьё", "slot": "weapon", "base": "spear", "r": 2, "atk": 8, "str": 1, "agi": 1, "price": 110},
	"pike_i": {"name": "Рогатина", "slot": "weapon", "base": "spear", "r": 3, "atk": 13, "str": 2, "price": 280},
	"shortbow": {"name": "Короткий лук", "slot": "weapon", "base": "bow", "r": 1, "atk": 3, "agi": 1, "price": 60},
	"longbow": {"name": "Длинный лук", "slot": "weapon", "base": "bow", "r": 2, "atk": 7, "agi": 2, "price": 180},
	"hunterbow": {"name": "Лук ловчего", "slot": "weapon", "base": "bow", "r": 3, "atk": 12, "agi": 3, "price": 360},
	"rod": {"name": "Удочка", "kind": "key", "price": 0, "desc": "Подойди к воде и нажми Z, чтобы рыбачить."},
	"lantern": {"name": "Лунный фонарь", "kind": "key", "price": 0, "desc": "Его свет разгоняет даже самый густой туман."},
	"gel": {"name": "Болотная слизь", "kind": "mat", "price": 4},
	"cap": {"name": "Шляпка гриба", "kind": "mat", "price": 5},
	"petal": {"name": "Лепесток", "kind": "mat", "price": 5},
	"chitin": {"name": "Хитин", "kind": "mat", "price": 7},
	"plume": {"name": "Перо пущевика", "kind": "mat", "price": 7},
	"fur": {"name": "Мех", "kind": "mat", "price": 9},
	"wing": {"name": "Крыло упыря", "kind": "mat", "price": 8},
	"ember": {"name": "Огонёк блуда", "kind": "mat", "price": 10},
	"scale": {"name": "Чешуя цмочёнка", "kind": "mat", "price": 10},
	"stone": {"name": "Камень волата", "kind": "mat", "price": 12},
	"crystal": {"name": "Кристалл", "kind": "mat", "price": 14},
	"hornmat": {"name": "Рожок анчутки", "kind": "mat", "price": 12},
	"core_fire": {"name": "Ядро огня", "kind": "mat", "price": 20},
	"core_water": {"name": "Ядро воды", "kind": "mat", "price": 20},
	"core_nature": {"name": "Ядро природы", "kind": "mat", "price": 20},
	"core_storm": {"name": "Ядро грозы", "kind": "mat", "price": 20},
	"core_stone": {"name": "Ядро камня", "kind": "mat", "price": 20},
	"core_dark": {"name": "Ядро тьмы", "kind": "mat", "price": 20},
	"carp": {"name": "Карась", "kind": "mat", "price": 6},
	"trout": {"name": "Форель", "kind": "mat", "price": 12},
	"eel": {"name": "Угорь", "kind": "mat", "price": 18},
	"goldfish": {"name": "Золотая рыбка", "kind": "mat", "price": 60},
	"rowan": {"name": "Рябина", "kind": "mat", "price": 7, "desc": "Лесные ягоды для настоев и лакомств."},
	"mint": {"name": "Лесная мята", "kind": "mat", "price": 8, "desc": "Душистый лист для чая и настоев."},
	"resin": {"name": "Сосновая смола", "kind": "mat", "price": 9, "desc": "Материал для свечей, луков и походных работ."},
	"amber": {"name": "Янтарь", "kind": "mat", "price": 23, "desc": "Камень цвета мёда. Ювелиры делают из него обереги."},
	"rowan_tonic": {"name": "Рябиновый настой", "kind": "heal", "pow": 65, "price": 30, "desc": "Восстанавливает 65 HP."},
	"mint_draught": {"name": "Мятный настой", "kind": "mana", "pow": 24, "price": 44, "desc": "Восстанавливает 24 MP."},
	"bog_salve": {"name": "Травяная мазь", "kind": "cure", "pow": 0, "price": 18, "desc": "Снимает отравление в бою и в пути."},
	"frost_flask": {"name": "Сосуд инея", "kind": "bomb", "el": "water", "pow": 52, "price": 65, "desc": "Наносит 52 урона Водой до учёта стихий. Только в бою."},
	"storm_flask": {"name": "Сосуд грозы", "kind": "bomb", "el": "storm", "pow": 72, "price": 98, "desc": "Наносит 72 урона Грозой до учёта стихий. Только в бою."},
	"dawn_flask": {"name": "Сосуд зарницы", "kind": "bomb", "el": "light", "pow": 105, "price": 150, "desc": "Наносит 105 урона Светом до учёта стихий. Только в бою."},
	"trail_ration": {"name": "Дорожный паёк", "kind": "heal", "pow": 90, "price": 40, "desc": "Восстанавливает 90 HP. Удобно брать с собой в поход."},
	"forest_treat": {"name": "Лесное лакомство", "kind": "tame", "bonus": 0.12, "pow": 0, "price": 48, "desc": "Прибавляет 12 процентных пунктов к шансу приручить раненого врага, в пределах общего максимума."},
	"resin_candle": {"name": "Смоляная свеча", "kind": "goods", "price": 30, "desc": "Прочный и душистый товар для заказов мастера."},
	"herb_bundle": {"name": "Душистый сбор", "kind": "goods", "price": 26, "desc": "Связка мяты и лекарственных трав для деревенских заказов."},
	"berry_pastila": {"name": "Ягодная пастила", "kind": "goods", "price": 45, "desc": "Деревенское лакомство на продажу."},
	"amber_brooch": {"name": "Янтарная брошь", "kind": "goods", "price": 112, "desc": "Товар для опытного мастера. Идёт на продажу и в заказы."},
	"amber_locket": {"name": "Янтарный медальон", "slot": "neck", "base": "amulet", "r": 3, "int": 3, "agi": 1, "price": 235},
	"rowan_guard": {"name": "Куртка рябинника", "slot": "chest", "base": "jerkin", "r": 2, "def": 5, "agi": 2, "price": 210},
	"frost_rod": {"name": "Инеевый посох", "slot": "weapon", "base": "staff", "r": 3, "atk": 10, "int": 4, "el": "water", "price": 445},
	"linden_bow": {"name": "Липовый лук", "slot": "weapon", "base": "bow", "r": 2, "atk": 9, "agi": 3, "price": 240},
	"weaver_pack": {"name": "Сума ткача", "kind": "bag", "size": 12, "price": 560, "desc": "Сумка на 12 ячеек. Z — повесить на пояс."},
}
const SHOP := ["treat", "homestone", "pouch", "satchel", "arrow", "branch", "shortbow", "potion", "hipotion", "ether", "antidote", "bomb", "feather", "dagger", "sword", "leather", "belt", "ring", "amulet", "mint", "rowan_tonic"]
const SHOP2 := ["treat", "homestone", "rscroll", "satchel", "pack", "arrow", "firearrow", "repairkit", "longbow", "potion", "hipotion", "ether", "antidote", "bomb", "feather", "sword", "rune", "leather", "chain", "belt", "ring", "amulet", "bog_salve", "mint_draught", "forest_treat", "linden_bow"]
const SHOP3 := ["treat", "homestone", "rscroll", "arrow", "firearrow", "repairkit", "potion", "hipotion", "megapotion", "ether", "hiether", "antidote", "bomb", "feather", "pack", "silkbag", "rune", "chain", "plate", "trail_ration", "frost_flask", "storm_flask", "amber_locket"]
const SHOP4 := ["treat", "homestone", "rscroll", "arrow", "firearrow", "repairkit", "hunterbow", "hipotion", "megapotion", "hiether", "antidote", "bomb", "feather", "silkbag", "dawn", "plate", "heart", "dawn_flask", "frost_rod", "weaver_pack"]
# рецепты: станция forge (кузнец) / alchemy (алхимик)
const RECIPES := [
	{"out": "flame", "st": "forge", "mats": {"core_fire": 2, "stone": 2}, "gold": 80},
	{"out": "tide", "st": "forge", "mats": {"core_water": 2, "chitin": 2}, "gold": 80},
	{"out": "pike", "st": "forge", "mats": {"core_storm": 2, "plume": 3}, "gold": 100},
	{"out": "thorn", "st": "forge", "mats": {"core_nature": 2, "petal": 3}, "gold": 60},
	{"out": "dusk", "st": "forge", "mats": {"core_dark": 3, "wing": 3}, "gold": 150},
	{"out": "dawn", "st": "forge", "mats": {"crystal": 3, "goldfish": 1, "core_stone": 2}, "gold": 250},
	{"out": "cmail", "st": "forge", "mats": {"chitin": 4, "gel": 2}, "gold": 40},
	{"out": "smail", "st": "forge", "mats": {"scale": 4, "stone": 2}, "gold": 120},
	{"out": "robe", "st": "forge", "mats": {"plume": 4, "petal": 2}, "gold": 60},
	{"out": "plate", "st": "forge", "mats": {"crystal": 4, "stone": 3}, "gold": 220},
	{"out": "furcharm", "st": "forge", "mats": {"fur": 4}, "gold": 80},
	{"out": "horn", "st": "forge", "mats": {"hornmat": 3, "core_fire": 1}, "gold": 100},
	{"out": "potion", "st": "alchemy", "mats": {"gel": 2, "petal": 1}, "gold": 0},
	{"out": "hipotion", "st": "alchemy", "mats": {"cap": 2, "carp": 1}, "gold": 0},
	{"out": "ether", "st": "alchemy", "mats": {"ember": 2, "petal": 1}, "gold": 0},
	{"out": "antidote", "st": "alchemy", "mats": {"scale": 1, "cap": 1}, "gold": 0},
	{"out": "bomb", "st": "alchemy", "mats": {"core_fire": 1, "stone": 1}, "gold": 0},
	{"out": "stew", "st": "alchemy", "mats": {"carp": 2, "trout": 1}, "gold": 0},
	{"out": "elixir", "st": "alchemy", "mats": {"goldfish": 1, "crystal": 1, "petal": 2}, "gold": 0},
	{"out": "rowan_guard", "st": "forge", "mats": {"leather_mat": 2, "resin": 2, "rowan": 2}, "gold": 45},
	{"out": "linden_bow", "st": "forge", "mats": {"branch": 3, "resin": 2, "sinew": 1}, "gold": 50},
	{"out": "amber_locket", "st": "forge", "mats": {"amber": 2, "ore": 1, "flax": 2}, "gold": 65},
	{"out": "frost_rod", "st": "forge", "mats": {"frost": 4, "crystal": 2, "branch": 1}, "gold": 140},
	{"out": "weaver_pack", "st": "forge", "mats": {"linen": 3, "leather_mat": 3, "flax": 5}, "gold": 175},
	{"out": "rowan_tonic", "st": "alchemy", "mats": {"rowan": 2, "herb": 1}, "gold": 0, "n": 2},
	{"out": "mint_draught", "st": "alchemy", "mats": {"mint": 2, "ember": 1}, "gold": 0, "n": 2},
	{"out": "bog_salve", "st": "alchemy", "mats": {"gel": 2, "mint": 1}, "gold": 0, "n": 2},
	{"out": "frost_flask", "st": "alchemy", "mats": {"core_water": 1, "frost": 2}, "gold": 0},
	{"out": "storm_flask", "st": "alchemy", "mats": {"core_storm": 1, "amber": 1}, "gold": 12},
	{"out": "dawn_flask", "st": "alchemy", "mats": {"starshard": 2, "crystal": 1, "honey": 1}, "gold": 22},
]

# связки стихий: предыдущее действие > текущее
const COMBOS := {
	"wave>bolt": {"name": "Грозовой ливень", "mult": 1.7, "stun": 0.6, "hint": "Волна, затем Молния"},
	"vine>spark": {"name": "Лесной пожар", "mult": 1.6, "poison": true, "hint": "Лоза, затем огонь"},
	"vine>inferno": {"name": "Лесной пожар", "mult": 1.6, "poison": true, "hint": "Лоза, затем огонь"},
	"spark>wave": {"name": "Паровой взрыв", "mult": 1.5, "pierce": true, "hint": "Искра, затем Волна"},
	"bolt>wave": {"name": "Электроволна", "mult": 1.5, "shield": 2, "hint": "Молния, затем Волна"},
	"flash>attack": {"name": "Ослепляющий удар", "mult": 1.0, "crit": true, "hint": "Вспышка, затем Атака"},
}
const COMBO_LIST := ["wave>bolt", "vine>spark", "spark>wave", "bolt>wave", "flash>attack"]

const QUESTS := {
	"main": {"name": "Туман над Вязынкой", "giver": "Старейшина"},
	"fires": {"name": "Огни над туманом", "giver": "Старейшина", "desc": "Зажги Сторожевые огни в четырёх деревнях и создай Сердце рассвета."},
	"cat": {"name": "Пропавшая кошка", "giver": "Жительница Вязынки", "desc": "Кошка Мурка убежала в Поозерье. Найди её и верни хозяйке."},
	"soup": {"name": "Грибной суп", "giver": "Повар из Гольшан", "desc": "Принеси повару 4 шляпки гриба.", "need": {"cap": 4}},
	"shiny": {"name": "Сияющий трофей", "giver": "Мальчик из Вязынки", "desc": "Победи любого сияющего монстра."},
	"golems": {"name": "Каменная напасть", "giver": "Шахтёр из Гольшан", "desc": "Победи 4 волата (в пуще или копях).", "count": 4},
	"fish": {"name": "Рыбацкая удача", "giver": "Рыбак", "desc": "Поймай Золотую рыбку и принеси рыбаку.", "need": {"goldfish": 1}},
	"main2": {"name": "Пепел с востока", "giver": "Староста Лынтуп", "desc": "Победи Цмока в Руинах Крево."},
	"wolves": {"name": "Волчья стая", "giver": "Охотница из Лынтуп", "desc": "Победи 6 волколаков у Лынтуп."},
	"shards": {"name": "Осколки звёзд", "giver": "Сотник из Дудуток", "desc": "Принеси 5 Осколков звезды из Руин Крево.", "need": {"starshard": 5}},
}
const SIDEQ := {
	"elder_1": {"npc": "elder", "name": "Старые межи", "kind": "kill", "t": "flower", "n": 5, "lvl": 1, "gold": 40, "xp": 25, "items": ["potion:2"], "offer": "Полевики опять путают межи на полях Поозерья. Прогони пятерых — пахари будут благодарны.", "done": "Межи снова ровные. Спасибо!"},
	"elder_2": {"npc": "elder", "name": "Письмо в Гольшаны", "kind": "deliver", "t": "mayor", "n": 1, "lvl": 3, "gold": 60, "xp": 40, "items": ["ether"], "offer": "Отнеси это письмо старосте Гольшан. Лично в руки!", "done": "Староста получил письмо. Старейшина просил передать награду."},
	"healer_1": {"npc": "healer", "name": "Целебная слизь", "kind": "collect", "t": "gel", "n": 4, "lvl": 1, "gold": 35, "xp": 20, "items": ["potion:3"], "offer": "Из болотной слизи выходит отличная мазь. Принеси 4 комка слизи багников.", "done": "Ох, какая свежая! Мазь будет на славу."},
	"healer_2": {"npc": "healer", "name": "Перья для подушек", "kind": "collect", "t": "plume", "n": 3, "lvl": 2, "gold": 50, "xp": 30, "items": ["antidote:2", "ether"], "offer": "Больным плохо спится. Принеси 3 пера пущевика — сделаю мягкие подушки.", "done": "Спасибо! Теперь больные выспятся."},
	"merchant_1": {"npc": "merchant", "name": "Хитиновый товар", "kind": "collect", "t": "chitin", "n": 5, "lvl": 2, "gold": 70, "xp": 30, "items": ["feather:2"], "offer": "Мне нужен хитин кадуков — из него выходят отличные пуговицы. Пять штук!", "done": "Отменный хитин. Вот твоя доля."},
	"merchant_2": {"npc": "merchant", "name": "Груз для Гольшан", "kind": "deliver", "t": "merchant2", "n": 1, "lvl": 4, "gold": 90, "xp": 45, "items": ["hipotion"], "offer": "Отвези этот тюк торговцу в Гольшанах. Только не открывай!", "done": "Тюк доставлен. Торговец из Вязынки щедр."},
	"kid_1": {"npc": "kid", "name": "Страшилки", "kind": "kill", "t": "shroom", "n": 4, "lvl": 1, "gold": 25, "xp": 20, "items": ["potion"], "offer": "Ауки кричат «ау!» и пугают ребят. Победи четырёх, а? Ну пожа-а-алуйста!", "done": "Ура! Ты самый смелый!"},
	"kid_2": {"npc": "kid", "name": "Красивые лепестки", "kind": "collect", "t": "petal", "n": 3, "lvl": 1, "gold": 30, "xp": 20, "items": ["treat"], "offer": "Хочу подарить маме цветы. Принеси 3 лепестка полевиков!", "done": "Мама будет рада! Держи лакомство — для зверушки."},
	"woman_1": {"npc": "woman", "name": "Кадуки в погребе", "kind": "kill", "t": "beetle", "n": 4, "lvl": 2, "gold": 45, "xp": 25, "items": ["potion:2"], "offer": "Кадуки забрались в погреба и портят припасы. Победи четырёх.", "done": "В погребе тихо. Спасибо!"},
	"woman_2": {"npc": "woman", "name": "Пряжа из меха", "kind": "collect", "t": "fur", "n": 3, "lvl": 5, "gold": 80, "xp": 45, "items": ["hipotion"], "offer": "Зима близко. Принеси 3 клочка меха — свяжу тёплые варежки.", "done": "Мягкий какой! Свяжу и тебе."},
	"traveler_1": {"npc": "traveler", "name": "Дорога через пущу", "kind": "kill", "t": "wisp", "n": 4, "lvl": 4, "gold": 70, "xp": 45, "items": ["ether:2"], "offer": "Блуды сбивают путников с дороги в пуще. Разгони четырёх, иначе я так и не доберусь домой.", "done": "Дорога свободна! Пора в путь."},
	"traveler_2": {"npc": "traveler", "name": "Весточка рыбаку", "kind": "deliver", "t": "fisher", "n": 1, "lvl": 2, "gold": 40, "xp": 25, "items": ["potion"], "offer": "Передай рыбаку у реки эту записку — мы старые приятели.", "done": "Рыбак прочитал записку и рассмеялся."},
	"fisher_1": {"npc": "fisher", "name": "Наживка", "kind": "collect", "t": "gel", "n": 3, "lvl": 1, "gold": 30, "xp": 20, "items": ["potion"], "offer": "Слизь багников — лучшая наживка. Принеси три комка.", "done": "Теперь рыба сама на крючок полезет!"},
	"fisher_2": {"npc": "fisher", "name": "Упыри у реки", "kind": "kill", "t": "bat", "n": 5, "lvl": 5, "gold": 85, "xp": 50, "items": ["hipotion"], "offer": "Ночью у реки летают упыри — рыбачить страшно. Победи пятерых.", "done": "Наконец-то спокойная ночная рыбалка!"},
	"hermit_1": {"npc": "hermit", "name": "Чешуя цмочёнка", "kind": "collect", "t": "scale", "n": 4, "lvl": 5, "gold": 90, "xp": 55, "items": ["ether:2"], "offer": "Я изучаю потомство Цмока. Принеси 4 чешуи цмочёнков.", "done": "Удивительно… она тёплая, как живая."},
	"hermit_2": {"npc": "hermit", "name": "Огоньки блуда", "kind": "collect", "t": "ember", "n": 4, "lvl": 6, "gold": 110, "xp": 60, "items": ["hiether"], "offer": "Огоньки блудов светят без огня. Принеси 4 — для моих опытов.", "done": "Свет без тепла… Чудо!"},
	"mayor_1": {"npc": "mayor", "name": "Черти на мельнице", "kind": "kill", "t": "gargoyle", "n": 4, "lvl": 8, "gold": 140, "xp": 80, "items": ["hipotion:2"], "offer": "На старой мельнице завелись черти. Победи четырёх — мельник боится выйти из дому.", "done": "Мельница снова мелет. Гольшаны благодарны!"},
	"smith_1": {"npc": "smith", "name": "Камень волатов", "kind": "collect", "t": "stone", "n": 5, "lvl": 5, "gold": 120, "xp": 60, "items": ["bomb:2"], "offer": "Камень волатов крепче железа. Принеси 5 кусков — выкую что-нибудь особенное.", "done": "Ох, звенит под молотом! Добрый камень."},
	"smith_2": {"npc": "smith", "name": "Кристальная закалка", "kind": "collect", "t": "crystal", "n": 4, "lvl": 8, "gold": 160, "xp": 90, "items": ["hipotion"], "offer": "Для закалки клинков мне нужны 4 кристалла из Солигорских копей.", "done": "Сталь теперь поёт! Спасибо."},
	"alchemist_1": {"npc": "alchemist", "name": "Ядро природы", "kind": "collect", "t": "core_nature", "n": 2, "lvl": 4, "gold": 120, "xp": 60, "items": ["ether:3"], "offer": "Мне нужны 2 Ядра природы для эликсира. Их роняют твари со стихией природы.", "done": "Чистая сила! Эликсир удастся."},
	"alchemist_2": {"npc": "alchemist", "name": "Рожки анчуток", "kind": "collect", "t": "hornmat", "n": 4, "lvl": 10, "gold": 180, "xp": 100, "items": ["hiether", "hipotion"], "offer": "Толчёный рожок анчутки — сильное снадобье. Принеси 4.", "done": "Пахнет серой… то, что нужно."},
	"merchant2_1": {"npc": "merchant2", "name": "Мех на продажу", "kind": "collect", "t": "fur", "n": 4, "lvl": 4, "gold": 100, "xp": 50, "items": ["feather:2"], "offer": "Мех лешуков хорошо продаётся. Принеси 4 шкурки.", "done": "Отличный мех! Держи свою долю."},
	"merchant2_2": {"npc": "merchant2", "name": "Посылка на восток", "kind": "deliver", "t": "merchant3", "n": 1, "lvl": 14, "gold": 200, "xp": 120, "items": ["megapotion"], "offer": "Отвези посылку торговке в Лынтупах. Дорога опасная, потому и плачу хорошо.", "done": "Посылка дошла до Лынтуп. Торговец из Гольшан шлёт плату."},
	"healer2_1": {"npc": "healer2", "name": "Крылья упырей", "kind": "collect", "t": "wing", "n": 4, "lvl": 5, "gold": 90, "xp": 50, "items": ["antidote:3"], "offer": "Из крыльев упырей варят противоядие. Принеси 4.", "done": "Теперь хватит противоядия на всю зиму."},
	"cook_1": {"npc": "cook", "name": "Уха для всех", "kind": "collect", "t": "carp", "n": 3, "lvl": 1, "gold": 60, "xp": 30, "items": ["stew:2"], "offer": "Хочу накормить всю деревню ухой. Принеси 3 карасей.", "done": "Вот это уха будет! Держи пару мисок."},
	"cook_2": {"npc": "cook", "name": "Форель к празднику", "kind": "collect", "t": "trout", "n": 2, "lvl": 3, "gold": 100, "xp": 50, "items": ["stew:3"], "offer": "К празднику нужна форель. Принеси 2 рыбины.", "done": "Праздник удастся!"},
	"miner_1": {"npc": "miner", "name": "Кладники в забое", "kind": "kill", "t": "cslime", "n": 5, "lvl": 7, "gold": 150, "xp": 85, "items": ["hipotion:2"], "offer": "Кладники заняли новый забой в копях. Победи пятерых.", "done": "Забой свободен! Можно работать."},
	"miner_2": {"npc": "miner", "name": "Кристаллы для артели", "kind": "collect", "t": "crystal", "n": 5, "lvl": 8, "gold": 170, "xp": 90, "items": ["bomb:3"], "offer": "Артели нужны кристаллы. Принеси 5.", "done": "Артель тебя не забудет."},
	"mage_1": {"npc": "mage", "name": "Блуждающие огни", "kind": "kill", "t": "wisp", "n": 5, "lvl": 4, "gold": 90, "xp": 55, "items": ["ether:2"], "offer": "Блуды крадут магию у путников. Развей пятерых.", "done": "Магия в округе стала спокойнее."},
	"mage2_1": {"npc": "mage2", "name": "Анчутки в замке", "kind": "kill", "t": "imp", "n": 5, "lvl": 10, "gold": 190, "xp": 110, "items": ["hiether"], "offer": "Анчутки пакостят в Гольшанском замке и рвут мои книги. Победи пятерых.", "done": "Книги в безопасности. Благодарю."},
	"headman_1": {"npc": "headman", "name": "Жижи на полях", "kind": "kill", "t": "cinder", "n": 6, "lvl": 14, "gold": 260, "xp": 160, "items": ["megapotion"], "offer": "Жижи жгут наши поля. Победи шестерых.", "done": "Поля больше не горят. Спасибо!"},
	"headman_2": {"npc": "headman", "name": "Весть в Дудутки", "kind": "deliver", "t": "commander", "n": 1, "lvl": 16, "gold": 240, "xp": 150, "items": ["hiether:2"], "offer": "Отнеси донесение сотнику в Дудутки. Он должен знать о пепле.", "done": "Сотник прочёл донесение. Награда от старосты Лынтуп."},
	"hunter_1": {"npc": "hunter", "name": "Шатаны в трясине", "kind": "kill", "t": "ashslime", "n": 5, "lvl": 14, "gold": 230, "xp": 150, "items": ["megapotion"], "offer": "Шатаны шатают кочки — охотникам не пройти. Победи пятерых.", "done": "Тропа через трясину снова надёжна."},
	"hunter_2": {"npc": "hunter", "name": "Пепел для дубления", "kind": "collect", "t": "ash", "n": 5, "lvl": 15, "gold": 250, "xp": 160, "items": ["hiether"], "offer": "Пеплом хорошо дубить шкуры. Принеси 5 горстей.", "done": "Отличный пепел, мягкий!"},
	"merchant3_1": {"npc": "merchant3", "name": "Хапуны на тракте", "kind": "kill", "t": "emberbeetle", "n": 5, "lvl": 15, "gold": 260, "xp": 160, "items": ["megapotion"], "offer": "Хапуны воруют товар прямо с телег. Победи пятерых.", "done": "Обозы снова идут! Спасибо."},
	"merchant3_2": {"npc": "merchant3", "name": "Ядра огня", "kind": "collect", "t": "core_fire", "n": 3, "lvl": 16, "gold": 300, "xp": 180, "items": ["hiether:2"], "offer": "Ядра огня ценятся у кузнецов. Принеси 3.", "done": "Горячие! Покупатели найдутся."},
	"healer3_1": {"npc": "healer3", "name": "Летуны в трубах", "kind": "kill", "t": "magmasnake", "n": 5, "lvl": 20, "gold": 330, "xp": 220, "items": ["megapotion:2"], "offer": "Летуны влетают в печные трубы и поджигают хаты. Победи пятерых.", "done": "Ночью снова можно спать спокойно."},
	"mage3_1": {"npc": "mage3", "name": "Сердце асилка", "kind": "kill", "t": "ashgolem", "n": 4, "lvl": 21, "gold": 360, "xp": 240, "items": ["hiether:2"], "offer": "Асилки — бывшие богатыри. Освободи четырёх от пепельного проклятия.", "done": "Их души наконец свободны."},
	"commander_1": {"npc": "commander", "name": "Подвеи на перевале", "kind": "kill", "t": "frostowl", "n": 6, "lvl": 28, "gold": 420, "xp": 300, "items": ["megapotion:2"], "offer": "Подвеи крутят метель на перевале Святой горы. Победи шестерых.", "done": "Перевал открыт. Ты — настоящий воин."},
	"commander_2": {"npc": "commander", "name": "Ведьмаки Крево", "kind": "kill", "t": "starguard", "n": 5, "lvl": 36, "gold": 560, "xp": 420, "items": ["elixir"], "offer": "Ведьмаки собирают силы в Руинах Крево. Победи пятерых.", "done": "Враг ослаблен. Дудутки в долгу перед тобой."},
	"merchant4_1": {"npc": "merchant4", "name": "Иней на продажу", "kind": "collect", "t": "frost", "n": 5, "lvl": 28, "gold": 400, "xp": 280, "items": ["megapotion"], "offer": "Иней Святой горы не тает до лета. Принеси 5 горстей.", "done": "Холодный товар — горячая цена!"},
	"healer4_1": {"npc": "healer4", "name": "Лоймы подо льдом", "kind": "kill", "t": "iceslime", "n": 5, "lvl": 29, "gold": 430, "xp": 300, "items": ["megapotion:2"], "offer": "Лоймы утаскивают рыбаков под лёд. Победи пятерых.", "done": "Рыбаки снова выходят на лёд."},
	"healer4_2": {"npc": "healer4", "name": "Начницы", "kind": "kill", "t": "wraith", "n": 5, "lvl": 36, "gold": 540, "xp": 400, "items": ["elixir"], "offer": "Начницы не дают спать детям Дудуток. Прогони пятерых.", "done": "Дети спят спокойно. Спасибо тебе."},
	"smith2_1": {"npc": "smith2", "name": "Мех зюзи", "kind": "collect", "t": "fur", "n": 6, "lvl": 30, "gold": 450, "xp": 320, "items": ["megapotion"], "offer": "Мех зюзи не боится мороза. Принеси 6 клочков — подобью доспехи.", "done": "Тёплые латы будут!"},
	"smith2_2": {"npc": "smith2", "name": "Звёздная сталь", "kind": "collect", "t": "starshard", "n": 4, "lvl": 36, "gold": 600, "xp": 420, "items": ["hiether:2"], "offer": "Из осколков звёзд куют лучшие клинки. Принеси 4.", "done": "Сталь светится! Чудо."},
	"mage4_1": {"npc": "mage4", "name": "Морок над руинами", "kind": "kill", "t": "voidwisp", "n": 6, "lvl": 37, "gold": 580, "xp": 440, "items": ["elixir"], "offer": "Мороки застилают звёзды над Крево. Развей шестерых.", "done": "Небо чистое. Я вижу звёзды!"},
}
const SIDEQ_ORDER := ["elder_1", "elder_2", "healer_1", "healer_2", "merchant_1", "merchant_2", "kid_1", "kid_2", "woman_1", "woman_2", "traveler_1", "traveler_2", "fisher_1", "fisher_2", "hermit_1", "hermit_2", "mayor_1", "smith_1", "smith_2", "alchemist_1", "alchemist_2", "merchant2_1", "merchant2_2", "healer2_1", "cook_1", "cook_2", "miner_1", "miner_2", "mage_1", "mage2_1", "headman_1", "headman_2", "hunter_1", "hunter_2", "merchant3_1", "merchant3_2", "healer3_1", "mage3_1", "commander_1", "commander_2", "merchant4_1", "healer4_1", "healer4_2", "smith2_1", "smith2_2", "mage4_1"]
# ---------- путь мастера ----------
const GOODS_RCP := {"berry+herb": 0, "branch+wax": 0, "berry+honey": 0, "cap+egg": 1, "branch+flax": 1, "flax+flax": 1, "flax+wax": 1,
	"honey+petal": 2, "crystal+wax": 2, "linen+petal": 3, "resin+wax": 0, "herb+mint": 0, "honey+rowan": 1, "amber+linen": 2}
const RANKS := ["Подмастерье", "Ремесленник", "Мастер", "Великий мастер"]
const RANK_XP := [0, 80, 250, 600]
# во сколько раз цена товара в деревне отличается от обычной
const GOODS_MULT := {
	"brod": {"tea": 0.8, "candle": 0.9, "jam": 1.3, "basket": 1.2, "sash": 0.9},
	"kamenka": {"pie": 1.3, "candle": 1.2, "oil": 1.3, "tea": 1.1, "jam": 0.8},
	"ugol": {"linen": 1.4, "fogcharm": 1.3, "mead": 0.8, "pie": 0.9},
	"zastava": {"mead": 1.4, "sash": 1.5, "tea": 1.3, "basket": 0.8},
}
const ORDER_ITEMS := [["tea", 0], ["candle", 0], ["jam", 0], ["herb", 0], ["berry", 0], ["carp", 0],
	["pie", 1], ["basket", 1], ["linen", 1], ["oil", 1], ["egg", 1], ["honey", 1], ["mead", 2], ["fogcharm", 2], ["sash", 3], ["resin_candle", 0], ["herb_bundle", 0], ["berry_pastila", 1], ["amber_brooch", 2]]
const SEEDS := ["herb", "berry", "flax", "petal", "cap", "mint", "rowan"]
const BRIDGE := {"name": "Мост на восток", "items": {"branch": 12, "ore": 6, "linen": 2}, "rank": 1}
const BEACONS := {
	"brod": {"name": "Огонь Вязынки", "items": {"branch": 10, "stone": 6, "oil": 2, "candle": 4}, "rank": 1, "rep": 0},
	"kamenka": {"name": "Огонь Гольшан", "items": {"ore": 6, "stone": 8, "oil": 3, "basket": 2}, "rank": 1, "rep": 3},
	"ugol": {"name": "Огонь Лынтуп", "items": {"crystal": 4, "linen": 3, "oil": 4, "fogcharm": 1}, "rank": 2, "rep": 3},
	"zastava": {"name": "Огонь Дудуток", "items": {"frost": 4, "mead": 2, "oil": 5, "fogcharm": 2}, "rank": 2, "rep": 5},
}
const DAWN := {"name": "Сердце рассвета", "items": {"goldfish": 1, "crystal": 3, "fogcharm": 2, "honey": 3, "sash": 1}, "rank": 3}

const QUEST_ORDER := ["fires", "main", "cat", "soup", "shiny", "golems", "fish", "main2", "wolves", "shards"]

# ===================== крафт: сочетания =====================
# пары предметов (порядок неважен): результат, количество, шанс
const COMBINE := {
	"branch+plume": ["arrow", 5, 0.85], "branch+wing": ["arrow", 3, 0.8], "arrow+ember": ["firearrow", 2, 0.7], "branch+ember": ["firearrow", 2, 0.55],
	"branch+sinew": ["shortbow", 1, 0.65], "ash+fur": ["leather_mat", 1, 0.75], "fur+sinew": ["leather_mat", 1, 0.7],
	"leather_mat+ore": ["repairkit", 1, 0.65], "ore+stone": ["repairkit", 1, 0.35],
	"potion+potion": ["hipotion", 1, 0.8], "hipotion+hipotion": ["megapotion", 1, 0.55], "ether+ether": ["hiether", 1, 0.7],
	"gel+herb": ["potion", 2, 0.85], "herb+herb": ["potion", 1, 0.9], "herb+petal": ["antidote", 2, 0.85], "cap+herb": ["ether", 1, 0.6],
	"ember+gel": ["bomb", 1, 0.7], "ash+ember": ["bomb", 1, 0.6], "plume+wing": ["feather", 1, 0.7], "carp+fur": ["treat", 2, 0.8],
	"cap+carp": ["stew", 1, 0.75], "carp+herb": ["stew", 1, 0.8], "herb+trout": ["stew", 2, 0.8], "hiether+megapotion": ["elixir", 1, 0.4],
	"crystal+starshard": ["heart", 1, 0.15], "branch+branch": ["crude_spear", 1, 0.25],
	"crystal+stone": ["homestone", 1, 0.6], "feather+stone": ["homestone", 1, 0.45],
	"berry+herb": ["tea", 2, 0.85], "branch+wax": ["candle", 2, 0.85], "berry+honey": ["jam", 1, 0.8],
	"cap+egg": ["pie", 2, 0.8], "branch+flax": ["basket", 1, 0.8], "flax+flax": ["linen", 1, 0.75], "flax+wax": ["oil", 1, 0.75],
	"honey+petal": ["mead", 1, 0.7], "crystal+wax": ["fogcharm", 1, 0.65], "linen+petal": ["sash", 1, 0.6],
	"herb+rowan": ["rowan_tonic", 2, 0.9], "ember+mint": ["mint_draught", 2, 0.8],
	"gel+mint": ["bog_salve", 2, 0.9], "egg+pie": ["trail_ration", 2, 0.9],
	"berry+rowan": ["forest_treat", 2, 0.8], "resin+wax": ["resin_candle", 2, 0.9],
	"herb+mint": ["herb_bundle", 2, 0.9], "honey+rowan": ["berry_pastila", 2, 0.8],
	"amber+linen": ["amber_brooch", 1, 0.7], "core_water+frost": ["frost_flask", 1, 0.85],
	"amber+core_storm": ["storm_flask", 1, 0.75],
	"oil+starshard": ["dawn_flask", 1, 0.68],
}
# вещь + предмет: [база вещи, мин. редкость, макс. редкость, результат, шанс]
const GEAR_COMBINE := {
	"branch": [["dagger", 0, 1, "crude_spear", 0.65], ["dagger", 2, 5, "spear_i", 0.6], ["spear", 2, 5, "pike_i", 0.35]],
	"sinew": [["bow", 0, 1, "longbow", 0.5], ["bow", 2, 2, "hunterbow", 0.3]],
}
# материал → улучшение вещи: [стат, прибавка, подходящие базы]
const MAT_UPGRADE := {
	"gel": ["def", 1, ["mail", "jerkin", "greaves", "boots"]], "stone": ["def", 2, ["mail", "helm", "greaves", "belt"]],
	"scale": ["def", 3, ["mail", "jerkin", "robe"]], "chitin": ["def", 1, ["helm", "boots", "greaves", "belt"]],
	"fur": ["hp", 10, ["jerkin", "robe", "hood", "boots", "pants"]], "plume": ["agi", 1, ["hood", "boots", "bow", "pants"]],
	"crystal": ["int", 2, ["staff", "robe", "amulet", "ring", "hood"]], "hornmat": ["crit", 3, ["dagger", "ring", "sword", "spear", "bow"]],
	"ore": ["atk", 3, ["sword", "axe", "spear", "dagger", "mail", "helm"]], "sinew": ["agi", 2, ["bow"]],
	"leather_mat": ["def", 2, ["jerkin", "boots", "belt", "pants", "hood"]], "petal": ["hp", 6, ["amulet", "ring"]],
	"starshard": ["all", 1, ["sword", "axe", "staff", "dagger", "spear", "bow", "helm", "hood", "mail", "robe", "jerkin", "belt", "greaves", "pants", "boots", "ring", "amulet"]],
	"ember": ["el:fire", 2, ["sword", "axe", "dagger", "spear", "bow", "staff"]], "frost": ["el:water", 2, ["sword", "axe", "dagger", "spear", "bow", "staff"]],
	"core_fire": ["el:fire", 3, ["sword", "axe", "dagger", "spear", "bow", "staff"]], "core_water": ["el:water", 3, ["sword", "axe", "dagger", "spear", "bow", "staff"]],
	"core_nature": ["el:nature", 3, ["sword", "axe", "dagger", "spear", "bow", "staff"]], "core_storm": ["el:storm", 3, ["sword", "axe", "dagger", "spear", "bow", "staff"]],
	"core_stone": ["el:stone", 3, ["sword", "axe", "dagger", "spear", "bow", "staff"]], "core_dark": ["el:dark", 3, ["sword", "axe", "dagger", "spear", "bow", "staff"]],
}
# дополнительная добыча: вид → [[предмет, шанс], ...]
const EXTRA_DROPS := {
	"flower": [["herb", 0.35], ["branch", 0.15]], "shroom": [["herb", 0.3]], "owl": [["branch", 0.3]], "beetle": [["branch", 0.2]], "slime": [["herb", 0.15]],
	"fox": [["sinew", 0.35], ["branch", 0.2]], "bat": [["sinew", 0.2]], "snake": [["sinew", 0.25]], "golem": [["ore", 0.4]], "cslime": [["ore", 0.3]],
	"gargoyle": [["ore", 0.35]], "imp": [["branch", 0.2]], "ashwolf": [["sinew", 0.4]], "emberbeetle": [["ore", 0.25]], "ashgolem": [["ore", 0.45]],
	"magmasnake": [["sinew", 0.25]], "frostowl": [["branch", 0.2]], "yeti": [["sinew", 0.35]], "frostfox": [["sinew", 0.35]], "starguard": [["ore", 0.3]],
}

# реплики монстров (иногда звучат в бою)
const BARKS := {
	"slime": ["Буль-буль… в топь тебя!", "Ох, щекотно!", "Болото всё помнит!", "Глубже, глубже ныряй…", "Не трожь моё окно!", "Хлюп! Промахнулся!"],
	"shroom": ["Ау-у-у! Кто там?", "Ау! Ау! Ой, больно!", "Заведу в чащу!", "Ау… не туда идёшь!", "Эхо за мной!", "Ау-у… нечестно!"],
	"flower": ["Полдень мой!", "Не топчи межу!", "Запутаю дорогу!", "Колосок за колосок!", "Ой, лепестки!", "Иди паши, пахарь!"],
	"beetle": ["Хворь тебе в кости!", "Тр-р-р… в щель!", "Падучая настигнет!", "Панцирь крепок!", "Кх-кх… заразишься!", "Я в каждой щели!"],
	"owl": ["Расту выше дуба!", "Пуща не любит шума!", "У-ух! Чужак!", "Я хозяин здесь!", "Перья не трожь!", "Сгинь из пущи!"],
	"fox": ["Хи-хи, где следы?", "Корову уведу!", "Леший меня похвалит!", "Ой, хвост, хвост!", "Не догонишь!", "Заплутаешь, хи-хи!"],
	"bat": ["Кровушки бы…", "Осины нет? Ха!", "До петухов успею!", "Ш-ш-ш… тёплый!", "Ай! Серебро?!", "Из могилы — за тобой!"],
	"wisp": ["Сюда, сюда…", "Кружи до рассвета!", "Дорога — там… или там?", "Огонёк не поймать!", "Ты уже заблудился!", "Хи-хи, ты мой!"],
	"snake": ["Ш-ш-ш… клад мой!", "Вырасту — будешь знать!", "Мама-Цмок придёт!", "Золото, золото…", "Укушу-у!", "Ш-ш… больно!"],
	"golem": ["ВАЛУН! БРОСАТЬ!", "МАЛЕНЬКИЙ… ДА УДАЛЕНЬКИЙ", "ГРОМЫХ!", "ВОЛАТ НЕ ПЛАЧЕТ!", "КАМЕНЬ… ТРЕСНУЛ…", "ИГРАТЬ! ДАВИТЬ!"],
	"cslime": ["Слово знаешь?", "Клад не отдам!", "Чур, моё!", "Звон монет слышишь?", "Глубже лежит… не достанешь!", "Ой, рассыпал!"],
	"gargoyle": ["Сделку? Хе-хе!", "Подпиши кровью!", "Мельница моя!", "Душу продашь — отпущу!", "Ай, крестом не надо!", "Рогами забодаю!"],
	"imp": ["Без пятки, зато быстрый!", "Пакость! Пакость!", "Хи-хи, подножка!", "Ой, хвост прищемил!", "Анчутку не поймать!", "Стащу носок!"],
	"cgolem": ["КРИСТАЛЛ… ПОЁТ…", "СПАЛ… ВЕКА…", "СВЕТ… РЕЖЕТ…", "КОПИ… МОИ…", "ТРЕСК… ТРЕСК…", "НЕ ТРОГАЙ… ЖИЛУ…"],
	"sguard": ["Перун видит тебя!", "Гром — мой голос!", "Фонарь не отдам!", "Молния быстрее меча!", "Крылья ранены…", "Замок под защитой!"],
	"ashwolf": ["Ау-у-у… я был человеком…", "Колдун, будь ты проклят!", "Пепел в пасти…", "Р-р-р! Не подходи!", "Сними заклятье…", "Вой на пепелище!"],
	"cinder": ["Угольком задобри!", "Гори-гори ясно!", "Пш-ш! Вода?!", "Всё сожгу!", "Хата твоя — моя!", "Искры в глаза!"],
	"emberbeetle": ["Хап! Моё!", "Плохо лежало!", "Панцирь как печь!", "Отдай кошелёк!", "Ай! Горячо даже мне!", "Унесу, унесу!"],
	"ashslime": ["Кочка шатается!", "Шатай-шатай!", "В трясину, в трясину!", "Пепел да тина!", "Ой, не шатай меня!", "Провалишься!"],
	"ashgolem": ["БЫЛ БОГАТЫРЁМ…", "ПЕПЕЛ… В ДУШЕ…", "СИЛА… ОСТАЛАСЬ!", "ДУБЫ ВЫРЫВАЛ!", "ОСВОБОДИ…", "ГНЕВ АСИЛКА!"],
	"magmasnake": ["В трубу — и в хату!", "Искрами осыплю!", "Ночь моя!", "Шш-ш, жжётся?", "Лечу-у!", "Хвост опалил!"],
	"frostowl": ["Вжу-у-у! Шапку долой!", "Метель на перекрёстке!", "Закружу!", "Ветер мой брат!", "Холодно? Ха-ха!", "Вихрь не рубят!"],
	"iceslime": ["Лёд звенит моим голосом…", "Спи подо льдом…", "Холодно… тихо…", "Не буди меня!", "Полынья ждёт…", "Ах, трещина!"],
	"yeti": ["Трещи, мороз!", "Босиком хожу!", "Посохом — тук!", "Деда не уважаешь?", "Ух, горячий парень!", "Зима навсегда!"],
	"frostfox": ["Из полыньи — прыг!", "Косматый, да не глупый!", "Брр, мокро!", "Хохлик хохочет!", "Утащу в прорубь!", "Ай, за шерсть!"],
	"starimp": ["Достаток твой — мой!", "За печью жить буду!", "Злыдни не уходят!", "Пустой кошелёк, хи-хи!", "Нас много!", "Ой, крупу рассыпал!"],
	"wraith": ["Не спится, дитя?", "Тш-ш… засыпай навсегда…", "Полынью не гони!", "Железо… жжёт…", "Колыбельную спою…", "Ночь длинная…"],
	"starguard": ["Душа продана — сила дана!", "Звёзды мои!", "Ведьмак не прощает!", "Заклятье на тебя!", "Ох, звезда упала…", "Крево помнит меня!"],
	"voidwisp": ["Смотри в меня…", "Домой не вернёшься…", "Сон — это явь…", "Кто ты? Кто я?", "Мерещится, мерещится…", "Растаю — и вернусь!"],
	"boss": ["ХХХАА… ТЁПЛОЕ…", "ТУМАН ВЕЧЕН!", "СОЛНЦЕ ПОГАСНЕТ!", "ДЫХАНИЕ МАРЫ!", "СВЕТ… ЖЖЁТ…", "ТЫ ЗАБЛУДИШЬСЯ НАВСЕГДА!"],
	"ashlord": ["ГОРИ!", "СЕСТРА МАРА, Я ОТОМЩУ!", "ПУЩИ И ВОДЫ — МОИ!", "ЧЕШУЮ НЕ ПРОБИТЬ!", "ЖАР ВЕЛИКОГО ЦМОКА!", "ПЕПЕЛ… ТЫ БУДЕШЬ ПЕПЛОМ!"],
}

# ===================== деревни и репутация =====================
const VILLAGES := {"brod": "Вязынка", "kamenka": "Гольшаны", "ugol": "Лынтупы", "zastava": "Дудутки"}
const NPC_NAMES := {"peddler": "Коробейник", "caravan": "Купчиха", "elder": "Старейшина", "healer": "Целительница", "merchant": "Торговец", "kid": "Мальчик", "woman": "Жительница",
	"traveler": "Путник", "fisher": "Рыбак", "hermit": "Отшельник", "mayor": "Староста", "smith": "Кузнец", "alchemist": "Алхимик",
	"merchant2": "Торговец", "healer2": "Целительница", "cook": "Повар", "miner": "Шахтёр", "mage": "Маг", "mage2": "Маг",
	"headman": "Староста Лынтуп", "hunter": "Охотница", "merchant3": "Торговка", "healer3": "Знахарка", "mage3": "Маг востока",
	"commander": "Сотник", "merchant4": "Купец", "healer4": "Лекарь", "mage4": "Звездочёт", "smith2": "Оружейник", "gate": "Страж ворот",
	"beekeeper": "Пасечница Ганна", "potter": "Гончар Шымон", "ferryman": "Перевозчик Алесь", "forester": "Лесница Руся",
	"miller": "Мельничиха Ядвига", "surveyor": "Мерщик Вацлав", "archivist": "Летописец Микита", "lamplighter": "Фонарщик Павел",
	"weaver": "Ткачиха Зося", "stargazer": "Ученица Наста"}
const AMBIENT_NPCS := {
	"beekeeper": [Vector2i(8, 8), "Мои пчёлы знают погоду лучше меня. Если с утра тихо в улье, я к вечеру закрываю ставни."],
	"potter": [Vector2i(17, 8), "Глину для кувшинов беру у речки. А узор на них выходит разный, смотря какая песня прилипнет к рукам."],
	"ferryman": [Vector2i(44, 8), "В заводи к югу вода спокойнее. У самой струи леску уносит, как ни держи удочку."],
	"forester": [Vector2i(45, 19), "Смотри под ноги у Ольманских болот. На твёрдой земле растёт папоротник, а белёсый мох любит топь."],
	"miller": [Vector2i(77, 8), "Принесла к обеду ещё мешок муки. У здешнего повара хлеб пахнет так, что и кузнец на обед выходит вовремя."],
	"surveyor": [Vector2i(76, 53), "Я ставлю мелом черту на каждом повороте. Если видишь рядом две, значит здесь легко перепутать дорогу назад."],
	"archivist": [Vector2i(30, 45), "Нашёл в описи сундук с письмами. Тут отмечен даже ключ, только имя владельца выцвело."],
	"lamplighter": [Vector2i(119, 12), "У моста я зажигаю первый фонарь. Остальные ставлю так, чтобы путник видел следующий из-под предыдущего."],
	"weaver": [Vector2i(141, 8), "У каждого в Дудутках свой рисунок на рукавах. Моя бабушка ткала васильки, а я люблю узор из молодых листьев."],
	"stargazer": [Vector2i(148, 24), "По этой арке я сверяю восход. В старых записях её называют Звёздными воротами."],
}
const HEADS := ["elder", "mayor", "headman", "commander"]
# особые приветствия: вопрос и три ответа [текст, репутация, ответ NPC]
const GREET := {
	"elder": ["Старейшина: Ты вырос на моих глазах. Готов ли ты помочь деревне?", [["Конечно, старейшина! Всё сделаю.", 3, "Старейшина: Я в тебе не сомневался."], ["Посмотрим, что можно сделать.", 0, "Старейшина: Хм. Честный ответ."], ["Опять я? Пусть другие стараются.", -4, "Старейшина: Эх… Молодёжь пошла."]]],
	"mayor": ["Староста: Чужак? Что привело тебя в Гольшаны?", [["Я пришёл помочь против тумана.", 3, "Староста: Добрые вести! Нам нужна помощь."], ["Ищу старые легенды.", 0, "Староста: Легенд у нас хватает."], ["Не твоё дело, старик.", -4, "Староста: Вот как… Запомню."]]],
	"mage": ["Маг: Магия — дар, а не игрушка. Зачем она тебе?", [["Чтобы защищать людей.", 3, "Маг: Достойная цель."], ["Чтобы стать сильнее.", 0, "Маг: Сила — тоже цель… пока."], ["Хочу, чтобы все меня боялись.", -4, "Маг: С таким подходом учить тебя опасно."]]],
	"merchant": ["Торговец: Покупаешь или глазеешь?", [["Твои товары славятся на всю округу!", 3, "Торговец: Ха, приятно слышать! Заходи почаще."], ["Сначала посмотрю.", 0, "Торговец: Смотри, за погляд денег не берём."], ["Цены у тебя грабительские.", -3, "Торговец: Не нравится — не бери!"]]],
	"headman": ["Староста Лынтуп: Пепел засыпает наши поля. Ты воин?", [["Да. Чем помочь Лынтупам?", 3, "Староста: Нам нужен каждый меч."], ["Я просто путешествую.", 0, "Староста: Путников у нас мало нынче."], ["Плати — тогда помогу.", -3, "Староста: Наёмник… Ну-ну."]]],
	"commander": ["Сотник: Стой! Кто такой и откуда?", [["Друг. Пришёл помочь Дудуткам.", 3, "Сотник: Проходи, друг."], ["Иду своей дорогой.", 0, "Сотник: Иди, но не шали."], ["Отойди, солдат.", -4, "Сотник: Дерзишь? Глаз с тебя не спущу."]]],
}
const GREET_GENERIC := [["Добрый день! Рад знакомству.", 2, "И тебе доброго дня!"], ["Просто осматриваюсь.", 0, "Ну, смотри."], ["С дороги. Некогда мне.", -3, "Какой грубиян…"]]

# бонусы питомцев: atk/mag — множитель урона, crit — шанс, def — защита, poison/drain/regen — эффекты
const PETS := {
	"slime": {"regen": 0.04, "mag": 0.05, "desc": "Лечит героя каждый ход (+4% HP), магия +5%."},
	"shroom": {"poison": 0.25, "desc": "Атаки героя могут отравить врага (25%)."},
	"flower": {"mag": 0.15, "desc": "Сила магии +15%."},
	"beetle": {"def": 3.0, "atk": 0.05, "desc": "Защита +3, атака +5%."},
	"owl": {"crit": 0.08, "desc": "Шанс крита +8%."},
	"fox": {"atk": 0.15, "desc": "Сила атаки +15%."},
	"bat": {"drain": 0.15, "desc": "Атаки возвращают 15% урона как HP."},
	"wisp": {"mag": 0.2, "desc": "Сила магии +20%."},
	"snake": {"poison": 0.35, "atk": 0.05, "desc": "Атаки отравляют врага (35%), атака +5%."},
	"golem": {"atk": 0.1, "def": 2.0, "desc": "Атака +10%, защита +2."},
	"cslime": {"def": 4.0, "regen": 0.02, "desc": "Защита +4, лечение +2% HP за ход."},
	"gargoyle": {"atk": 0.2, "desc": "Сила атаки +20%."},
	"imp": {"atk": 0.1, "mag": 0.12, "desc": "Атака +10%, магия +12%."},
	"ashwolf": {"atk": 0.18, "desc": "Сила атаки +18%."},
	"cinder": {"mag": 0.2, "desc": "Сила магии +20%."},
	"emberbeetle": {"def": 5.0, "desc": "Защита +5."},
	"ashslime": {"regen": 0.05, "desc": "Лечит героя каждый ход (+5% HP)."},
	"ashgolem": {"atk": 0.1, "def": 4.0, "desc": "Атака +10%, защита +4."},
	"magmasnake": {"poison": 0.4, "atk": 0.08, "desc": "Отравляет врага (40%), атака +8%."},
	"frostowl": {"crit": 0.12, "desc": "Шанс крита +12%."},
	"iceslime": {"def": 6.0, "regen": 0.02, "desc": "Защита +6, лечение +2%."},
	"yeti": {"atk": 0.22, "desc": "Сила атаки +22%."},
	"frostfox": {"atk": 0.12, "crit": 0.06, "desc": "Атака +12%, крит +6%."},
	"starimp": {"mag": 0.25, "desc": "Сила магии +25%."},
	"wraith": {"drain": 0.2, "desc": "Атаки возвращают 20% урона как HP."},
	"starguard": {"def": 8.0, "atk": 0.1, "desc": "Защита +8, атака +10%."},
	"voidwisp": {"mag": 0.2, "crit": 0.05, "desc": "Магия +20%, крит +5%."},
}

const STAT_NAMES := {"str": "СИЛ", "agi": "ЛОВ", "int": "ИНТ"}


static func mult(atk_el: String, def_el: String) -> float:
	if def_el in STRONG.get(atk_el, []):
		return 1.6
	if atk_el in STRONG.get(def_el, []):
		return 0.6
	if atk_el == def_el and atk_el != "none":
		return 0.5
	return 1.0


static func stack_limit(id: String) -> int:
	match ITEMS[id].get("kind", ""):
		"ammo":
			return 60
		"mat":
			return 40
		"goods":
			return 25
	return 20


static func item_desc(id: String) -> String:
	var it: Dictionary = ITEMS[id]
	if it.has("desc"):
		return it["desc"]
	if it.get("kind", "") == "mat":
		return "Материал для крафта. Продаётся за %d мон." % it["price"]
	var parts := []
	if it.has("atk"):
		parts.append("Атака +%d" % it["atk"])
	if it.has("def"):
		parts.append("Защита +%d" % it["def"])
	if it.has("el"):
		parts.append("стихия: " + ELEM[it["el"]][0])
	for s in ["str", "agi", "int"]:
		if it.has(s):
			parts.append("%s +%d" % [STAT_NAMES[s], it[s]])
	var slot := SLOT_NAMES
	return "%s: %s" % [slot[it["slot"]], ", ".join(parts)]


# ===================== снаряжение в духе MMO =====================
# редкость: имя, цвет, множитель силы, число доп. свойств
const RAR := [
	["Хлам", "#8a8a8a", 0.6, 0],
	["Обычный", "#3a3448", 1.0, 0],
	["Необычный", "#1e9a2a", 1.15, 1],
	["Редкий", "#2a62d0", 1.3, 2],
	["Эпический", "#9a32d0", 1.5, 3],
	["Легендарный", "#e07010", 1.8, 4],
]
const SLOTS := ["head", "neck", "chest", "belt", "legs", "feet", "ring", "weapon"]
const SLOT_NAMES := {"head": "Голова", "neck": "Шея", "chest": "Грудь", "belt": "Пояс", "legs": "Ноги", "feet": "Ступни", "ring": "Палец", "weapon": "Оружие"}
# g — род: 0 муж., 1 жен., 2 ср., 3 мн.ч.; atk/def — базовая сила; остальное — доп. характеристики
const BASES := {
	"sword": {"slot": "weapon", "n": "меч", "g": 0, "atk": 3.0},
	"axe": {"slot": "weapon", "n": "топор", "g": 0, "atk": 3.5},
	"staff": {"slot": "weapon", "n": "посох", "g": 0, "atk": 2.0, "int": 1.0},
	"dagger": {"slot": "weapon", "n": "кинжал", "g": 0, "atk": 2.4, "agi": 1.0},
	"helm": {"slot": "head", "n": "шлем", "g": 0, "def": 1.0},
	"hood": {"slot": "head", "n": "капюшон", "g": 0, "def": 0.6, "int": 0.6},
	"mail": {"slot": "chest", "n": "доспех", "g": 0, "def": 2.0},
	"robe": {"slot": "chest", "n": "мантия", "g": 1, "def": 1.2, "int": 1.0},
	"jerkin": {"slot": "chest", "n": "куртка", "g": 1, "def": 1.5, "agi": 0.6},
	"belt": {"slot": "belt", "n": "пояс", "g": 0, "def": 0.6, "str": 0.5},
	"greaves": {"slot": "legs", "n": "поножи", "g": 3, "def": 1.4},
	"pants": {"slot": "legs", "n": "штаны", "g": 3, "def": 1.0, "agi": 0.6},
	"boots": {"slot": "feet", "n": "сапоги", "g": 3, "def": 0.9},
	"ring": {"slot": "ring", "n": "кольцо", "g": 2},
	"amulet": {"slot": "neck", "n": "амулет", "g": 0},
	"spear": {"slot": "weapon", "n": "копьё", "g": 2, "atk": 3.2, "str": 0.4},
	"bow": {"slot": "weapon", "n": "лук", "g": 0, "atk": 2.7, "agi": 1.0, "ranged": true},
}
const PREFIX := [
	[1, ["Медный", "Медная", "Медное", "Медные"]],
	[4, ["Железный", "Железная", "Железное", "Железные"]],
	[7, ["Стальной", "Стальная", "Стальное", "Стальные"]],
	[10, ["Мифриловый", "Мифриловая", "Мифриловое", "Мифриловые"]],
	[13, ["Звёздный", "Звёздная", "Звёздное", "Звёздные"]],
	[18, ["Обсидиановый", "Обсидиановая", "Обсидиановое", "Обсидиановые"]],
	[25, ["Рунический", "Руническая", "Руническое", "Рунические"]],
	[32, ["Драконий", "Драконья", "Драконье", "Драконьи"]],
	[40, ["Небесный", "Небесная", "Небесное", "Небесные"]],
]
const JUNK := ["Потрёпанный", "Потрёпанная", "Потрёпанное", "Потрёпанные"]
const AFFIX := {"str": "силы", "agi": "ловкости", "int": "мудрости", "hp": "медведя", "crit": "ястреба", "def": "стойкости"}
const STAT_LABEL := {"atk": "Атака", "def": "Защита", "str": "Сила", "agi": "Ловкость", "int": "Интеллект", "hp": "Здоровье", "mp": "Мана", "crit": "Крит %"}
const STAT_ORDER := ["atk", "def", "str", "agi", "int", "hp", "mp", "crit"]


# иконка для обычного (не экипировочного) предмета: [вид, цвет]
# ===================== комплекты (сеты) =====================
const SETS := {
	"lake": {"name": "Убор Поозерья", "zone": "route", "main": "agi", "col": "#3a8ad0",
		"pieces": {"hood": "Капюшон Поозерья", "jerkin": "Куртка Поозерья", "pants": "Штаны Поозерья", "boots": "Лапти Поозерья", "ring": "Кольцо Поозерья"},
		"bonus": [[2, {"hp": 12}, "+12 Здоровье"], [3, {"agi": 2}, "+2 Ловкость"], [5, {"agi": 3, "crit": 4}, "+3 Ловкость, +4% крит"]]},
	"wind": {"name": "Облачение Пущевика", "zone": "forest", "main": "agi", "col": "#3aa890",
		"pieces": {"hood": "Капюшон Пущевика", "jerkin": "Куртка Пущевика", "pants": "Штаны Пущевика", "boots": "Сапоги Пущевика", "dagger": "Нож Пущевика"},
		"bonus": [[2, {"agi": 2}, "+2 Ловкость"], [3, {"def": 3}, "+3 Защита"], [5, {"agi": 4, "crit": 8}, "+4 Ловкость, +8% крит"]]},
	"stone": {"name": "Доспех Волата", "zone": "cave", "main": "str", "col": "#9a8468",
		"pieces": {"helm": "Шлем Волата", "mail": "Доспех Волата", "greaves": "Поножи Волата", "belt": "Пояс Волата", "axe": "Секира Волата"},
		"bonus": [[2, {"def": 4}, "+4 Защита"], [3, {"str": 3}, "+3 Сила"], [5, {"str": 4, "hp": 40}, "+4 Сила, +40 Здоровье"]]},
	"fog": {"name": "Регалии Гольшанского мага", "zone": "tower", "main": "int", "col": "#7a5ad0",
		"pieces": {"staff": "Посох Гольшанского мага", "robe": "Мантия Гольшанского мага", "hood": "Колпак Гольшанского мага", "amulet": "Амулет Гольшанского мага", "ring": "Перстень Гольшанского мага"},
		"bonus": [[2, {"int": 3}, "+3 Интеллект"], [3, {"hp": 25}, "+25 Здоровье"], [5, {"int": 6, "crit": 5}, "+6 Интеллект, +5% крит"]]},
	"narach": {"name": "Снаряжение Нарочанского ловчего", "zone": "ash1", "main": "agi", "col": "#d07a30",
		"pieces": {"hood": "Капюшон ловчего", "jerkin": "Куртка ловчего", "belt": "Пояс ловчего", "boots": "Сапоги ловчего", "dagger": "Кинжал ловчего"},
		"bonus": [[2, {"agi": 4}, "+4 Ловкость"], [3, {"atk": 6}, "+6 Атака"], [5, {"agi": 7, "crit": 10}, "+7 Ловкость, +10% крит"]]},
	"braslav": {"name": "Латы Браславского витязя", "zone": "ash2", "main": "str", "col": "#c04a3a",
		"pieces": {"sword": "Меч витязя", "helm": "Шелом витязя", "mail": "Кольчуга витязя", "greaves": "Поножи витязя", "boots": "Сапоги витязя"},
		"bonus": [[2, {"def": 8}, "+8 Защита"], [3, {"str": 5}, "+5 Сила"], [5, {"str": 8, "hp": 90}, "+8 Сила, +90 Здоровье"]]},
	"zyuzya": {"name": "Одеяние Зюзи", "zone": "snow", "main": "int", "col": "#6ac0e8",
		"pieces": {"staff": "Посох Зюзи", "robe": "Шуба Зюзи", "hood": "Шапка Зюзи", "pants": "Порты Зюзи", "amulet": "Оберег Зюзи"},
		"bonus": [[2, {"int": 6}, "+6 Интеллект"], [3, {"def": 10}, "+10 Защита"], [5, {"int": 11, "hp": 80}, "+11 Интеллект, +80 Здоровье"]]},
	"krevo": {"name": "Наследие Крево", "zone": "ruins", "main": "str", "col": "#e0b030",
		"pieces": {"sword": "Меч Крево", "mail": "Панцирь Крево", "greaves": "Поножи Крево", "belt": "Пояс Крево", "amulet": "Печать Крево"},
		"bonus": [[2, {"atk": 10}, "+10 Атака"], [3, {"def": 12, "hp": 60}, "+12 Защита, +60 Здоровье"], [5, {"str": 10, "agi": 6, "crit": 10}, "+10 Сила, +6 Ловк., +10% крит"]]},
	"marsh": {"name": "Убор Ольманского знахаря", "zone": "forest", "area": "Ольманские болота", "main": "int", "col": "#53977f",
		"pieces": {"hood": "Шляпа Ольманского знахаря", "robe": "Накидка Ольманского знахаря", "boots": "Сапоги Ольманского знахаря", "amulet": "Оберег трясины", "staff": "Камышовый посох"},
		"bonus": [[2, {"mp": 10}, "+10 Мана"], [3, {"hp": 22}, "+22 Здоровье"], [5, {"int": 5, "def": 3}, "+5 Интеллект, +3 Защита"]]},
	"forge": {"name": "Доспех Солигорской кузни", "zone": "cave", "main": "str", "col": "#bd6945",
		"pieces": {"helm": "Шлем Солигорской кузни", "mail": "Панцирь Солигорской кузни", "boots": "Сапоги Солигорской кузни", "belt": "Клёпаный пояс кузнеца", "axe": "Топор Солигорской кузни"},
		"bonus": [[2, {"atk": 3}, "+3 Атака"], [3, {"def": 5}, "+5 Защита"], [5, {"str": 5, "hp": 30}, "+5 Сила, +30 Здоровье"]]},
	"stars": {"name": "Убор Звёздного дозора", "zone": "ruins", "main": "int", "col": "#988ce2",
		"pieces": {"hood": "Капюшон Звёздного дозора", "robe": "Мантия Звёздного дозора", "ring": "Кольцо Звёздного дозора", "amulet": "Подвеска Звёздного дозора", "staff": "Посох Звёздного дозора"},
		"bonus": [[2, {"mp": 20}, "+20 Мана"], [3, {"int": 8}, "+8 Интеллект"], [5, {"int": 12, "crit": 7}, "+12 Интеллект, +7% крит"]]},
}
