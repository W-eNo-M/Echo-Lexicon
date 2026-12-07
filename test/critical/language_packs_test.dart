import 'dart:io';

import 'package:echo_lexicon/language_packs/language_archive.dart';
import 'package:echo_lexicon/translation_engine/dovahzul_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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
