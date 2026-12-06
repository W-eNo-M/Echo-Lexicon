import 'package:echo_lexicon/translation_engine/dovahzul_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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
  });

  test('unknowns, separators, ambiguous meanings and edited transcription', () async {
    final engine = await DovahzulEngine.load();
    expect(engine.fromEnglish('unknownfoobar!').transcription, '□!');
    expect(engine.fromEnglish('дракон, dragon').transcription, '□, dovah');
    expect(engine.fromDovahzul('дова!'), '□!');
    expect(engine.fromEnglish('the').transcription, '□');
    expect(
      engine.runesFromEditedTranscription('aa u\'u uu 🐉!'),
      '${String.fromCharCode(0xe001)} ${String.fromCharCode(0xe01b)} ${String.fromCharCode(0xe01b)} □!',
    );
    expect(engine.codec.decode(engine.codec.encode('dovah!')), 'dovah!');
    expect(engine.codec.encode('ж'), '□');
  });
}
