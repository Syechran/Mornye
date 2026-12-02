part of 'equalizer_screen.dart';

// The graph is wider than a phone screen, so it scrolls sideways and zooms.
const double _graphWidth = 1200;
const double _graphHeight = 288;
const double _graphHeader = 26;
const double _graphLeft = 36;
const double _graphRight = 14;
const double _graphBottom = 22;

const double _graphMinHz = 20;
const double _graphMaxHz = 20000;
const double _graphRange = 15;
final double _graphLogSpan = math.log(_graphMaxHz / _graphMinHz);

const List<double> _graphTicks = [
  20.0,
  50.0,
  100.0,
  200.0,
  500.0,
  1000.0,
  2000.0,
  5000.0,
  10000.0,
  20000.0,
];

class _GraphRegion {
  const _GraphRegion(this.name, this.low, this.high);

  final String name;
  final double low, high;
}

const List<_GraphRegion> _graphRegions = [
  _GraphRegion('SUB BASS', 20, 60),
  _GraphRegion('BASS', 60, 250),
  _GraphRegion('LOW MIDS', 250, 500),
  _GraphRegion('MID RANGE', 500, 2000),
  _GraphRegion('UPPER MIDS', 2000, 6000),
  _GraphRegion('HIGHS', 6000, 20000),
];

Rect _graphPlot(Size size) => Rect.fromLTRB(
  _graphLeft,
  _graphHeader,
  size.width - _graphRight,
  size.height - _graphBottom,
);

double _graphX(double hz, Rect plot) =>
    plot.left + math.log(hz / _graphMinHz) / _graphLogSpan * plot.width;

double _graphY(double gain, Rect plot) =>
    plot.center.dy -
    gain.clamp(-_graphRange, _graphRange) / _graphRange * plot.height / 2;

double _graphGainAt(double dy, Rect plot) =>
    ((plot.center.dy - dy) / (plot.height / 2) * _graphRange)
        .clamp(-_graphRange, _graphRange)
        .toDouble();

double _graphToneAt(double hz, double bass, double treble) =>
    bass / (1 + math.pow(hz / 180, 2)) + treble / (1 + math.pow(5000 / hz, 2));

String _graphHzLabel(double hz) => hz >= 1000
    ? '${(hz / 1000).toStringAsFixed(hz % 1000 == 0 ? 0 : 1)}kHz'
    : '${hz.toStringAsFixed(0)}Hz';

String _graphDbLabel(double db) =>
    db == 0 ? '0 dB' : '${db > 0 ? '+' : '−'}${db.abs().toStringAsFixed(0)} dB';

/// A SteelSeries-style response graph: a flat line that only shows a handle
/// where the listener presses and holds it. The rest of the time a one-finger
/// drag pans and a pinch zooms.
class _BandGraphView extends ConsumerStatefulWidget {
  const _BandGraphView();

  @override
  ConsumerState<_BandGraphView> createState() => _BandGraphViewState();
}

class _BandGraphViewState extends ConsumerState<_BandGraphView> {
  int? _active;

  Rect get _plot => _graphPlot(const Size(_graphWidth, _graphHeight));

  void _start(Offset position) {
    final settings = ref.read(equalizerProvider).settings;
    final frequencies = settings.frequencies;
    var best = 0;
    var bestDistance = double.infinity;
    for (var i = 0; i < frequencies.length; i++) {
      final distance = (_graphX(frequencies[i], _plot) - position.dx).abs();
      if (distance < bestDistance) {
        bestDistance = distance;
        best = i;
      }
    }
    setState(() => _active = best);
  }

  void _move(Offset position) {
    final index = _active;
    if (index == null) return;
    final settings = ref.read(equalizerProvider).settings;
    if (index >= settings.gains.length) return;
    final tone = _graphToneAt(
      settings.frequencies[index],
      settings.bass,
      settings.treble,
    );
    final gains = [...settings.gains];
    gains[index] = (_graphGainAt(position.dy, _plot) - tone)
        .clamp(-15.0, 15.0)
        .toDouble();
    ref
        .read(equalizerProvider.notifier)
        .update(settings.copyWith(gains: gains));
  }

  void _end() {
    if (_active != null) setState(() => _active = null);
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(
      equalizerProvider.select((state) => state.settings),
    );
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final labelStyle = theme.textTheme.labelSmall!;
    final textScaler = MediaQuery.textScalerOf(context);
    final enabled = settings.enabled;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: context.l10n.equalizerCurveDescription,
          child: SizedBox(
            height: _graphHeight,
            width: double.infinity,
            child: InteractiveViewer(
              constrained: false,
              minScale: 0.25,
              maxScale: 4,
              panAxis: PanAxis.horizontal,
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: _graphWidth,
                height: _graphHeight,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onLongPressStart: (details) => _start(details.localPosition),
                  onLongPressMoveUpdate: (details) =>
                      _move(details.localPosition),
                  onLongPressEnd: (_) => _end(),
                  onLongPressCancel: _end,
                  child: CustomPaint(
                    painter: _GraphPainter(
                      frequencies: settings.frequencies,
                      gains: settings.effectiveGains,
                      activeIndex: _active,
                      grid: colors.outlineVariant,
                      label: colors.onSurfaceVariant,
                      curve: enabled ? colors.primary : colors.outline,
                      surface: colors.surface,
                      bubble: colors.inverseSurface,
                      bubbleText: colors.onInverseSurface,
                      labelStyle: labelStyle,
                      textScaler: textScaler,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const _QuickToneRow(),
      ],
    );
  }
}

class _GraphPainter extends CustomPainter {
  _GraphPainter({
    required this.frequencies,
    required this.gains,
    required this.activeIndex,
    required this.grid,
    required this.label,
    required this.curve,
    required this.surface,
    required this.bubble,
    required this.bubbleText,
    required this.labelStyle,
    required this.textScaler,
  });

  final List<double> frequencies;
  final List<double> gains;
  final int? activeIndex;
  final Color grid, label, curve, surface, bubble, bubbleText;
  final TextStyle labelStyle;
  final TextScaler textScaler;

  TextPainter _label(
    String text, {
    Color? color,
    double? size,
    FontWeight? weight,
  }) {
    return TextPainter(
      text: TextSpan(
        text: text,
        style: labelStyle.copyWith(
          color: color ?? label,
          fontSize: size,
          fontWeight: weight,
        ),
      ),
      textDirection: TextDirection.ltr,
      textScaler: textScaler.clamp(maxScaleFactor: 1.3),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final plot = _graphPlot(size);
    double x(double hz) => _graphX(hz, plot);
    double y(double gain) => _graphY(gain, plot);

    final line = Paint()
      ..color = grid.withValues(alpha: 0.55)
      ..strokeWidth = 1;

    // Region headers.
    final headerStyle = labelStyle.copyWith(
      color: label,
      fontSize: 9,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.5,
    );
    for (var i = 0; i < _graphRegions.length; i++) {
      final region = _graphRegions[i];
      final left = x(region.low);
      final right = x(region.high);
      if (i > 0) {
        canvas.drawLine(Offset(left, 0), Offset(left, _graphHeader), line);
      }
      final text = TextPainter(
        text: TextSpan(text: region.name, style: headerStyle),
        textDirection: TextDirection.ltr,
        textScaler: textScaler.clamp(maxScaleFactor: 1.3),
        maxLines: 1,
      )..layout(maxWidth: math.max(0.0, right - left - 6));
      text.paint(
        canvas,
        Offset(
          (left + right) / 2 - text.width / 2,
          (_graphHeader - text.height) / 2,
        ),
      );
      text.dispose();
    }
    canvas.drawLine(
      Offset(0, _graphHeader),
      Offset(size.width, _graphHeader),
      line,
    );

    // Horizontal dB grid.
    for (final db in const [12.0, 6.0, 0.0, -6.0, -12.0]) {
      final gy = y(db);
      canvas.drawLine(Offset(plot.left, gy), Offset(plot.right, gy), line);
      final text = _label(_graphDbLabel(db), size: 9)..layout();
      text.paint(
        canvas,
        Offset(_graphLeft - 6 - text.width, gy - text.height / 2),
      );
      text.dispose();
    }

    // Vertical frequency grid and labels.
    for (final hz in _graphTicks) {
      final gx = x(hz);
      canvas.drawLine(Offset(gx, plot.top), Offset(gx, plot.bottom), line);
      final text = _label(_graphHzLabel(hz), size: 9)..layout();
      text.paint(canvas, Offset(gx - text.width / 2, plot.bottom + 4));
      text.dispose();
    }

    // Curve and its soft fill.
    if (frequencies.length > 1 && gains.length == frequencies.length) {
      final points = <Offset>[
        for (var i = 0; i < frequencies.length; i++)
          Offset(x(frequencies[i]), y(gains[i])),
      ];
      final path = _EqualizerCurve._monotoneSpline(points);
      final area = Path.from(path)
        ..lineTo(plot.right, y(0))
        ..lineTo(plot.left, y(0))
        ..close();
      canvas.save();
      canvas.clipRect(plot);
      canvas.drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              curve.withValues(alpha: 0.34),
              curve.withValues(alpha: 0.04),
              curve.withValues(alpha: 0.34),
            ],
          ).createShader(plot),
      );
      canvas.restore();
      canvas.drawPath(
        path,
        Paint()
          ..color = curve
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );
    }

    // The pressed handle, and nothing else, so a flat curve stays clean.
    final active = activeIndex;
    if (active != null &&
        active >= 0 &&
        active < frequencies.length &&
        active < gains.length) {
      final cx = x(frequencies[active]);
      final cy = y(gains[active]);
      final guide = Paint()
        ..color = curve.withValues(alpha: 0.35)
        ..strokeWidth = 1;
      for (var gy = plot.top; gy < plot.bottom; gy += 8) {
        canvas.drawLine(
          Offset(cx, gy),
          Offset(cx, math.min(gy + 4, plot.bottom)),
          guide,
        );
      }
      canvas.drawCircle(Offset(cx, cy), 7, Paint()..color = curve);
      canvas.drawCircle(Offset(cx, cy), 3.5, Paint()..color = surface);

      final text = _label(
        '${_graphHzLabel(frequencies[active])} · ${_signed(gains[active])} dB',
        color: bubbleText,
        size: 11,
        weight: FontWeight.w600,
      )..layout();
      final width = text.width + 16;
      final height = text.height + 8;
      final bx = cx.clamp(width / 2 + 4, size.width - width / 2 - 4).toDouble();
      final by = (cy - 24)
          .clamp(height / 2 + 4, size.height - height / 2 - 4)
          .toDouble();
      final rect = Rect.fromCenter(
        center: Offset(bx, by),
        width: width,
        height: height,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(8)),
        Paint()..color = bubble,
      );
      text.paint(
        canvas,
        Offset(
          rect.center.dx - text.width / 2,
          rect.center.dy - text.height / 2,
        ),
      );
      text.dispose();
    }
  }

  @override
  bool shouldRepaint(_GraphPainter oldDelegate) =>
      oldDelegate.activeIndex != activeIndex ||
      oldDelegate.grid != grid ||
      oldDelegate.label != label ||
      oldDelegate.curve != curve ||
      oldDelegate.surface != surface ||
      oldDelegate.bubble != bubble ||
      oldDelegate.bubbleText != bubbleText ||
      oldDelegate.labelStyle != labelStyle ||
      oldDelegate.textScaler != textScaler ||
      !listEquals(oldDelegate.frequencies, frequencies) ||
      !listEquals(oldDelegate.gains, gains);
}

/// Bass, Voice and Treble shortcuts under the graph.
class _QuickToneRow extends ConsumerWidget {
  const _QuickToneRow();

  void _setVoice(WidgetRef ref, double value) {
    final settings = ref.read(equalizerProvider).settings;
    final gains = [...settings.gains];
    for (var i = 0; i < settings.frequencies.length; i++) {
      final hz = settings.frequencies[i];
      if (hz >= 800 && hz <= 1250) {
        gains[i] = value.clamp(-15.0, 15.0).toDouble();
      }
    }
    ref
        .read(equalizerProvider.notifier)
        .update(settings.copyWith(gains: gains));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final values = ref.watch(
      equalizerProvider.select((state) {
        final settings = state.settings;
        return (
          bass: settings.bass,
          treble: settings.treble,
          voice: settings
              .gainAt(1000, includeTone: false)
              .clamp(-12.0, 12.0)
              .toDouble(),
        );
      }),
    );
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    void update(EqualizerSettings next) =>
        ref.read(equalizerProvider.notifier).update(next);

    Widget knob(String title, double value, ValueChanged<double> onChanged) {
      return Expanded(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
                Text(
                  _signed(value),
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            AppSlider(
              value: value.clamp(-12.0, 12.0),
              min: -12,
              max: 12,
              centered: true,
              semanticLabel: title,
              semanticFormatterCallback: (next) => '${_signed(next)} dB',
              onChanged: (next) =>
                  onChanged(_snap(next, 0.5).clamp(-12.0, 12.0)),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
        tokens.gapSm,
        tokens.gapSm,
        tokens.gapSm,
        tokens.gapXs,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          knob(
            'Bass',
            values.bass,
            (value) => update(
              ref.read(equalizerProvider).settings.copyWith(bass: value),
            ),
          ),
          SizedBox(width: tokens.gapMd),
          knob('Voice', values.voice, (value) => _setVoice(ref, value)),
          SizedBox(width: tokens.gapMd),
          knob(
            'Treble',
            values.treble,
            (value) => update(
              ref.read(equalizerProvider).settings.copyWith(treble: value),
            ),
          ),
        ],
      ),
    );
  }
}
