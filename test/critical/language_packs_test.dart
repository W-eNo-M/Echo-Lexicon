import 'dart:io';

import 'package:echo_lexicon/language_packs/language_archive.dart';
import 'package:echo_lexicon/translation_engine/dovahzul_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'paragraph_samples.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'all three supplied paragraphs produce runes and preserve names',
    () async {
      final engine = await DovahzulEngine.load();
      for (final entry in paragraphSamples.entries) {
        final pack = entry.key == 'en-US'
            ? null
            : LanguageArchive.validate(
                await File('language_packs/${entry.key}.zip').readAsBytes(),
                engineVersion: '1.0.0',
              );
        final transcription = engine.transcribeEnglish(
          entry.value,
          lookupSource: pack?.lookupSystemWord,
        );
        expect(transcription, contains('Emma'), reason: entry.key);
        expect(transcription, contains('Lukas'), reason: entry.key);
        expect(transcription, contains('praadnepiin'), reason: entry.key);
        expect(
          transcription
              .split(RegExp(r'\s+'))
              .where((word) => !word.contains('□'))
              .length,
          greaterThan(entry.value.split(RegExp(r'\s+')).length * .70),
          reason: entry.key,
        );
        expect(
          engine.codec
              .encode(transcription)
              .runes
              .where((c) => c >= 0xe000 && c <= 0xe021)
              .length,
          greaterThan(250),
          reason: entry.key,
        );
        if (entry.key == 'en-US') {
          expect(
            engine.transcribeEnglish(
              'and while over across along below through with at as but because of in on to from for the those their it one',
            ),
            isNot(contains('□')),
          );
        } else {
          expect(
            pack!.lookupSystemWord(entry.key == 'ru-RU' ? 'пока' : 'während'),
            'while',
          );
          expect(
            pack.lookupSystemWord(
              entry.key == 'ru-RU' ? 'каким-то' : 'bürgersteige',
            ),
            entry.key == 'ru-RU' ? 'somehow' : 'path',
          );
        }
      }
    },
  );

  for (final locale in ['ru-RU', 'de-DE']) {
    test('$locale archive validates and installs through the store', () async {
      final root = await Directory.systemTemp.createTemp(
        'echo_lexicon_$locale',
      );
      try {
        final store = LanguagePackStore(root, engineVersion: '1.0.0');
        final pack = await store.install(File('language_packs/$locale.zip'));
        expect(pack.languageId, locale);
        final engine = await DovahzulEngine.load();
        final phrase = locale == 'ru-RU'
            ? 'Здраствуйте, привет, здравствуйте! Александр'
            : 'Moin, Hallo, Hallöchen! Jürgen';
        expect(
          engine.transcribeEnglish(phrase, lookupSource: pack.lookupSystemWord),
          'ahnok, ahnok, ahnok! ${locale == 'ru-RU' ? 'Aleksandr' : 'Juergen'}',
        );
        expect(
          engine.fromDovahzul('ahnok!', localize: pack.englishToSystem),
          locale == 'ru-RU' ? 'привет!' : 'hallo!',
        );
        expect(
          (await store.installed()).map((item) => item.languageId),
          contains(locale),
        );
        await store.remove(
          locale,
          selectedLanguageId: 'en-US',
          confirmSwitchToEnglish: false,
          selectEnglish: () async {},
        );
        expect(
          (await store.installed()).map((item) => item.languageId),
          isEmpty,
        );
      } finally {
        await root.delete(recursive: true);
      }
    });
  }
}
