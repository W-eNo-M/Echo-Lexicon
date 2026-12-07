import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:echo_lexicon/ui/lexicon_app.dart';
import 'package:echo_lexicon/ui/lexicon_services.dart';

class _Services extends UnconnectedLexiconServices {
  @override
  Future<String> translateForward(String source, String languageId) async =>
      'dovah';

  @override
  Future<String> encodeRunes(String transcription) async =>
      transcription == 'dovah' ? '\uE004\uE013\uE01D\uE000\uE00A' : '□';

  @override
  Future<String> translateReverse(String input, String languageId) async =>
      'dragon';

  @override
  Future<bool> isFirstRunNoticeDismissed() async => true;
}

void main() {
  testWidgets(
    'editable transcription updates runes and upper controls switch pages',
    (tester) async {
      tester.view.physicalSize = const Size(720, 1608);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(EchoLexiconApp(services: _Services()));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('selectDovahzul')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('sourceField')), 'dragon');
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pumpAndSettle();
      expect(find.text('dovah'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('transcriptionField')), 'Ж');
      await tester.pumpAndSettle();
      expect(find.text('□'), findsOneWidget);
      expect(find.text('dragon'), findsOneWidget);
      await tester.tap(find.byKey(const Key('pageIndicator1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('reverseInput')), findsOneWidget);
      await tester.enterText(find.byKey(const Key('reverseInput')), '\uE004');
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pumpAndSettle();
      expect(find.text('dragon'), findsOneWidget);
      await tester.tap(find.byKey(const Key('homeButton')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('selectDovahzul')), findsOneWidget);
    },
  );
}
