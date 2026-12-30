import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../math_engine.dart';
import '../storage_service.dart';
import '../theme.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    super.key,
    required this.entries,
    required this.onLoadEntry,
    required this.onDeleteEntry,
    required this.onRestoreEntry,
    required this.onClearAll,
    required this.onGoToCalculator,
  });

  final List<HistoryEntry> entries;
  final ValueChanged<HistoryEntry> onLoadEntry;
  final ValueChanged<HistoryEntry> onDeleteEntry;
  final void Function(int index, HistoryEntry entry) onRestoreEntry;
  final VoidCallback onClearAll;
  final VoidCallback onGoToCalculator;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  CalcMode? _modeFilter; // null = all

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(() {
      setState(() => _query = _searchCtrl.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _relativeTime(int timestampMs) {
    final dt = DateTime.fromMillisecondsSinceEpoch(timestampMs);
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 45) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${dt.day} ${months[dt.month - 1]}';
  }

  Future<void> _confirmClear() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear all history?'),
        content: const Text(
          'This removes all saved square, cube, and root calculations from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed == true) widget.onClearAll();
  }

  Future<void> _copyEntry(HistoryEntry entry) async {
    final text =
        '${entry.inputDisplay}: ${entry.leftLabel}=${entry.leftValue}, ${entry.rightLabel}=${entry.rightValue}';
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Copied ${entry.inputDisplay} results'),
          duration: const Duration(milliseconds: 1400),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final cc = context.calcColors;

    final filtered = widget.entries.where((e) {
      if (_modeFilter != null && e.mode != _modeFilter) return false;
      if (_query.isEmpty) return true;
      return e.inputDisplay.toLowerCase().contains(_query) ||
          e.inputRaw.toLowerCase().contains(_query) ||
          e.leftValue.toLowerCase().contains(_query) ||
          e.rightValue.toLowerCase().contains(_query);
    }).toList();

    if (widget.entries.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: cc.mutedSurface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: cc.cardBorder),
                ),
                child: Icon(
                  Icons.history_rounded,
                  size: 30,
                  color: cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'No saved calculations yet',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Tap Save on the Calculator keypad to store squares, cubes, underroots, and undercubes here.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: cs.onSurfaceVariant),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: widget.onGoToCalculator,
                icon: const Icon(Icons.calculate_rounded, size: 18),
                label: const Text('Open Calculator'),
              ),
            ],
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 0),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 40,
                    child: TextField(
                      controller: _searchCtrl,
                      style: const TextStyle(fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'Search history…',
                        prefixIcon: const Icon(Icons.search_rounded, size: 18),
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.close_rounded, size: 16),
                                onPressed: () => _searchCtrl.clear(),
                              ),
                        contentPadding: EdgeInsets.zero,
                        filled: true,
                        fillColor: Theme.of(context).cardTheme.color,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: cc.cardBorder),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: cc.cardBorder),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                TextButton.icon(
                  onPressed: _confirmClear,
                  icon: Icon(
                    Icons.delete_sweep_outlined,
                    size: 18,
                    color: cc.imaginaryColor,
                  ),
                  label: Text(
                    'Clear',
                    style: TextStyle(color: cc.imaginaryColor),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final item in [
                  (null, 'All (${widget.entries.length})'),
                  (CalcMode.powers, 'Powers'),
                  (CalcMode.roots, 'Roots'),
                ]) ...[
                  ChoiceChip(
                    label: Text(
                      item.$2,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _modeFilter == item.$1
                            ? cs.onPrimary
                            : cs.onSurface,
                      ),
                    ),
                    selected: _modeFilter == item.$1,
                    showCheckmark: false,
                    visualDensity: VisualDensity.compact,
                    selectedColor: cs.primary,
                    backgroundColor: Theme.of(context).cardTheme.color,
                    side: BorderSide(
                      color: _modeFilter == item.$1
                          ? cs.primary
                          : cc.cardBorder,
                    ),
                    onSelected: (_) => setState(() => _modeFilter = item.$1),
                  ),
                  const SizedBox(width: 6),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Text(
                        'No entries match your filter.',
                        style: TextStyle(color: cs.onSurfaceVariant),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.only(bottom: 14),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, idx) {
                        final entry = filtered[idx];
                        final originalIdx = widget.entries.indexOf(entry);
                        return Dismissible(
                          key: ValueKey(entry.id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            decoration: BoxDecoration(
                              color: cc.imaginaryColor,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Icon(
                              Icons.delete_outline_rounded,
                              color: Colors.white,
                            ),
                          ),
                          onDismissed: (_) {
                            widget.onDeleteEntry(entry);
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Removed ${entry.inputDisplay}',
                                  ),
                                  action: SnackBarAction(
                                    label: 'Undo',
                                    onPressed: () => widget.onRestoreEntry(
                                      originalIdx,
                                      entry,
                                    ),
                                  ),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                          },
                          child: _HistoryCard(
                            entry: entry,
                            timeText: _relativeTime(entry.timestampMs),
                            onTap: () => widget.onLoadEntry(entry),
                            onCopy: () => _copyEntry(entry),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
    required this.entry,
    required this.timeText,
    required this.onTap,
    required this.onCopy,
  });

  final HistoryEntry entry;
  final String timeText;
  final VoidCallback onTap;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final cc = context.calcColors;
    final isPowers = entry.mode == CalcMode.powers;

    return Material(
      color: Theme.of(context).cardTheme.color,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: cc.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'n = ${entry.inputDisplay}',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: (isPowers ? cc.squareAccent : cc.cubeAccent)
                          .withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      isPowers ? 'Powers' : 'Roots',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isPowers ? cc.squareAccent : cc.cubeAccent,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    timeText,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Copy',
                    onPressed: onCopy,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _MiniPair(
                      label: entry.leftLabel,
                      value: entry.leftValue,
                      accent: cc.squareAccent,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MiniPair(
                      label: entry.rightLabel,
                      value: entry.rightValue,
                      accent: cc.cubeAccent,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniPair extends StatelessWidget {
  const _MiniPair({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final cc = context.calcColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: cc.mutedSurface,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: cs.onSurface,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
