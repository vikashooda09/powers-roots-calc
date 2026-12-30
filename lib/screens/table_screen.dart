import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../math_engine.dart';
import '../theme.dart';

enum _TableFilter { all, powers, roots }

class _TableRowData {
  const _TableRowData({
    required this.inputRaw,
    required this.inputDisplay,
    required this.square,
    required this.cube,
    required this.sqrt,
    required this.cbrt,
  });

  final String inputRaw;
  final String inputDisplay;
  final CalcValue square;
  final CalcValue cube;
  final CalcValue sqrt;
  final CalcValue cbrt;
}

class TableScreen extends StatefulWidget {
  const TableScreen({super.key, required this.onPickNumber});

  final void Function(String raw, CalcMode mode) onPickNumber;

  @override
  State<TableScreen> createState() => _TableScreenState();
}

class _TableScreenState extends State<TableScreen> {
  static const int _maxRows = 250;

  final _fromCtrl = TextEditingController(text: '1');
  final _toCtrl = TextEditingController(text: '100');
  final _stepCtrl = TextEditingController(text: '1');
  final _searchCtrl = TextEditingController();

  _TableFilter _filter = _TableFilter.all;
  String? _rangeError;
  List<_TableRowData> _rows = const [];
  String _searchQuery = '';
  int _activePreset = 100; // 20, 50, 100, or 0 for custom

  @override
  void initState() {
    super.initState();
    _generateRows();
    _searchCtrl.addListener(() {
      setState(() => _searchQuery = _searchCtrl.text.trim());
    });
  }

  @override
  void dispose() {
    _fromCtrl.dispose();
    _toCtrl.dispose();
    _stepCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _applyPreset(int end) {
    HapticFeedback.selectionClick();
    _fromCtrl.text = '1';
    _toCtrl.text = end.toString();
    _stepCtrl.text = '1';
    _activePreset = end;
    _generateRows();
  }

  void _generateRows() {
    final fromParsed = MathEngine.parseDecimal(_fromCtrl.text);
    final toParsed = MathEngine.parseDecimal(_toCtrl.text);
    final stepParsed = MathEngine.parseDecimal(_stepCtrl.text);

    if (!fromParsed.isValid || !toParsed.isValid || !stepParsed.isValid) {
      setState(() => _rangeError = 'Enter valid From, To, and Step numbers.');
      return;
    }

    final fromVal = fromParsed.sign * fromParsed.absNumeric;
    final toVal = toParsed.sign * toParsed.absNumeric;
    final stepVal = stepParsed.sign * stepParsed.absNumeric;

    if (!fromVal.isFinite || !toVal.isFinite || !stepVal.isFinite) {
      setState(() => _rangeError = 'Range values are too large.');
      return;
    }
    if (stepVal <= 0) {
      setState(() => _rangeError = 'Step must be greater than 0.');
      return;
    }
    if (toVal < fromVal) {
      setState(() => _rangeError = '"To" must be greater than or equal to "From".');
      return;
    }

    final count = ((toVal - fromVal) / stepVal).floor() + 1;
    if (count > _maxRows) {
      setState(
        () => _rangeError = 'Limit range to $_maxRows rows at a time (requested $count).',
      );
      return;
    }

    final rows = <_TableRowData>[];
    var currentRaw = fromParsed.rawClean;
    final isIntegerStep =
        stepParsed.exp10 >= 0 && stepVal == stepVal.roundToDouble();
    final intStep = isIntegerStep ? stepVal.round() : 0;

    for (var i = 0; i < count; i++) {
      final p = MathEngine.parseDecimal(currentRaw);
      if (!p.isValid) break;
      rows.add(
        _TableRowData(
          inputRaw: p.rawClean,
          inputDisplay: p.displayNum,
          square: MathEngine.computePower(p, 2),
          cube: MathEngine.computePower(p, 3),
          sqrt: MathEngine.computeRoot(p, 2, maxDecimals: 4),
          cbrt: MathEngine.computeRoot(p, 3, maxDecimals: 4),
        ),
      );
      if (isIntegerStep) {
        currentRaw = MathEngine.stepDecimal(currentRaw, intStep);
      } else {
        final next = fromVal + stepVal * (i + 1);
        final fixed = next.toStringAsFixed(6).replaceFirst(RegExp(r'\.?0+$'), '');
        currentRaw = fixed;
      }
    }

    setState(() {
      _rangeError = null;
      _rows = rows;
    });
  }

  Future<void> _copyRow(_TableRowData row) async {
    final text =
        'n=${row.inputRaw} | n²=${row.square.raw} | n³=${row.cube.raw} | √n=${row.sqrt.raw} | ∛n=${row.cbrt.raw}';
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Copied row for ${row.inputDisplay}'),
          duration: const Duration(milliseconds: 1400),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final cc = context.calcColors;

    final filtered = _searchQuery.isEmpty
        ? _rows
        : _rows
              .where(
                (r) =>
                    r.inputDisplay.contains(_searchQuery) ||
                    r.inputRaw.contains(_searchQuery),
              )
              .toList();

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Range & Presets Card
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: cc.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final end in [20, 50, 100]) ...[
                                ChoiceChip(
                                  label: Text(
                                    '1–$end',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: _activePreset == end
                                          ? cs.onPrimary
                                          : cs.onSurface,
                                    ),
                                  ),
                                  selected: _activePreset == end,
                                  showCheckmark: false,
                                  visualDensity: VisualDensity.compact,
                                  labelPadding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  selectedColor: cs.primary,
                                  backgroundColor: cc.mutedSurface,
                                  side: BorderSide(
                                    color: _activePreset == end
                                        ? cs.primary
                                        : cc.cardBorder,
                                  ),
                                  onSelected: (_) => _applyPreset(end),
                                ),
                                const SizedBox(width: 6),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${filtered.length} rows',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: cs.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _NumField(
                          controller: _fromCtrl,
                          label: 'From',
                          onChanged: () => _activePreset = 0,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _NumField(
                          controller: _toCtrl,
                          label: 'To',
                          onChanged: () => _activePreset = 0,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _NumField(
                          controller: _stepCtrl,
                          label: 'Step',
                          onChanged: () => _activePreset = 0,
                        ),
                      ),
                      const SizedBox(width: 6),
                      FilledButton(
                        onPressed: () {
                          FocusScope.of(context).unfocus();
                          _generateRows();
                        },
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text('Go'),
                      ),
                    ],
                  ),
                  if (_rangeError != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      _rangeError!,
                      style: TextStyle(fontSize: 11.5, color: cs.error),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Search + View Filter
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 38,
                    child: TextField(
                      controller: _searchCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        signed: true,
                        decimal: true,
                      ),
                      style: const TextStyle(fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'Find number…',
                        prefixIcon: const Icon(Icons.search_rounded, size: 18),
                        suffixIcon: _searchQuery.isEmpty
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.close_rounded, size: 16),
                                onPressed: () => _searchCtrl.clear(),
                              ),
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 0,
                          horizontal: 10,
                        ),
                        filled: true,
                        fillColor: Theme.of(context).cardTheme.color,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: cc.cardBorder),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: cc.cardBorder),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SegmentedButton<_TableFilter>(
                  showSelectedIcon: false,
                  style: SegmentedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  segments: const [
                    ButtonSegment(value: _TableFilter.all, label: Text('All')),
                    ButtonSegment(
                      value: _TableFilter.powers,
                      label: Text('n²/n³'),
                    ),
                    ButtonSegment(
                      value: _TableFilter.roots,
                      label: Text('√/∛'),
                    ),
                  ],
                  selected: {_filter},
                  onSelectionChanged: (sel) =>
                      setState(() => _filter = sel.first),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Column Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: cc.mutedSurface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(12),
                ),
                border: Border.all(color: cc.cardBorder),
              ),
              child: _buildHeaderRow(context),
            ),

            // Rows List
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Theme.of(context).cardTheme.color,
                  border: Border(
                    left: BorderSide(color: cc.cardBorder),
                    right: BorderSide(color: cc.cardBorder),
                  ),
                ),
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          'No matching numbers in this range.',
                          style: TextStyle(color: cs.onSurfaceVariant),
                        ),
                      )
                    : ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) =>
                            Divider(height: 1, color: cc.cardBorder),
                        itemBuilder: (context, idx) {
                          final row = filtered[idx];
                          return InkWell(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              widget.onPickNumber(
                                row.inputRaw,
                                _filter == _TableFilter.roots
                                    ? CalcMode.roots
                                    : CalcMode.powers,
                              );
                            },
                            onLongPress: () => _copyRow(row),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                              ),
                              child: _buildDataRow(context, row),
                            ),
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderRow(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final cc = context.calcColors;
    TextStyle st([Color? c]) => TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w700,
      color: c ?? cs.onSurfaceVariant,
    );

    return Row(
      children: [
        Expanded(flex: 2, child: Text('n', style: st(cs.onSurface))),
        if (_filter != _TableFilter.roots) ...[
          Expanded(
            flex: 3,
            child: Text('n²', textAlign: TextAlign.right, style: st(cc.squareAccent)),
          ),
          Expanded(
            flex: 3,
            child: Text('n³', textAlign: TextAlign.right, style: st(cc.cubeAccent)),
          ),
        ],
        if (_filter != _TableFilter.powers) ...[
          Expanded(
            flex: 3,
            child: Text('√n', textAlign: TextAlign.right, style: st(cc.squareAccent)),
          ),
          Expanded(
            flex: 3,
            child: Text('∛n', textAlign: TextAlign.right, style: st(cc.cubeAccent)),
          ),
        ],
      ],
    );
  }

  Widget _buildDataRow(BuildContext context, _TableRowData row) {
    final cs = Theme.of(context).colorScheme;
    final cc = context.calcColors;
    const mono = [FontFeature.tabularFigures()];

    String rootCell(CalcValue v) =>
        v.formatted.replaceFirst(RegExp(r'^≈\s*'), '');

    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Text(
            row.inputDisplay,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: cs.onSurface,
              fontFeatures: mono,
            ),
          ),
        ),
        if (_filter != _TableFilter.roots) ...[
          Expanded(
            flex: 3,
            child: Text(
              _filter == _TableFilter.all
                  ? row.square.compact
                  : row.square.formatted,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: cs.onSurface,
                fontFeatures: mono,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              _filter == _TableFilter.all
                  ? row.cube.compact
                  : row.cube.formatted,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: cs.onSurface,
                fontFeatures: mono,
              ),
            ),
          ),
        ],
        if (_filter != _TableFilter.powers) ...[
          Expanded(
            flex: 3,
            child: Text(
              rootCell(row.sqrt),
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: row.sqrt.exact ? FontWeight.w700 : FontWeight.w400,
                color: row.sqrt.imaginary
                    ? cc.imaginaryColor
                    : (row.sqrt.exact ? cc.exactColor : cs.onSurfaceVariant),
                fontFeatures: mono,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              rootCell(row.cbrt),
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: row.cbrt.exact ? FontWeight.w700 : FontWeight.w400,
                color: row.cbrt.exact ? cc.exactColor : cs.onSurfaceVariant,
                fontFeatures: mono,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _NumField extends StatelessWidget {
  const _NumField({
    required this.controller,
    required this.label,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final cc = context.calcColors;
    return SizedBox(
      height: 40,
      child: TextField(
        controller: controller,
        onChanged: (_) => onChanged(),
        keyboardType: const TextInputType.numberWithOptions(
          signed: true,
          decimal: true,
        ),
        style: const TextStyle(
          fontSize: 13,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
        decoration: InputDecoration(
          labelText: label,
          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
          filled: true,
          fillColor: cc.mutedSurface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: cc.cardBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: cc.cardBorder),
          ),
        ),
      ),
    );
  }
}
