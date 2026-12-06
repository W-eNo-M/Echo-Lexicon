import 'package:echo_lexicon/platform/platform_services.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'copies and pastes Unicode text without changing rune code points',
    () async {
      String? clipboard;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.setData') {
              clipboard = (call.arguments as Map)['text'] as String;
            }
            if (call.method == 'Clipboard.getData') return {'text': clipboard};
            return null;
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      const services = PlatformServices();
      const runes = '\uE000 \uE021\n';
      await services.copyText(runes);
      expect(await services.pasteText(), runes);
    },
  );

  test('rejects links outside the GitHub HTTPS host', () async {
    const services = PlatformServices();
    await expectLater(
      services.openExternalLink(Uri.parse('https://github.com.evil.test/')),
      throwsArgumentError,
    );
  });
}
