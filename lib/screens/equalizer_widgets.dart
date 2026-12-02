part of 'equalizer_screen.dart';

/// iOS section footer: secondary text under the group it explains.
class _Footnote extends StatelessWidget {
  const _Footnote(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final inset = settingsHorizontalInset(context, constraints.maxWidth) + 16;
      final theme = Theme.of(context);
      // The form's notes sit on its control column.
      final column = MornyeSettingsForm.of(context)
          ? settingsFormColumn(constraints.maxWidth)
          : null;
      return Padding(
        padding: column == null
            ? EdgeInsets.fromLTRB(inset, 4, inset, 8)
            : EdgeInsetsDirectional.fromSTEB(
                column.controls,
                0,
                column.right,
                8,
              ),
        child: Text(
          text,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      );
    },
  );
}

/// iOS "value" cell detail: the current choice in secondary text before the
/// disclosure chevron.
class _DetailValue extends StatelessWidget {
  const _DetailValue(this.value);

  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = theme.colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 160),
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyLarge?.copyWith(color: secondary),
          ),
        ),
        const SizedBox(width: 6),
        AppIcon.adaptive(Icons.chevron_right, size: 20, color: secondary),
      ],
    );
  }
}

/// The desktop form's preset pop-up. A tone matching no preset shows as
/// Custom; saved presets add a button to manage them.
class _FormPresetRow extends ConsumerWidget {
  const _FormPresetRow({required this.onManage});

  final VoidCallback onManage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final saved = ref.watch(equalizerProvider.select((s) => s.presets));
    final selected = ref.watch(_selectedEqualizerPresetProvider);
    final presets = [...EqualizerPreset.builtIn, ...saved];
    final custom = selected == null;
    final offset = custom ? 1 : 0;
    return SettingsFormChoiceRow(
      title: l10n.equalizerPresets,
      labels: [
        if (custom) l10n.equalizerCustom,
        for (final preset in presets) preset.name,
      ],
      selectedIndex: custom ? 0 : presets.indexOf(selected),
      onChanged: (index) {
        if (index < offset) return;
        ref
            .read(equalizerProvider.notifier)
            .applyPreset(presets[index - offset]);
      },
      footer: saved.isEmpty
          ? null
          : SettingsFormPushButton(
              title: l10n.equalizerManagePresets,
              onPressed: onManage,
            ),
    );
  }
}

/// iOS action cell: tinted text that runs a command instead of navigating.
class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.label,
    required this.onTap,
    this.destructive = false,
    this.last = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool destructive, last;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = context.tokens;
    final color = onTap == null
        ? theme.disabledColor
        : destructive
        ? colors.error
        : colors.primary;
    if (MornyeSettingsForm.of(context)) {
      return SettingsFormButtonRow(
        title: label,
        titleColor: destructive ? colors.error : null,
        onPressed: onTap,
      );
    }
    return Semantics(
      button: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: onTap,
            highlightColor: colors.onSurface.withValues(alpha: 0.06),
            splashFactory: NoSplash.splashFactory,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: tokens.minTouchTarget),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: tokens.rowPaddingH,
                  vertical: tokens.rowPaddingV,
                ),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    label,
                    style: theme.textTheme.bodyLarge?.copyWith(color: color),
                  ),
                ),
              ),
            ),
          ),
          if (!last)
            Divider(
              height: 1,
              indent: tokens.rowPaddingH,
              endIndent: tokens.rowPaddingH,
              color: colors.outlineVariant,
            ),
        ],
      ),
    );
  }
}

class _EqualizerOverview extends ConsumerWidget {
  const _EqualizerOverview({this.onEnabledChanged});

  /// Shows the master switch beside the title; Mornye keeps it in its own
  /// row above.
  final ValueChanged<bool>? onEnabledChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(
      equalizerProvider.select((state) => state.settings),
    );
    final presetName =
        ref.watch(_selectedEqualizerPresetProvider)?.name ??
        context.l10n.equalizerCustom;
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = context.tokens;
    final enabled = settings.enabled;
    final curveColor = enabled ? colors.primary : colors.outline;
    // Turning the equalizer on or off recolors the title and the curve on
    // the effects spring.
    final recolor = AppMotion.effects(
      context,
      AppMotionSpec(tokens.motionMedium, Curves.linear),
    );
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        tokens.rowPaddingH,
        tokens.gapLg,
        tokens.gapLg,
        tokens.gapLg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedDefaultTextStyle(
                      duration: recolor.duration,
                      curve: recolor.curve,
                      style: theme.textTheme.headlineSmall!.copyWith(
                        fontWeight: FontWeight.w600,
                        color: enabled
                            ? colors.onSurface
                            : colors.onSurfaceVariant,
                      ),
                      child: Text(
                        presetName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    SizedBox(height: tokens.gapXs),
                    Row(
                      children: [
                        const BetaBadge(),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            '${settings.parametric ? l10n.equalizerFilterCount(settings.filters.length) : '${settings.gains.length} ${l10n.equalizerBands.toLowerCase()}'} · ${l10n.equalizerPreamp} ${_signed(settings.inputGain)} dB',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (onEnabledChanged != null) ...[
                SizedBox(width: tokens.gapMd),
                AppSwitch(
                  value: enabled,
                  semanticLabel: l10n.equalizerEnable,
                  onChanged: onEnabledChanged,
                ),
              ],
            ],
          ),
          SizedBox(height: tokens.gapLg),
          Semantics(
            label: l10n.equalizerCurveDescription,
            child: SizedBox(
              height: 152,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  RepaintBoundary(
                    child: CustomPaint(
                      size: Size.infinite,
                      painter: _EqualizerGridPainter(
                        grid: colors.outlineVariant,
                        label: colors.onSurfaceVariant,
                        labelStyle: theme.textTheme.labelSmall!,
                        textScaler: MediaQuery.textScalerOf(context),
                      ),
                    ),
                  ),
                  TweenAnimationBuilder<Color?>(
                    tween: ColorTween(end: curveColor),
                    duration: recolor.duration,
                    curve: recolor.curve,
                    builder: (context, color, _) => RepaintBoundary(
                      child: CustomPaint(
                        size: Size.infinite,
                        painter: _EqualizerCurve(
                          settings: settings,
                          color: color ?? curveColor,
                          labelStyle: theme.textTheme.labelSmall!,
                          textScaler: MediaQuery.textScalerOf(context),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: tokens.gapSm),
          Text(
            l10n.equalizerCurve,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _PresetBar extends ConsumerWidget {
  const _PresetBar({
    required this.busy,
    required this.onApply,
    required this.onSave,
    required this.onReset,
    required this.onAction,
  });

  final bool busy;
  final ValueChanged<EqualizerPreset> onApply;
  final VoidCallback onSave;
  final VoidCallback onReset;
  final ValueChanged<_PresetAction> onAction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final custom = ref.watch(
      equalizerProvider.select((state) => state.presets),
    );
    final presets = [...EqualizerPreset.builtIn, ...custom];
    final selected = ref.watch(_selectedEqualizerPresetProvider);
    final parametric = ref.watch(
      equalizerProvider.select((state) => state.settings.parametric),
    );
    final l10n = context.l10n;
    final tokens = context.tokens;
    return LayoutBuilder(
      builder: (context, constraints) {
        final inset = settingsHorizontalInset(context, constraints.maxWidth);
        final chips = [
          for (final preset in presets)
            AppChoiceChip(
              label: Text(preset.name),
              selected: preset == selected,
              singleChoice: true,
              onSelected: (_) => onApply(preset),
            ),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // A mouse cannot swipe a clipped row, so desktop windows wrap
            // every preset onto view.
            if (isDesktopPlatform)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: inset),
                child: Wrap(
                  spacing: tokens.gapSm,
                  runSpacing: tokens.gapSm,
                  children: chips,
                ),
              )
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: inset),
                child: Row(spacing: tokens.gapSm, children: chips),
              ),
            SizedBox(height: tokens.gapMd),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: inset),
              child: Row(
                children: [
                  // The button takes the room up to the icons and keeps its
                  // own width at the start, so the icons end the row. A
                  // Flexible beside a Spacer left them mid-row: the two
                  // halved the free width and the button used little of its
                  // half.
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: ExpressiveButton(
                        onPressed: onSave,
                        tonal: true,
                        icon: const AppIcon(Icons.bookmark_add_outlined),
                        child: Text(
                          l10n.equalizerSavePreset,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                  ExpressiveIconButton(
                    tooltip: l10n.libraryFilterReset,
                    icon: const AppIcon(Icons.restart_alt),
                    onPressed: onReset,
                  ),
                  AppMenuButton<_PresetAction>(
                    icon: const AppIcon(Icons.more_vert),
                    tooltip: l10n.equalizerPresets,
                    onSelected: onAction,
                    items: [
                      AppMenuItem(
                        value: _PresetAction.manage,
                        label: l10n.equalizerManagePresets,
                        leading: const AppIcon(Icons.tune),
                      ),
                      if (!busy)
                        AppMenuItem(
                          value: _PresetAction.import,
                          label: l10n.equalizerImport,
                          leading: const AppIcon(Icons.file_open_outlined),
                        ),
                      AppMenuItem(
                        value: _PresetAction.export,
                        label: l10n.equalizerExport,
                        leading: const AppIcon(Icons.ios_share),
                      ),
                      if (parametric)
                        AppMenuItem(
                          value: _PresetAction.exportFilters,
                          label: l10n.equalizerExportFilters,
                          leading: const AppIcon(Icons.description_outlined),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// How the graphic bands are edited: a draggable response graph, or the
/// precise vertical faders.
enum _BandView { graph, sliders }

class _BandEditor extends ConsumerStatefulWidget {
  const _BandEditor();

  @override
  ConsumerState<_BandEditor> createState() => _BandEditorState();
}

class _BandEditorState extends ConsumerState<_BandEditor> {
  static const _minColumnWidth = 32.0;
  static const _faderHeight = 208.0;

  /// The graph edits a fixed, fine resolution; the band choice below only
  /// shapes the sliders and their audio.
  static const _graphBands = 31;

  _BandView _view = _BandView.graph;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncGraphBands());
  }

  void _syncGraphBands() {
    if (!mounted || _view != _BandView.graph) return;
    final settings = ref.read(equalizerProvider).settings;
    if (settings.gains.length != _graphBands) {
      ref
          .read(equalizerProvider.notifier)
          .update(settings.withBandCount(_graphBands));
    }
  }

  void _setGain(WidgetRef ref, int index, double value) {
    final settings = ref.read(equalizerProvider).settings;
    if (index >= settings.gains.length) return;
    final gains = [...settings.gains];
    gains[index] = value;
    ref
        .read(equalizerProvider.notifier)
        .update(settings.copyWith(gains: gains));
  }

  Widget _countPicker(BuildContext context, WidgetRef ref, int count) {
    const counts = EqualizerSettings.bandCounts;
    void select(int index) => ref
        .read(equalizerProvider.notifier)
        .update(
          ref.read(equalizerProvider).settings.withBandCount(counts[index]),
        );
    if (context.isMornye) {
      return Semantics(
        label: context.l10n.equalizerBands,
        child: MornyeSegmentedControl(
          labels: [for (final value in counts) '$value'],
          selectedIndex: counts.indexOf(count),
          onChanged: select,
          samplesBackdrop: false,
        ),
      );
    }
    if (materialExpressiveEnabled(context)) {
      return MaterialExpressiveScope(
        skipAutofocus: true,
        child: M3EButtonGroup(
          type: M3EButtonGroupType.connected,
          style: M3EButtonStyle.filled,
          // Connected segments fill the row, so the 40 dp small button gets
          // no inflated target; 48 keeps each segment a full touch target.
          size: M3EButtonSize.sm.copyWith(height: 48),
          selectedIndex: counts.indexOf(count),
          selectionRequired: true,
          onSelectedIndexChanged: (index) {
            if (index != null) select(index);
          },
          semanticLabel: context.l10n.equalizerBands,
          actions: [
            for (final value in counts)
              M3EButtonGroupAction(label: Text('$value')),
          ],
        ),
      );
    }
    return SegmentedButton<int>(
      showSelectedIcon: false,
      segments: [
        for (final value in counts)
          ButtonSegment(value: value, label: Text('$value')),
      ],
      selected: {count},
      onSelectionChanged: (value) => select(counts.indexOf(value.first)),
    );
  }

  Widget _viewPicker(BuildContext context) => _Segments(
    labels: const ['Graph', 'Sliders'],
    selected: _view.index,
    onChanged: (index) {
      setState(() => _view = _BandView.values[index]);
      _syncGraphBands();
    },
    semanticLabel: context.l10n.equalizerBands,
  );

  /// The graph works on a fixed set of key frequencies, so it never needs the
  /// 5/10/15/31 band choice; that row belongs to the precise faders.
  bool get _showsBandCount => _view == _BandView.sliders;

  Widget _faders(
    BuildContext context,
    WidgetRef ref,
    List<double> frequencies,
    int count,
  ) {
    final tokens = context.tokens;
    final colors = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth - tokens.gapSm * 2;
        final width = math.max(_minColumnWidth, available / count);
        final scrolls = width * count > available + 0.5;
        final faders = Row(
          children: [
            for (var i = 0; i < count; i++)
              SizedBox(
                width: width,
                child: Consumer(
                  builder: (context, ref, _) {
                    final (gain, _) = ref.watch(
                      equalizerProvider.select((state) {
                        final value = i < state.settings.gains.length
                            ? state.settings.gains[i]
                            : 0.0;
                        return (value, value.isNegative);
                      }),
                    );
                    return _BandFader(
                      frequency: frequencies[i],
                      gain: gain,
                      width: width,
                      height: _faderHeight,
                      resetLabel: l10n.libraryFilterReset,
                      onChanged: (v) => _setGain(ref, i, v),
                    );
                  },
                ),
              ),
          ],
        );
        return Stack(
          children: [
            // 0 dB reference across every fader.
            Positioned(
              left: tokens.gapSm,
              right: tokens.gapSm,
              top: _BandFader.labelExtent + _faderHeight / 2,
              child: Divider(
                height: 1,
                color: colors.outlineVariant.withValues(alpha: 0.6),
              ),
            ),
            scrolls
                ? DesktopScrollArrows(
                    builder: (context, controller) => SingleChildScrollView(
                      controller: controller,
                      scrollDirection: Axis.horizontal,
                      padding: EdgeInsets.symmetric(horizontal: tokens.gapSm),
                      child: faders,
                    ),
                  )
                : Padding(
                    padding: EdgeInsets.symmetric(horizontal: tokens.gapSm),
                    child: faders,
                  ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // A preset can bring its own band count; the graph keeps its fine grid
    // while it is the view on screen.
    ref.listen(
      equalizerProvider.select((state) => state.settings.gains.length),
      (previous, next) {
        if (_view == _BandView.graph && next != _graphBands) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _syncGraphBands();
          });
        }
      },
    );
    final tokens = context.tokens;
    final count = ref.watch(
      equalizerProvider.select((state) => state.settings.gains.length),
    );
    final frequencies = ref.read(equalizerProvider).settings.frequencies;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: tokens.gapLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: settingsRowPadding(
              context,
              EdgeInsets.symmetric(horizontal: tokens.gapLg),
            ),
            child: _viewPicker(context),
          ),
          if (_showsBandCount) ...[
            SizedBox(height: tokens.gapMd),
            Padding(
              padding: settingsRowPadding(
                context,
                EdgeInsets.symmetric(horizontal: tokens.gapLg),
              ),
              child: SizedBox(
                width: double.infinity,
                child: _countPicker(context, ref, count),
              ),
            ),
          ],
          SizedBox(height: tokens.gapLg),
          // Both views stay built so switching keeps each one's place and the
          // precise faders stay reachable for fine adjustment.
          IndexedStack(
            index: _view.index,
            children: [
              SizedBox(width: double.infinity, child: const _BandGraphView()),
              SizedBox(
                width: double.infinity,
                child: _faders(context, ref, frequencies, count),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A draggable response graph with a few key points from sub bass to airy.
/// The band count below only shapes the sliders and the audio resolution.
class _BandGraph extends ConsumerStatefulWidget {
  const _BandGraph();

  @override
  ConsumerState<_BandGraph> createState() => _BandGraphState();
}

class _BandGraphState extends ConsumerState<_BandGraph> {
  static const _height = 240.0;
  static const _range = 18.0;
  static const _minHz = 20.0, _maxHz = 20000.0;
  static const _handleRadius = 10.0;
  static final double _logSpan = math.log(_maxHz / _minHz);

  /// The key points the graph drags, from sub bass to airy. The band count
  /// below only shapes the sliders and the audio resolution; the graph always
  /// shows this one curve.
  static const _controlHz = <double>[20, 63, 160, 400, 1000, 3150, 8000, 20000];

  int? _dragging;

  /// The control gains the graph currently shows. They survive band-count
  /// changes and are re-sampled only when the settings change elsewhere.
  List<double>? _controls;
  List<double>? _writtenGains;

  static double _x(double hz, Rect plot) =>
      plot.left + math.log(hz / _minHz) / _logSpan * plot.width;

  static double _y(double gain, Rect plot) =>
      plot.center.dy - gain.clamp(-_range, _range) / _range * plot.height / 2;

  static double _gainAt(double dy, Rect plot) =>
      ((plot.center.dy - dy) / (plot.height / 2) * _range)
          .clamp(-_range, _range)
          .toDouble();

  /// The tone controls merge into the drawn curve, so a drag target is taken
  /// back out before it becomes the band's own gain.
  static double _toneAt(double hz, double bass, double treble) =>
      bass / (1 + math.pow(hz / 180, 2)) +
      treble / (1 + math.pow(5000 / hz, 2));

  /// The control gains at an arbitrary frequency, interpolated in log space.
  static double _interpolate(double hz, List<double> gains) {
    if (hz <= _controlHz.first) return gains.first;
    for (var i = 1; i < _controlHz.length; i++) {
      if (hz <= _controlHz[i]) {
        final t =
            math.log(hz / _controlHz[i - 1]) /
            math.log(_controlHz[i] / _controlHz[i - 1]);
        return gains[i - 1] + (gains[i] - gains[i - 1]) * t;
      }
    }
    return gains.last;
  }

  Rect _plotFor(Size size, TextStyle labelStyle, TextScaler textScaler) {
    final (gutter, bottomInset) = _equalizerPlotInsets(labelStyle, textScaler);
    return Rect.fromLTRB(
      gutter,
      4,
      size.width - _handleRadius,
      size.height - bottomInset,
    );
  }

  List<double> _controlsFor(EqualizerSettings settings) {
    final written = _writtenGains;
    final current = _controls;
    if (current == null ||
        written == null ||
        !listEquals(settings.gains, written)) {
      final sampled = [
        for (final hz in _controlHz) settings.gainAt(hz, includeTone: true),
      ];
      _controls = sampled;
      _writtenGains = settings.gains;
      return sampled;
    }
    return current;
  }

  /// Picks the key point nearest the pointer's frequency, so a vertical drag
  /// anywhere on the plot moves the obvious point instead of missing it.
  void _pick(Offset position, Rect plot) {
    var best = 0;
    var bestDistance = double.infinity;
    for (var i = 0; i < _controlHz.length; i++) {
      final distance = (_x(_controlHz[i], plot) - position.dx).abs();
      if (distance < bestDistance) {
        bestDistance = distance;
        best = i;
      }
    }
    setState(() => _dragging = best);
  }

  void _drag(Offset position, Rect plot) {
    final index = _dragging;
    if (index == null) return;
    final settings = ref.read(equalizerProvider).settings;
    final controls = _controlsFor(settings);
    controls[index] = _gainAt(position.dy, plot).clamp(-15.0, 15.0).toDouble();
    final gains = [
      for (final hz in settings.frequencies)
        (_interpolate(hz, controls) -
                _toneAt(hz, settings.bass, settings.treble))
            .clamp(-15.0, 15.0)
            .toDouble(),
    ];
    _writtenGains = gains;
    ref
        .read(equalizerProvider.notifier)
        .update(settings.copyWith(gains: gains));
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(
      equalizerProvider.select((state) => state.settings),
    );
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = context.tokens;
    final l10n = context.l10n;
    final labelStyle = theme.textTheme.labelSmall!;
    final textScaler = MediaQuery.textScalerOf(context);
    final controls = _controlsFor(settings);
    final enabled = settings.enabled;
    final curveColor = enabled ? colors.primary : colors.outline;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: tokens.gapSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            label: l10n.equalizerCurveDescription,
            child: SizedBox(
              height: _height,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final size = Size(constraints.maxWidth, _height);
                  final plot = _plotFor(size, labelStyle, textScaler);
                  final points = [
                    for (var i = 0; i < _controlHz.length; i++)
                      Offset(_x(_controlHz[i], plot), _y(controls[i], plot)),
                  ];
                  // The eager recognizer claims the pointer, so the page
                  // scroll (the same vertical axis) cannot steal the drag;
                  // the listener then drives the points.
                  return RawGestureDetector(
                    behavior: HitTestBehavior.opaque,
                    gestures: <Type, GestureRecognizerFactory>{
                      EagerGestureRecognizer:
                          GestureRecognizerFactoryWithHandlers<
                            EagerGestureRecognizer
                          >(() => EagerGestureRecognizer(), (_) {}),
                    },
                    child: Listener(
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: (event) =>
                          _pick(event.localPosition, plot),
                      onPointerMove: (event) =>
                          _drag(event.localPosition, plot),
                      onPointerUp: (_) => setState(() => _dragging = null),
                      onPointerCancel: (_) => setState(() => _dragging = null),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          RepaintBoundary(
                            child: CustomPaint(
                              painter: _EqualizerGridPainter(
                                grid: colors.outlineVariant,
                                label: colors.onSurfaceVariant,
                                labelStyle: labelStyle,
                                textScaler: textScaler,
                                rightPadding: _handleRadius,
                              ),
                            ),
                          ),
                          RepaintBoundary(
                            child: CustomPaint(
                              painter: _GraphCurvePainter(
                                points: points,
                                plot: plot,
                                color: curveColor,
                              ),
                            ),
                          ),
                          RepaintBoundary(
                            child: CustomPaint(
                              painter: _BandHandlesPainter(
                                points: points,
                                activeIndex: _dragging,
                                accent: curveColor,
                                surface: colors.surface,
                                bubble: colors.inverseSurface,
                                bubbleText: colors.onInverseSurface,
                                labelStyle: labelStyle,
                                textScaler: textScaler,
                                values: [
                                  for (var i = 0; i < _controlHz.length; i++)
                                    '${_frequency(_controlHz[i])} · '
                                        '${_signed(controls[i])} dB',
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          SizedBox(height: tokens.gapSm),
          Text(
            l10n.equalizerCurve,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Draws the graph's own smooth curve through its key points, so the handles
/// sit exactly on the line whatever band count the audio uses.
class _GraphCurvePainter extends CustomPainter {
  _GraphCurvePainter({
    required this.points,
    required this.plot,
    required this.color,
  });

  final List<Offset> points;
  final Rect plot;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final line = _EqualizerCurve._monotoneSpline(points);
    final area = Path.from(line)
      ..lineTo(plot.right, plot.center.dy)
      ..lineTo(plot.left, plot.center.dy)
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
            color.withValues(alpha: 0.42),
            color.withValues(alpha: 0.12),
            color.withValues(alpha: 0.42),
          ],
        ).createShader(plot),
    );
    canvas.restore();
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_GraphCurvePainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.plot != plot ||
      !listEquals(oldDelegate.points, points);
}

/// Draws a knob at every key point and, while one is dragged, its gain.
class _BandHandlesPainter extends CustomPainter {
  _BandHandlesPainter({
    required this.points,
    required this.activeIndex,
    required this.accent,
    required this.surface,
    required this.bubble,
    required this.bubbleText,
    required this.labelStyle,
    required this.textScaler,
    required this.values,
  });

  final List<Offset> points;
  final int? activeIndex;
  final Color accent, surface, bubble, bubbleText;
  final TextStyle labelStyle;
  final TextScaler textScaler;
  final List<String> values;

  static const _radius = 8.0;

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = surface;
    final ring = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (var i = 0; i < points.length; i++) {
      final active = i == activeIndex;
      final radius = active ? _radius + 2 : _radius;
      canvas.drawCircle(points[i], radius, fill);
      canvas.drawCircle(
        points[i],
        radius,
        ring..strokeWidth = active ? 2.5 : 2,
      );
    }
    final index = activeIndex;
    if (index == null || index >= points.length || index >= values.length) {
      return;
    }
    final value = TextPainter(
      text: TextSpan(
        text: values[index],
        style: labelStyle.copyWith(
          color: bubbleText,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
      textScaler: textScaler.clamp(maxScaleFactor: 1.3),
    )..layout();
    final center = points[index];
    final width = value.width + 16;
    final height = value.height + 8;
    final cx = center.dx
        .clamp(width / 2 + 4, size.width - width / 2 - 4)
        .toDouble();
    final cy = (center.dy - 24)
        .clamp(height / 2 + 4, size.height - height / 2 - 4)
        .toDouble();
    final rect = Rect.fromCenter(
      center: Offset(cx, cy),
      width: width,
      height: height,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(8)),
      Paint()..color = bubble,
    );
    value.paint(
      canvas,
      Offset(
        rect.center.dx - value.width / 2,
        rect.center.dy - value.height / 2,
      ),
    );
    value.dispose();
  }

  @override
  bool shouldRepaint(_BandHandlesPainter oldDelegate) =>
      oldDelegate.activeIndex != activeIndex ||
      oldDelegate.accent != accent ||
      oldDelegate.surface != surface ||
      oldDelegate.bubble != bubble ||
      oldDelegate.bubbleText != bubbleText ||
      oldDelegate.labelStyle != labelStyle ||
      oldDelegate.textScaler != textScaler ||
      !listEquals(oldDelegate.points, points) ||
      !listEquals(oldDelegate.values, values);
}

class _BandFader extends StatelessWidget {
  const _BandFader({
    required this.frequency,
    required this.gain,
    required this.width,
    required this.height,
    required this.resetLabel,
    required this.onChanged,
  });

  final double frequency;
  final double gain;
  final double width;
  final double height;
  final String resetLabel;
  final ValueChanged<double> onChanged;

  /// Height of the gain label and its gap above the fader, so the 0 dB line
  /// can align with the faders' centers.
  static const labelExtent = 32.0 + 4;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = context.tokens;
    final active = gain != 0;
    final mornye = context.isMornye;
    final hz = _frequency(frequency);
    final valueStyle = theme.textTheme.labelMedium?.copyWith(
      fontWeight: FontWeight.w600,
      fontFeatures: const [FontFeature.tabularFigures()],
      color: !active
          ? colors.onSurfaceVariant
          : mornye
          ? colors.primary
          : colors.onSecondaryContainer,
    );
    final semanticLabel = '$hz Hz';
    String semantics(double v) => '${v.toStringAsFixed(1)} dB';
    return Column(
      children: [
        Tooltip(
          message: '$resetLabel $hz Hz',
          child: SizedBox(
            height: 32,
            child: Center(
              child: Material(
                // iOS shows the gain as plain tinted text, Material as a badge.
                color: active && !mornye
                    ? colors.secondaryContainer
                    : Colors.transparent,
                shape: const StadiumBorder(),
                clipBehavior: Clip.antiAlias,
                animationDuration: tokens.motionFast,
                child: InkWell(
                  onTap: active ? () => onChanged(0) : null,
                  child: Container(
                    height: 28,
                    constraints: BoxConstraints(maxWidth: width - 2),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    alignment: Alignment.center,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(_signed(gain), style: valueStyle),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: height,
          child: mornye
              ? MornyeLevelSlider(
                  vertical: true,
                  value: gain,
                  min: -15,
                  max: 15,
                  origin: 0,
                  step: 0.5,
                  // The form's knobs are 14.5 pt, as its other sliders'.
                  knobRadius: MornyeSettingsForm.of(context)
                      ? 7.25
                      : ((width - 8) / 2).clamp(9.0, 14.0),
                  semanticLabel: semanticLabel,
                  semanticFormatterCallback: semantics,
                  onChanged: (v) => onChanged(_snap(v, 0.5)),
                )
              : AppSlider(
                  vertical: true,
                  centered: true,
                  value: gain,
                  min: -15,
                  max: 15,
                  trackThickness: (width * 0.4).clamp(12.0, 24.0),
                  thumbLength: (width * 0.75).clamp(24.0, 44.0),
                  semanticLabel: semanticLabel,
                  semanticFormatterCallback: semantics,
                  onChanged: (v) => onChanged(_snap(v, 0.5)),
                ),
        ),
        SizedBox(height: tokens.gapSm),
        SizedBox(
          height: 20,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              hz,
              style: theme.textTheme.labelSmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A labelled slider row with its live value in a tonal badge.
enum _ToneControl {
  preamp,
  bass,
  treble,
  balance,
  threshold,
  ratio,
  attack,
  release;

  double value(EqualizerSettings settings) => switch (this) {
    preamp => settings.preamp,
    bass => settings.bass,
    treble => settings.treble,
    balance => settings.balance * 100,
    threshold => settings.threshold,
    ratio => settings.ratio,
    attack => settings.attack,
    release => settings.release,
  };

  EqualizerSettings change(EqualizerSettings settings, double value) =>
      switch (this) {
        preamp => settings.copyWith(preamp: value),
        bass => settings.copyWith(bass: value),
        treble => settings.copyWith(treble: value),
        balance => settings.copyWith(balance: value / 100),
        threshold => settings.copyWith(threshold: value),
        ratio => settings.copyWith(ratio: value),
        attack => settings.copyWith(attack: value),
        release => settings.copyWith(release: value),
      };
}

class _SliderTile extends ConsumerWidget {
  const _SliderTile({
    required this.title,
    required this.control,
    required this.min,
    required this.max,
    required this.step,
    required this.unit,
    this.icon,
    this.centered = false,
    this.signed = true,
    this.indented = false,
    this.last = false,
  });

  final IconData? icon;
  final String title;
  final _ToneControl control;
  final double min, max, step;
  final String unit;
  final bool centered, signed;

  /// Aligns an icon-less sub-setting with the text of the rows above it.
  final bool indented;

  /// Ends a Mornye group, which separates rows with hairlines.
  final bool last;

  String _format(double v) {
    final digits = step < 1 ? 1 : 0;
    final text = signed && v > 0
        ? '+${v.toStringAsFixed(digits)}'
        : v.toStringAsFixed(digits).replaceFirst('-', '−');
    return unit == '%' || unit.startsWith(':') ? '$text$unit' : '$text $unit';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (value, inputGain, _, _) = ref.watch(
      equalizerProvider.select((state) {
        final value = control.value(state.settings);
        final gain = control == _ToneControl.preamp
            ? state.settings.inputGain
            : 0.0;
        return (value, gain, value.isNegative, gain.isNegative);
      }),
    );
    final subtitle = control == _ToneControl.preamp
        ? '${context.l10n.equalizerEffectivePreamp}: ${_signed(inputGain)} dB'
        : null;
    final l10n = context.l10n;
    // Balance names its side; a bare sign does not say which ear.
    String format(double v) {
      if (control != _ToneControl.balance) return _format(v);
      final percent = v.abs().toStringAsFixed(0);
      if (percent == '0') return l10n.equalizerBalanceCenter;
      return v < 0
          ? l10n.equalizerBalanceLeft(percent)
          : l10n.equalizerBalanceRight(percent);
    }

    void onChanged(double value) => ref
        .read(equalizerProvider.notifier)
        .update(control.change(ref.read(equalizerProvider).settings, value));
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = context.tokens;
    final mornye = context.isMornye;
    // The desktop form draws its own slider and no hairlines between rows.
    final levelSlider = mornye && !MornyeSettingsForm.of(context);
    final content = Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        tokens.rowPaddingH + (indented && !mornye ? 24 + tokens.rowIconGap : 0),
        tokens.rowPaddingVCompact,
        tokens.rowPaddingH,
        levelSlider ? 0 : tokens.gapXs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SliderValueHeader(
            title: title,
            subtitle: subtitle,
            value: format(value),
            // Mornye rows, like iOS Settings, carry no leading glyphs.
            leading: icon == null || mornye
                ? null
                : AppIcon.adaptive(
                    icon!,
                    color: colors.onSurfaceVariant,
                    size: 24,
                  ),
          ),
          if (levelSlider)
            MornyeLevelSlider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              origin: centered ? (min + max) / 2 : null,
              step: step,
              semanticLabel: title,
              semanticFormatterCallback: format,
              onChanged: (v) => onChanged(_snap(v, step).clamp(min, max)),
            )
          else
            AppSlider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              centered: centered,
              semanticLabel: title,
              semanticFormatterCallback: format,
              onChanged: (v) => onChanged(_snap(v, step).clamp(min, max)),
            ),
        ],
      ),
    );
    return SettingsSearchTarget(
      label: title,
      child: levelSlider && !last
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                content,
                Divider(
                  height: 1,
                  indent: tokens.rowPaddingH,
                  endIndent: tokens.rowPaddingH,
                  color: colors.outlineVariant,
                ),
              ],
            )
          : content,
    );
  }
}

class _PresetNameDialog extends StatefulWidget {
  const _PresetNameDialog();

  @override
  State<_PresetNameDialog> createState() => _PresetNameDialogState();
}

class _PresetNameDialogState extends State<_PresetNameDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isNotEmpty) Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) => AppAlertDialog(
    title: Text(context.l10n.equalizerSavePreset),
    content: AppTextField(
      controller: _controller,
      label: context.l10n.equalizerPresetName,
      maxLength: 80,
      autofocus: true,
      onSubmitted: (_) => _submit(),
    ),
    actions: [
      AppDialogAction(
        onPressed: () => Navigator.pop(context),
        child: Text(context.l10n.dialogCancel),
      ),
      AppDialogAction(onPressed: _submit, child: Text(context.l10n.dialogSave)),
    ],
  );
}
