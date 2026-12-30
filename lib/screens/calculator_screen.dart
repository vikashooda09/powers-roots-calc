import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../math_engine.dart';
import '../theme.dart';
import '../widgets/geometry_strip.dart';

class CalculatorScreen extends StatelessWidget {
  const CalculatorScreen({
    super.key,
    required this.input,
    required this.mode,
    required this.onInputEdit,
    required this.onModeChanged,
    required this.onSave,
  });

  final String input;
  final CalcMode mode;
  final void Function(String Function(String current) transform) onInputEdit;
  final ValueChanged<CalcMode> onModeChanged;
  final void Function(
    ParsedDecimal parsed,
    CalcMode mode,
    CalcValue left,
    CalcValue right,
  ) onSave;

  static const _powerPresets = ['-3', '0.5', '3', '5', '12', '2.5'];
  static const _rootPresets = ['64', '9', '27', '144', '-27', '2', '0.25'];

  void _tapKey(String key) {
    HapticFeedback.lightImpact();
    switch (key) {
      case 'C':
        onInputEdit((_) => '');
      case '⌫':
        onInputEdit(
          (cur) => cur.isEmpty ? '' : cur.substring(0, cur.length - 1),
        );
      case '±':
        onInputEdit(MathEngine.toggleSign);
      case '−1':
        onInputEdit((cur) => MathEngine.stepDecimal(cur, -1));
      case '+1':
        onInputEdit((cur) => MathEngine.stepDecimal(cur, 1));
      case '⇄':
        onModeChanged(
          mode == CalcMode.powers ? CalcMode.roots : CalcMode.powers,
        );
      case '.':
        onInputEdit((cur) {
          if (cur.isEmpty) return '0.';
          if (cur == '-') return '-0.';
          if (cur.contains('.') || cur.contains('e') || cur.contains('E')) {
            return cur;
          }
          return '$cur.';
        });
      case '00':
        onInputEdit((cur) {
          if (cur.isEmpty || cur == '0') return '0';
          if (cur == '-') return '-0';
          return cur.length < 30 ? '${cur}00' : cur;
        });
      default:
        onInputEdit((cur) {
          if (cur.length >= 32) return cur;
          if (cur == '0') return key;
          if (cur == '-0') return '-$key';
          return '$cur$key';
        });
    }
  }

  Future<void> _copy(BuildContext context, String raw, String label) async {
    if (raw.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: raw));
    if (!context.mounted) return;
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Copied $label: $raw'),
          duration: const Duration(milliseconds: 1400),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _paste(BuildContext context) async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (text.isEmpty) return;
    final parsed = MathEngine.parseDecimal(text);
    if (!parsed.isValid) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Clipboard does not contain a valid number.'),
            duration: Duration(milliseconds: 1600),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }
    HapticFeedback.lightImpact();
    onInputEdit((_) => parsed.rawClean);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final cc = context.calcColors;
    final isPowers = mode == CalcMode.powers;

    final parsed = MathEngine.parseDecimal(input);
    final CalcValue left = parsed.isValid
        ? (isPowers
              ? MathEngine.computePower(parsed, 2)
              : MathEngine.computeRoot(parsed, 2))
        : const CalcValue(raw: '', formatted: '—');
    final CalcValue right = parsed.isValid
        ? (isPowers
              ? MathEngine.computePower(parsed, 3)
              : MathEngine.computeRoot(parsed, 3))
        : const CalcValue(raw: '', formatted: '—');

    final baseTerm = parsed.sign < 0
        ? '(${parsed.displayNum})'
        : parsed.displayNum;

    final leftExpr = !parsed.isValid
        ? (isPowers ? 'n × n' : 'r² = n')
        : isPowers
        ? '$baseTerm × $baseTerm'
        : (left.exact
              ? '${left.imaginary ? '(${left.formatted})²' : '${left.formatted}²'} = ${parsed.displayNum}'
              : '√(${parsed.displayNum})');

    final rightExpr = !parsed.isValid
        ? (isPowers ? 'n × n × n' : 'r³ = n')
        : isPowers
        ? '$baseTerm × $baseTerm × $baseTerm'
        : (right.exact
              ? '${right.sign < 0 ? '(${right.formatted})³' : '${right.formatted}³'} = ${parsed.displayNum}'
              : '∛(${parsed.displayNum})');

    final leftBadge = !parsed.isValid
        ? null
        : isPowers
        ? (parsed.sign < 0 ? '+' : null)
        : (left.imaginary
              ? 'Imaginary'
              : (left.exact ? 'Exact' : 'Approx.'));
    final leftBadgeColor = !isPowers && left.imaginary
        ? cc.imaginaryColor
        : (left.exact ? cc.exactColor : cs.onSurfaceVariant);

    final rightBadge = !parsed.isValid
        ? null
        : isPowers
        ? (parsed.sign < 0 ? '−' : null)
        : (right.exact ? 'Exact' : 'Approx.');
    final rightBadgeColor = isPowers
        ? cc.imaginaryColor
        : (right.exact ? cc.exactColor : cs.onSurfaceVariant);

    final presets = isPowers ? _powerPresets : _rootPresets;

    return SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxHeight < 580;
          final keyGap = isCompact ? 6.0 : 8.0;
          final sectionGap = isCompact ? 6.0 : 10.0;

          return Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Mode Switcher
                _ModeSwitcher(mode: mode, onChanged: onModeChanged),
                SizedBox(height: sectionGap),

                // Input Display
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: isCompact ? 8 : 11,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardTheme.color,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: parsed.error != null ? cs.error : cc.cardBorder,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Input (n)',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                          const Spacer(),
                          InkWell(
                            onTap: () => _paste(context),
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.content_paste_rounded,
                                    size: 14,
                                    color: cs.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Paste',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: cs.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        reverse: true,
                        child: Text(
                          input.isEmpty
                              ? 'Enter a number'
                              : MathEngine.formatInputDisplay(input),
                          key: const Key('calc-input-display'),
                          style: TextStyle(
                            fontSize: input.length > 14 ? 22 : 28,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.4,
                            color: input.isEmpty
                                ? cs.onSurfaceVariant.withValues(alpha: 0.55)
                                : cs.onSurface,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      if (parsed.error != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          parsed.error!,
                          style: TextStyle(fontSize: 11, color: cs.error),
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(height: sectionGap),

                // Dual Result Cards
                Row(
                  children: [
                    Expanded(
                      child: _ResultCard(
                        valueKey: const Key('calc-left-result'),
                        title: isPowers ? 'Square' : 'Underroot',
                        symbol: isPowers ? 'n²' : '√n',
                        accent: cc.squareAccent,
                        value: left,
                        expression: leftExpr,
                        badge: leftBadge,
                        badgeColor: leftBadgeColor,
                        compact: isCompact,
                        onCopy: () => _copy(
                          context,
                          left.raw,
                          isPowers ? 'square' : 'square root',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ResultCard(
                        valueKey: const Key('calc-right-result'),
                        title: isPowers ? 'Cube' : 'Undercube',
                        symbol: isPowers ? 'n³' : '∛n',
                        accent: cc.cubeAccent,
                        value: right,
                        expression: rightExpr,
                        badge: rightBadge,
                        badgeColor: rightBadgeColor,
                        compact: isCompact,
                        onCopy: () => _copy(
                          context,
                          right.raw,
                          isPowers ? 'cube' : 'cube root',
                        ),
                      ),
                    ),
                  ],
                ),

                if (!isCompact) ...[
                  SizedBox(height: sectionGap),
                  GeometryStrip(
                    mode: mode,
                    parsed: parsed,
                    left: left,
                    right: right,
                  ),
                ],

                SizedBox(height: sectionGap),

                // Quick Preset Chips
                SizedBox(
                  height: 30,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: presets.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 6),
                    itemBuilder: (context, idx) {
                      final p = presets[idx];
                      final isActive = parsed.isValid && parsed.rawClean == p;
                      final display = p.startsWith('-')
                          ? '−${p.substring(1)}'
                          : p;
                      return ChoiceChip(
                        label: Text(
                          display,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isActive ? cs.onPrimary : cs.onSurface,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        selected: isActive,
                        showCheckmark: false,
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        selectedColor: cs.primary,
                        backgroundColor: Theme.of(context).cardTheme.color,
                        side: BorderSide(
                          color: isActive ? cs.primary : cc.cardBorder,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          onInputEdit((_) => p);
                        },
                      );
                    },
                  ),
                ),

                SizedBox(height: sectionGap),

                // On-Screen Keypad
                Expanded(
                  child: Column(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            _keyCell('C', _KeyRole.danger, keyGap),
                            _keyCell('±', _KeyRole.action, keyGap),
                            _keyCell('⌫', _KeyRole.action, keyGap),
                            _keyCell('−1', _KeyRole.action, 0),
                          ],
                        ),
                      ),
                      SizedBox(height: keyGap),
                      Expanded(
                        child: Row(
                          children: [
                            _keyCell('7', _KeyRole.digit, keyGap),
                            _keyCell('8', _KeyRole.digit, keyGap),
                            _keyCell('9', _KeyRole.digit, keyGap),
                            _keyCell('+1', _KeyRole.action, 0),
                          ],
                        ),
                      ),
                      SizedBox(height: keyGap),
                      Expanded(
                        child: Row(
                          children: [
                            _keyCell('4', _KeyRole.digit, keyGap),
                            _keyCell('5', _KeyRole.digit, keyGap),
                            _keyCell('6', _KeyRole.digit, keyGap),
                            _keyCell('⇄', _KeyRole.action, 0),
                          ],
                        ),
                      ),
                      SizedBox(height: keyGap),
                      Expanded(
                        flex: 2,
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Column(
                                children: [
                                  Expanded(
                                    child: Row(
                                      children: [
                                        _keyCell('1', _KeyRole.digit, keyGap),
                                        _keyCell('2', _KeyRole.digit, keyGap),
                                        _keyCell('3', _KeyRole.digit, keyGap),
                                      ],
                                    ),
                                  ),
                                  SizedBox(height: keyGap),
                                  Expanded(
                                    child: Row(
                                      children: [
                                        _keyCell('00', _KeyRole.digit, keyGap),
                                        _keyCell('0', _KeyRole.digit, keyGap),
                                        _keyCell('.', _KeyRole.digit, keyGap),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: _SaveKey(
                                enabled: parsed.isValid,
                                onPressed: () {
                                  if (!parsed.isValid) return;
                                  HapticFeedback.mediumImpact();
                                  onSave(parsed, mode, left, right);
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _keyCell(String label, _KeyRole role, double rightGap) {
    return Expanded(
      child: Padding(
        padding: EdgeInsets.only(right: rightGap),
        child: _CalcKey(
          label: label,
          role: role,
          onTap: () => _tapKey(label),
        ),
      ),
    );
  }
}

class _ModeSwitcher extends StatelessWidget {
  const _ModeSwitcher({required this.mode, required this.onChanged});

  final CalcMode mode;
  final ValueChanged<CalcMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final cc = context.calcColors;

    Widget buildTab(CalcMode target, String title, String symbol) {
      final selected = mode == target;
      return Expanded(
        child: InkWell(
          onTap: () {
            if (!selected) {
              HapticFeedback.selectionClick();
              onChanged(target);
            }
          },
          borderRadius: BorderRadius.circular(10),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            decoration: BoxDecoration(
              color: selected ? cs.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: selected ? cs.onPrimary : cs.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    symbol,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: selected
                          ? cs.onPrimary.withValues(alpha: 0.85)
                          : cs.onSurfaceVariant.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cc.cardBorder),
      ),
      child: Row(
        children: [
          buildTab(CalcMode.powers, 'Powers', 'n² · n³'),
          buildTab(CalcMode.roots, 'Roots', '√n · ∛n'),
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.valueKey,
    required this.title,
    required this.symbol,
    required this.accent,
    required this.value,
    required this.expression,
    required this.badge,
    required this.badgeColor,
    required this.compact,
    required this.onCopy,
  });

  final Key valueKey;
  final String title;
  final String symbol;
  final Color accent;
  final CalcValue value;
  final String expression;
  final String? badge;
  final Color badgeColor;
  final bool compact;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final cc = context.calcColors;
    final len = value.formatted.length;
    final fontSize = len <= 8
        ? 23.0
        : len <= 12
        ? 19.0
        : len <= 18
        ? 16.0
        : 14.0;

    return Material(
      color: Theme.of(context).cardTheme.color,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: cc.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: value.raw.isNotEmpty ? onCopy : null,
        child: Padding(
          padding: EdgeInsets.all(compact ? 10 : 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(2.5),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '$title $symbol',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.copy_rounded,
                    size: 14,
                    color: value.raw.isNotEmpty
                        ? cs.onSurfaceVariant
                        : cs.onSurfaceVariant.withValues(alpha: 0.35),
                  ),
                ],
              ),
              SizedBox(height: compact ? 6 : 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Text(
                  value.formatted,
                  key: valueKey,
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              if (value.note != null) ...[
                const SizedBox(height: 2),
                Text(
                  value.note!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: cs.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      expression,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: cs.onSurfaceVariant,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  if (badge != null) ...[
                    const SizedBox(width: 4),
                    Text(
                      badge!,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: badgeColor,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _KeyRole { digit, action, danger }

class _CalcKey extends StatelessWidget {
  const _CalcKey({
    required this.label,
    required this.role,
    required this.onTap,
  });

  final String label;
  final _KeyRole role;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final cc = context.calcColors;

    final bg = switch (role) {
      _KeyRole.digit => cc.keySurface,
      _KeyRole.action => cc.keyActionSurface,
      _KeyRole.danger => cc.imaginaryColor.withValues(alpha: 0.14),
    };
    final fg = switch (role) {
      _KeyRole.digit => cs.onSurface,
      _KeyRole.action => cs.primary,
      _KeyRole.danger => cc.imaginaryColor,
    };

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: role == _KeyRole.danger
              ? cc.imaginaryColor.withValues(alpha: 0.3)
              : cc.cardBorder,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Center(
          child: label == '⌫'
              ? Icon(Icons.backspace_outlined, size: 20, color: fg)
              : label == '⇄'
              ? Icon(Icons.swap_horiz_rounded, size: 22, color: fg)
              : Text(
                  label,
                  style: TextStyle(
                    fontSize: role == _KeyRole.digit ? 21 : 17,
                    fontWeight: FontWeight.w600,
                    color: fg,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
        ),
      ),
    );
  }
}

class _SaveKey extends StatelessWidget {
  const _SaveKey({required this.enabled, required this.onPressed});

  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bg = enabled ? cs.primary : cs.primary.withValues(alpha: 0.35);
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled ? onPressed : null,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.bookmark_add_outlined, size: 24, color: cs.onPrimary),
              const SizedBox(height: 4),
              Text(
                'Save',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: cs.onPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
