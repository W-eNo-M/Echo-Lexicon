import hashlib
import json
import pathlib
import re
import zipfile

ROOT = pathlib.Path(__file__).resolve().parents[2]
UI_SOURCE = ROOT / 'lib/ui/lexicon_services.dart'
OUTPUT = ROOT / 'language_packs'
ENGINE_VERSION = '1.0.0'

UI = {
    'ru-RU': {
        'appTitle': 'Echo Lexicon',
        'echo': 'Echo',
        'lexicon': 'ЛЕКСИКОН',
        'dovahzul': 'Довахул',
        'falmer': 'Фалмер',
        'daedric': 'Даэдрический',
        'dwemer': 'Двемер',
        'settings': 'Настройки',
        'backHome': 'Вернуться на главную',
        'closeSettings': 'Закрыть настройки',
        'welcome': 'Добро пожаловать в Echo Lexicon',
        'firstRunBody': 'Английский является языком системы по умолчанию. Другие языки интерфейса и ввода можно загрузить и установить вручную в настройках.',
        'languageArchives': 'Языковые архивы',
        'continue': 'Продолжить',
        'soon': 'Скоро',
        'toFocus': 'Перевести на довахул',
        'fromFocus': 'Перевести с довахула',
        'enterText': 'Введите текст',
        'transcription': 'Транскрипция',
        'runicInscription': 'Руническая надпись',
        'reverseInput': 'Руническая надпись / Транскрипция',
        'yourLanguage': 'Ваш язык',
        'copy': 'Копировать',
        'copyRuneCodes': 'Копировать коды рун',
        'systemLanguage': 'Язык системы',
        'downloadArchive': 'Скачать языковой архив',
        'installArchive': 'Установить языковой архив',
        'removeArchive': 'Удалить языковой архив',
        'about': 'О приложении',
        'aboutBody': 'Автономный лексикон языков Скайрима.',
        'repository': 'Открыть на GitHub',
        'noArchives': 'Языковые архивы не установлены.',
        'switchEnglish': 'Переключить на английский?',
        'switchEnglishBody': 'После удаления активного архива языком системы станет английский.',
        'cancel': 'Отмена',
        'close': 'Закрыть',
    },
    'de-DE': {
        'appTitle': 'Echo Lexicon',
        'echo': 'Echo',
        'lexicon': 'LEXIKON',
        'dovahzul': 'Dovahzul',
        'falmer': 'Falmer',
        'daedric': 'Daedrisch',
        'dwemer': 'Dwemer',
        'settings': 'Einstellungen',
        'backHome': 'Zur Startseite',
        'closeSettings': 'Einstellungen schließen',
        'welcome': 'Willkommen bei Echo Lexicon',
        'firstRunBody': 'Englisch ist die Standardsystemsprache. Weitere Oberflächen- und Eingabesprachen können in den Einstellungen manuell heruntergeladen und installiert werden.',
        'languageArchives': 'Spracharchive',
        'continue': 'Weiter',
        'soon': 'Bald',
        'toFocus': 'Ins Dovahzul übersetzen',
        'fromFocus': 'Aus dem Dovahzul übersetzen',
        'enterText': 'Text eingeben',
        'transcription': 'Transkription',
        'runicInscription': 'Runeninschrift',
        'reverseInput': 'Runeninschrift / Transkription',
        'yourLanguage': 'Ihre Sprache',
        'copy': 'Kopieren',
        'copyRuneCodes': 'Runen-Codepunkte kopieren',
        'systemLanguage': 'Systemsprache',
        'downloadArchive': 'Spracharchiv herunterladen',
        'installArchive': 'Spracharchiv installieren',
        'removeArchive': 'Spracharchiv entfernen',
        'about': 'Über die Anwendung',
        'aboutBody': 'Offline-Lexikon für die Sprachen aus Skyrim.',
        'repository': 'Auf GitHub öffnen',
        'noArchives': 'Es sind keine Spracharchive installiert.',
        'switchEnglish': 'Zu Englisch wechseln?',
        'switchEnglishBody': 'Nach dem Entfernen des aktiven Archivs wird Englisch zur Systemsprache.',
        'cancel': 'Abbrechen',
        'close': 'Schließen',
    },
}

WORDS = {
    'ru-RU': {
        'hello': 'привет', 'world': 'мир', 'dragon': 'дракон', 'language': 'язык',
        'book': 'книга', 'power': 'сила', 'force': 'сила', 'mind': 'разум',
        'body': 'тело', 'life': 'жизнь', 'death': 'смерть', 'love': 'любовь',
        'night': 'ночь', 'day': 'день', 'sun': 'солнце', 'moon': 'луна',
        'fire': 'огонь', 'water': 'вода', 'ice': 'лёд', 'stone': 'камень',
        'iron': 'железо', 'steel': 'сталь', 'gold': 'золото', 'word': 'слово',
        'truth': 'правда', 'warrior': 'воин', 'friend': 'друг', 'enemy': 'враг',
        'peace': 'покой', 'war': 'война', 'king': 'король', 'queen': 'королева',
        'house': 'дом', 'road': 'дорога', 'river': 'река', 'mountain': 'гора',
        'sky': 'небо', 'earth': 'земля', 'light': 'свет', 'darkness': 'тьма',
        'shadow': 'тень', 'blood': 'кровь', 'bone': 'кость', 'soul': 'душа',
        'spirit': 'дух', 'voice': 'голос', 'name': 'имя', 'time': 'время',
        'wind': 'ветер', 'snow': 'снег', 'rain': 'дождь', 'storm': 'буря',
        'animal': 'животное', 'bird': 'птица', 'wolf': 'волк', 'horse': 'лошадь',
        'bread': 'хлеб', 'food': 'еда', 'drink': 'напиток', 'heart': 'сердце',
        'hand': 'рука', 'eye': 'глаз', 'head': 'голова', 'foot': 'нога',
        'man': 'человек', 'woman': 'женщина', 'child': 'ребёнок', 'people': 'люди',
        'good': 'хороший', 'bad': 'плохой', 'great': 'огромный', 'small': 'малый',
        'big': 'большой', 'new': 'новый', 'old': 'старый', 'true': 'истинный',
        'strong': 'сильный', 'brave': 'храбрый', 'wise': 'мудрый', 'free': 'свободный',
        'go': 'идти', 'come': 'приходить', 'see': 'видеть', 'know': 'знать',
        'speak': 'говорить', 'write': 'писать', 'read': 'читать', 'fight': 'сражаться',
        'live': 'жить', 'die': 'умереть', 'find': 'находить',
        'give': 'давать', 'take': 'брать', 'make': 'делать', 'break': 'ломать',
        'burn': 'гореть', 'guide': 'вести', 'serve': 'служить', 'protect': 'защищать',
        'yes': 'да', 'no': 'нет', 'and': 'и', 'or': 'или', 'not': 'не',
        'in': 'в', 'on': 'на', 'with': 'с', 'of': 'из', 'to': 'к',
        'from': 'от', 'for': 'для', 'the': 'этот', 'i': 'я',
        'you': 'ты', 'he': 'он', 'she': 'она', 'we': 'мы', 'they': 'они',
        'a': 'некий',
        'my': 'мой', 'your': 'твой', 'our': 'наш', 'this': 'это', 'that': 'то',
        'one': 'один', 'two': 'два', 'three': 'три', 'four': 'четыре', 'five': 'пять',
        'six': 'шесть', 'seven': 'семь', 'eight': 'восемь', 'nine': 'девять', 'ten': 'десять',
        'today': 'сегодня', 'tomorrow': 'завтра', 'yesterday': 'вчера', 'now': 'сейчас',
        'never': 'никогда', 'always': 'всегда', 'here': 'здесь', 'there': 'там',
        'north': 'север', 'south': 'юг', 'east': 'восток', 'west': 'запад',
    },
    'de-DE': {
        'hello': 'hallo', 'world': 'Welt', 'dragon': 'Drache', 'language': 'Sprache',
        'book': 'Buch', 'power': 'Macht', 'force': 'Kraft', 'mind': 'Verstand',
        'body': 'Körper', 'life': 'Leben', 'death': 'Tod', 'love': 'Liebe',
        'night': 'Nacht', 'day': 'Tag', 'sun': 'Sonne', 'moon': 'Mond',
        'fire': 'Feuer', 'water': 'Wasser', 'ice': 'Eis', 'stone': 'Stein',
        'iron': 'Eisen', 'steel': 'Stahl', 'gold': 'Gold', 'word': 'Wort',
        'truth': 'Wahrheit', 'warrior': 'Krieger', 'friend': 'Freund', 'enemy': 'Feind',
        'peace': 'Frieden', 'war': 'Krieg', 'king': 'König', 'queen': 'Königin',
        'house': 'Haus', 'road': 'Straße', 'river': 'Fluss', 'mountain': 'Berg',
        'sky': 'Himmel', 'earth': 'Erde', 'light': 'Licht', 'darkness': 'Dunkelheit',
        'shadow': 'Schatten', 'blood': 'Blut', 'bone': 'Knochen', 'soul': 'Seele',
        'spirit': 'Geist', 'voice': 'Stimme', 'name': 'Name', 'time': 'Zeit',
        'wind': 'Wind', 'snow': 'Schnee', 'rain': 'Regen', 'storm': 'Sturm',
        'animal': 'Tier', 'bird': 'Vogel', 'wolf': 'Wolf', 'horse': 'Pferd',
        'bread': 'Brot', 'food': 'Essen', 'drink': 'Getränk', 'heart': 'Herz',
        'hand': 'Hand', 'eye': 'Auge', 'head': 'Kopf', 'foot': 'Fuß',
        'man': 'Mann', 'woman': 'Frau', 'child': 'Kind', 'people': 'Menschen',
        'good': 'gut', 'bad': 'schlecht', 'great': 'gewaltig', 'small': 'klein',
        'big': 'groß', 'new': 'neu', 'old': 'alt', 'true': 'wahr',
        'strong': 'stark', 'brave': 'tapfer', 'wise': 'weise', 'free': 'frei',
        'go': 'gehen', 'come': 'kommen', 'see': 'sehen', 'know': 'wissen',
        'speak': 'sprechen', 'write': 'schreiben', 'read': 'lesen', 'fight': 'kämpfen',
        'live': 'leben', 'die': 'sterben', 'find': 'finden',
        'give': 'geben', 'take': 'nehmen', 'make': 'machen', 'break': 'brechen',
        'burn': 'brennen', 'guide': 'führen', 'serve': 'dienen', 'protect': 'schützen',
        'yes': 'ja', 'no': 'nein', 'and': 'und', 'or': 'oder', 'not': 'nicht',
        'in': 'in', 'on': 'auf', 'with': 'mit', 'of': 'von', 'to': 'zu',
        'from': 'aus', 'for': 'für', 'the': 'der', 'a': 'ein', 'i': 'ich',
        'you': 'du', 'he': 'er', 'she': 'sie', 'we': 'wir', 'they': 'jene',
        'my': 'mein', 'your': 'dein', 'our': 'unser', 'this': 'dies', 'that': 'das',
        'one': 'eins', 'two': 'zwei', 'three': 'drei', 'four': 'vier', 'five': 'fünf',
        'six': 'sechs', 'seven': 'sieben', 'eight': 'acht', 'nine': 'neun', 'ten': 'zehn',
        'today': 'heute', 'tomorrow': 'morgen', 'yesterday': 'gestern', 'now': 'jetzt',
        'never': 'nie', 'always': 'immer', 'here': 'hier', 'there': 'dort',
        'north': 'Norden', 'south': 'Süden', 'east': 'Osten', 'west': 'Westen',
    },
}

SOURCE = {
    'ru-RU': 'Echo Lexicon project-created Russian lexical table; finite common-word coverage, no third-party corpus',
    'de-DE': 'Echo Lexicon project-created German lexical table; finite common-word coverage, no third-party corpus',
}
ALIASES = {
    'ru-RU': {
        'hello': 'здравствуйте здраствуйте здравствуй приветик приветы приветствую салют',
        'dragon': 'дракона дракону драконом драконе драконы драконов драконам драконами драконах',
        'world': 'мира миру миром мире миры миров',
        'friend': 'друга другу другом друге друзья друзей друзьям подруга',
        'book': 'книги книгу книге книг книгой книгам',
        'language': 'языка языке языки языков языком',
        'word': 'слова слову словом слове слов словами',
        'fire': 'огня огню огнём огнем огне огни пламя',
        'water': 'воды воде воду водой водою',
        'night': 'ночи ночью ночей',
        'day': 'дня дню днём днем дни дней',
        'city': 'города городу городом городе городов',
        'forest': 'леса лесу лесом лесов',
        'sea': 'моря морю морем море морей',
        'love': 'любви любовью люблю любишь любить',
        'know': 'знаю знаешь знает знаем знают',
        'see': 'вижу видишь видит видим видят',
        'speak': 'говорю говоришь говорит говорим говорят',
        'thank': 'спасибо благодарю благодарить',
    },
    'de-DE': {
        'hello': 'hi hey moin servus hallöchen halloechen',
        'dragon': 'drachen drachens',
        'world': 'welten',
        'friend': 'freunde freundes freunden freundin freundinnen',
        'book': 'bücher buecher buches büchern buechern',
        'language': 'sprachen',
        'word': 'worte wörter woerter wortes worten',
        'fire': 'feuers flamme flammen',
        'water': 'wassers wässer waesser',
        'night': 'nächte naechte nächten naechten',
        'day': 'tage tagen tages',
        'city': 'städte staedte städten staedten',
        'forest': 'wälder waelder waldes waeldern wäldern',
        'sea': 'meere meeres',
        'love': 'lieben liebe liebst liebt liebte',
        'know': 'weiß weiss weißt wisst wusste',
        'see': 'sehe siehst sieht sehen seht',
        'speak': 'spreche sprichst spricht sprecht gesprochen',
        'thank': 'danke danken dankst dankt',
    },
}
EXTRA = {
    'ru-RU': {'city': 'город', 'forest': 'лес', 'sea': 'море', 'thank': 'спасибо',
              'victory': 'победа', 'quest': 'задание',
              'sword': 'меч', 'shield': 'щит', 'castle': 'замок', 'village': 'деревня'},
    'de-DE': {'city': 'Stadt', 'forest': 'Wald', 'sea': 'Meer', 'thank': 'Danke',
              'welcome': 'willkommen', 'victory': 'Sieg', 'quest': 'Aufgabe',
              'sword': 'Schwert', 'shield': 'Schild', 'castle': 'Burg', 'village': 'Dorf'},
}
CONJUNCTIONS = {
    'ru-RU': {
        'while': 'пока', 'over': 'над', 'across': 'через', 'along': 'вдоль',
        'below': 'внизу', 'through': 'через', 'at': 'у', 'as': 'как',
        'but': 'но', 'because': 'потому', 'during': 'во', 'into': 'в',
        'onto': 'на', 'upon': 'на', 'toward': 'к', 'under': 'под',
        'until': 'до', 'unless': 'если', 'without': 'без', 'within': 'в',
        'than': 'чем', 'then': 'тогда', 'so': 'так', 'if': 'если',
        'although': 'хотя', 'though': 'хотя', 'since': 'с', 'when': 'когда',
        'where': 'где', 'who': 'кто', 'which': 'который', 'these': 'эти',
        'those': 'те', 'one': 'один', 'all': 'всё', 'some': 'некоторые',
        'any': 'любой', 'each': 'каждый', 'every': 'каждый', 'both': 'оба',
        'either': 'либо', 'neither': 'ни', 'appear': 'казаться',
        'seem': 'казаться', 'self': 'себя', 'like': 'похоже',
        'this': 'это', 'that': 'что', 'way': 'образ', 'alive': 'оживал',
        'revive': 'оживал', 'make': 'заставлять', 'a': 'один',
    },
    'de-DE': {
        'while': 'während', 'over': 'über', 'across': 'über',
        'along': 'entlang', 'below': 'darunter', 'through': 'durch',
        'at': 'an', 'as': 'als', 'but': 'aber', 'because': 'weil',
        'during': 'während', 'into': 'in', 'onto': 'auf', 'upon': 'auf',
        'toward': 'zu', 'under': 'unter', 'until': 'bis',
        'unless': 'wenn', 'without': 'ohne', 'within': 'in',
        'than': 'als', 'then': 'dann', 'so': 'so', 'if': 'wenn',
        'although': 'obwohl', 'though': 'obwohl', 'since': 'seit',
        'when': 'wann', 'where': 'wo', 'who': 'wer', 'which': 'welche',
        'these': 'diese', 'those': 'jene', 'one': 'eins', 'all': 'alle',
        'some': 'einige', 'any': 'irgendwas', 'each': 'jeder',
        'every': 'jeder', 'both': 'beide', 'either': 'entweder',
        'neither': 'weder', 'appear': 'erscheinen', 'seem': 'scheinen',
        'self': 'sich', 'like': 'wie', 'this': 'dieser', 'that': 'das',
        'way': 'art', 'alive': 'lebendig', 'revive': 'erwachen',
        'make': 'machen', 'it': 'es', 'to': 'zum', 'her': 'ihre',
        'close': 'schloss', 'stream': 'strömen',
    },
}
CONJUNCTION_FORMS = {
    'ru-RU': {
        'and': 'а', 'but': 'а', 'with': 'со', 'along': 'по',
        'through': 'по', 'like': 'похоже', 'which': 'которые',
        'that': 'что', 'those': 'тех', 'this': 'этот',
        'one': 'одно', 'make': 'заставляют', 'seem': 'казаться',
        'somehow': 'каким-то', 'way': 'образом', 'revive': 'оживал', 'self': 'себе',
        'her': 'своей', 'their': 'свои', 'his': 'свой',
    },
    'de-DE': {
        'at': 'an', 'this': 'dieser dieser', 'through': 'durch',
        'appear': 'erscheinen', 'it': 'es', 'her': 'ihre',
        'self': 'sich', 'like': 'wie', 'to': 'zum',
        'close': 'schloss', 'stream': 'strömen',
    },
}
PARAGRAPH_WORDS = {
    'ru-RU': {
        'morning': 'утро', 'slow': 'медленный', 'rise': 'подниматься', 'quiet': 'тихий',
        'town': 'городок', 'cast': 'отбрасывать', 'warm': 'тёплый', 'golden': 'золотой',
        'roof': 'крыша', 'gentle': 'мягкий', 'wake': 'будить', 'street': 'улица',
        'below': 'внизу', 'sing': 'петь', 'cheerful': 'весёлый', 'tree': 'дерево',
        'melody': 'мелодия', 'drift': 'плыть', 'cool': 'прохладный', 'fresh': 'свежий',
        'air': 'воздух', 'breeze': 'ветерок', 'move': 'двигаться', 'empty': 'пустой',
        'rustle': 'шелестеть', 'leaf': 'лист', 'path': 'тропа', 'open': 'открывать',
        'window': 'окно', 'let': 'позволять', 'fill': 'наполнять', 'home': 'жилище',
        'pour': 'наливать', 'hot': 'горячий', 'cup': 'чашка', 'coffee': 'кофе',
        'prepare': 'готовиться', 'unlock': 'отпирать', 'door': 'дверь', 'shop': 'лавка',
        'gather': 'собирать', 'gradually': 'постепенно', 'familiar': 'знакомый',
        'sound': 'звук', 'footstep': 'шаг', 'friendly': 'дружеский', 'greeting': 'приветствие',
        'feel': 'чувствовать', 'simple': 'простой', 'peaceful': 'мирный', 'begin': 'начинать',
        'ordinary': 'обычный', 'calm': 'спокойный', 'hope': 'надежда', 'full': 'полный',
        'somehow': 'как-то', 'everything': 'всё', 'across': 'поперёк', 'along': 'вдоль',
        'over': 'над', 'while': 'пока',
    },
    'de-DE': {
        'morning': 'Morgen', 'slow': 'langsam', 'rise': 'steigen', 'quiet': 'still',
        'town': 'Kleinstadt', 'cast': 'werfen', 'warm': 'warm', 'golden': 'golden',
        'roof': 'Dach', 'gentle': 'sanft', 'wake': 'wecken', 'street': 'Straße',
        'below': 'darunter', 'sing': 'singen', 'cheerful': 'fröhlich', 'tree': 'Baum',
        'melody': 'Melodie', 'drift': 'treiben', 'cool': 'kühl', 'fresh': 'frisch',
        'air': 'Luft', 'breeze': 'Brise', 'move': 'bewegen', 'empty': 'leer',
        'rustle': 'rascheln', 'leaf': 'Blatt', 'path': 'Pfad', 'open': 'öffnen',
        'window': 'Fenster', 'let': 'lassen', 'fill': 'füllen', 'home': 'Heim',
        'pour': 'gießen', 'hot': 'heiß', 'cup': 'Tasse', 'coffee': 'Kaffee',
        'prepare': 'vorbereiten', 'unlock': 'aufschließen', 'door': 'Tür', 'shop': 'Laden',
        'gather': 'sammeln', 'gradually': 'allmählich', 'familiar': 'vertraut',
        'sound': 'Geräusch', 'footstep': 'Schritt', 'friendly': 'freundlich', 'greeting': 'Gruß',
        'feel': 'fühlen', 'simple': 'einfach', 'peaceful': 'friedlich', 'begin': 'beginnen',
        'ordinary': 'gewöhnlich', 'calm': 'ruhig', 'hope': 'Hoffnung', 'full': 'voll',
        'somehow': 'irgendwie', 'everything': 'alles', 'along': 'entlang', 'over': 'über',
        'while': 'während',
    },
}
PARAGRAPH_FORMS = {
    'ru-RU': {
        'morning': 'утреннее утренний утра утр', 'slow': 'медленно', 'rise': 'поднималось',
        'quiet': 'тихим тихо тихой', 'cast': 'отбрасывая', 'warm': 'тёплый теплый',
        'golden': 'золотой', 'roof': 'крыши', 'gentle': 'мягко лёгкий легкий', 'wake': 'будя',
        'street': 'улицы улицам', 'bird': 'птицы', 'sing': 'пели', 'cheerful': 'весело',
        'tree': 'деревьях', 'melody': 'мелодии', 'drift': 'плыли', 'cool': 'прохладном',
        'fresh': 'свежем', 'air': 'воздухе', 'move': 'гулял', 'empty': 'пустым',
        'rustle': 'шелестел', 'leaf': 'листьями', 'path': 'тротуаров тротуарам',
        'open': 'открыла', 'let': 'впуская', 'pour': 'налила', 'hot': 'горячую',
        'cup': 'чашку', 'prepare': 'готовясь', 'new': 'новому', 'unlock': 'отпер',
        'small': 'маленькой', 'shop': 'лавки', 'child': 'дети', 'gather': 'собирали',
        'familiar': 'знакомыми', 'sound': 'звуками', 'footstep': 'шагов',
        'friendly': 'дружеских', 'greeting': 'приветствий', 'simple': 'простое',
        'peaceful': 'мирное', 'begin': 'начало', 'ordinary': 'обычных',
        'calm': 'спокойным', 'full': 'полным', 'hope': 'надежды', 'their': 'их',
        'her': 'её ее', 'be': 'было',
    },
    'de-DE': {
        'sun': 'morgensonne', 'rise': 'stieg', 'quiet': 'stillen leise stiller',
        'cast': 'warf', 'warm': 'warmes', 'golden': 'goldenes', 'roof': 'dächer daecher',
        'wake': 'weckte erwachte', 'street': 'straßen strassen', 'bird': 'vögel voegel',
        'sing': 'sangen', 'tree': 'bäumen baeumen', 'melody': 'melodien', 'drift': 'zogen',
        'cool': 'kühle kuehle', 'fresh': 'frische', 'gentle': 'leichte',
        'empty': 'leeren', 'move': 'wehte', 'leaf': 'blätter blaetter',
        'rustle': 'raschelte', 'path': 'bürgersteige buergersteige',
        'open': 'öffnete oeffnete', 'let': 'ließ liess',
        'air': 'morgenluft', 'pour': 'goss', 'hot': 'heiße heisse', 'new': 'neuen',
        'prepare': 'vorbereitete', 'small': 'kleinen', 'shop': 'ladens', 'child': 'kinder',
        'gather': 'sammelten', 'familiar': 'vertrauten', 'sound': 'geräuschen geraeuschen',
        'footstep': 'schritten', 'friendly': 'freundlichen', 'greeting': 'grüßen gruessen',
        'feel': 'fühlte fuehlte', 'simple': 'einfacher', 'peaceful': 'friedlicher',
        'begin': 'anfang', 'ordinary': 'gewöhnlichen gewoehnlichen', 'full': 'voller',
        'the': 'die den dem des', 'an': 'eine einen einer eines einem',
        'her': 'ihr', 'his': 'seines',
    },
}
LICENSE = 'Created for Echo Lexicon; free to use and redistribute with this application'

META = {
    'ru-RU': ('Русский', SOURCE['ru-RU']),
    'de-DE': ('Deutsch', SOURCE['de-DE']),
}


def english_keys():
    text = UI_SOURCE.read_text(encoding='utf-8')
    block = text.split('const englishLabels = <String, String>{', 1)[1].split('};', 1)[0]
    return re.findall(r"'([A-Za-z0-9]+)':", block)


def reverse(words):
    result = {}
    for english, local in words.items():
        result.setdefault(local.lower(), english)
    return result


def payload(value):
    return json.dumps(value, ensure_ascii=False, separators=(',', ':'), sort_keys=True).encode('utf-8')


def write_archive(locale, keys):
    ui = {key: UI[locale][key] for key in keys}
    words = (
        WORDS[locale]
        | EXTRA[locale]
        | CONJUNCTIONS[locale]
        | PARAGRAPH_WORDS[locale]
    )
    from_english = dict(words)
    to_english = reverse(words)
    for english, variants in [
        *ALIASES[locale].items(),
        *CONJUNCTION_FORMS[locale].items(),
        *PARAGRAPH_FORMS[locale].items(),
    ]:
        for variant in variants.split():
            to_english.setdefault(variant, english)
    files = {
        'ui.json': ui,
        'to_english.json': to_english,
        'from_english.json': from_english,
    }
    encoded = {name: payload(data) for name, data in files.items()}
    display, source = META[locale]
    manifest = {
        'languageId': locale,
        'displayName': display,
        'packageVersion': '1.3.0',
        'schemaVersion': 1,
        'minEngineVersion': ENGINE_VERSION,
        'maxEngineVersion': ENGINE_VERSION,
        'license': LICENSE,
        'source': source,
        'files': {name: hashlib.sha256(data).hexdigest() for name, data in encoded.items()},
    }
    encoded['manifest.json'] = payload(manifest)
    OUTPUT.mkdir(parents=True, exist_ok=True)
    path = OUTPUT / f'{locale}.zip'
    with zipfile.ZipFile(path, 'w') as archive:
        for name in ['manifest.json', 'ui.json', 'to_english.json', 'from_english.json']:
            info = zipfile.ZipInfo(name, date_time=(2026, 1, 1, 0, 0, 0))
            info.compress_type = zipfile.ZIP_STORED
            info.create_system = 0
            info.external_attr = 0
            archive.writestr(info, encoded[name])
    print(f'{path.name}: {path.stat().st_size} bytes, {len(ui)} UI keys, {len(words)} words')


def main():
    keys = english_keys()
    for locale in ['ru-RU', 'de-DE']:
        missing = [key for key in keys if key not in UI[locale]]
        if missing:
            raise SystemExit(f'{locale} missing UI keys: {missing}')
        write_archive(locale, keys)


if __name__ == '__main__':
    main()
