abstract interface class CacheStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value, {Duration? ttl});
  Future<void> delete(String key);
  Future<void> clear();
}

class InMemoryCacheStore implements CacheStore {
  final Map<String, _CacheEntry> _store = {};

  @override
  Future<String?> read(String key) async {
    final entry = _store[key];
    if (entry == null) return null;
    if (entry.expiresAt != null && DateTime.now().isAfter(entry.expiresAt!)) {
      _store.remove(key);
      return null;
    }
    return entry.value;
  }

  @override
  Future<void> write(String key, String value, {Duration? ttl}) async {
    _store[key] = _CacheEntry(
      value: value,
      expiresAt: ttl != null ? DateTime.now().add(ttl) : null,
    );
  }

  @override
  Future<void> delete(String key) async => _store.remove(key);

  @override
  Future<void> clear() async => _store.clear();
}

class _CacheEntry {
  final String value;
  final DateTime? expiresAt;
  _CacheEntry({required this.value, this.expiresAt});
}
