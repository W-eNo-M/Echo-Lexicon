import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../translation_engine/dovahzul_engine.dart';
import 'lexicon_services.dart';

const _gold = Color(0xffae9463);
const _paper = Color(0xffc6b99c);
const _edge = Color(0xff695940);
const _dark = Color(0xff11130f);

class EchoLexiconApp extends StatelessWidget {
  const EchoLexiconApp({super.key, required this.services});

  final LexiconServices services;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: services.localized('appTitle', 'en-US').isEmpty
        ? englishLabels['appTitle']!
        : services.localized('appTitle', 'en-US'),
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: _dark,
      colorScheme: const ColorScheme.dark(primary: _gold, surface: _dark),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: _gold,
        selectionColor: Color(0x667e704e),
      ),
    ),
    home: LexiconHome(services: services),
  );
}

class LexiconHome extends StatefulWidget {
  const LexiconHome({super.key, required this.services});

  final LexiconServices services;

  @override
  State<LexiconHome> createState() => _LexiconHomeState();
}

class _LexiconHomeState extends State<LexiconHome> {
  final _source = TextEditingController();
  final _transcription = TextEditingController();
  final _reverse = TextEditingController();
  String _runes = '';
  String _result = '';
  String _languageId = 'en-US';
  List<SystemLanguage> _languages = [const SystemLanguage('en-US', 'English')];
  bool _translated = false;
  bool _settingsOpen = false;
  int _page = 0;
  int _sourceRevision = 0;
  int _runeRevision = 0;
  int _reverseRevision = 0;
  double _drag = 0;
  Timer? _forwardDelay;
  Timer? _reverseDelay;
  String? _previousSource;
  String? _previousReverse;
  String? _previousTranscription;
  bool _normalizingCodes = false;

  LexiconServices get _services => widget.services;

  String _t(String key) {
    final value = _services.localized(key, _languageId);
    return value.isEmpty ? englishLabels[key] ?? key : value;
  }

  @override
  void initState() {
    super.initState();
    _source.addListener(_updateSource);
    _transcription.addListener(_normalizeTranscriptionCodes);
    _transcription.addListener(_updateRunes);
    _reverse.addListener(_normalizeReverseCodes);
    _reverse.addListener(_updateReverse);
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      final languages = await _services.installedLanguages();
      final selected = await _services.selectedLanguageId();
      if (!mounted) return;
      setState(() {
        _languages = languages;
        _languageId = languages.any((item) => item.id == selected)
            ? selected
            : 'en-US';
      });
      if (!await _services.isFirstRunNoticeDismissed() && mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _showFirstRunNotice();
        });
      }
    } catch (error) {
      _showError(error);
    }
  }

  void _normalizeReverseCodes() => _normalizeCodes(_reverse);

  void _normalizeTranscriptionCodes() =>
      _normalizeCodes(_transcription, decodeCodes: true);

  void _normalizeCodes(
    TextEditingController controller, {
    bool decodeCodes = false,
  }) {
    if (_normalizingCodes) return;
    final original = controller.text;
    final normalized = decodeCodes
        ? RuneCodec.transcriptionFromCodes(original)
        : RuneCodec.fromClipboardCodes(original);
    if (normalized == original) return;
    final selection = controller.selection;
    _normalizingCodes = true;
    controller.value = controller.value.copyWith(
      text: normalized,
      selection: TextSelection(
        baseOffset: RuneCodec.normalizedOffset(
          original,
          selection.baseOffset,
          decodeCodes: decodeCodes,
        ),
        extentOffset: RuneCodec.normalizedOffset(
          original,
          selection.extentOffset,
          decodeCodes: decodeCodes,
        ),
      ),
      composing: TextRange.empty,
    );
    _normalizingCodes = false;
  }

  void _updateSource({bool force = false}) {
    final source = _source.text;
    if (!force && source == _previousSource) return;
    _previousSource = source;
    _forwardDelay?.cancel();
    final revision = ++_sourceRevision;
    if (source.isEmpty) {
      _transcription.text = '';
      setState(() => _runes = '');
      return;
    }
    _forwardDelay = Timer(
      const Duration(milliseconds: 140),
      () => unawaited(_translateSource(source, revision)),
    );
  }

  Future<void> _translateSource(String source, int revision) async {
    try {
      final text = await _services.translateForward(source, _languageId);
      if (mounted && revision == _sourceRevision) {
        _transcription.text = text;
        if (text.isEmpty) setState(() => _runes = '□');
      }
    } catch (error) {
      if (mounted && revision == _sourceRevision) {
        _transcription.text = '';
        setState(() => _runes = '□');
        _showError(error);
      }
    }
  }

  void _updateRunes() async {
    final text = _transcription.text;
    if (text == _previousTranscription) return;
    _previousTranscription = text;
    final revision = ++_runeRevision;
    if (text.isEmpty) {
      setState(() => _runes = _source.text.isEmpty ? '' : '□');
      return;
    }
    try {
      final runes = await _services.encodeRunes(text);
      if (mounted && revision == _runeRevision) setState(() => _runes = runes);
    } catch (error) {
      if (mounted && revision == _runeRevision) {
        setState(() => _runes = '□');
        _showError(error);
      }
    }
  }

  void _updateReverse({bool force = false}) {
    final input = _reverse.text;
    if (!force && input == _previousReverse) return;
    _previousReverse = input;
    _reverseDelay?.cancel();
    final revision = ++_reverseRevision;
    if (input.isEmpty) {
      setState(() => _result = '');
      return;
    }
    _reverseDelay = Timer(
      const Duration(milliseconds: 140),
      () => unawaited(_translateReverse(input, revision)),
    );
  }

  Future<void> _translateReverse(String input, int revision) async {
    try {
      final text = await _services.translateReverse(input, _languageId);
      if (mounted && revision == _reverseRevision) {
        setState(() => _result = text);
      }
    } catch (error) {
      if (mounted && revision == _reverseRevision) {
        setState(() => _result = '□');
        _showError(error);
      }
    }
  }

  void _showError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error.toString()),
        backgroundColor: const Color(0xff413126),
      ),
    );
  }

  Future<void> _runAction(Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      _showError(error);
    }
  }

  void _copyRunes(String text) {
    if (text.isEmpty) return;
    unawaited(
      _runAction(() async {
        await _services.copyText(RuneCodec.clipboardCodes(text));
      }),
    );
  }

  Widget _runeOutput(String text, Key? key, TextStyle style) {
    var selection = const TextSelection.collapsed(offset: 0);
    void copySelection() {
      final selected =
          selection.isValid &&
              !selection.isCollapsed &&
              selection.end <= text.length
          ? selection.textInside(text)
          : text;
      _copyRunes(selected);
    }

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyC, control: true):
            copySelection,
        const SingleActivator(LogicalKeyboardKey.insert, control: true):
            copySelection,
      },
      child: SelectableText(
        text,
        key: key,
        style: style,
        onSelectionChanged: (value, _) => selection = value,
        contextMenuBuilder: (context, state) =>
            AdaptiveTextSelectionToolbar.buttonItems(
              anchors: state.contextMenuAnchors,
              buttonItems: [
                for (final item in state.contextMenuButtonItems)
                  if (item.type == ContextMenuButtonType.copy)
                    ContextMenuButtonItem(
                      type: item.type,
                      onPressed: () {
                        final selected = state.textEditingValue.selection;
                        if (selected.isValid && !selected.isCollapsed) {
                          _copyRunes(selected.textInside(text));
                        }
                        state.hideToolbar();
                      },
                    )
                  else
                    item,
              ],
            ),
      ),
    );
  }

  Future<void> _refreshLanguages() async {
    final languages = await _services.installedLanguages();
    final selected = await _services.selectedLanguageId();
    if (mounted) {
      setState(() {
        _languages = languages;
        _languageId = languages.any((item) => item.id == selected)
            ? selected
            : 'en-US';
      });
      _updateSource(force: true);
      _updateReverse(force: true);
    }
  }

  Future<void> _showFirstRunNotice() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xff20211c),
        scrollable: true,
        title: Text(_t('welcome'), style: const TextStyle(color: _paper)),
        content: Text(
          _t('firstRunBody'),
          style: const TextStyle(color: _paper),
        ),
        actions: [
          TextButton(
            onPressed: () => _runAction(_services.openArchiveDirectory),
            child: Text(_t('languageArchives')),
          ),
          TextButton(
            onPressed: () async {
              try {
                await _services.dismissFirstRunNotice();
                if (dialogContext.mounted) Navigator.of(dialogContext).pop();
              } catch (error) {
                _showError(error);
              }
            },
            child: Text(_t('continue')),
          ),
        ],
      ),
    );
  }

  void _setPage(int page) {
    if (_page != page) setState(() => _page = page);
  }

  @override
  void dispose() {
    _forwardDelay?.cancel();
    _reverseDelay?.cancel();
    _source.dispose();
    _transcription.dispose();
    _reverse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final scale = (size.width / 720).clamp(0.44, 1.1);
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: _StoneBackdrop()),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => AnimatedSwitcher(
                duration: const Duration(milliseconds: 460),
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                    scale: Tween<double>(begin: .94, end: 1).animate(animation),
                    child: child,
                  ),
                ),
                child: KeyedSubtree(
                  key: ValueKey(_translated),
                  child: _translated
                      ? _translationView(
                          _fitScale(scale, constraints.maxHeight, 900),
                        )
                      : _selectorView(
                          _fitScale(scale, constraints.maxHeight, 1000),
                        ),
                ),
              ),
            ),
          ),
          if (_translated && !_settingsOpen)
            Positioned(
              top: 0,
              left: 0,
              child: SafeArea(
                child: IconButton(
                  key: const Key('homeButton'),
                  tooltip: _t('backHome'),
                  icon: const Icon(Icons.home_outlined, color: _paper),
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0xff302c22),
                    side: const BorderSide(color: _edge),
                    shape: const BeveledRectangleBorder(
                      borderRadius: BorderRadius.only(
                        bottomRight: Radius.circular(15),
                      ),
                    ),
                  ),
                  onPressed: () {
                    FocusManager.instance.primaryFocus?.unfocus();
                    setState(() => _translated = false);
                  },
                ),
              ),
            ),
          Positioned(
            top: 0,
            right: 0,
            child: SafeArea(
              child: _settingsOpen
                  ? const SizedBox.shrink()
                  : IconButton(
                      key: const Key('settingsButton'),
                      tooltip: _t('settings'),
                      icon: const Icon(Icons.settings_outlined, color: _paper),
                      iconSize: 31 * scale,
                      style: IconButton.styleFrom(
                        backgroundColor: const Color(0xff302c22),
                        side: const BorderSide(color: _edge),
                        shape: const BeveledRectangleBorder(
                          borderRadius: BorderRadius.only(
                            bottomLeft: Radius.circular(15),
                          ),
                        ),
                      ),
                      onPressed: () => setState(() => _settingsOpen = true),
                    ),
            ),
          ),
          if (_settingsOpen)
            Positioned.fill(
              child: GestureDetector(
                onTap: () => setState(() => _settingsOpen = false),
                child: Container(color: Colors.black54),
              ),
            ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            right: _settingsOpen ? 0 : -size.width * .78,
            top: 0,
            bottom: 0,
            width: size.width * .78,
            child: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) => _settingsPanel(
                  _fitScale(scale, constraints.maxHeight, 650),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _selectorView(double scale) => CustomScrollView(
    primary: false,
    slivers: [
      SliverFillRemaining(
        hasScrollBody: false,
        child: Column(
          children: [
            const Spacer(),
            Transform.rotate(
              angle: -.09,
              child: Text(_t('echo'), style: _heading(67 * scale)),
            ),
            SizedBox(height: 20 * scale),
            ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (rect) => const RadialGradient(
                radius: .68,
                colors: [Colors.white, Colors.white, Colors.transparent],
                stops: [0, .54, 1],
              ).createShader(rect),
              child: Image.asset(
                'assets/ui/lexicon-pedestal.jpg',
                width: 465 * scale,
                height: 352 * scale,
                fit: BoxFit.cover,
              ),
            ),
            Container(
              width: double.infinity,
              margin: EdgeInsets.symmetric(horizontal: 45 * scale),
              padding: EdgeInsets.symmetric(vertical: 14 * scale),
              decoration: _panelDecoration(),
              alignment: Alignment.center,
              child: Text(
                _t('lexicon'),
                style: _heading(40 * scale, spacing: 6),
              ),
            ),
            SizedBox(height: 20 * scale),
            for (final name in ['dovahzul', 'falmer', 'daedric', 'dwemer'])
              Padding(
                padding: EdgeInsets.fromLTRB(
                  75 * scale,
                  0,
                  75 * scale,
                  14 * scale,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth: double.infinity,
                    minHeight: (94 * scale).clamp(48.0, double.infinity),
                  ),
                  child: OutlinedButton(
                    key: Key(
                      'select${name[0].toUpperCase()}${name.substring(1)}',
                    ),
                    onPressed: name == 'dovahzul'
                        ? () => setState(() => _translated = true)
                        : null,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: const Color(0xff20211c),
                      side: const BorderSide(color: _edge),
                      shape: const BeveledRectangleBorder(
                        borderRadius: BorderRadius.all(Radius.circular(11)),
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _t(name),
                          style: _heading(30 * scale),
                          textAlign: TextAlign.center,
                        ),
                        if (name != 'dovahzul')
                          Text(
                            _t('soon'),
                            style: TextStyle(
                              color: _gold,
                              fontSize: (15 * scale).clamp(
                                11.0,
                                double.infinity,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            const Spacer(flex: 2),
            _ornament(scale),
            SizedBox(height: 22 * scale),
          ],
        ),
      ),
    ],
  );

  Widget _translationView(double scale) => Column(
    children: [
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragUpdate: (details) => _drag += details.delta.dx,
        onHorizontalDragEnd: (_) {
          if (_drag < -35) _setPage(1);
          if (_drag > 35) _setPage(0);
          _drag = 0;
        },
        child: Column(
          children: [
            SizedBox(height: 48 * scale),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _indicator(0, scale),
                SizedBox(width: 16 * scale),
                _indicator(1, scale),
              ],
            ),
            SizedBox(height: 8 * scale),
            Text(_t('dovahzul'), style: _heading(55 * scale)),
            _ornament(scale),
            SizedBox(height: 18 * scale),
          ],
        ),
      ),
      Expanded(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          transitionBuilder: (child, animation) => SlideTransition(
            position: Tween<Offset>(
              begin: Offset(_page == 0 ? -0.18 : 0.18, 0),
              end: Offset.zero,
            ).animate(animation),
            child: FadeTransition(opacity: animation, child: child),
          ),
          child: KeyedSubtree(
            key: ValueKey(_page),
            child: _page == 0 ? _forwardPage(scale) : _reversePage(scale),
          ),
        ),
      ),
    ],
  );

  Widget _indicator(int index, double scale) => Semantics(
    label: _t(index == 0 ? 'toFocus' : 'fromFocus'),
    button: true,
    selected: _page == index,
    child: InkWell(
      key: Key('pageIndicator$index'),
      onTap: () => _setPage(index),
      borderRadius: BorderRadius.circular(30),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        child: Container(
          height: 18 * scale,
          width: 41 * scale,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            color: _page == index ? _gold : Colors.transparent,
            border: Border.all(color: _gold),
          ),
        ),
      ),
    ),
  );

  Widget _forwardPage(double scale) => ListView(
    primary: false,
    padding: EdgeInsets.fromLTRB(55 * scale, 0, 55 * scale, 30 * scale),
    children: [
      _textBlock(
        label: _t('enterText'),
        scale: scale,
        height: 193 * scale,
        controller: _source,
        fieldKey: const Key('sourceField'),
        copy: () => _source.text,
      ),
      _textBlock(
        label: _t('transcription'),
        scale: scale,
        height: 202 * scale,
        controller: _transcription,
        fieldKey: const Key('transcriptionField'),
        copy: () => _transcription.text,
      ),
      _textBlock(
        label: _t('runicInscription'),
        scale: scale,
        height: 210 * scale,
        value: _runes,
        valueKey: const Key('runeResult'),
        rune: true,
        copy: () => _runes,
        copyCodePoints: true,
      ),
    ],
  );

  Widget _reversePage(double scale) => ListView(
    primary: false,
    padding: EdgeInsets.fromLTRB(55 * scale, 0, 55 * scale, 30 * scale),
    children: [
      _textBlock(
        label: _t('reverseInput'),
        scale: scale,
        height: 285 * scale,
        controller: _reverse,
        fieldKey: const Key('reverseInput'),
        rune: true,
        copy: () => _reverse.text,
      ),
      _textBlock(
        label: _t('yourLanguage'),
        scale: scale,
        height: 285 * scale,
        value: _result,
        valueKey: const Key('reverseResult'),
        copy: () => _result,
      ),
    ],
  );

  Widget _textBlock({
    required String label,
    required double scale,
    required double height,
    required String Function() copy,
    TextEditingController? controller,
    Key? fieldKey,
    String? value,
    Key? valueKey,
    bool rune = false,
    bool copyCodePoints = false,
  }) => Padding(
    padding: EdgeInsets.only(bottom: 25 * scale),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: _heading(28 * scale)),
        SizedBox(height: 9 * scale),
        Container(
          height: height,
          decoration: _panelDecoration(parchment: true),
          child: Stack(
            children: [
              Positioned.fill(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    15 * scale,
                    9 * scale,
                    (45 * scale).clamp(52.0, double.infinity),
                    9 * scale,
                  ),
                  child: controller != null
                      ? TextField(
                          key: fieldKey,
                          controller: controller,
                          expands: true,
                          maxLines: null,
                          minLines: null,
                          style: _fieldStyle(scale, rune),
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                          ),
                          textAlignVertical: TextAlignVertical.top,
                        )
                      : SingleChildScrollView(
                          child: copyCodePoints
                              ? _runeOutput(
                                  value ?? '',
                                  valueKey,
                                  _fieldStyle(scale, rune),
                                )
                              : SelectableText(
                                  value ?? '',
                                  key: valueKey,
                                  style: _fieldStyle(scale, rune),
                                ),
                        ),
                ),
              ),
              Positioned(
                right: 4,
                bottom: 4,
                child: IconButton(
                  tooltip: copyCodePoints
                      ? _t('copyRuneCodes')
                      : '${_t('copy')} $label',
                  key: copyCodePoints
                      ? const Key('copyRuneCodesButton')
                      : Key(
                          'copy${label.replaceAll(RegExp(r'[^A-Za-z]'), '')}',
                        ),
                  icon: Icon(
                    Icons.copy_outlined,
                    size: 22 * scale,
                    color: _gold,
                  ),
                  onPressed: copyCodePoints
                      ? (value?.isEmpty ?? true)
                            ? null
                            : () => _copyRunes(copy())
                      : () => _runAction(() => _services.copyText(copy())),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _settingsPanel(double scale) => Container(
    key: const Key('settingsPanel'),
    decoration: const BoxDecoration(
      color: Color(0xff191b17),
      border: Border(left: BorderSide(color: _edge, width: 2)),
    ),
    child: Column(
      children: [
        Align(
          alignment: Alignment.topRight,
          child: IconButton(
            key: const Key('closeSettings'),
            tooltip: _t('closeSettings'),
            onPressed: () => setState(() => _settingsOpen = false),
            icon: const Icon(Icons.close, color: _paper),
          ),
        ),
        Expanded(
          child: CustomScrollView(
            primary: false,
            slivers: [
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    Text(_t('settings'), style: _heading(44 * scale)),
                    _ornament(scale),
                  ],
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: 22 * scale),
                sliver: SliverList.list(
                  children: [
                    SizedBox(height: 30 * scale),
                    Text(_t('systemLanguage'), style: _heading(26 * scale)),
                    DropdownButton<String>(
                      key: const Key('systemLanguage'),
                      value: _languages.any((item) => item.id == _languageId)
                          ? _languageId
                          : 'en-US',
                      isExpanded: true,
                      dropdownColor: const Color(0xff29291f),
                      items: _languages
                          .map(
                            (item) => DropdownMenuItem(
                              value: item.id,
                              child: Text(item.name),
                            ),
                          )
                          .toList(),
                      onChanged: (id) {
                        if (id == null) return;
                        _runAction(() async {
                          await _services.selectLanguage(id);
                          await _refreshLanguages();
                        });
                      },
                    ),
                    const Divider(color: _edge),
                    _settingAction(
                      Icons.download_outlined,
                      _t('downloadArchive'),
                      () => _runAction(_services.openArchiveDirectory),
                    ),
                    _settingAction(
                      Icons.archive_outlined,
                      _t('installArchive'),
                      () => _runAction(() async {
                        await _services.installArchive();
                        await _refreshLanguages();
                      }),
                    ),
                    _settingAction(
                      Icons.delete_outline,
                      _t('removeArchive'),
                      _showRemoveArchive,
                    ),
                    _settingAction(Icons.info_outline, _t('about'), _showAbout),
                  ],
                ),
              ),
              SliverFillRemaining(
                hasScrollBody: false,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Divider(color: _edge),
                    Center(
                      child: TextButton.icon(
                        onPressed: () => _runAction(_services.openRepository),
                        icon: const Icon(Icons.link),
                        label: Text(_t('repository')),
                      ),
                    ),
                    SizedBox(height: 16 * scale),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _settingAction(IconData icon, String title, VoidCallback action) =>
      Column(
        children: [
          Material(
            color: Colors.transparent,
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(icon, color: _gold),
              title: Text(
                title,
                style: const TextStyle(color: _paper, fontFamily: 'serif'),
              ),
              onTap: action,
            ),
          ),
          const Divider(color: _edge),
        ],
      );

  void _showAbout() => showAboutDialog(
    context: context,
    applicationName: _t('appTitle'),
    children: [Text(_t('aboutBody'))],
  );

  void _showRemoveArchive() {
    final removable = _languages
        .where((language) => language.id != 'en-US')
        .toList();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: Text(_t('removeArchive')),
        content: removable.isEmpty
            ? Text(_t('noArchives'))
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: removable
                    .map(
                      (language) => ListTile(
                        title: Text(language.name),
                        onTap: () async {
                          if (language.id == _languageId) {
                            final confirmed = await showDialog<bool>(
                              context: dialogContext,
                              builder: (confirmationContext) => AlertDialog(
                                scrollable: true,
                                title: Text(_t('switchEnglish')),
                                content: Text(_t('switchEnglishBody')),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(
                                      confirmationContext,
                                      false,
                                    ),
                                    child: Text(_t('cancel')),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.pop(
                                      confirmationContext,
                                      true,
                                    ),
                                    child: Text(_t('continue')),
                                  ),
                                ],
                              ),
                            );
                            if (confirmed != true) return;
                          }
                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext);
                          }
                          await _runAction(() async {
                            if (language.id == _languageId) {
                              await _services.selectLanguage('en-US');
                            }
                            await _services.removeArchive(language.id);
                            await _refreshLanguages();
                          });
                        },
                      ),
                    )
                    .toList(),
              ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(_t('close')),
          ),
        ],
      ),
    );
  }
}

double _fitScale(double widthScale, double height, double designHeight) =>
    (height / designHeight).clamp(.44, widthScale);

TextStyle _heading(double size, {double spacing = 0}) => TextStyle(
  color: _paper,
  fontFamily: 'serif',
  fontSize: size,
  letterSpacing: spacing,
  shadows: const [
    Shadow(color: Colors.black, blurRadius: 3, offset: Offset(1, 2)),
  ],
);

TextStyle _fieldStyle(double scale, bool rune) => TextStyle(
  color: _paper,
  fontSize: 25 * scale,
  fontFamily: rune ? 'DragonRunes' : 'serif',
  fontFamilyFallback: const ['serif'],
);

BoxDecoration _panelDecoration({bool parchment = false}) => BoxDecoration(
  gradient: const LinearGradient(
    colors: [Color(0xff34352e), Color(0xff262820)],
  ),
  border: Border.all(color: _gold, width: 1.4),
  borderRadius: const BorderRadius.all(Radius.circular(4)),
  image: parchment
      ? const DecorationImage(
          image: AssetImage('assets/ui/parchment.jpg'),
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(Color(0x55000000), BlendMode.darken),
        )
      : null,
  boxShadow: const [
    BoxShadow(color: Colors.black87, blurRadius: 10, offset: Offset(0, 5)),
  ],
);

Widget _ornament(double scale) => Row(
  mainAxisAlignment: MainAxisAlignment.center,
  children: [
    Container(width: 105 * scale, height: 1, color: _edge),
    Padding(
      padding: EdgeInsets.symmetric(horizontal: 10 * scale),
      child: Transform.rotate(
        angle: .7854,
        child: Container(
          width: 15 * scale,
          height: 15 * scale,
          decoration: BoxDecoration(border: Border.all(color: _gold, width: 2)),
        ),
      ),
    ),
    Container(width: 105 * scale, height: 1, color: _edge),
  ],
);

class _StoneBackdrop extends StatelessWidget {
  const _StoneBackdrop();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: RadialGradient(
        center: Alignment(0, -.35),
        radius: 1.1,
        colors: [Color(0xff34362e), Color(0xff161914), Color(0xff090b09)],
      ),
    ),
    child: Stack(
      fit: StackFit.expand,
      children: [
        const Opacity(
          opacity: .26,
          child: Image(
            image: AssetImage('assets/ui/stone.jpg'),
            repeat: ImageRepeat.repeat,
          ),
        ),
        CustomPaint(painter: _BackdropPainter()),
      ],
    ),
  );
}

class _BackdropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = _edge.withValues(alpha: .45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final center = Offset(size.width / 2, size.height * .3);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: size.width * .44),
      3.55,
      2.33,
      false,
      line,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: size.width * .39),
      3.6,
      2.22,
      false,
      line,
    );
    canvas.drawRect(
      Rect.fromLTWH(12, 12, size.width - 24, size.height - 24),
      line,
    );
    for (var i = 0; i < 4; i++) {
      final x = i.isEven ? 18.0 : size.width - 18;
      final y = i < 2 ? 18.0 : size.height - 18;
      final path = Path()
        ..moveTo(x + (i.isEven ? 0 : -28), y)
        ..lineTo(x, y)
        ..lineTo(x, y + (i < 2 ? 28 : -28));
      canvas.drawPath(path, line..strokeWidth = 4);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
