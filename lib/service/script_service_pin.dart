part of 'script_service.dart';

extension ScriptServicePinX on ScriptService {
  /// Returns whether the specified script is pinned in the local OASX client.
  bool isScriptPinned(String scriptName) {
    return pinnedScriptList.contains(scriptName.trim());
  }

  /// Updates one script's local pin state and refreshes the visible list order.
  void setScriptPinned(String scriptName, bool pinned) {
    final normalized = scriptName.trim();
    if (normalized.isEmpty || isScriptPinned(normalized) == pinned) {
      return;
    }
    if (pinned) {
      pinnedScriptList.add(normalized);
    } else {
      pinnedScriptList.remove(normalized);
    }
    _persistPinnedScriptList();
    _applyPinnedScriptOrder();
  }

  /// Preserves the local pin state when a script configuration is renamed.
  void replacePinnedScript(String oldName, String newName) {
    final oldNormalized = oldName.trim();
    final newNormalized = newName.trim();
    final index = pinnedScriptList.indexOf(oldNormalized);
    if (index < 0 || newNormalized.isEmpty) {
      return;
    }
    pinnedScriptList[index] = newNormalized;
    _persistPinnedScriptList();
  }

  /// Removes a deleted or no-longer-available script from local pin state.
  void removePinnedScript(String scriptName) {
    final normalized = scriptName.trim();
    if (!pinnedScriptList.remove(normalized)) {
      return;
    }
    _persistPinnedScriptList();
  }

  /// Loads the local pin list before the first backend script-list refresh.
  void _loadPinnedScriptListFromStorage() {
    final raw = _storage.read(StorageKey.pinnedScriptList.name);
    if (raw is List) {
      pinnedScriptList.value = _normalizePinnedScriptNames(raw);
      return;
    }
    if (raw is String && raw.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          pinnedScriptList.value = _normalizePinnedScriptNames(decoded);
          return;
        }
      } catch (_) {}
    }
    pinnedScriptList.clear();
  }

  /// Keeps only non-empty unique script names while preserving their saved order.
  List<String> _normalizePinnedScriptNames(Iterable<dynamic> names) {
    final normalized = <String>[];
    for (final name in names) {
      final value = name.toString().trim();
      if (value.isNotEmpty && !normalized.contains(value)) {
        normalized.add(value);
      }
    }
    return normalized;
  }

  /// Persists only the local display preference; script configuration files stay unchanged.
  void _persistPinnedScriptList() {
    _storage.write(
      StorageKey.pinnedScriptList.name,
      jsonEncode(pinnedScriptList.toList()),
    );
  }

  /// Moves pinned scripts before others while retaining their current relative order.
  void _applyPinnedScriptOrder() {
    final names = scriptOrderList.toList();
    final available = names.toSet();
    final validPinned = pinnedScriptList.where(available.contains).toList();
    if (validPinned.length != pinnedScriptList.length) {
      pinnedScriptList.value = validPinned;
      _persistPinnedScriptList();
    }
    final pinned = validPinned.toSet();
    scriptOrderList.value = [
      ...names.where(pinned.contains),
      ...names.where((name) => !pinned.contains(name)),
    ];
  }
}
