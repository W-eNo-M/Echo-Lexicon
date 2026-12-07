import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:echo_lexicon/language_packs/language_archive.dart';
import 'package:flutter_test/flutter_test.dart';

List<int> makeZip({
  String id = 'de-DE',
  String minVersion = '1.0.0',
  String packageVersion = '1.0.0',
  bool corruptHash = false,
  String? extraName,
}) {
  final ui = utf8.encode('{"title":"Lexikon"}');
  final forward = utf8.encode('{"hallo":"hello","welt":"world"}');
  final reverse = utf8.encode('{"hello":"hallo","world":"welt"}');
  final data = <String, List<int>>{
    'ui.json': ui,
    'to_english.json': forward,
    'from_english.json': reverse,
  };
  final manifest = {
    'languageId': id,
    'displayName': 'Deutsch',
    'packageVersion': packageVersion,
    'schemaVersion': 1,
    'minEngineVersion': minVersion,
    'maxEngineVersion': '1.0.0',
    'license': 'CC0',
    'source': 'Test fixtures',
    'files': data.map(
      (path, bytes) => MapEntry(
        path,
        corruptHash && path == 'ui.json'
            ? List.filled(64, '0').join()
            : sha256.convert(bytes).toString(),
      ),
    ),
  };
  final archive = Archive()
    ..add(
      ArchiveFile.bytes('manifest.json', utf8.encode(jsonEncode(manifest))),
    );
  for (final entry in data.entries) {
    archive.add(ArchiveFile.bytes(entry.key, entry.value));
  }
  if (extraName != null) archive.add(ArchiveFile.string(extraName, 'bad'));
  return ZipEncoder().encode(archive);
}

void main() {
  test(
    'valid ZIP, local two-way lookup, punctuation, unknowns and UI fallback',
    () {
      final pack = LanguageArchive.validate(makeZip(), engineVersion: '1.0.0');
      expect(pack.languageId, 'de-DE');
      expect(
        pack.systemToEnglish('Hallo, welt! unbekannt'),
        'Hello, world! □□□□□□□□□',
      );
      expect(pack.englishToSystem('Hello, world!'), 'Hallo, welt!');
      expect(pack.uiText('title', {'missing': 'English'}), 'Lexikon');
      expect(pack.uiText('missing', {'missing': 'English'}), 'English');
    },
  );

  test('rejects incompatible, corrupted, traversal, and executable data', () {
    for (final bytes in [
      makeZip(minVersion: '2.0.0'),
      makeZip(corruptHash: true),
      makeZip(extraName: '../escape.json'),
      makeZip(extraName: 'script.exe'),
    ]) {
      expect(
        () => LanguageArchive.validate(bytes, engineVersion: '1.0.0'),
        throwsA(isA<LanguagePackException>()),
      );
    }
  });

  test(
    'install and remove active pack only after confirmed English selection',
    () async {
      final base = await Directory.systemTemp.createTemp('echo-packs-');
      try {
        final zip = File('${base.path}${Platform.pathSeparator}input.zip');
        await zip.writeAsBytes(makeZip());
        final store = LanguagePackStore(
          Directory('${base.path}${Platform.pathSeparator}private'),
          engineVersion: '1.0.0',
        );
        final catalog = LanguagePackCatalog(store, {'title': 'English title'});
        await catalog.install(zip);
        await zip.writeAsBytes(makeZip(packageVersion: '1.1.0'));
        expect((await catalog.install(zip)).packageVersion, '1.1.0');
        expect((await store.load('de-DE'))?.packageVersion, '1.1.0');
        await expectLater(
          catalog.install(zip),
          throwsA(isA<LanguagePackException>()),
        );
        expect(catalog.localized('title', 'de-DE'), 'Lexikon');
        expect(catalog.localized('title', 'en-US'), 'English title');
        expect(catalog.systemToEnglish('Hallo!', 'de-DE'), 'Hello!');
        expect((await store.installed()).single.languageId, 'de-DE');
        expect(
          () => catalog.systemToEnglish('Hallo', 'ru-RU'),
          throwsA(isA<LanguagePackException>()),
        );
        await expectLater(
          catalog.remove(
            'de-DE',
            selectedLanguageId: 'de-DE',
            confirmSwitchToEnglish: false,
            selectEnglish: () async {},
          ),
          throwsA(isA<LanguagePackException>()),
        );
        expect(await store.load('de-DE'), isNotNull);
        var selected = 'de-DE';
        await catalog.remove(
          'de-DE',
          selectedLanguageId: selected,
          confirmSwitchToEnglish: true,
          selectEnglish: () async {
            selected = 'en-US';
          },
        );
        expect(selected, 'en-US');
        expect(await store.load('de-DE'), isNull);
      } finally {
        await base.delete(recursive: true);
      }
    },
  );
}
