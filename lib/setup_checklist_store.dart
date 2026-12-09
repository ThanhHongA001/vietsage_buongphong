import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api/model/setup_item_model.dart';

class SetupChecklistStore extends ChangeNotifier {
  static SetupChecklistStore? _instance;
  SharedPreferences? _prefs;

  SetupChecklistStore._();

  static SetupChecklistStore get instance {
    _instance ??= SetupChecklistStore._();
    return _instance!;
  }

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  Future<SharedPreferences> _ensurePrefs() async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  /// Danh mục chuẩn để phân nhóm sản phẩm setup phòng
  static const List<String> categories = [
    'Khăn & Đồ vải',
    'Phòng tắm & Đồ cá nhân',
    'Đồ uống & Minibar',
    'Tiện nghi phòng',
  ];

  /// Danh sách sản phẩm setup phòng khách sạn mặc định
  static List<SetupProductModel> get defaultProducts => const [
        // 1. Khăn & Đồ vải
        SetupProductModel(
          id: 'towel_bath',
          name: 'Khăn tắm lớn',
          category: 'Khăn & Đồ vải',
          quantity: 2,
          unit: 'cái',
        ),
        SetupProductModel(
          id: 'towel_face',
          name: 'Khăn mặt',
          category: 'Khăn & Đồ vải',
          quantity: 2,
          unit: 'cái',
        ),
        SetupProductModel(
          id: 'bath_mat',
          name: 'Thảm chân phòng tắm',
          category: 'Khăn & Đồ vải',
          quantity: 1,
          unit: 'cái',
        ),
        SetupProductModel(
          id: 'bedding_set',
          name: 'Ga giường & vỏ gối sạch',
          category: 'Khăn & Đồ vải',
          quantity: 1,
          unit: 'bộ',
        ),

        // 2. Phòng tắm & Đồ cá nhân
        SetupProductModel(
          id: 'toothbrush_kit',
          name: 'Bàn chải & kem đánh răng',
          category: 'Phòng tắm & Đồ cá nhân',
          quantity: 2,
          unit: 'bộ',
        ),
        SetupProductModel(
          id: 'shampoo_bodywash',
          name: 'Dầu gội & sữa tắm',
          category: 'Phòng tắm & Đồ cá nhân',
          quantity: 2,
          unit: 'chai',
        ),
        SetupProductModel(
          id: 'hand_soap',
          name: 'Xà phòng rửa tay',
          category: 'Phòng tắm & Đồ cá nhân',
          quantity: 1,
          unit: 'cái',
        ),
        SetupProductModel(
          id: 'comb_cap_cotton',
          name: 'Lược, chụp tóc & tăm bông',
          category: 'Phòng tắm & Đồ cá nhân',
          quantity: 1,
          unit: 'bộ',
        ),
        SetupProductModel(
          id: 'toilet_paper',
          name: 'Giấy vệ sinh',
          category: 'Phòng tắm & Đồ cá nhân',
          quantity: 2,
          unit: 'cuộn',
        ),

        // 3. Đồ uống & Minibar
        SetupProductModel(
          id: 'mineral_water',
          name: 'Nước suối đóng chai',
          category: 'Đồ uống & Minibar',
          quantity: 2,
          unit: 'chai',
        ),
        SetupProductModel(
          id: 'tea_coffee',
          name: 'Trà & cà phê hòa tan',
          category: 'Đồ uống & Minibar',
          quantity: 2,
          unit: 'gói',
        ),
        SetupProductModel(
          id: 'drinking_glasses',
          name: 'Ly thủy tinh / tách uống nước',
          category: 'Đồ uống & Minibar',
          quantity: 2,
          unit: 'cái',
        ),

        // 4. Tiện nghi phòng
        SetupProductModel(
          id: 'slippers',
          name: 'Dép đi trong phòng',
          category: 'Tiện nghi phòng',
          quantity: 2,
          unit: 'đôi',
        ),
        SetupProductModel(
          id: 'remote_controls',
          name: 'Điều khiển TV & điều hòa',
          category: 'Tiện nghi phòng',
          quantity: 2,
          unit: 'cái',
        ),
        SetupProductModel(
          id: 'hangers',
          name: 'Móc treo quần áo',
          category: 'Tiện nghi phòng',
          quantity: 4,
          unit: 'cái',
        ),
        SetupProductModel(
          id: 'tissue_box',
          name: 'Hộp khăn giấy để bàn',
          category: 'Tiện nghi phòng',
          quantity: 1,
          unit: 'hộp',
        ),
      ];

  String _productsKey(String hotelId) => 'setup_products_${hotelId.trim()}';
  String _draftKey(String hotelId, String roomId) =>
      'setup_draft_${hotelId.trim()}_${roomId.trim()}';
  String _recordKey(String hotelId, String roomId) =>
      'setup_record_${hotelId.trim()}_${roomId.trim()}';

  List<SetupProductModel> getProducts(String hotelId) {
    final raw = _prefs?.getString(_productsKey(hotelId));
    if (raw == null || raw.isEmpty) {
      return List<SetupProductModel>.from(defaultProducts);
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        final list = <SetupProductModel>[];
        for (final item in decoded) {
          if (item is Map<String, dynamic>) {
            list.add(SetupProductModel.fromJson(item));
          } else if (item is Map) {
            list.add(SetupProductModel.fromJson(Map<String, dynamic>.from(item)));
          }
        }
        if (list.isNotEmpty) return list;
      }
    } catch (_) {}
    return List<SetupProductModel>.from(defaultProducts);
  }

  List<SetupProductModel> getActiveProducts(String hotelId) {
    return getProducts(hotelId).where((p) => p.isActive).toList();
  }

  Future<void> saveProducts(String hotelId, List<SetupProductModel> products) async {
    final prefs = await _ensurePrefs();
    final encoded = jsonEncode(products.map((p) => p.toJson()).toList());
    await prefs.setString(_productsKey(hotelId), encoded);
    notifyListeners();
  }

  Future<void> addProduct(String hotelId, SetupProductModel product) async {
    final current = getProducts(hotelId);
    current.add(product);
    await saveProducts(hotelId, current);
  }

  Future<void> updateProduct(String hotelId, SetupProductModel updated) async {
    final current = getProducts(hotelId);
    final idx = current.indexWhere((p) => p.id == updated.id);
    if (idx != -1) {
      current[idx] = updated;
      await saveProducts(hotelId, current);
    }
  }

  Future<void> deleteProduct(String hotelId, String productId) async {
    final current = getProducts(hotelId);
    current.removeWhere((p) => p.id == productId);
    await saveProducts(hotelId, current);
  }

  Future<void> resetToDefaults(String hotelId) async {
    final prefs = await _ensurePrefs();
    await prefs.remove(_productsKey(hotelId));
    notifyListeners();
  }

  RoomSetupDraft getRoomDraft(String hotelId, String roomId) {
    final raw = _prefs?.getString(_draftKey(hotelId, roomId));
    if (raw == null || raw.isEmpty) {
      return const RoomSetupDraft();
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return RoomSetupDraft.fromJson(decoded);
      } else if (decoded is Map) {
        return RoomSetupDraft.fromJson(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return const RoomSetupDraft();
  }

  Future<void> saveRoomDraft(String hotelId, String roomId, RoomSetupDraft draft) async {
    final prefs = await _ensurePrefs();
    await prefs.setString(_draftKey(hotelId, roomId), jsonEncode(draft.toJson()));
  }

  Future<void> clearRoomDraft(String hotelId, String roomId) async {
    final prefs = await _ensurePrefs();
    await prefs.remove(_draftKey(hotelId, roomId));
  }

  RoomSetupRecord? getLatestRoomRecord(String hotelId, String roomId) {
    final raw = _prefs?.getString(_recordKey(hotelId, roomId));
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return RoomSetupRecord.fromJson(decoded);
      } else if (decoded is Map) {
        return RoomSetupRecord.fromJson(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return null;
  }

  Future<void> saveRoomRecord(String hotelId, RoomSetupRecord record) async {
    final prefs = await _ensurePrefs();
    await prefs.setString(_recordKey(hotelId, record.roomId), jsonEncode(record.toJson()));
    notifyListeners();
  }

  Future<void> clearRoomRecord(String hotelId, String roomId) async {
    final prefs = await _ensurePrefs();
    await prefs.remove(_recordKey(hotelId, roomId));
    notifyListeners();
  }

  /// For test isolation when SharedPreferences mock values are reset
  void resetCacheForTest() {
    _prefs = null;
  }
}
