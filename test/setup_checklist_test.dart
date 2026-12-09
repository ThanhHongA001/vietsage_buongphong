import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vietsage_buongphong/api/model/room_model.dart';
import 'package:vietsage_buongphong/api/model/setup_item_model.dart';
import 'package:vietsage_buongphong/res/values/styles.dart';
import 'package:vietsage_buongphong/session_store.dart';
import 'package:vietsage_buongphong/setup_checklist_store.dart';
import 'package:vietsage_buongphong/ui/setup_checklist_activity.dart';
import 'package:vietsage_buongphong/ui/setup_product_manager_activity.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const testHotelId = 'hotel_test_1';

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'hotelId': testHotelId,
      'staff_name': 'Nguyễn Thị Hoa',
    });
    SetupChecklistStore.instance.resetCacheForTest();
    await SessionStore.instance.init();
    await SetupChecklistStore.instance.init();
  });

  group('SetupChecklistStore Tests', () {
    test('returns default products initially', () {
      final products = SetupChecklistStore.instance.getProducts(testHotelId);
      expect(products.length, equals(SetupChecklistStore.defaultProducts.length));
      expect(products.any((p) => p.name.contains('Khăn tắm')), isTrue);
      expect(products.any((p) => p.name.contains('Nước suối')), isTrue);
    });

    test('can add, update, toggle active, delete, and reset products', () async {
      final store = SetupChecklistStore.instance;
      final initialLen = store.getProducts(testHotelId).length;

      const added = SetupProductModel(
        id: 'custom_1',
        name: 'Máy sấy tóc',
        category: 'Tiện nghi phòng',
        quantity: 1,
        unit: 'cái',
      );
      await store.addProduct(testHotelId, added);
      expect(store.getProducts(testHotelId).length, equals(initialLen + 1));

      await store.updateProduct(
        testHotelId,
        added.copyWith(quantity: 2, isActive: false),
      );
      final updated = store.getProducts(testHotelId).firstWhere((p) => p.id == 'custom_1');
      expect(updated.quantity, equals(2));
      expect(updated.isActive, isFalse);
      expect(store.getActiveProducts(testHotelId).any((p) => p.id == 'custom_1'), isFalse);

      await store.deleteProduct(testHotelId, 'custom_1');
      expect(store.getProducts(testHotelId).length, equals(initialLen));

      await store.addProduct(testHotelId, added);
      await store.resetToDefaults(testHotelId);
      expect(store.getProducts(testHotelId).length, equals(initialLen));
      expect(store.getProducts(testHotelId).any((p) => p.id == 'custom_1'), isFalse);
    });

    test('persists and clears room draft & completed setup record', () async {
      final store = SetupChecklistStore.instance;
      const roomId = 'room_201';

      const draft = RoomSetupDraft(
        checks: {
          'towel_bath': SetupItemCheckState(
            productId: 'towel_bath',
            status: SetupItemStatus.ok,
          ),
          'mineral_water': SetupItemCheckState(
            productId: 'mineral_water',
            status: SetupItemStatus.missing,
            note: 'Hết nước suối trong kho',
          ),
        },
        note: 'Khách yêu cầu thêm gối',
      );

      await store.saveRoomDraft(testHotelId, roomId, draft);
      final loadedDraft = store.getRoomDraft(testHotelId, roomId);
      expect(loadedDraft.checks['towel_bath']?.status, equals(SetupItemStatus.ok));
      expect(loadedDraft.checks['mineral_water']?.status, equals(SetupItemStatus.missing));
      expect(loadedDraft.checks['mineral_water']?.note, equals('Hết nước suối trong kho'));
      expect(loadedDraft.note, equals('Khách yêu cầu thêm gối'));

      await store.clearRoomDraft(testHotelId, roomId);
      expect(store.getRoomDraft(testHotelId, roomId).checks, isEmpty);

      const record = RoomSetupRecord(
        roomId: roomId,
        roomNumber: '201',
        checkedBy: 'Nguyễn Thị Hoa',
        checkedAt: '2026-12-07T14:00:00Z',
        totalItems: 16,
        okCount: 15,
        missingCount: 1,
        missingItems: ['Nước suối đóng chai (Hết hàng)'],
        note: 'Đã kiểm tra kỹ',
      );
      await store.saveRoomRecord(testHotelId, record);
      final loadedRecord = store.getLatestRoomRecord(testHotelId, roomId);
      expect(loadedRecord, isNotNull);
      expect(loadedRecord!.isFullyOk, isFalse);
      expect(loadedRecord.okCount, equals(15));
      expect(loadedRecord.missingItems.first, contains('Nước suối'));

      await store.clearRoomRecord(testHotelId, roomId);
      expect(store.getLatestRoomRecord(testHotelId, roomId), isNull);
    });
  });

  group('SetupChecklistActivity Widget Tests', () {
    testWidgets('warns when products remain unchecked and completes once all checked', (tester) async {
      await SetupChecklistStore.instance.saveProducts(testHotelId, const [
        SetupProductModel(
          id: 'p1',
          name: 'Khăn tắm lớn',
          category: 'Khăn & Đồ vải',
          quantity: 2,
          unit: 'cái',
        ),
        SetupProductModel(
          id: 'p2',
          name: 'Nước suối đóng chai',
          category: 'Đồ uống & Minibar',
          quantity: 2,
          unit: 'chai',
        ),
      ]);

      const room = RoomModel(
        id: 'room-101',
        roomNumber: '101',
        floor: '1',
        status: 'IN_PROGRESS',
      );

      RoomSetupRecord? returnedRecord;

      await tester.pumpWidget(
        MaterialApp(
          theme: ResStyles.lightTheme,
          home: Builder(
            builder: (ctx) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  returnedRecord = await Navigator.of(ctx).push<RoomSetupRecord>(
                    MaterialPageRoute(
                      builder: (_) => const SetupChecklistActivity(room: room),
                    ),
                  );
                },
                child: const Text('Mở kiểm tra'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Mở kiểm tra'));
      await tester.pumpAndSettle();

      // Ban đầu chưa tick mục nào
      expect(find.text('Đã kiểm tra 0 / 2 sản phẩm'), findsOneWidget);
      expect(find.text('Còn 2 sản phẩm chưa kiểm tra'), findsOneWidget);

      // Bấm xác nhận khi chưa kiểm tra đủ -> hiện popup cảnh báo
      await tester.tap(find.text('Còn 2 sản phẩm chưa kiểm tra'));
      await tester.pumpAndSettle();
      expect(find.text('Chưa kiểm tra đủ sản phẩm'), findsOneWidget);

      await tester.tap(find.text('Tiếp tục kiểm tra'));
      await tester.pumpAndSettle();

      // Tick từng sản phẩm
      await tester.tap(find.text('Khăn tắm lớn'));
      await tester.pumpAndSettle();
      expect(find.text('Đã kiểm tra 1 / 2 sản phẩm'), findsOneWidget);

      await tester.tap(find.text('Nước suối đóng chai'));
      await tester.pumpAndSettle();
      expect(find.text('Đã kiểm tra đủ tất cả sản phẩm!'), findsOneWidget);

      // Bấm nút hoàn tất xanh -> trả về RoomSetupRecord hợp lệ
      await tester.tap(find.text('✅  Xác nhận Setup OK & Hoàn tất phòng'));
      await tester.pumpAndSettle();

      expect(returnedRecord, isNotNull);
      expect(returnedRecord!.isFullyOk, isTrue);
      expect(returnedRecord!.okCount, equals(2));
      expect(returnedRecord!.missingCount, equals(0));
    });

    testWidgets('SetupProductManagerActivity allows adding a new setup product', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ResStyles.lightTheme,
          home: const SetupProductManagerActivity(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Thêm sản phẩm'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Tên sản phẩm *'),
        'Ấm đun nước siêu tốc',
      );
      await tester.tap(find.text('Thêm'));
      await tester.pumpAndSettle();

      expect(
        SetupChecklistStore.instance
            .getProducts(testHotelId)
            .any((p) => p.name == 'Ấm đun nước siêu tốc'),
        isTrue,
      );
    });
  });
}
