enum SetupItemStatus {
  unchecked,
  ok,
  missing;

  static SetupItemStatus fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'ok':
        return SetupItemStatus.ok;
      case 'missing':
        return SetupItemStatus.missing;
      default:
        return SetupItemStatus.unchecked;
    }
  }
}

class SetupProductModel {
  final String id;
  final String name;
  final String category;
  final int quantity;
  final String unit;
  final bool isActive;

  const SetupProductModel({
    required this.id,
    required this.name,
    required this.category,
    this.quantity = 1,
    this.unit = 'cái',
    this.isActive = true,
  });

  String get quantityLabel => quantity > 0 ? '$quantity $unit' : unit;

  factory SetupProductModel.fromJson(Map<String, dynamic> json) {
    return SetupProductModel(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      category: (json['category'] ?? 'Tiện nghi phòng').toString(),
      quantity: json['quantity'] is int
          ? json['quantity'] as int
          : int.tryParse(json['quantity']?.toString() ?? '') ?? 1,
      unit: (json['unit'] ?? 'cái').toString(),
      isActive: json['isActive'] is bool ? json['isActive'] as bool : true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'quantity': quantity,
      'unit': unit,
      'isActive': isActive,
    };
  }

  SetupProductModel copyWith({
    String? id,
    String? name,
    String? category,
    int? quantity,
    String? unit,
    bool? isActive,
  }) {
    return SetupProductModel(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      isActive: isActive ?? this.isActive,
    );
  }
}

class SetupItemCheckState {
  final String productId;
  final SetupItemStatus status;
  final String note;

  const SetupItemCheckState({
    required this.productId,
    this.status = SetupItemStatus.unchecked,
    this.note = '',
  });

  bool get isReviewed => status != SetupItemStatus.unchecked;

  factory SetupItemCheckState.fromJson(Map<String, dynamic> json) {
    return SetupItemCheckState(
      productId: (json['productId'] ?? '').toString(),
      status: SetupItemStatus.fromString(json['status']?.toString()),
      note: (json['note'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'productId': productId,
      'status': status.name,
      'note': note,
    };
  }

  SetupItemCheckState copyWith({
    String? productId,
    SetupItemStatus? status,
    String? note,
  }) {
    return SetupItemCheckState(
      productId: productId ?? this.productId,
      status: status ?? this.status,
      note: note ?? this.note,
    );
  }
}

class RoomSetupDraft {
  final Map<String, SetupItemCheckState> checks;
  final String note;

  const RoomSetupDraft({
    this.checks = const {},
    this.note = '',
  });

  int reviewedCountFor(List<SetupProductModel> activeProducts) {
    int count = 0;
    for (final p in activeProducts) {
      final state = checks[p.id];
      if (state != null && state.isReviewed) {
        count++;
      }
    }
    return count;
  }

  factory RoomSetupDraft.fromJson(Map<String, dynamic> json) {
    final map = <String, SetupItemCheckState>{};
    final rawChecks = json['checks'];
    if (rawChecks is Map) {
      rawChecks.forEach((key, value) {
        if (value is Map<String, dynamic>) {
          map[key.toString()] = SetupItemCheckState.fromJson(value);
        } else if (value is Map) {
          map[key.toString()] = SetupItemCheckState.fromJson(
            Map<String, dynamic>.from(value),
          );
        }
      });
    }
    return RoomSetupDraft(
      checks: map,
      note: (json['note'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'checks': checks.map((k, v) => MapEntry(k, v.toJson())),
      'note': note,
    };
  }
}

class RoomSetupRecord {
  final String roomId;
  final String roomNumber;
  final String checkedBy;
  final String checkedAt;
  final int totalItems;
  final int okCount;
  final int missingCount;
  final List<String> missingItems;
  final String note;

  const RoomSetupRecord({
    required this.roomId,
    required this.roomNumber,
    required this.checkedBy,
    required this.checkedAt,
    required this.totalItems,
    required this.okCount,
    required this.missingCount,
    this.missingItems = const [],
    this.note = '',
  });

  bool get isFullyOk => missingCount == 0 && okCount == totalItems;

  factory RoomSetupRecord.fromJson(Map<String, dynamic> json) {
    final rawMissing = json['missingItems'];
    final missingList = <String>[];
    if (rawMissing is List) {
      for (final item in rawMissing) {
        missingList.add(item.toString());
      }
    }
    return RoomSetupRecord(
      roomId: (json['roomId'] ?? '').toString(),
      roomNumber: (json['roomNumber'] ?? '').toString(),
      checkedBy: (json['checkedBy'] ?? '').toString(),
      checkedAt: (json['checkedAt'] ?? '').toString(),
      totalItems: json['totalItems'] is int
          ? json['totalItems'] as int
          : int.tryParse(json['totalItems']?.toString() ?? '') ?? 0,
      okCount: json['okCount'] is int
          ? json['okCount'] as int
          : int.tryParse(json['okCount']?.toString() ?? '') ?? 0,
      missingCount: json['missingCount'] is int
          ? json['missingCount'] as int
          : int.tryParse(json['missingCount']?.toString() ?? '') ?? 0,
      missingItems: missingList,
      note: (json['note'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'roomId': roomId,
      'roomNumber': roomNumber,
      'checkedBy': checkedBy,
      'checkedAt': checkedAt,
      'totalItems': totalItems,
      'okCount': okCount,
      'missingCount': missingCount,
      'missingItems': missingItems,
      'note': note,
    };
  }
}
