import 'package:hive/hive.dart';

enum ScanRecordType { card, passbook }

/// Lightweight, encrypted-at-rest record of a successful scan. We deliberately
/// avoid persisting the full PAN — only a masked version is stored.
class ScanRecord {
  ScanRecord({
    required this.id,
    required this.type,
    required this.createdAt,
    required this.summary,
    required this.details,
  });

  final String id;
  final ScanRecordType type;
  final DateTime createdAt;

  /// Short headline shown in the history list, e.g. "Visa •••• 1234".
  final String summary;

  /// Map of label → display value (never store raw PII like full PAN).
  final Map<String, String> details;
}

/// Hand-written Hive adapter — saves us a build_runner step.
class ScanRecordAdapter extends TypeAdapter<ScanRecord> {
  @override
  final int typeId = 0;

  @override
  ScanRecord read(BinaryReader reader) {
    final String id = reader.readString();
    final int typeIndex = reader.readByte();
    final int millis = reader.readInt();
    final String summary = reader.readString();
    final int detailCount = reader.readInt();
    final Map<String, String> details = <String, String>{};
    for (int i = 0; i < detailCount; i++) {
      final String k = reader.readString();
      final String v = reader.readString();
      details[k] = v;
    }
    return ScanRecord(
      id: id,
      type: ScanRecordType.values[typeIndex],
      createdAt: DateTime.fromMillisecondsSinceEpoch(millis),
      summary: summary,
      details: details,
    );
  }

  @override
  void write(BinaryWriter writer, ScanRecord obj) {
    writer.writeString(obj.id);
    writer.writeByte(obj.type.index);
    writer.writeInt(obj.createdAt.millisecondsSinceEpoch);
    writer.writeString(obj.summary);
    writer.writeInt(obj.details.length);
    obj.details.forEach((String k, String v) {
      writer.writeString(k);
      writer.writeString(v);
    });
  }
}
