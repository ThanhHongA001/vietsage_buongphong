import 'package:flutter/material.dart';
import '../api/model/setup_item_model.dart';
import '../res/layout/activity_setup_product_manager_layout.dart';
import '../session_store.dart';
import '../setup_checklist_store.dart';

class SetupProductManagerActivity extends StatefulWidget {
  const SetupProductManagerActivity({super.key});

  @override
  State<SetupProductManagerActivity> createState() => _SetupProductManagerActivityState();
}

class _SetupProductManagerActivityState extends State<SetupProductManagerActivity> {
  late final SessionStore _session;
  late final SetupChecklistStore _store;
  List<SetupProductModel> _products = [];

  @override
  void initState() {
    super.initState();
    _session = SessionStore.instance;
    _store = SetupChecklistStore.instance;
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    await _store.init();
    if (!mounted) return;
    setState(() {
      _products = _store.getProducts(_session.hotelId);
    });
  }

  Future<void> _toggleActive(SetupProductModel product, bool isActive) async {
    await _store.updateProduct(_session.hotelId, product.copyWith(isActive: isActive));
    _loadProducts();
  }

  void _showProductFormDialog({SetupProductModel? existing}) {
    final nameController = TextEditingController(text: existing?.name ?? '');
    final qtyController = TextEditingController(text: (existing?.quantity ?? 1).toString());
    final unitController = TextEditingController(text: existing?.unit ?? 'cái');
    String selectedCategory = existing?.category ?? SetupChecklistStore.categories.first;
    if (!SetupChecklistStore.categories.contains(selectedCategory)) {
      selectedCategory = SetupChecklistStore.categories.first;
    }

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            existing == null ? 'Thêm sản phẩm setup' : 'Chỉnh sửa sản phẩm',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17.5),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameController,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Tên sản phẩm *',
                    hintText: 'VD: Nước suối đóng chai, Khăn tắm...',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedCategory,
                  decoration: const InputDecoration(labelText: 'Nhóm sản phẩm'),
                  items: SetupChecklistStore.categories
                      .map((cat) => DropdownMenuItem(value: cat, child: Text(cat)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setDialogState(() => selectedCategory = val);
                    }
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: qtyController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'SL chuẩn',
                          hintText: '2',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: unitController,
                        decoration: const InputDecoration(
                          labelText: 'Đơn vị',
                          hintText: 'cái, chai, bộ...',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () async {
                final name = nameController.text.trim();
                if (name.isEmpty) return;
                final qty = int.tryParse(qtyController.text.trim()) ?? 1;
                final safeQty = qty > 0 ? qty : 1;
                final unit = unitController.text.trim().isEmpty ? 'cái' : unitController.text.trim();

                Navigator.of(ctx).pop();

                if (existing == null) {
                  final newItem = SetupProductModel(
                    id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
                    name: name,
                    category: selectedCategory,
                    quantity: safeQty,
                    unit: unit,
                    isActive: true,
                  );
                  await _store.addProduct(_session.hotelId, newItem);
                } else {
                  await _store.updateProduct(
                    _session.hotelId,
                    existing.copyWith(
                      name: name,
                      category: selectedCategory,
                      quantity: safeQty,
                      unit: unit,
                    ),
                  );
                }
                _loadProducts();
              },
              child: Text(existing == null ? 'Thêm' : 'Lưu'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(SetupProductModel product) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa sản phẩm'),
        content: Text('Bạn có chắc muốn xóa "${product.name}" khỏi danh sách kiểm tra setup?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.of(ctx).pop();
              await _store.deleteProduct(_session.hotelId, product.id);
              _loadProducts();
            },
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
  }

  void _confirmResetDefaults() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Khôi phục danh sách mặc định'),
        content: const Text(
          'Toàn bộ thay đổi tùy chỉnh sẽ được đặt lại về danh sách sản phẩm setup mặc định của khách sạn. Tiếp tục?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await _store.resetToDefaults(_session.hotelId);
              _loadProducts();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Đã khôi phục danh sách sản phẩm mặc định')),
                );
              }
            },
            child: const Text('Khôi phục'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ActivitySetupProductManagerLayout(
      products: _products,
      onBackClick: () => Navigator.of(context).pop(),
      onAddProductClick: () => _showProductFormDialog(),
      onResetDefaultClick: _confirmResetDefaults,
      onToggleActive: _toggleActive,
      onEditProduct: (p) => _showProductFormDialog(existing: p),
      onDeleteProduct: _confirmDelete,
    );
  }
}
