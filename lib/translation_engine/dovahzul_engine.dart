import 'dart:convert';

import 'package:flutter/services.dart';

const unknownElement = '□';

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

  static bool _separator(int code) =>
      code == 32 ||
      code == 9 ||
      code == 10 ||
      code == 13 ||
      (code >= 33 && code <= 47 && code != 39) ||
      (code >= 58 && code <= 64) ||
      (code >= 91 && code <= 96 && code != 95) ||
      (code >= 123 && code <= 126);

  String encode(String transcription) {
    final output = StringBuffer();
    final input = transcription.toLowerCase();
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
        output.write(unknownElement);
        i += code >= 0xd800 && code <= 0xdbff && i + 1 < input.length ? 2 : 1;
      } else {
        output.write(_toRune[match]);
        i += match.length;
      }
    }
    return output.toString();
  }

  String decode(String runes) {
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
  }

  static const assetPath = 'assets/data/dovahzul/full_dictionary.json';
  final List<DictionaryRecord> englishRecords;
  final List<DictionaryRecord> dragonRecords;
  final RuneCodec codec = RuneCodec();
  final Map<String, List<DictionaryRecord>> _english = {};
  final Map<String, List<DictionaryRecord>> _dragon = {};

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
    final meanings = <String>{};
    for (final record in records.where(
      (record) => _rank(record.status) == best,
    )) {
      final text = record.options.single.replaceAll(RegExp(r'[.!]$'), '');
      for (final meaning in text.split(RegExp(r'[,/]'))) {
        final candidate = meaning.trim().toLowerCase();
        if (RegExp(r'^[a-z]+$').hasMatch(candidate) &&
            lookupEnglish(candidate).any(
              (entry) =>
                  entry.part == record.part && entry.options.contains(word),
            )) {
          meanings.add(candidate);
        }
      }
    }
    return meanings.length == 1 ? meanings.single : unknownElement;
  }

  static final _words = RegExp(
    r"[\p{L}\p{N}]+(?:['’-][\p{L}\p{N}]+)*|[^\p{L}\p{N}]+",
    unicode: true,
  );

  String _convert(String text, String Function(String) translate) {
    final output = StringBuffer();
    for (final match in _words.allMatches(text)) {
      final token = match.group(0)!;
      if (RegExp(r"^[A-Za-z]+(?:['-][A-Za-z]+)*$").hasMatch(token)) {
        output.write(translate(token.toLowerCase()));
      } else if (RegExp(r'^[^\p{L}\p{N}]+$', unicode: true).hasMatch(token)) {
        output.write(token);
      } else {
        output.write(unknownElement);
      }
    }
    return output.toString();
  }

  TranslationResult fromEnglish(String text) {
    final transcription = _convert(text, _forwardWord);
    return TranslationResult(transcription, codec.encode(transcription));
  }

  String fromDovahzul(String input) =>
      _convert(codec.decode(input), _reverseWord);

  String runesFromEditedTranscription(String input) => codec.encode(input);
}
