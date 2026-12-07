const unknownElement = '□';

final _letter = RegExp(r'\p{L}', unicode: true);
final _word = RegExp(
  r"^\p{L}[\p{L}\p{M}]*(?:['’-]\p{L}[\p{L}\p{M}]*)*$",
  unicode: true,
);
final _capital = RegExp(r'^\p{Lu}', unicode: true);

String unknownWord(String token) {
  final letters = _letter.allMatches(token).length;
  return List.filled(letters == 0 ? 1 : letters, unknownElement).join();
}

String? transcribeName(String token) {
  if (!_capital.hasMatch(token) || !_word.hasMatch(token)) return null;
  final output = StringBuffer();
  for (final rune in token.runes) {
    final char = String.fromCharCode(rune).toLowerCase();
    final mapped = _romanization[char];
    if (mapped != null) {
      output.write(mapped);
    } else if (RegExp(r"^[a-z'’-]$").hasMatch(char)) {
      output.write(char);
    } else if (rune < 0x300 || rune > 0x36f) {
      return null;
    }
  }
  final text = output.toString();
  return RegExp(r'^[a-z]').hasMatch(text)
      ? '${text[0].toUpperCase()}${text.substring(1)}'
      : null;
}

const _romanization = {
  'а': 'a',
  'б': 'b',
  'в': 'v',
  'г': 'g',
  'д': 'd',
  'е': 'e',
  'ё': 'yo',
  'ж': 'zh',
  'з': 'z',
  'и': 'i',
  'й': 'y',
  'к': 'k',
  'л': 'l',
  'м': 'm',
  'н': 'n',
  'о': 'o',
  'п': 'p',
  'р': 'r',
  'с': 's',
  'т': 't',
  'у': 'u',
  'ф': 'f',
  'х': 'kh',
  'ц': 'ts',
  'ч': 'ch',
  'ш': 'sh',
  'щ': 'shch',
  'ъ': '',
  'ы': 'y',
  'ь': '',
  'э': 'e',
  'ю': 'yu',
  'я': 'ya',
  'ä': 'ae',
  'ö': 'oe',
  'ü': 'ue',
  'ß': 'ss',
  'á': 'a',
  'à': 'a',
  'â': 'a',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'í': 'i',
  'ó': 'o',
  'ú': 'u',
  'ñ': 'n',
  'ç': 's',
};
