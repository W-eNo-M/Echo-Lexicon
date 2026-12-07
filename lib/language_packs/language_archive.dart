import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart' hide ZLibDecoder;
import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

import '../translation_engine/word_forms.dart';

class LanguagePackException implements Exception {
  final String message;
  const LanguagePackException(this.message);

  @override
  String toString() => 'LanguagePackException: $message';
}

class LanguagePack {
  final String languageId;
  final String displayName;
  final String packageVersion;
  final Map<String, String> ui;
  final Map<String, String> toEnglish;
  final Map<String, String> fromEnglish;

  const LanguagePack(
    this.languageId,
    this.displayName,
    this.packageVersion,
    this.ui,
    this.toEnglish,
    this.fromEnglish,
  );

  String uiText(String key, Map<String, String> english) =>
      ui[key] ?? english[key] ?? key;

  String systemToEnglish(String text) => _convert(text, toEnglish);
  String? lookupSystemWord(String word) => toEnglish[word.toLowerCase()];
  String englishToSystem(String text) => _convert(text, fromEnglish);

  static String _convert(String text, Map<String, String> words) {
    final buffer = StringBuffer();
    final tokens = RegExp(
      r"[\p{L}\p{M}\p{N}]+(?:['’\-][\p{L}\p{M}\p{N}]+)*|[^\p{L}\p{M}\p{N}]+",
      unicode: true,
    );
    for (final match in tokens.allMatches(text)) {
      final token = match.group(0)!;
      if (RegExp(r'^\p{L}|^\p{N}', unicode: true).hasMatch(token)) {
        final result = words[token.toLowerCase()];
        buffer.write(
          result == null
              ? transcribeName(token) ?? unknownWord(token)
              : _case(token, result),
        );
      } else {
        buffer.write(token);
      }
    }
    return buffer.toString();
  }

  static String _case(String input, String result) {
    if (input == input.toUpperCase() && input != input.toLowerCase()) {
      return result.toUpperCase();
    }
    if (input.isNotEmpty &&
        input[0] == input[0].toUpperCase() &&
        input[0] != input[0].toLowerCase()) {
      return '${result[0].toUpperCase()}${result.substring(1)}';
    }
    return result;
  }
}

class LanguagePackCatalog {
  final LanguagePackStore store;
  final Map<String, String> english;
  final Map<String, LanguagePack> _packs = {};

  LanguagePackCatalog(this.store, this.english);

  List<LanguagePack> get installed => List.unmodifiable(_packs.values);

  Future<void> refresh() async {
    final packs = await store.installed();
    _packs
      ..clear()
      ..addEntries(packs.map((pack) => MapEntry(pack.languageId, pack)));
  }

  Future<LanguagePack> install(File selectedZip) async {
    final pack = await store.install(selectedZip);
    _packs[pack.languageId] = pack;
    return pack;
  }

  Future<void> remove(
    String id, {
    required String selectedLanguageId,
    required bool confirmSwitchToEnglish,
    required Future<void> Function() selectEnglish,
  }) async {
    await store.remove(
      id,
      selectedLanguageId: selectedLanguageId,
      confirmSwitchToEnglish: confirmSwitchToEnglish,
      selectEnglish: selectEnglish,
    );
    _packs.remove(id);
  }

  String localized(String key, String languageId) =>
      _packs[languageId]?.uiText(key, english) ?? english[key] ?? key;

  String systemToEnglish(String text, String languageId) =>
      languageId == 'en-US'
      ? text
      : _required(languageId).systemToEnglish(text);

  String englishToSystem(String text, String languageId) =>
      languageId == 'en-US'
      ? text
      : _required(languageId).englishToSystem(text);

  LanguagePack _required(String id) =>
      _packs[id] ??
      (throw const LanguagePackException('System language is not installed'));
}

class LanguageArchive {
  static const int maxZipBytes = 4 * 1024 * 1024;
  static const int maxFileBytes = 1024 * 1024;
  static const int maxTotalBytes = 3 * 1024 * 1024;
  static const int schemaVersion = 1;
  static const List<String> dataPaths = [
    'ui.json',
    'to_english.json',
    'from_english.json',
  ];

  static LanguagePack validate(
    List<int> bytes, {
    required String engineVersion,
  }) {
    if (bytes.length > maxZipBytes || bytes.length < 22) {
      throw const LanguagePackException('Archive size is invalid');
    }
    final data = Uint8List.fromList(bytes);
    final names = _preflight(data);
    Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(data);
    } catch (_) {
      throw const LanguagePackException('Invalid ZIP');
    }
    if (archive.length != names.length) {
      throw const LanguagePackException('ZIP entries do not match directory');
    }
    final files = <String, Uint8List>{};
    var total = 0;
    for (final entry in archive) {
      if (!names.contains(entry.name) ||
          !entry.isFile ||
          entry.isSymbolicLink ||
          entry.size > maxFileBytes ||
          entry.size < 0) {
        throw const LanguagePackException('Unsafe ZIP entry');
      }
      Uint8List? content;
      try {
        content = entry.readBytes();
      } catch (_) {
        throw const LanguagePackException('Cannot decompress ZIP entry');
      }
      if (content == null ||
          content.length != entry.size ||
          content.length > maxFileBytes) {
        throw const LanguagePackException('ZIP entry size mismatch');
      }
      total += content.length;
      if (total > maxTotalBytes) {
        throw const LanguagePackException('Archive content too large');
      }
      files[entry.name] = content;
    }
    final manifest = _json(files['manifest.json']!, 'manifest.json');
    final id = _string(manifest, 'languageId');
    if (!RegExp(r'^[a-z]{2,3}-[A-Z]{2}$').hasMatch(id) || id == 'en-US') {
      throw const LanguagePackException('Invalid language ID');
    }
    final name = _string(manifest, 'displayName');
    if (name.length > 80 ||
        name.trim().isEmpty ||
        name.contains(RegExp(r'[\x00-\x1f]'))) {
      throw const LanguagePackException('Invalid display name');
    }
    final version = _string(manifest, 'packageVersion');
    final min = _string(manifest, 'minEngineVersion');
    final max = _string(manifest, 'maxEngineVersion');
    if (manifest['schemaVersion'] != schemaVersion ||
        _version(version) == null ||
        _version(min) == null ||
        _version(max) == null ||
        _compare(engineVersion, min) < 0 ||
        _compare(engineVersion, max) > 0 ||
        _compare(min, max) > 0) {
      throw const LanguagePackException('Incompatible archive');
    }
    if (_string(manifest, 'license').trim().isEmpty ||
        _string(manifest, 'source').trim().isEmpty) {
      throw const LanguagePackException('Missing license or source');
    }
    final declared = manifest['files'];
    if (declared is! Map<String, dynamic> || declared.length != 3) {
      throw const LanguagePackException('Invalid file manifest');
    }
    for (final path in dataPaths) {
      final hash = declared[path];
      if (hash is! String ||
          !RegExp(r'^[a-f0-9]{64}$').hasMatch(hash) ||
          sha256.convert(files[path]!).toString() != hash) {
        throw const LanguagePackException('File checksum mismatch');
      }
    }
    final ui = _table(files['ui.json']!, 'ui.json', lowerKeys: false);
    final forward = _table(files['to_english.json']!, 'to_english.json');
    final reverse = _table(files['from_english.json']!, 'from_english.json');
    return LanguagePack(id, name, version, ui, forward, reverse);
  }

  static Map<String, dynamic> _json(Uint8List bytes, String path) {
    try {
      final value = jsonDecode(utf8.decode(bytes, allowMalformed: false));
      if (value is Map<String, dynamic>) return value;
    } catch (_) {
      throw LanguagePackException('Invalid JSON: $path');
    }
    throw LanguagePackException('Invalid JSON object: $path');
  }

  static Map<String, String> _table(
    Uint8List bytes,
    String path, {
    bool lowerKeys = true,
  }) {
    final map = _json(bytes, path);
    if (map.isEmpty || map.length > 15000) {
      throw LanguagePackException('Invalid table: $path');
    }
    final result = <String, String>{};
    for (final entry in map.entries) {
      if (entry.key.isEmpty ||
          entry.key.length > 120 ||
          entry.value is! String ||
          (entry.value as String).isEmpty ||
          (entry.value as String).length > 500 ||
          entry.key.contains(RegExp(r'[\x00-\x1f]')) ||
          (entry.value as String).contains(
            RegExp(r'[\x00-\x08\x0b\x0c\x0e-\x1f]'),
          )) {
        throw LanguagePackException('Invalid table entry: $path');
      }
      if (lowerKeys &&
          (entry.key != entry.key.toLowerCase() ||
              entry.key.contains(RegExp(r'\s')))) {
        throw LanguagePackException('Invalid lookup key: $path');
      }
      result[entry.key] = entry.value as String;
    }
    return Map.unmodifiable(result);
  }

  static String _string(Map<String, dynamic> object, String key) {
    final value = object[key];
    if (value is! String || value.isEmpty || value.length > 500) {
      throw LanguagePackException('Invalid manifest field: $key');
    }
    return value;
  }

  static List<int>? _version(String value) {
    if (!RegExp(r'^\d{1,5}\.\d{1,5}\.\d{1,5}$').hasMatch(value)) return null;
    return value.split('.').map(int.parse).toList();
  }

  static int _compare(String a, String b) {
    final left = _version(a);
    final right = _version(b);
    if (left == null || right == null) {
      throw const LanguagePackException('Invalid engine version');
    }
    for (var i = 0; i < 3; i++) {
      if (left[i] != right[i]) return left[i].compareTo(right[i]);
    }
    return 0;
  }

  static Set<String> _preflight(Uint8List bytes) {
    final b = ByteData.sublistView(bytes);
    int u16(int at) => b.getUint16(at, Endian.little);
    int u32(int at) => b.getUint32(at, Endian.little);
    var end = -1;
    for (var i = bytes.length - 22; i >= 0 && i >= bytes.length - 65557; i--) {
      if (u32(i) == 0x06054b50 && i + 22 + u16(i + 20) == bytes.length) {
        end = i;
        break;
      }
    }
    if (end < 0 ||
        u16(end + 4) != 0 ||
        u16(end + 6) != 0 ||
        u16(end + 8) != 4 ||
        u16(end + 10) != 4 ||
        u32(end + 12) == 0xffffffff) {
      throw const LanguagePackException('Unsupported ZIP directory');
    }
    var offset = u32(end + 16);
    final directoryEnd = offset + u32(end + 12);
    if (directoryEnd != end || offset > end) {
      throw const LanguagePackException('Invalid ZIP directory offset');
    }
    final names = <String>{};
    final ranges = <({int start, int end})>[];
    var total = 0;
    for (var i = 0; i < 4; i++) {
      if (offset + 46 > directoryEnd || u32(offset) != 0x02014b50) {
        throw const LanguagePackException('Invalid ZIP directory entry');
      }
      final flags = u16(offset + 8);
      final method = u16(offset + 10);
      final compressed = u32(offset + 20);
      final size = u32(offset + 24);
      final nameLength = u16(offset + 28);
      final extraLength = u16(offset + 30);
      final commentLength = u16(offset + 32);
      final local = u32(offset + 42);
      final madeBy = u16(offset + 4) >> 8;
      final mode = u32(offset + 38) >> 16;
      final after = offset + 46 + nameLength + extraLength + commentLength;
      if (after > directoryEnd ||
          nameLength == 0 ||
          !_validExtra(bytes, offset + 46 + nameLength, extraLength) ||
          commentLength != 0 ||
          (flags & ~0x800) != 0 ||
          (method != 0 && method != 8) ||
          size > maxFileBytes ||
          compressed == 0 ||
          compressed > maxZipBytes ||
          size > compressed * 200 ||
          u16(offset + 34) != 0 ||
          (madeBy == 3 &&
              ((mode & 0xf000) != 0x8000 ||
                  (mode & 0x49) != 0 ||
                  (mode & 0xc00) != 0))) {
        throw const LanguagePackException('Unsafe ZIP metadata');
      }
      final pathBytes = bytes.sublist(offset + 46, offset + 46 + nameLength);
      if (pathBytes.any((c) => c < 0x20 || c > 0x7e)) {
        throw const LanguagePackException('Invalid ZIP path');
      }
      final path = ascii.decode(pathBytes);
      if (!{'manifest.json', ...dataPaths}.contains(path) || !names.add(path)) {
        throw const LanguagePackException('Unexpected or duplicate ZIP path');
      }
      if (local + 30 > u32(end + 16) ||
          u32(local) != 0x04034b50 ||
          u16(local + 6) != flags ||
          u16(local + 8) != method ||
          u16(local + 26) != nameLength ||
          !_validExtra(bytes, local + 30 + nameLength, u16(local + 28)) ||
          local + 30 + nameLength + u16(local + 28) + compressed >
              u32(end + 16) ||
          ((flags & 8) == 0 &&
              (u32(local + 18) != compressed ||
                  u32(local + 22) != size ||
                  u32(local + 14) != u32(offset + 16))) ||
          !_sameBytes(bytes, local + 30, pathBytes)) {
        throw const LanguagePackException('Invalid ZIP local entry');
      }
      final compressedStart = local + 30 + nameLength + u16(local + 28);
      try {
        final sink = _BoundedSink(maxFileBytes);
        if (method == 0) {
          sink.add(
            bytes.sublist(compressedStart, compressedStart + compressed),
          );
        } else {
          final decoder = ZLibDecoder(raw: true).startChunkedConversion(sink);
          decoder.add(
            bytes.sublist(compressedStart, compressedStart + compressed),
          );
          decoder.close();
        }
        if (sink.length != size || sink.crc != u32(offset + 16)) {
          throw const LanguagePackException('ZIP entry size or CRC mismatch');
        }
      } on LanguagePackException {
        rethrow;
      } catch (_) {
        throw const LanguagePackException('Invalid compressed ZIP entry');
      }
      ranges.add((start: local, end: compressedStart + compressed));
      total += size;
      offset = after;
    }
    ranges.sort((a, b) => a.start.compareTo(b.start));
    if (offset != directoryEnd ||
        total > maxTotalBytes ||
        ranges.first.start != 0 ||
        ranges.last.end > u32(end + 16)) {
      throw const LanguagePackException('Invalid ZIP layout');
    }
    for (var i = 1; i < ranges.length; i++) {
      if (ranges[i].start < ranges[i - 1].end) {
        throw const LanguagePackException('Overlapping ZIP entries');
      }
    }
    return names;
  }

  static bool _sameBytes(Uint8List bytes, int offset, List<int> other) {
    for (var i = 0; i < other.length; i++) {
      if (bytes[offset + i] != other[i]) return false;
    }
    return true;
  }

  static bool _validExtra(Uint8List bytes, int offset, int length) {
    if (offset + length > bytes.length) return false;
    var cursor = offset;
    while (cursor < offset + length) {
      if (cursor + 4 > offset + length) return false;
      final header = bytes[cursor] | bytes[cursor + 1] << 8;
      final size = bytes[cursor + 2] | bytes[cursor + 3] << 8;
      cursor += 4;
      if (header != 0x5455 ||
          size != 5 ||
          cursor + size > offset + length ||
          bytes[cursor] != 1) {
        return false;
      }
      cursor += size;
    }
    return true;
  }
}

class _BoundedSink implements ChunkedConversionSink<List<int>> {
  final int limit;
  int length = 0;
  int _crc = 0xffffffff;

  int get crc => (_crc ^ 0xffffffff) & 0xffffffff;

  _BoundedSink(this.limit);

  @override
  void add(List<int> chunk) {
    length += chunk.length;
    if (length > limit) {
      throw const LanguagePackException('ZIP entry expands beyond limit');
    }
    for (final byte in chunk) {
      _crc ^= byte;
      for (var bit = 0; bit < 8; bit++) {
        _crc = (_crc >> 1) ^ ((_crc & 1) == 1 ? 0xedb88320 : 0);
      }
    }
  }

  @override
  void close() {}
}

class LanguagePackStore {
  final Directory root;
  final String engineVersion;

  LanguagePackStore(this.root, {required this.engineVersion});

  static Future<LanguagePackStore> inPrivateStorage({
    required String engineVersion,
  }) async {
    final base = await getApplicationSupportDirectory();
    return LanguagePackStore(
      Directory('${base.path}${Platform.pathSeparator}system_languages'),
      engineVersion: engineVersion,
    );
  }

  File _file(String id) {
    if (!RegExp(r'^[a-z]{2,3}-[A-Z]{2}$').hasMatch(id)) {
      throw const LanguagePackException('Invalid language ID');
    }
    return File('${root.path}${Platform.pathSeparator}$id.zip');
  }

  Future<LanguagePack> install(File selectedZip) async {
    if (await selectedZip.length() > LanguageArchive.maxZipBytes) {
      throw const LanguagePackException('Archive too large');
    }
    final bytes = await selectedZip.readAsBytes();
    final pack = LanguageArchive.validate(bytes, engineVersion: engineVersion);
    await root.create(recursive: true);
    final target = _file(pack.languageId);
    final temp = File(
      '${root.path}${Platform.pathSeparator}.${pack.languageId}.${DateTime.now().microsecondsSinceEpoch}.tmp',
    );
    try {
      await temp.writeAsBytes(bytes, flush: true);
      final type = await FileSystemEntity.type(target.path, followLinks: false);
      final existing = type == FileSystemEntityType.file
          ? await load(pack.languageId)
          : null;
      if (type != FileSystemEntityType.notFound &&
          (existing == null ||
              LanguageArchive._compare(
                    pack.packageVersion,
                    existing.packageVersion,
                  ) <=
                  0)) {
        throw const LanguagePackException('Language already installed');
      }
      await temp.rename(target.path);
    } finally {
      if (await temp.exists()) {
        await temp.delete();
      }
    }
    return pack;
  }

  Future<LanguagePack?> load(String id) async {
    final file = _file(id);
    if (await FileSystemEntity.type(file.path, followLinks: false) !=
        FileSystemEntityType.file) {
      return null;
    }
    if (await file.length() > LanguageArchive.maxZipBytes) {
      return null;
    }
    try {
      final pack = LanguageArchive.validate(
        await file.readAsBytes(),
        engineVersion: engineVersion,
      );
      return pack.languageId == id ? pack : null;
    } catch (_) {
      return null;
    }
  }

  Future<List<LanguagePack>> installed() async {
    if (!await root.exists()) {
      return [];
    }
    final packs = <LanguagePack>[];
    await for (final item in root.list(followLinks: false)) {
      if (item is File &&
          RegExp(r'^[a-z]{2,3}-[A-Z]{2}\.zip$')
              .hasMatch(item.uri.pathSegments.last)) {
        final pack = await load(
          item.uri.pathSegments.last.replaceAll('.zip', ''),
        );
        if (pack != null) {
          packs.add(pack);
        }
      }
    }
    packs.sort((a, b) => a.displayName.compareTo(b.displayName));
    return packs;
  }

  Future<void> remove(
    String id, {
    required String selectedLanguageId,
    required bool confirmSwitchToEnglish,
    required Future<void> Function() selectEnglish,
  }) async {
    final file = _file(id);
    if (id == selectedLanguageId) {
      if (!confirmSwitchToEnglish) {
        throw const LanguagePackException('Confirm switching to English first');
      }
      await selectEnglish();
    }
    if (await FileSystemEntity.type(file.path, followLinks: false) ==
        FileSystemEntityType.file) {
      await file.delete();
    }
  }
}
