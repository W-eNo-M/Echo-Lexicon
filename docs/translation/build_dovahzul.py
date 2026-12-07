import collections
import io
import json
import pathlib
import re

import pymupdf
from fontTools.ttLib import TTFont

ROOT = pathlib.Path(__file__).resolve().parents[2]
PDF = ROOT / 'docs/sources/dovahzul-print-dictionary-4th-edition.pdf'
OUT = ROOT / 'assets/data/dovahzul/full_dictionary.json'
FONT = ROOT / 'assets/fonts/dragon_runes_pua.ttf'
document = pymupdf.open(PDF)

labels = 'A14BDE29FGHI37JKLMNO8PQRSTU56VWXYZ'
transliterations = ('a', 'aa', 'ah', 'b', 'd', 'e', 'ei', 'ey', 'f', 'g', 'h', 'i', 'ii', 'ir', 'j', 'k', 'l', 'm', 'n', 'o', 'oo', 'p', 'q', 'r', 's', 't', 'u', 'uu', 'ur', 'v', 'w', 'x', 'y', 'z')
assert len(labels) == len(transliterations) == 34

font = TTFont(io.BytesIO(document.extract_font(9)[3]))
cmap = font.getBestCmap()
glyphs = [cmap[ord(label)] for label in labels]
assert len(set(glyphs)) == 34 and all(font['glyf'][glyph].numberOfContours != 0 for glyph in glyphs)
for table in font['cmap'].tables:
    if table.isUnicode():
        table.cmap = {0xe000 + i: glyph for i, glyph in enumerate(glyphs)}
font['name'].setName('Echo Lexicon Dragon Runes PUA', 1, 3, 1, 0x409)
font['name'].setName('Regular', 2, 3, 1, 0x409)
FONT.parent.mkdir(parents=True, exist_ok=True)
font.save(FONT)
check = TTFont(FONT)
assert [check.getGlyphID(check.getBestCmap()[0xe000+i]) for i in range(34)] == [font.getGlyphID(g) for g in glyphs]

english_pattern = re.compile(r'^(.+?) (adj\.|adv\.|conj\.|interj\.|n\.|num\.|pref\.|prep\.|pron\.|suff\.|v\.) (.+)\.$')
dragon_pattern = re.compile(r"^([a-z][a-z'-]*) ([A-Z0-9'-]+)$")
definition_pattern = re.compile(r'^(\u25cf|\u25cb|\u2014|\+)\s+(adj\.|adv\.|conj\.|interj\.|n\.|num\.|pref\.|prep\.|pron\.|suff\.|v\.)\s+(.+)$')
english = []
for i in range(178, 250):
    lines = [line.strip() for line in document[i].get_text().splitlines()]
    for n, line in enumerate(lines):
        if line.endswith('vomindoraan,') and n + 1 < len(lines):
            line += ' ' + lines[n + 1]
        match = english_pattern.fullmatch(line)
        if match:
            word, part, translations = match.groups()
            options = [item.strip() for item in translations.split(',')]
            if all(re.fullmatch(r"[a-z][a-z'-]*", option) for option in options):
                english.append([word.lower(), part, options, i + 1])

dragon = []
pending = None
for i in range(6, 178):
    for line in document[i].get_text().splitlines():
        line = line.strip()
        match = dragon_pattern.fullmatch(line)
        if match:
            pending = [match.group(1), i + 1]
            continue
        definition = definition_pattern.match(line)
        if definition and pending:
            status, part, meaning = definition.groups()
            dragon.append([pending[0], status, part, meaning, pending[1]])
            pending = None

entry = {
    'schema': 1,
    'source': 'docs/sources/dovahzul-print-dictionary-4th-edition.pdf',
    'sourceTitle': 'Dovahzul Dictionary, Fourth Edition, Thuum.org',
    'runePage': 6,
    'runes': [[f'U+{0xe000+i:04X}', label, transcription] for i, (label, transcription) in enumerate(zip(labels, transliterations))],
    'englishToDovahzul': english,
    'dovahzulToEnglish': dragon,
}
OUT.parent.mkdir(parents=True, exist_ok=True)
OUT.write_text(json.dumps(entry, ensure_ascii=False, separators=(',', ':')) + '\n', encoding='utf-8')
print(f'{len(english)} English records; {len(dragon)} Dovahzul records; {len(glyphs)} verified distinct rune glyphs')
