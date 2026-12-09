import 'package:flutter/material.dart';
import '../api/model/room_model.dart';
import '../api/model/setup_item_model.dart';
import '../res/layout/activity_setup_checklist_layout.dart';
import '../session_store.dart';
import '../setup_checklist_store.dart';
import 'setup_product_manager_activity.dart';

class SetupChecklistActivity extends StatefulWidget {
  final RoomModel room;

  const SetupChecklistActivity({super.key, required this.room});

  @override
  State<SetupChecklistActivity> createState() => _SetupChecklistActivityState();
}

class _SetupChecklistActivityState extends State<SetupChecklistActivity> {
  late final SessionStore _session;
  late final SetupChecklistStore _store;
  late final TextEditingController _noteController;

  List<SetupProductModel> _products = [];
  Map<String, SetupItemCheckState> _checks = {};
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _session = SessionStore.instance;
    _store = SetupChecklistStore.instance;
    _noteController = TextEditingController();
    _noteController.addListener(_persistDraft);
    _loadData();
  }

  @override
  void dispose() {
    _noteController.removeListener(_persistDraft);
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    await _store.init();
    if (!mounted) return;
    final hotelId = _session.hotelId;
    final activeProducts = _store.getActiveProducts(hotelId);
    final draft = _store.getRoomDraft(hotelId, widget.room.id);

    setState(() {
      _products = activeProducts;
      _checks = Map<String, SetupItemCheckState>.from(draft.checks);
      if (_noteController.text != draft.note) {
        _noteController.text = draft.note;
      }
    });
  }

  void _reloadProductsKeepingChecks() {
    final hotelId = _session.hotelId;
    setState(() {
      _products = _store.getActiveProducts(hotelId);
    });
    _persistDraft();
  }

  void _persistDraft() {
    final draft = RoomSetupDraft(
      checks: _checks,
      note: _noteController.text.trim(),
    );
    _store.saveRoomDraft(_session.hotelId, widget.room.id, draft);
  }

  void _toggleProductOk(SetupProductModel product) {
    final current = _checks[product.id];
    final nextStatus = (current != null && current.status == SetupItemStatus.ok)
        ? SetupItemStatus.unchecked
        : SetupItemStatus.ok;

    setState(() {
      _checks[product.id] = SetupItemCheckState(
        productId: product.id,
        status: nextStatus,
        note: '',
      );
    });
    _persistDraft();
  }

  void _showReportMissingDialog(SetupProductModel product) {
    final current = _checks[product.id];
    final reasonController = TextEditingController(
      text: current?.status == SetupItemStatus.missing ? current!.note : '',
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Báo thiếu: ${product.name}',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Số lượng chuẩn: ${product.quantityLabel}',
              style: const TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              autofocus: true,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Lý do / ghi chú thiếu',
                hintText: 'VD: Hết hàng trong kho, chỉ còn 1 cái...',
              ),
            ),
          ],
        ),
        actions: [
          if (current?.status == SetupItemStatus.missing)
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                setState(() {
                  _checks[product.id] = SetupItemCheckState(
                    productId: product.id,
                    status: SetupItemStatus.unchecked,
                  );
                });
                _persistDraft();
              },
              child: const Text('Bỏ báo thiếu'),
            ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD97706),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              final reason = reasonController.text.trim();
              Navigator.of(ctx).pop();
              setState(() {
                _checks[product.id] = SetupItemCheckState(
                  productId: product.id,
                  status: SetupItemStatus.missing,
                  note: reason,
                );
              });
              _persistDraft();
            },
            child: const Text('Xác nhận thiếu'),
          ),
        ],
      ),
    );
  }

  void _markAllOk() {
    setState(() {
      for (final p in _products) {
        _checks[p.id] = SetupItemCheckState(
          productId: p.id,
          status: SetupItemStatus.ok,
        );
      }
    });
    _persistDraft();
  }

  void _clearAll() {
    setState(() {
      _checks.clear();
    });
    _persistDraft();
  }

  Future<void> _openProductManager() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SetupProductManagerActivity()),
    );
    if (!mounted) return;
    _reloadProductsKeepingChecks();
  }

  void _onConfirmClick() {
    final unchecked = <SetupProductModel>[];
    final missingLabels = <String>[];
    int okCount = 0;

    for (final p in _products) {
      final state = _checks[p.id];
      final status = state?.status ?? SetupItemStatus.unchecked;
      if (status == SetupItemStatus.ok) {
        okCount++;
      } else if (status == SetupItemStatus.missing) {
        final note = state?.note.trim() ?? '';
        missingLabels.add(note.isNotEmpty ? '${p.name} ($note)' : p.name);
      } else {
        unchecked.add(p);
      }
    }

    if (unchecked.isNotEmpty) {
      final preview = unchecked.take(6).map((e) => '• ${e.name} (${e.quantityLabel})').join('\n');
      final moreText = unchecked.length > 6 ? '\n... và ${unchecked.length - 6} sản phẩm khác.' : '';

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text(
            'Chưa kiểm tra đủ sản phẩm',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Text(
            'Còn ${unchecked.length} sản phẩm chưa kiểm tra setup trong phòng ${widget.room.roomNumber}:\n\n$preview$moreText\n\nVui lòng kiểm tra đủ (hoặc bấm "Thiếu" nếu hết hàng) trước khi hoàn tất phòng.',
            style: const TextStyle(fontSize: 14, height: 1.45),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Tiếp tục kiểm tra'),
            ),
          ],
        ),
      );
      return;
    }

    final record = RoomSetupRecord(
      roomId: widget.room.id,
      roomNumber: widget.room.roomNumber,
      checkedBy: _session.staffName,
      checkedAt: DateTime.now().toIso8601String(),
      totalItems: _products.length,
      okCount: okCount,
      missingCount: missingLabels.length,
      missingItems: missingLabels,
      note: _noteController.text.trim(),
    );

    if (missingLabels.isNotEmpty) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Text(
            'Xác nhận hoàn tất (có sản phẩm thiếu)?',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Text(
            'Phòng ${widget.room.roomNumber} có ${missingLabels.length} sản phẩm đang báo thiếu:\n\n'
            '${missingLabels.map((e) => '• $e').join('\n')}\n\n'
            'Bạn vẫn muốn xác nhận hoàn tất dọn phòng này?',
            style: const TextStyle(fontSize: 14, height: 1.45),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Kiểm tra lại'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD97706),
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.of(ctx).pop();
                _completeWithRecord(record);
              },
              child: const Text('Vẫn hoàn tất'),
            ),
          ],
        ),
      );
      return;
    }

    _completeWithRecord(record);
  }

  void _completeWithRecord(RoomSetupRecord record) {
    setState(() => _isSubmitting = true);
    Navigator.of(context).pop(record);
  }

  @override
  Widget build(BuildContext context) {
    return ActivitySetupChecklistLayout(
      room: widget.room,
      products: _products,
      checks: _checks,
      noteController: _noteController,
      isSubmitting: _isSubmitting,
      onBackClick: () => Navigator.of(context).pop(null),
      onManageProductsClick: _openProductManager,
      onMarkAllOkClick: _markAllOk,
      onClearAllClick: _clearAll,
      onToggleProductOk: _toggleProductOk,
      onReportMissingClick: _showReportMissingDialog,
      onConfirmClick: _onConfirmClick,
    );
  }
}
