class StockEntry {
  final int? id;
  final int productId;
  final String type; // 'in' or 'out'
  final double quantity;
  final DateTime date;
  final String billNo;
  final String? note;
  final DateTime createdAt;

  // Optional join fields
  final String? productName;
  final String? productUnit;
  final String? sectionName;
  final int? sectionId;

  StockEntry({
    this.id,
    required this.productId,
    required this.type,
    required this.quantity,
    required this.date,
    required this.billNo,
    this.note,
    DateTime? createdAt,
    this.productName,
    this.productUnit,
    this.sectionName,
    this.sectionId,
  }) : createdAt = createdAt ?? DateTime.now();

  StockEntry copyWith({
    int? id,
    int? productId,
    String? type,
    double? quantity,
    DateTime? date,
    String? billNo,
    String? note,
    DateTime? createdAt,
  }) {
    return StockEntry(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      type: type ?? this.type,
      quantity: quantity ?? this.quantity,
      date: date ?? this.date,
      billNo: billNo ?? this.billNo,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'product_id': productId,
      'type': type,
      'quantity': quantity,
      // Send only the date part (YYYY-MM-DD) to avoid timezone shift.
      // Full ISO string without timezone info is treated as UTC by Supabase,
      // which causes the date to shift by +6 hours in Bangladesh (UTC+6).
      'date':
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
      'bill_no': billNo,
      'note': note,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  factory StockEntry.fromMap(Map<String, dynamic> map) {
    // Parse date safely: Supabase returns 'YYYY-MM-DD' for date columns.
    // Using DateTime.parse directly can cause UTC interpretation issues,
    // so we extract year/month/day to always get a local date.
    final rawDate = map['date'] as String;
    final dateParts = rawDate.split('T')[0].split('-');
    final parsedDate = DateTime(
      int.parse(dateParts[0]),
      int.parse(dateParts[1]),
      int.parse(dateParts[2]),
    );

    return StockEntry(
      id: map['id'] as int?,
      productId: map['product_id'] as int,
      type: map['type'] as String,
      quantity: (map['quantity'] as num).toDouble(),
      date: parsedDate,
      billNo: map['bill_no'] as String,
      note: map['note'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
      productName: map['product_name'] as String?,
      productUnit: map['product_unit'] as String?,
      sectionName: map['section_name'] as String?,
      sectionId: map['section_id'] as int?,
    );
  }
}
