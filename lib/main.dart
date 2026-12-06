import 'package:material_ui/material_ui.dart';

import 'app/lexicon_controller.dart';
import 'ui/lexicon_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final services = await LexiconController.create();
  runApp(EchoLexiconApp(services: services));
}
