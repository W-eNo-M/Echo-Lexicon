import 'package:flutter/services.dart';

const englishLabels = <String, String>{
  'appTitle': 'Echo Lexicon',
  'echo': 'Echo',
  'lexicon': 'LEXICON',
  'dovahzul': 'Dovahzul',
  'falmer': 'Falmer',
  'daedric': 'Daedric',
  'dwemer': 'Dwemer',
  'settings': 'Settings',
  'backHome': 'Back to main page',
  'closeSettings': 'Close settings',
  'welcome': 'Welcome to Echo Lexicon',
  'firstRunBody': 'English is the default System Language. You can manually download and install other interface and input languages in Settings.',
  'languageArchives': 'Language archives',
  'continue': 'Continue',
  'soon': 'Soon',
  'toFocus': 'Translate to Dovahzul',
  'fromFocus': 'Translate from Dovahzul',
  'enterText': 'Enter Text',
  'transcription': 'Transcription',
  'runicInscription': 'Runic Inscription',
  'reverseInput': 'Runic Inscription / Transcription',
  'yourLanguage': 'Your Language',
  'copy': 'Copy',
  'copyRuneCodes': 'Copy rune code points',
  'systemLanguage': 'System Language',
  'downloadArchive': 'Download Language Archive',
  'installArchive': 'Install Language Archive',
  'removeArchive': 'Remove Language Archive',
  'about': 'About the application',
  'aboutBody': 'Offline Skyrim language lexicon.',
  'repository': 'View on GitHub',
  'noArchives': 'No language archives are installed.',
  'switchEnglish': 'Switch to English?',
  'switchEnglishBody':
      'Removing the active archive will change the System Language to English.',
  'cancel': 'Cancel',
  'close': 'Close',
};

class SystemLanguage {
  const SystemLanguage(this.id, this.name);

  final String id;
  final String name;
}

abstract class LexiconServices {
  String localized(String key, String languageId);
  Future<String> translateForward(String source, String languageId);
  Future<String> encodeRunes(String transcription);
  Future<String> translateReverse(String input, String languageId);
  Future<List<SystemLanguage>> installedLanguages();
  Future<String> selectedLanguageId();
  Future<void> selectLanguage(String id);
  Future<void> installArchive();
  Future<void> removeArchive(String id);
  Future<void> openArchiveDirectory();
  Future<void> openRepository();
  Future<bool> isFirstRunNoticeDismissed();
  Future<void> dismissFirstRunNotice();
  Future<void> copyText(String text);
}

class UnconnectedLexiconServices implements LexiconServices {
  bool _dismissed = false;

  @override
  String localized(String key, String languageId) => englishLabels[key] ?? key;

  @override
  Future<String> translateForward(String source, String languageId) async =>
      source.isEmpty ? '' : '□';

  @override
  Future<String> encodeRunes(String transcription) async =>
      transcription.isEmpty ? '' : '□';

  @override
  Future<String> translateReverse(String input, String languageId) async =>
      input.isEmpty ? '' : '□';

  @override
  Future<List<SystemLanguage>> installedLanguages() async => [
    const SystemLanguage('en-US', 'English'),
  ];

  @override
  Future<String> selectedLanguageId() async => 'en-US';

  @override
  Future<void> selectLanguage(String id) async {}

  @override
  Future<void> installArchive() async =>
      throw UnsupportedError('Archive installation is not connected.');

  @override
  Future<void> removeArchive(String id) async =>
      throw UnsupportedError('Archive removal is not connected.');

  @override
  Future<void> openArchiveDirectory() async =>
      throw UnsupportedError('External links are not connected.');

  @override
  Future<void> openRepository() async =>
      throw UnsupportedError('External links are not connected.');

  @override
  Future<bool> isFirstRunNoticeDismissed() async => _dismissed;

  @override
  Future<void> dismissFirstRunNotice() async => _dismissed = true;

  @override
  Future<void> copyText(String text) =>
      Clipboard.setData(ClipboardData(text: text));
}
