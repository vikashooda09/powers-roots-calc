import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'math_engine.dart';
import 'screens/calculator_screen.dart';
import 'screens/history_screen.dart';
import 'screens/table_screen.dart';
import 'storage_service.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PowersRootsApp());
}

class PowersRootsApp extends StatefulWidget {
  const PowersRootsApp({super.key, this.storage});

  final StorageService? storage;

  @override
  State<PowersRootsApp> createState() => _PowersRootsAppState();
}

class _PowersRootsAppState extends State<PowersRootsApp> {
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  late final StorageService _storage;
  ThemeMode _themeMode = ThemeMode.system;
  List<HistoryEntry> _history = [];
  int _tabIndex = 0;
  String _input = '3';
  CalcMode _mode = CalcMode.powers;

  @override
  void initState() {
    super.initState();
    _storage = widget.storage ?? StorageService();
    _hydrate();
  }

  Future<void> _hydrate() async {
    final loadedTheme = await _storage.loadThemeMode();
    final loadedHistory = await _storage.loadHistory();
    if (!mounted) return;
    setState(() {
      _themeMode = loadedTheme;
      _history = loadedHistory;
    });
  }

  void _toggleTheme(Brightness platformBrightness) {
    HapticFeedback.selectionClick();
    final effectiveDark =
        _themeMode == ThemeMode.dark ||
        (_themeMode == ThemeMode.system && platformBrightness == Brightness.dark);
    final next = effectiveDark ? ThemeMode.light : ThemeMode.dark;
    setState(() => _themeMode = next);
    _storage.saveThemeMode(next);
  }

  void _saveCalculation(
    ParsedDecimal parsed,
    CalcMode mode,
    CalcValue left,
    CalcValue right,
  ) {
    final isPowers = mode == CalcMode.powers;
    final now = DateTime.now().millisecondsSinceEpoch;
    final entry = HistoryEntry(
      id: '${now}_${parsed.rawClean}_${mode.name}',
      inputRaw: parsed.rawClean,
      inputDisplay: parsed.displayNum,
      mode: mode,
      leftLabel: isPowers ? 'n²' : '√n',
      leftValue: left.formatted,
      rightLabel: isPowers ? 'n³' : '∛n',
      rightValue: right.formatted,
      timestampMs: now,
    );

    final updated = [
      entry,
      ..._history.where(
        (e) => !(e.inputRaw == entry.inputRaw && e.mode == entry.mode),
      ),
    ];
    final trimmed = updated.length > 100 ? updated.sublist(0, 100) : updated;

    setState(() => _history = trimmed);
    _storage.saveHistory(trimmed);

    _messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Saved ${entry.inputDisplay} (${isPowers ? 'Powers' : 'Roots'})',
          ),
          duration: const Duration(milliseconds: 1400),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _deleteEntry(HistoryEntry entry) {
    final updated = _history.where((e) => e.id != entry.id).toList();
    setState(() => _history = updated);
    _storage.saveHistory(updated);
  }

  void _restoreEntry(int index, HistoryEntry entry) {
    final updated = [..._history];
    final safeIndex = index.clamp(0, updated.length);
    updated.insert(safeIndex, entry);
    setState(() => _history = updated);
    _storage.saveHistory(updated);
  }

  void _clearHistory() {
    setState(() => _history = []);
    _storage.saveHistory([]);
  }

  void _loadFromTableOrHistory(String raw, CalcMode mode) {
    setState(() {
      _input = raw;
      _mode = mode;
      _tabIndex = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      scaffoldMessengerKey: _messengerKey,
      title: 'Powers & Roots',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: Builder(
        builder: (context) {
          final isDark = Theme.of(context).brightness == Brightness.dark;
          final titles = ['Powers & Roots', 'Reference Table', 'History'];

          return Scaffold(
            appBar: AppBar(
              title: Text(
                titles[_tabIndex],
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
              actions: [
                IconButton(
                  key: const Key('theme-toggle-btn'),
                  tooltip: isDark
                      ? 'Switch to light theme'
                      : 'Switch to dark theme',
                  icon: Icon(
                    isDark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                  ),
                  onPressed: () =>
                      _toggleTheme(MediaQuery.platformBrightnessOf(context)),
                ),
                const SizedBox(width: 4),
              ],
            ),
            body: IndexedStack(
              index: _tabIndex,
              children: [
                CalculatorScreen(
                  input: _input,
                  mode: _mode,
                  onInputEdit: (transform) =>
                      setState(() => _input = transform(_input)),
                  onModeChanged: (val) => setState(() => _mode = val),
                  onSave: _saveCalculation,
                ),
                TableScreen(onPickNumber: _loadFromTableOrHistory),
                HistoryScreen(
                  entries: _history,
                  onLoadEntry: (entry) =>
                      _loadFromTableOrHistory(entry.inputRaw, entry.mode),
                  onDeleteEntry: _deleteEntry,
                  onRestoreEntry: _restoreEntry,
                  onClearAll: _clearHistory,
                  onGoToCalculator: () => setState(() => _tabIndex = 0),
                ),
              ],
            ),
            bottomNavigationBar: NavigationBar(
              selectedIndex: _tabIndex,
              onDestinationSelected: (idx) {
                HapticFeedback.selectionClick();
                setState(() => _tabIndex = idx);
              },
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.calculate_outlined),
                  selectedIcon: Icon(Icons.calculate_rounded),
                  label: 'Calculator',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.table_chart_outlined),
                  selectedIcon: Icon(Icons.table_chart_rounded),
                  label: 'Table',
                ),
                NavigationDestination(
                  icon: _history.isEmpty
                      ? const Icon(Icons.history_outlined)
                      : Badge.count(
                          count: _history.length,
                          child: const Icon(Icons.history_outlined),
                        ),
                  selectedIcon: const Icon(Icons.history_rounded),
                  label: 'History',
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
