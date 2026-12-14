import 'dart:convert';

import 'package:flutter/services.dart';

import 'word_forms.dart';

export 'word_forms.dart' show unknownElement;

class DictionaryRecord {
  const DictionaryRecord(
    this.word,
    this.part,
    this.options,
    this.page, [
    this.status = '',
  ]);

  final String word;
  final String part;
  final List<String> options;
  final int page;
  final String status;
}

class TranslationResult {
  const TranslationResult(this.transcription, this.runes);

  final String transcription;
  final String runes;
}

class RuneCodec {
  static const labels = 'A14BDE29FGHI37JKLMNO8PQRSTU56VWXYZ';
  static const units = [
    'a',
    'aa',
    'ah',
    'b',
    'd',
    'e',
    'ei',
    'ey',
    'f',
    'g',
    'h',
    'i',
    'ii',
    'ir',
    'j',
    'k',
    'l',
    'm',
    'n',
    'o',
    'oo',
    'p',
    'q',
    'r',
    's',
    't',
    'u',
    'uu',
    'ur',
    'v',
    'w',
    'x',
    'y',
    'z',
  ];

  static final Map<String, String> _toRune = {
    for (var i = 0; i < units.length; i++)
      units[i]: String.fromCharCode(0xe000 + i),
    "u'u": String.fromCharCode(0xe01b),
  };
  static final Map<int, String> _fromRune = {
    for (var i = 0; i < units.length; i++) 0xe000 + i: units[i],
  };
  static final List<String> _ordered = _toRune.keys.toList()
    ..sort((a, b) => b.length.compareTo(a.length));
  static final _pieces = RegExp(
    r"[\p{L}\p{M}\p{N}\uE000-\uF8FF]+(?:['’-][\p{L}\p{M}\p{N}\uE000-\uF8FF]+)*|[\p{P}\s]|□|[^\p{L}\p{M}\p{N}\p{P}\s\uE000-\uF8FF□]+",
    unicode: true,
  );
  static final _latin = RegExp(r"^[a-zA-Z]+(?:['’-][a-zA-Z]+)*$");
  static final _punctuation = RegExp(r'^[\p{P}\s]+$', unicode: true);
  static final _runes = RegExp(r'[\uE000-\uE021]');
  static final _code = RegExp(
    r'U\+E0(?:[01][0-9A-F]|2[01])(?![0-9A-F])',
    caseSensitive: false,
  );

  static String clipboardCodes(String text) => text.replaceAllMapped(
    _runes,
    (match) => 'U+${match[0]!.codeUnitAt(0).toRadixString(16).toUpperCase()}',
  );

  static String fromClipboardCodes(String text) => text.replaceAllMapped(
    _code,
    (match) =>
        String.fromCharCode(int.parse(match[0]!.substring(2), radix: 16)),
  );

  static String transcriptionFromCodes(String text) =>
      decodeUnits(fromClipboardCodes(text));

  static int normalizedOffset(
    String text,
    int offset, {
    bool decodeCodes = false,
  }) {
    final end = offset.clamp(0, text.length);
    final prefix = text.substring(0, end);
    final normalized = decodeCodes
        ? transcriptionFromCodes(prefix)
        : fromClipboardCodes(prefix);
    return normalized.length;
  }

  static bool _separator(int code) =>
      code == 32 ||
      code == 9 ||
      code == 10 ||
      code == 13 ||
      (code >= 33 && code <= 47 && code != 39) ||
      (code >= 58 && code <= 64) ||
      (code >= 91 && code <= 96 && code != 95) ||
      (code >= 123 && code <= 126);

  String encode(String transcription) =>
      _pieces.allMatches(transcription).map((match) {
        final token = match[0]!;
        if (_punctuation.hasMatch(token)) return token;
        if (!_latin.hasMatch(token)) return unknownWord(token);
        return _encodeWord(token);
      }).join();

  String _encodeWord(String transcription) {
    final output = StringBuffer();
    final input = transcription.toLowerCase().replaceAll('’', "'");
    for (var i = 0; i < input.length;) {
      final code = input.codeUnitAt(i);
      if (_separator(code) || code == 0x25a1) {
        output.write(input[i++]);
        continue;
      }
      String? match;
      for (final unit in _ordered) {
        if (input.startsWith(unit, i)) {
          match = unit;
          break;
        }
      }
      if (match == null) {
        if (code != 39) return unknownWord(transcription);
        output.write(transcription[i++]);
      } else {
        output.write(_toRune[match]);
        i += match.length;
      }
    }
    return output.toString();
  }

  String decode(String runes) => decodeUnits(runes);

  static String decodeUnits(String runes) {
    final output = StringBuffer();
    var unknownRun = false;
    for (final code in runes.runes) {
      final decoded = _fromRune[code];
      if (decoded != null) {
        output.write(decoded);
        unknownRun = false;
      } else if (_separator(code) ||
          code == 39 ||
          code == 95 ||
          code == 0x25a1 ||
          (code >= 65 && code <= 90) ||
          (code >= 97 && code <= 122)) {
        output.writeCharCode(code);
        unknownRun = false;
      } else if (!unknownRun) {
        output.write(unknownElement);
        unknownRun = true;
      }
    }
    return output.toString();
  }
}

class DovahzulEngine {
  DovahzulEngine._(this.englishRecords, this.dragonRecords) {
    for (final entry in englishRecords) {
      _english.putIfAbsent(entry.word, () => []).add(entry);
    }
    for (final entry in dragonRecords) {
      _dragon.putIfAbsent(entry.word, () => []).add(entry);
    }
    for (final word in _dragon.keys) {
      _runeWords.putIfAbsent(codec.encode(word), () => []).add(word);
    }
  }

  static const assetPath = 'assets/data/dovahzul/full_dictionary.json';
  final List<DictionaryRecord> englishRecords;
  final List<DictionaryRecord> dragonRecords;
  final RuneCodec codec = RuneCodec();
  final Map<String, List<DictionaryRecord>> _english = {};
  final Map<String, List<DictionaryRecord>> _dragon = {};
  final Map<String, List<String>> _runeWords = {};

  static Future<DovahzulEngine> load({AssetBundle? bundle}) async {
    final data = await (bundle ?? rootBundle).loadString(assetPath);
    return DovahzulEngine.fromJson(data);
  }

  factory DovahzulEngine.fromJson(String json) {
    final data = jsonDecode(json) as Map<String, dynamic>;
    if (data['schema'] != 1) throw const FormatException('Dictionary schema');
    final english = (data['englishToDovahzul'] as List).map((raw) {
      final row = raw as List;
      return DictionaryRecord(
        row[0] as String,
        row[1] as String,
        (row[2] as List).cast<String>(),
        row[3] as int,
      );
    }).toList();
    final dragon = (data['dovahzulToEnglish'] as List).map((raw) {
      final row = raw as List;
      return DictionaryRecord(
        row[0] as String,
        row[2] as String,
        [row[3] as String],
        row[4] as int,
        row[1] as String,
      );
    }).toList();
    return DovahzulEngine._(english, dragon);
  }

  List<DictionaryRecord> lookupEnglish(String word) =>
      List.unmodifiable(_english[word.toLowerCase()] ?? const []);

  List<DictionaryRecord> lookupDovahzul(String word) =>
      List.unmodifiable(_dragon[word.toLowerCase()] ?? const []);

  static int _rank(String status) => switch (status) {
    '\u25cf' => 4,
    '\u25cb' => 3,
    '\u2014' => 2,
    '+' => 1,
    _ => 0,
  };

  String _forwardWord(String word) {
    final options = <String, int>{};
    for (final record in lookupEnglish(word)) {
      for (final option in record.options) {
        final matched = _dragon[option];
        if (matched == null || matched.isEmpty) continue;
        final samePart = matched.where((entry) => entry.part == record.part);
        final rank = samePart.isNotEmpty
            ? samePart
                  .map((entry) => _rank(entry.status))
                  .reduce((a, b) => a > b ? a : b)
            : matched
                  .map((entry) => _rank(entry.status))
                  .reduce((a, b) => a > b ? a : b);
        if (rank > (options[option] ?? 0)) options[option] = rank;
      }
    }
    if (options.isEmpty) return unknownElement;
    final best = options.values.reduce((a, b) => a > b ? a : b);
    final matches = options.keys.where((key) => options[key] == best).toList();
    return matches.length == 1 ? matches.single : unknownElement;
  }

  String _reverseWord(String word) {
    final records = lookupDovahzul(word);
    if (records.isEmpty) return unknownElement;
    final best = records
        .map((e) => _rank(e.status))
        .reduce((a, b) => a > b ? a : b);
    final indexed = <String>{};
    final firstGlosses = <String>{};
    for (final record in records.where(
      (record) => _rank(record.status) == best,
    )) {
      final text = record.options.single.replaceAll(RegExp(r'[.!]$'), '');
      final meanings = text.split(_senseSeparator);
      for (final (index, meaning) in meanings.indexed) {
        final candidate = meaning.trim().toLowerCase();
        if (!_gloss.hasMatch(candidate)) continue;
        if (index == 0) firstGlosses.add(candidate);
        if (lookupEnglish(candidate).any(
          (entry) => entry.part == record.part && entry.options.contains(word),
        )) {
          indexed.add(candidate);
        }
      }
    }
    if (indexed.length == 1) return indexed.single;
    if (firstGlosses.length == 1 &&
        (indexed.isEmpty || indexed.contains(firstGlosses.single))) {
      return firstGlosses.single;
    }
    return unknownElement;
  }

  static final _senseSeparator = RegExp(r'[,/;]');
  static final _gloss = RegExp(r"^[a-z]+(?:[ '-][a-z]+)*$");

  String _convert(String text, String Function(String) translate) {
    final output = StringBuffer();
    final cache = <String, String>{};
    for (final match in RuneCodec._pieces.allMatches(text)) {
      final token = match[0]!;
      output.write(
        RuneCodec._punctuation.hasMatch(token)
            ? token
            : cache.putIfAbsent(token, () => translate(token)),
      );
    }
    return output.toString();
  }

  static const _englishForms = {
    'a': 'an',
    'slowly': 'slow',
    'casting': 'cast',
    'rooftops': 'roof',
    'gently': 'gentle',
    'waking': 'wake',
    'streets': 'street',
    'birds': 'bird',
    'sang': 'sing',
    'cheerfully': 'cheerful',
    'trees': 'tree',
    'melodies': 'melody',
    'drifting': 'drift',
    'moved': 'move',
    'quietly': 'quiet',
    'leaves': 'leaf',
    'sidewalks': 'path',
    'opened': 'open',
    'letting': 'let',
    'poured': 'pour',
    'prepared': 'prepare',
    'unlocked': 'unlock',
    'children': 'child',
    'gathered': 'gather',
    'books': 'book',
    'came': 'come',
    'sounds': 'sound',
    'footsteps': 'footstep',
    'greetings': 'greeting',
    'felt': 'feel',
    'beginning': 'begin',
    'mornings': 'morning',
    'making': 'make',
    'risen': 'rise',
  };

  static const _preferred = {
    'the': 'fin',
    'sun': 'krein',
    'quiet': 'stiildus',
    'calm': 'stiildus',
    'cast': 'fustum',
    'of': 'se',
    'door': 'miiraad',
    'shop': 'jag',
    'a': 'aan',
    'an': 'aan',
    'and': 'ahrk',
    'but': 'nuz',
    'or': 'uv',
    'while': 'fod',
    'with': 'voth',
    'through': 'zeim',
    'across': 'yaav',
    'along': 'asamit',
    'below': 'atum',
    'over': 'avok',
    'at': 'ahst',
    'as': 'ol',
    'for': 'fah',
    'from': 'nol',
    'in': 'ko',
    'on': 'nau',
    'to': 'wah',
    'that': 'tol',
    'those': 'daar',
    'this': 'daar',
    'their': 'niist',
    'her': 'ek',
    'his': 'ok',
    'it': 'nii',
    'one': 'gein',
    'is': 'los',
    'are': 'los',
    'was': 'lost',
    'were': 'lost',
    'be': 'kos',
    'if': 'waan',
    'than': 'fein',
    'then': 'ruz',
    'because': 'dahik',
    'between': 'nix',
    'into': 'kotin',
    'under': 'neben',
    'without': 'vothni',
    'within': 'ko',
    'not': 'ni',
    'no': 'nid',
    'like': 'med',
    'way': 'ven',
    'seem': 'fon',
    'appear': 'genun',
    'alive': 'nahlaas',
    'revive': 'vokrii',
    'self': 'meyar',
  };

  String transcribeEnglish(
    String text, {
    String? Function(String)? lookupSource,
  }) {
    final risingSun = RegExp(r'\b(sun\s+)rose\b', caseSensitive: false);
    final input = lookupSource == null
        ? text.replaceAllMapped(risingSun, (m) => '${m[1]}rise')
        : text;
    return _convert(input, (token) {
      final english = lookupSource == null ? token : lookupSource(token);
      final word = english?.toLowerCase().replaceAll('’', "'");
      if (english != null &&
          word != null &&
          RuneCodec._latin.hasMatch(english)) {
        final lemma = _englishForms[word] ?? word;
        final translation = _preferred[lemma] ?? _forwardWord(lemma);
        if (translation != unknownElement) return translation;
      }
      final name =
          (lookupSource != null ? english != null : _english.containsKey(word))
          ? null
          : transcribeName(token);
      if (name == null) return unknownWord(token);
      return name.replaceAll('C', 'K').replaceAll('c', 'k');
    });
  }

  TranslationResult fromEnglish(String text) {
    final transcription = transcribeEnglish(text);
    return TranslationResult(transcription, codec.encode(transcription));
  }

  String fromDovahzul(String input, {String Function(String)? localize}) =>
      _convert(
        input.replaceAllMapped(
          RuneCodec._code,
          (match) =>
              String.fromCharCode(int.parse(match[0]!.substring(2), radix: 16)),
        ),
        (token) {
          final english = _reverseToken(token);
          if (english == unknownElement) {
            final decoded = _lettersInMixedRunes(token);
            return unknownWord(decoded);
          }
          final result = localize?.call(english) ?? english;
          return result.runes.every((rune) => rune == 0x25a1 || rune == 32)
              ? unknownWord(_lettersInMixedRunes(token))
              : result;
        },
      );

  String _lettersInMixedRunes(String token) => token.replaceAllMapped(
    RuneCodec._runes,
    (match) => codec.decode(match[0]!),
  );

  String _reverseToken(String token) {
    if (RuneCodec._latin.hasMatch(token)) {
      final word = token.toLowerCase().replaceAll('’', "'");
      if (_dragon.containsKey(word)) return _reverseWord(word);
      final match = _reverseRunes(codec.encode(word));
      return match == unknownElement ? transcribeName(token) ?? match : match;
    }
    if (!RuneCodec._runes.hasMatch(token)) return unknownElement;
    if (_runeWords.containsKey(token)) return _reverseRunes(token);
    final decoded = codec.decode(token);
    if (decoded.contains(unknownElement)) return unknownElement;
    return _reverseRunes(codec.encode(decoded));
  }

  String _reverseRunes(String runes) {
    final words = _runeWords[runes];
    if (words == null) return unknownElement;
    final meanings = words.map(_reverseWord).toSet();
    return meanings.length == 1 ? meanings.single : unknownElement;
  }

  String runesFromEditedTranscription(String input) => codec.encode(input);
}
