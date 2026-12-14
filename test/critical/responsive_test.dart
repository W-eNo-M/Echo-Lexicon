import 'package:echo_lexicon/ui/lexicon_app.dart';
import 'package:echo_lexicon/ui/lexicon_services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('one-third desktop viewport fits the selector and translation', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(640, 960);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final services = UnconnectedLexiconServices();
    await services.dismissFirstRunNotice();
    await tester.pumpWidget(EchoLexiconApp(services: services));
    await tester.pumpAndSettle();

    final open = find.byKey(const Key('selectDovahzul'));
    expect(open.hitTestable(), findsOneWidget);
    expect(
      tester.getRect(find.byKey(const Key('selectDwemer'))).bottom,
      lessThanOrEqualTo(960),
    );
    await tester.tap(open);
    await tester.pumpAndSettle();
    final source = find.byKey(const Key('sourceField'));
    final transcription = find.byKey(const Key('transcriptionField'));
    await tester.enterText(transcription, 'dovah');
    await tester.pumpAndSettle();
    final fullHeight = tester.getSize(source).height;
    expect(find.byIcon(Icons.copy_outlined).hitTestable(), findsNWidgets(3));

    tester.view.physicalSize = const Size(640, 380);
    await tester.pumpAndSettle();
    expect(tester.getSize(source).height, lessThan(fullHeight));
    await tester.enterText(transcription, 'dov');
    await tester.pumpAndSettle();
    final lastCopy = find.byIcon(Icons.copy_outlined).last;
    await tester.ensureVisible(lastCopy);
    await tester.pumpAndSettle();
    expect(lastCopy.hitTestable(), findsOneWidget);

    await tester.tap(find.byKey(const Key('pageIndicator1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reverseInput')).hitTestable(), findsOneWidget);
    final reverseCopy = find.byIcon(Icons.copy_outlined).last;
    await tester.ensureVisible(reverseCopy);
    await tester.pumpAndSettle();
    expect(reverseCopy.hitTestable(), findsOneWidget);
    await tester.tap(find.byKey(const Key('homeButton')));
    await tester.pumpAndSettle();
    expect(open.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('short and narrow viewport keeps settings actions reachable', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1.5;
    tester.view.physicalSize = const Size(540, 360);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      EchoLexiconApp(services: UnconnectedLexiconServices()),
    );
    await tester.pumpAndSettle();

    final proceed = find.text(englishLabels['continue']!);
    expect(proceed.hitTestable(), findsOneWidget);
    await tester.tap(proceed);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settingsButton')));
    await tester.pumpAndSettle();

    final panel = find.byKey(const Key('settingsPanel'));
    final settingsItems = find.descendant(
      of: panel,
      matching: find.byType(Scrollable),
    );
    expect(
      find.byKey(const Key('systemLanguage')).hitTestable(),
      findsOneWidget,
    );
    for (final label in [
      'downloadArchive',
      'installArchive',
      'removeArchive',
      'about',
      'repository',
    ]) {
      final action = find.text(englishLabels[label]!);
      await tester.scrollUntilVisible(action, 70, scrollable: settingsItems);
      await tester.pumpAndSettle();
      expect(action.hitTestable(), findsOneWidget);
    }
    final close = find.byKey(const Key('closeSettings'));
    expect(close.hitTestable(), findsOneWidget);
    await tester.tap(close);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
