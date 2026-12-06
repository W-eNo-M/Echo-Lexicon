import 'dart:io';

import 'package:echo_lexicon/language_packs/language_archive.dart';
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
