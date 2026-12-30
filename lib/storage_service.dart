import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'math_engine.dart';

class HistoryEntry {
  const HistoryEntry({
    required this.id,
    required this.inputRaw,
    required this.inputDisplay,
    required this.mode,
    required this.leftLabel,
    required this.leftValue,
    required this.rightLabel,
    required this.rightValue,
    required this.timestampMs,
  });

  final String id;
  final String inputRaw;
  final String inputDisplay;
  final CalcMode mode;
  final String leftLabel;
  final String leftValue;
  final String rightLabel;
  final String rightValue;
  final int timestampMs;

  Map<String, dynamic> toJson() => {
    'id': id,
    'inputRaw': inputRaw,
    'inputDisplay': inputDisplay,
    'mode': mode.name,
    'leftLabel': leftLabel,
    'leftValue': leftValue,
    'rightLabel': rightLabel,
    'rightValue': rightValue,
    'timestampMs': timestampMs,
  };

  factory HistoryEntry.fromJson(Map<String, dynamic> json) {
    final modeName = json['mode'] as String? ?? 'powers';
    return HistoryEntry(
      id: json['id'] as String? ?? '',
      inputRaw: json['inputRaw'] as String? ?? '0',
      inputDisplay: json['inputDisplay'] as String? ?? '0',
      mode: modeName == 'roots' ? CalcMode.roots : CalcMode.powers,
      leftLabel: json['leftLabel'] as String? ?? 'n²',
      leftValue: json['leftValue'] as String? ?? '0',
      rightLabel: json['rightLabel'] as String? ?? 'n³',
      rightValue: json['rightValue'] as String? ?? '0',
      timestampMs: (json['timestampMs'] as num?)?.toInt() ?? 0,
    );
  }
}

class StorageService {
  StorageService({bool useMemoryFallback = false})
    : _useMemoryOnly = useMemoryFallback;

  static const MethodChannel _channel = MethodChannel(
    'com.powersroots.powers_roots_calc/storage',
  );
  static const String _historyKey = 'calc_history_v1';
  static const String _themeKey = 'theme_mode_v1';

  final bool _useMemoryOnly;
  final Map<String, String> _memory = {};

  Future<String?> _getString(String key) async {
    if (_useMemoryOnly) return _memory[key];
    try {
      return await _channel.invokeMethod<String>('getString', {'key': key});
    } on MissingPluginException {
      return _memory[key];
    } on PlatformException {
      return _memory[key];
    }
  }

  Future<void> _setString(String key, String value) async {
    _memory[key] = value;
    if (_useMemoryOnly) return;
    try {
      await _channel.invokeMethod<bool>('setString', {
        'key': key,
        'value': value,
      });
    } on MissingPluginException {
      // Keep in-memory state when running on unsupported platforms or tests.
    } on PlatformException {
      // Keep in-memory state on transient channel failures.
    }
  }

  Future<List<HistoryEntry>> loadHistory() async {
    final raw = await _getString(_historyKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(HistoryEntry.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveHistory(List<HistoryEntry> entries) async {
    final encoded = jsonEncode(entries.map((e) => e.toJson()).toList());
    await _setString(_historyKey, encoded);
  }

  Future<ThemeMode> loadThemeMode() async {
    final raw = await _getString(_themeKey);
    switch (raw) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    await _setString(_themeKey, mode.name);
  }
}
