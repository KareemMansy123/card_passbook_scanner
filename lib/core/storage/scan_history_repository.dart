import 'package:hive_flutter/hive_flutter.dart';

import 'encryption_key_provider.dart';
import 'scan_record.dart';

/// Repository over an encrypted Hive box for scan history.
class ScanHistoryRepository {
  ScanHistoryRepository({EncryptionKeyProvider? keyProvider})
      : _keyProvider = keyProvider ?? EncryptionKeyProvider();

  static const String _boxName = 'scan_history_v1';
  final EncryptionKeyProvider _keyProvider;
  Box<ScanRecord>? _box;

  Future<void> init() async {
    if (_box != null) return;
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(ScanRecordAdapter());
    }
    final List<int> key = await _keyProvider.getKey();
    _box = await Hive.openBox<ScanRecord>(
      _boxName,
      encryptionCipher: HiveAesCipher(key),
    );
  }

  Future<void> add(ScanRecord record) async {
    await init();
    await _box!.put(record.id, record);
  }

  List<ScanRecord> getAll() {
    if (_box == null) return <ScanRecord>[];
    final List<ScanRecord> values = _box!.values.toList(growable: false);
    values.sort(
        (ScanRecord a, ScanRecord b) => b.createdAt.compareTo(a.createdAt));
    return values;
  }

  Future<void> delete(String id) async {
    await init();
    await _box!.delete(id);
  }

  Future<void> clear() async {
    await init();
    await _box!.clear();
  }

  /// True when [summary] has been seen in the last [within] (default 5 min).
  /// Used to dedupe rapid duplicate scans.
  bool isDuplicate(String summary,
      {Duration within = const Duration(minutes: 5)}) {
    if (_box == null) return false;
    final DateTime cutoff = DateTime.now().subtract(within);
    return _box!.values.any((ScanRecord r) =>
        r.summary == summary && r.createdAt.isAfter(cutoff));
  }
}
