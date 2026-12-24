import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/buttons.dart';
import '../core/motion.dart';
import '../core/press.dart';
import '../core/tones.dart';
import '../data/models.dart';
import '../state/book.dart';
import 'curl.dart';
import 'job_page.dart';
import 'receipt.dart';
import 'signature.dart';

/// The customer's side of the pad. They sign the white one; it peels off and
/// the yellow one was underneath all along.
class SignPage extends ConsumerStatefulWidget {
  const SignPage(this.id, {super.key});
  final String id;

  @override
  ConsumerState<SignPage> createState() => _SignPageState();
}

class _SignPageState extends ConsumerState<SignPage>
    with SingleTickerProviderStateMixin {
  // The clock stops when the phone changes hands.
  late final _now = ref.read(nowProvider)();
  late final AnimationController _peel;
  final _white = GlobalKey();
  final _name = TextEditingController();
  Strokes _strokes = const [];
  ui.Image? _sheet;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _peel = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
  }

  @override
  void dispose() {
    _peel.dispose();
    _name.dispose();
    _sheet?.dispose();
    super.dispose();
  }

  /// A stray tap on the box isn't a signature.
  bool get _ready {
    var ink = 0.0;
    for (final s in _strokes) {
      for (var i = 1; i < s.length; i++) {
        ink += (s[i] - s[i - 1]).distance;
      }
    }
    return ink > .15 && _name.text.trim().isNotEmpty;
  }

  Future<void> _tear(Job j) async {
    if (_busy) return;
    _busy = true;
    FocusManager.instance.primaryFocus?.unfocus();
    final calm = reduceMotion(context);
    final box =
        _white.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final picture = await box.toImage(
      pixelRatio: MediaQuery.devicePixelRatioOf(context),
    );
    if (!mounted) return picture.dispose();
    await ref
        .read(bookProvider.notifier)
        .finish(j, _name.text.trim(), _strokes, _now);
    if (!mounted) return picture.dispose();
    setState(() => _sheet = picture);
    HapticFeedback.mediumImpact();
    await _peel
        .animateTo(
          1,
          duration: calm ? const Duration(milliseconds: 1) : null,
          curve: const Cubic(.55, .06, .32, 1),
        )
        .orCancel
        .catchError((_) {});
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final day = ref.watch(bookProvider.select((b) => b.day))!;
    final j = day.job(widget.id);
    final done = _sheet != null;
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: Tones.bench,
      body: Column(
        children: [
          SizedBox(height: pad.top),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 4, 22, 0),
            child: AnimatedOpacity(
              opacity: done ? 0 : 1,
              duration: const Duration(milliseconds: 200),
              child: IgnorePointer(
                ignoring: done,
                child: const Align(
                  alignment: Alignment.centerLeft,
                  child: BackWord(),
                ),
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              // The sheet may leave the page once it's torn, not before.
              clipBehavior: done ? Clip.none : Clip.hardEdge,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 26),
              child: done
                  ? Stack(
                      clipBehavior: Clip.none,
                      children: [
                        RepaintBoundary(child: yellowCopy(j, day)),
                        if (_peel.value < 1)
                          Positioned.fill(
                            child: RepaintBoundary(
                              child: CustomPaint(
                                painter: CurlPainter(_sheet!, _peel),
                              ),
                            ),
                          ),
                      ],
                    )
                  : RepaintBoundary(
                      key: _white,
                      child: Receipt(
                        job: j,
                        day: day,
                        now: _now,
                        name: _NameField(_name, () => setState(() {})),
                        sign: Stack(
                          children: [
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: Tones.bench.withValues(alpha: .45),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: SignBox(
                                strokes: _strokes,
                                onChange: (s) {
                                  FocusManager.instance.primaryFocus?.unfocus();
                                  setState(() => _strokes = s);
                                },
                              ),
                            ),
                            Positioned.fill(
                              child: IgnorePointer(
                                child: Center(
                                  child: AnimatedOpacity(
                                    opacity: _strokes.isEmpty ? 1 : 0,
                                    duration: const Duration(milliseconds: 140),
                                    child: ExcludeSemantics(
                                      child: Text(
                                        'Sign here',
                                        style: type(20, color: Tones.soft),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ),
          Container(
            color: Tones.bench,
            padding: EdgeInsets.fromLTRB(16, 8, 16, 12 + pad.bottom),
            child: done
                ? BigButton(
                    'Back to the day',
                    onTap: () =>
                        Navigator.of(context).popUntil((r) => r.isFirst),
                  )
                : Row(
                    children: [
                      if (_strokes.isNotEmpty) ...[
                        Press(
                          label: 'Clear the signature',
                          onTap: () => setState(() => _strokes = const []),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 20,
                            ),
                            child: ExcludeSemantics(
                              child: Text(
                                'Clear',
                                style: type(19, weight: 600),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                      ],
                      Expanded(
                        child: BigButton(
                          'Tear it off',
                          onTap: _ready ? () => _tear(j) : null,
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _NameField extends StatelessWidget {
  const _NameField(this.name, this.onChange);
  final TextEditingController name;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) => TextField(
    controller: name,
    onChanged: (_) => onChange(),
    onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
    textCapitalization: TextCapitalization.words,
    textInputAction: TextInputAction.done,
    autofillHints: const [],
    enableSuggestions: false,
    cursorColor: Tones.carbon,
    style: type(19.5),
    decoration: InputDecoration(
      isDense: true,
      hintText: 'Your name',
      hintStyle: type(19.5, color: Tones.soft),
      contentPadding: const EdgeInsets.symmetric(vertical: 13),
      enabledBorder: const UnderlineInputBorder(
        borderSide: BorderSide(color: Tones.soft, width: 1.4),
      ),
      focusedBorder: const UnderlineInputBorder(
        borderSide: BorderSide(color: Tones.carbon, width: 2.4),
      ),
    ),
  );
}
