import 'package:echo_lexicon/translation_engine/dovahzul_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'large Unicode input and reverse rune lookup preserve word boundaries',
    () async {
      final engine = await DovahzulEngine.load();
      final source = List.filled(12000, 'dragon, неизвестно!\n').join();
      final missing = List.filled('неизвестно'.length, '□').join();
      final expected = List.filled(12000, 'dovah, $missing!\n').join();
      expect(engine.transcribeEnglish(source), expected);
      expect(engine.codec.encode('неизвестно!'), '$missing!');
      expect(engine.fromDovahzul('dovahЖ, dovah!'), '□□□□□□, dragon!');
      expect(
        engine.fromDovahzul(engine.codec.encode(expected)),
        List.filled(12000, 'dragon, $missing!\n').join(),
      );
      expect(
        engine.fromDovahzul(engine.codec.encode("zu'u")),
        engine.fromDovahzul("zu'u"),
      );
      expect(engine.fromDovahzul("zu'u"), 'i');
    },
  );

  test('bundled dictionary and bidirectional canon lookup', () async {
    final engine = await DovahzulEngine.load();
    expect(engine.englishRecords.length, greaterThan(6500));
    expect(engine.dragonRecords.length, greaterThan(4900));
    expect(engine.lookupDovahzul('dovah').single.status, '\u25cf');
    final translated = engine.fromEnglish('dragon, world!');
    expect(translated.transcription, 'dovah, lein!');
    expect(translated.runes, engine.codec.encode('dovah, lein!'));
    expect(engine.fromDovahzul(engine.codec.encode('dovah')), 'dragon');
    expect(engine.fromDovahzul('dovah'), 'dragon');
    final codes = RuneCodec.clipboardCodes(engine.codec.encode('dovah!'));
    expect(codes, 'U+E004U+E013U+E01DU+E002!');
    expect(engine.fromDovahzul(codes), 'dragon!');
    expect(
      engine.transcribeEnglish('Александр, Clara, Dragon'),
      'Aleksandr, Klara, dovah',
    );
  });

  test('unknowns, separators, ambiguous meanings and edited transcription', () async {
    final engine = await DovahzulEngine.load();
    expect(
      engine.fromEnglish('unknownfoobar!').transcription,
      '${List.filled(13, '□').join()}!',
    );
    expect(engine.fromEnglish('дракон, dragon').transcription, '□□□□□□, dovah');
    expect(engine.fromDovahzul('дова!'), '□□□□!');
    expect(engine.fromEnglish('the').transcription, 'fin');
    final sentence = engine.transcribeEnglish(
      'The morning sun rose slowly over the quiet town. Birds sang in the trees.',
    );
    expect(sentence, startsWith('fin feyl krein alok'));
    expect(sentence, isNot(contains('□')));
    expect(engine.transcribeEnglish('A rose'), 'aan peyt');
    expect(
      engine.runesFromEditedTranscription('aa u\'u uu 🐉!'),
      '${String.fromCharCode(0xe001)} ${String.fromCharCode(0xe01b)} ${String.fromCharCode(0xe01b)} □!',
    );
    expect(engine.codec.decode(engine.codec.encode('dovah!')), 'dovah!');
    expect(engine.codec.encode('ж'), '□');
  });
}
