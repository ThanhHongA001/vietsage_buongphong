import 'package:flutter/material.dart';
import '../../api/model/setup_item_model.dart';
import '../../drawable/drawables.dart';
import '../values/colors.dart';

class ActivitySetupProductManagerLayout extends StatelessWidget {
  final List<SetupProductModel> products;
  final VoidCallback onBackClick;
  final VoidCallback onAddProductClick;
  final VoidCallback onResetDefaultClick;
  final void Function(SetupProductModel product, bool isActive) onToggleActive;
  final void Function(SetupProductModel product) onEditProduct;
  final void Function(SetupProductModel product) onDeleteProduct;

  const ActivitySetupProductManagerLayout({
    super.key,
    required this.products,
    required this.onBackClick,
    required this.onAddProductClick,
    required this.onResetDefaultClick,
    required this.onToggleActive,
    required this.onEditProduct,
    required this.onDeleteProduct,
  });

  @override
  Widget build(BuildContext context) {
    final activeCount = products.where((p) => p.isActive).length;

    final grouped = <String, List<SetupProductModel>>{};
    for (final p in products) {
      grouped.putIfAbsent(p.category, () => []).add(p);
    }

    return Scaffold(
      backgroundColor: ResColors.background,
      appBar: AppBar(
        backgroundColor: ResColors.brand,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: onBackClick,
        ),
        title: const Text(
          'Danh Sách Sản Phẩm Setup',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        actions: [
          IconButton(
            tooltip: 'Khôi phục danh sách mặc định',
            icon: const Icon(Icons.restore_rounded, color: Colors.white),
            onPressed: onResetDefaultClick,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: onAddProductClick,
        backgroundColor: ResColors.brand,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Thêm sản phẩm',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 92),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Banner hướng dẫn
                Container(
                  width: double.infinity,
                  decoration: AppDrawables.bgCard,
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: ResColors.brandLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.inventory_2_outlined,
                          color: ResColors.brand,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Đang áp dụng $activeCount / ${products.length} sản phẩm',
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.bold,
                                color: ResColors.textDark,
                              ),
                            ),
                            const SizedBox(height: 3),
                            const Text(
                              'Các sản phẩm đang bật sẽ hiển thị trong danh sách kiểm tra setup sau khi dọn phòng xong.',
                              style: TextStyle(fontSize: 12.5, color: ResColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                if (products.isEmpty)
                  Container(
                    width: double.infinity,
                    decoration: AppDrawables.bgCard,
                    padding: const EdgeInsets.all(24),
                    child: const Center(
                      child: Text(
                        'Chưa có sản phẩm nào. Bấm "Thêm sản phẩm" để tạo mới.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: ResColors.textMuted, fontSize: 14),
                      ),
                    ),
                  )
                else
                  for (final entry in grouped.entries) ...[
                    _buildCategoryCard(entry.key, entry.value),
                    const SizedBox(height: 14),
                  ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryCard(String category, List<SetupProductModel> items) {
    return Container(
      width: double.infinity,
      decoration: AppDrawables.bgCard,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            color: const Color(0xFFF8FAFC),
            child: Row(
              children: [
                Text(
                  category,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: ResColors.textDark,
                  ),
                ),
                const Spacer(),
                Text(
                  '${items.length} mục',
                  style: const TextStyle(fontSize: 12.5, color: ResColors.textMuted),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: ResColors.border),
          for (int i = 0; i < items.length; i++) ...[
            _buildProductRow(items[i]),
            if (i < items.length - 1)
              const Divider(height: 1, indent: 14, endIndent: 14, color: Color(0xFFF1F5F9)),
          ],
        ],
      ),
    );
  }

  Widget _buildProductRow(SetupProductModel product) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Switch.adaptive(
            value: product.isActive,
            activeTrackColor: ResColors.brand,
            onChanged: (val) => onToggleActive(product, val),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: InkWell(
              onTap: () => onEditProduct(product),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: product.isActive ? ResColors.textDark : ResColors.textLight,
                        decoration: product.isActive ? null : TextDecoration.lineThrough,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Số lượng chuẩn: ${product.quantityLabel}',
                      style: const TextStyle(fontSize: 12.5, color: ResColors.textMuted),
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Sửa',
            icon: const Icon(Icons.edit_outlined, size: 19, color: ResColors.brand),
            onPressed: () => onEditProduct(product),
          ),
          IconButton(
            tooltip: 'Xóa',
            icon: const Icon(Icons.delete_outline_rounded, size: 19, color: Color(0xFFDC2626)),
            onPressed: () => onDeleteProduct(product),
          ),
        ],
      ),
    );
  }
}
