import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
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
      String? copied;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        if (call.method == 'Clipboard.getData') return {'text': copied};
        if (call.method == 'Clipboard.hasStrings') {
          return {'value': copied?.isNotEmpty ?? false};
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      final services = _Services();
      await tester.pumpWidget(EchoLexiconApp(services: services));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('selectDovahzul')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('sourceField')), 'dragon');
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pumpAndSettle();
      expect(find.text('dovah'), findsOneWidget);
      final runeCopy = find.byKey(const Key('copyRuneCodesButton'));
      await tester.ensureVisible(runeCopy);
      await tester.tap(runeCopy);
      await tester.pumpAndSettle();
      expect(
        (await Clipboard.getData(Clipboard.kTextPlain))?.text,
        'U+E004U+E013U+E01DU+E000U+E00A',
      );
      final runeOutput = find.byKey(const Key('runeResult'));
      await tester.tap(runeOutput);
      final editable = tester.widget<EditableText>(
        find.descendant(of: runeOutput, matching: find.byType(EditableText)),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      expect(
        editable.controller.selection,
        const TextSelection(baseOffset: 1, extentOffset: 3),
      );
      copied = null;
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(
        (await Clipboard.getData(Clipboard.kTextPlain))?.text,
        'U+E013U+E01D',
      );
      await tester.enterText(find.byKey(const Key('transcriptionField')), 'Ж');
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('transcriptionField')),
          matching: find.text('□'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('runeResult')),
          matching: find.text('□'),
        ),
        findsOneWidget,
      );
      expect(find.text('dragon'), findsOneWidget);
      await tester.tap(find.byKey(const Key('pageIndicator1')));
      await tester.pumpAndSettle();
      final reverseField = find.byKey(const Key('reverseInput'));
      expect(reverseField, findsOneWidget);
      await Clipboard.setData(
        const ClipboardData(text: 'U+E004U+E013U+E01DU+E000U+E00A'),
      );
      await tester.tap(reverseField);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pumpAndSettle();
      final reverseEditable = tester.widget<EditableText>(
        find.descendant(of: reverseField, matching: find.byType(EditableText)),
      );
      expect(reverseEditable.controller.text, '\uE004\uE013\uE01D\uE000\uE00A');
      expect(
        (await Clipboard.getData(Clipboard.kTextPlain))?.text,
        'U+E004U+E013U+E01DU+E000U+E00A',
      );
      expect(find.text('dragon'), findsOneWidget);
      await tester.tap(find.byKey(const Key('homeButton')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('selectDovahzul')), findsOneWidget);
    },
  );
}
