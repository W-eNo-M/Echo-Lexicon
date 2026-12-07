import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

class PlatformServices {
  const PlatformServices();

  static final Uri languageArchivesUrl = Uri.parse(
    'https://github.com/ZoldiCk1n/Echo-Lexicon/tree/release/language_packs',
  );

  static final Uri repositoryUrl = Uri.parse(
    'https://github.com/ZoldiCk1n/Echo-Lexicon/tree/main',
  );

  Future<void> copyText(String text) =>
      Clipboard.setData(ClipboardData(text: text));

  Future<String?> pasteText() async =>
      (await Clipboard.getData(Clipboard.kTextPlain))?.text;

  Future<String?> pickLanguageArchive() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['zip'],
      withData: false,
    );
    if (result == null) return null;
    final path = result.files.single.path;
    if (path == null || path.isEmpty) {
      throw StateError('The selected archive has no readable local path.');
    }
    return path;
  }

  Future<Directory> privateDataDirectory() => getApplicationSupportDirectory();

  Future<void> openExternalLink(Uri url) async {
    if (url.scheme != 'https' || url.host != 'github.com') {
      throw ArgumentError.value(url, 'url', 'Expected a GitHub HTTPS link');
    }
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      throw StateError('Could not open the external browser.');
    }
  }
}
