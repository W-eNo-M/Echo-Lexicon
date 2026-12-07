import 'dart:io';
import 'dart:isolate';

import 'package:shared_preferences/shared_preferences.dart';

import '../language_packs/language_archive.dart';
import '../platform/platform_services.dart';
import '../translation_engine/dovahzul_engine.dart';
import '../ui/lexicon_services.dart';

class LexiconController implements LexiconServices {
  LexiconController(this.engine, this.catalog, this.platform, this.preferences);

  static const selectedKey = 'selected_system_language';
  static const noticeKey = 'first_run_notice_dismissed';

  final DovahzulEngine engine;
  final LanguagePackCatalog catalog;
  final PlatformServices platform;
  final SharedPreferences preferences;

  static Future<LexiconController> create() async {
    final engine = await DovahzulEngine.load();
    final store = await LanguagePackStore.inPrivateStorage(
      engineVersion: '1.0.0',
    );
    final catalog = LanguagePackCatalog(store, englishLabels);
    await catalog.refresh();
    final preferences = await SharedPreferences.getInstance();
    final selected = preferences.getString(selectedKey) ?? 'en-US';
    if (selected != 'en-US' &&
        !catalog.installed.any((p) => p.languageId == selected)) {
      await preferences.setString(selectedKey, 'en-US');
    }
    return LexiconController(
      engine,
      catalog,
      const PlatformServices(),
      preferences,
    );
  }

  @override
  String localized(String key, String languageId) =>
      catalog.localized(key, languageId);

  @override
  Future<String> translateForward(String source, String languageId) {
    final dictionary = engine;
    final pack = _pack(languageId);
    return Isolate.run(
      () =>
          dictionary.transcribeEnglish(pack?.systemToEnglish(source) ?? source),
    );
  }

  @override
  Future<String> encodeRunes(String transcription) =>
      Isolate.run(() => RuneCodec().encode(transcription));

  @override
  Future<String> translateReverse(String input, String languageId) {
    final dictionary = engine;
    final pack = _pack(languageId);
    return Isolate.run(() {
      final english = dictionary.fromDovahzul(input);
      return pack?.englishToSystem(english) ?? english;
    });
  }

  LanguagePack? _pack(String id) {
    if (id == 'en-US') return null;
    for (final pack in catalog.installed) {
      if (pack.languageId == id) return pack;
    }
    throw const LanguagePackException('System language is not installed');
  }

  @override
  Future<List<SystemLanguage>> installedLanguages() async => [
    const SystemLanguage('en-US', 'English'),
    for (final pack in catalog.installed)
      SystemLanguage(pack.languageId, pack.displayName),
  ];

  @override
  Future<String> selectedLanguageId() async =>
      preferences.getString(selectedKey) ?? 'en-US';

  @override
  Future<void> selectLanguage(String id) async {
    if (id != 'en-US' && !catalog.installed.any((p) => p.languageId == id)) {
      throw const LanguagePackException('System language is not installed');
    }
    await preferences.setString(selectedKey, id);
  }

  @override
  Future<void> installArchive() async {
    final path = await platform.pickLanguageArchive();
    if (path != null) await catalog.install(File(path));
  }

  @override
  Future<void> removeArchive(String id) async {
    await catalog.remove(
      id,
      selectedLanguageId: await selectedLanguageId(),
      confirmSwitchToEnglish: true,
      selectEnglish: () => selectLanguage('en-US'),
    );
  }

  @override
  Future<void> openArchiveDirectory() =>
      platform.openExternalLink(PlatformServices.languageArchivesUrl);

  @override
  Future<void> openRepository() =>
      platform.openExternalLink(PlatformServices.repositoryUrl);

  @override
  Future<bool> isFirstRunNoticeDismissed() async =>
      preferences.getBool(noticeKey) ?? false;

  @override
  Future<void> dismissFirstRunNotice() async =>
      preferences.setBool(noticeKey, true);

  @override
  Future<void> copyText(String text) => platform.copyText(text);
}
