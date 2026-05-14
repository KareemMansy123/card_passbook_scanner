import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Provides a single AES-256 key persisted in the OS keystore.
/// First launch generates 32 random bytes; subsequent launches reuse it.
class EncryptionKeyProvider {
  EncryptionKeyProvider({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const String _keyName = 'hive_master_key_v1';

  final FlutterSecureStorage _storage;
  List<int>? _cachedKey;

  Future<List<int>> getKey() async {
    if (_cachedKey != null) return _cachedKey!;
    final String? existing = await _storage.read(key: _keyName);
    if (existing != null && existing.isNotEmpty) {
      final List<int> decoded = base64Decode(existing);
      _cachedKey = decoded;
      return decoded;
    }
    final List<int> generated = _generateKey();
    await _storage.write(key: _keyName, value: base64Encode(generated));
    _cachedKey = generated;
    return generated;
  }

  List<int> _generateKey() {
    final Random rng = Random.secure();
    return List<int>.generate(32, (_) => rng.nextInt(256));
  }
}
