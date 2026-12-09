import 'package:flutter/material.dart';
import '../../api/model/room_model.dart';
import '../../api/model/setup_item_model.dart';
import '../../drawable/drawables.dart';
import '../values/colors.dart';

class ActivitySetupChecklistLayout extends StatelessWidget {
  final RoomModel room;
  final List<SetupProductModel> products;
  final Map<String, SetupItemCheckState> checks;
  final TextEditingController noteController;
  final bool isSubmitting;
  final VoidCallback onBackClick;
  final VoidCallback onManageProductsClick;
  final VoidCallback onMarkAllOkClick;
  final VoidCallback onClearAllClick;
  final void Function(SetupProductModel product) onToggleProductOk;
  final void Function(SetupProductModel product) onReportMissingClick;
  final VoidCallback onConfirmClick;

  const ActivitySetupChecklistLayout({
    super.key,
    required this.room,
    required this.products,
    required this.checks,
    required this.noteController,
    required this.isSubmitting,
    required this.onBackClick,
    required this.onManageProductsClick,
    required this.onMarkAllOkClick,
    required this.onClearAllClick,
    required this.onToggleProductOk,
    required this.onReportMissingClick,
    required this.onConfirmClick,
  });

  @override
  Widget build(BuildContext context) {
    final total = products.length;
    int okCount = 0;
    int missingCount = 0;

    for (final p in products) {
      final status = checks[p.id]?.status ?? SetupItemStatus.unchecked;
      if (status == SetupItemStatus.ok) {
        okCount++;
      } else if (status == SetupItemStatus.missing) {
        missingCount++;
      }
    }

    final reviewedCount = okCount + missingCount;
    final remainingCount = total - reviewedCount;
    final progress = total > 0 ? reviewedCount / total : 1.0;
    final allReviewed = remainingCount == 0;

    // Nhóm sản phẩm theo danh mục giữ nguyên thứ tự xuất hiện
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
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kiểm tra Setup • Phòng ${room.roomNumber}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16.5),
            ),
            const Text(
              'Xác nhận đồ đã bỏ vào phòng trước khi hoàn tất',
              style: TextStyle(fontSize: 11.5, color: Color(0xFFD1FAE5)),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Tùy chỉnh danh sách sản phẩm',
            icon: const Icon(Icons.tune_rounded, color: Colors.white),
            onPressed: onManageProductsClick,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Thẻ tổng quan tiến độ kiểm tra
                      _buildProgressCard(
                        total: total,
                        reviewedCount: reviewedCount,
                        okCount: okCount,
                        missingCount: missingCount,
                        remainingCount: remainingCount,
                        progress: progress,
                        allReviewed: allReviewed,
                      ),
                      const SizedBox(height: 16),

                      if (products.isEmpty)
                        _buildEmptyProductsCard()
                      else ...[
                        // Danh sách sản phẩm phân theo nhóm
                        for (final entry in grouped.entries) ...[
                          _buildCategorySection(entry.key, entry.value),
                          const SizedBox(height: 14),
                        ],
                      ],

                      // Ghi chú chung khi setup phòng
                      Container(
                        width: double.infinity,
                        decoration: AppDrawables.bgCard,
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.note_alt_outlined, size: 18, color: ResColors.brand),
                                SizedBox(width: 6),
                                Text(
                                  'Ghi chú setup phòng (không bắt buộc)',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: ResColors.textDark,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: noteController,
                              maxLines: 2,
                              textInputAction: TextInputAction.done,
                              decoration: const InputDecoration(
                                hintText: 'VD: Đã bổ sung thêm 1 gối theo yêu cầu khách...',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Thanh xác nhận cố định phía dưới
          _buildBottomBar(
            allReviewed: allReviewed,
            missingCount: missingCount,
            remainingCount: remainingCount,
          ),
        ],
      ),
    );
  }

  Widget _buildProgressCard({
    required int total,
    required int reviewedCount,
    required int okCount,
    required int missingCount,
    required int remainingCount,
    required double progress,
    required bool allReviewed,
  }) {
    final barColor = allReviewed
        ? (missingCount == 0 ? ResColors.success : const Color(0xFFD97706))
        : ResColors.brand;

    return Container(
      width: double.infinity,
      decoration: AppDrawables.bgCard,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: allReviewed
                      ? (missingCount == 0 ? ResColors.successLight : const Color(0xFFFEF3C7))
                      : ResColors.brandLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  allReviewed ? Icons.fact_check_rounded : Icons.checklist_rtl_rounded,
                  color: barColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      allReviewed
                          ? (missingCount == 0
                              ? 'Đã kiểm tra đủ tất cả sản phẩm!'
                              : 'Đã kiểm tra xong (có $missingCount món thiếu)')
                          : 'Đã kiểm tra $reviewedCount / $total sản phẩm',
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.bold,
                        color: ResColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Chạm vào từng mục để xác nhận đã bỏ vào phòng',
                      style: const TextStyle(fontSize: 12.5, color: ResColors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: const Color(0xFFE2E8F0),
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildMiniBadge('Đủ: $okCount', ResColors.success, ResColors.successLight),
              const SizedBox(width: 8),
              if (missingCount > 0) ...[
                _buildMiniBadge('Thiếu: $missingCount', const Color(0xFFB45309), const Color(0xFFFEF3C7)),
                const SizedBox(width: 8),
              ],
              _buildMiniBadge(
                'Còn lại: $remainingCount',
                ResColors.textMuted,
                const Color(0xFFF1F5F9),
              ),
              const Spacer(),
              if (okCount < total && total > 0)
                InkWell(
                  onTap: onMarkAllOkClick,
                  borderRadius: BorderRadius.circular(8),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: Text(
                      'Đủ tất cả',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: ResColors.brand,
                      ),
                    ),
                  ),
                )
              else if (reviewedCount > 0)
                InkWell(
                  onTap: onClearAllClick,
                  borderRadius: BorderRadius.circular(8),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: Text(
                      'Bỏ chọn',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: ResColors.textMuted,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniBadge(String label, Color textColor, Color bgColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: textColor,
        ),
      ),
    );
  }

  Widget _buildCategorySection(String category, List<SetupProductModel> items) {
    int doneInCat = 0;
    for (final item in items) {
      if ((checks[item.id]?.isReviewed ?? false)) {
        doneInCat++;
      }
    }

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
                Icon(_categoryIcon(category), size: 17, color: ResColors.brand),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    category,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: ResColors.textDark,
                    ),
                  ),
                ),
                Text(
                  '$doneInCat/${items.length}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: doneInCat == items.length ? ResColors.success : ResColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: ResColors.border),
          for (int i = 0; i < items.length; i++) ...[
            _buildProductTile(items[i]),
            if (i < items.length - 1)
              const Divider(height: 1, indent: 14, endIndent: 14, color: Color(0xFFF1F5F9)),
          ],
        ],
      ),
    );
  }

  Widget _buildProductTile(SetupProductModel product) {
    final check = checks[product.id] ?? SetupItemCheckState(productId: product.id);
    final isOk = check.status == SetupItemStatus.ok;
    final isMissing = check.status == SetupItemStatus.missing;

    Color rowBg = Colors.white;
    if (isOk) {
      rowBg = const Color(0xFFF0FDF4);
    } else if (isMissing) {
      rowBg = const Color(0xFFFFFBEB);
    }

    return Material(
      color: rowBg,
      child: InkWell(
        onTap: () => onToggleProductOk(product),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Biểu tượng trạng thái tick
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: isOk
                      ? ResColors.success
                      : (isMissing ? const Color(0xFFD97706) : Colors.white),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isOk
                        ? ResColors.success
                        : (isMissing ? const Color(0xFFD97706) : const Color(0xFFCBD5E1)),
                    width: 2,
                  ),
                ),
                child: isOk
                    ? const Icon(Icons.check_rounded, size: 18, color: Colors.white)
                    : (isMissing
                        ? const Icon(Icons.priority_high_rounded, size: 17, color: Colors.white)
                        : null),
              ),
              const SizedBox(width: 12),

              // Tên sản phẩm & số lượng chuẩn
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: isOk ? const Color(0xFF166534) : ResColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: isOk
                                ? const Color(0xFFDCFCE7)
                                : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'SL chuẩn: ${product.quantityLabel}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isOk ? const Color(0xFF15803D) : ResColors.textMuted,
                            ),
                          ),
                        ),
                        if (isOk) ...[
                          const SizedBox(width: 8),
                          const Text(
                            'Đã bỏ đủ',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: ResColors.success,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (isMissing) ...[
                      const SizedBox(height: 4),
                      Text(
                        check.note.isNotEmpty
                            ? 'Báo thiếu: ${check.note}'
                            : 'Đã báo thiếu / hết hàng',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFB45309),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // Nút báo thiếu nhỏ gọn
              InkWell(
                onTap: () => onReportMissingClick(product),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                  decoration: BoxDecoration(
                    color: isMissing ? const Color(0xFFFEF3C7) : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isMissing ? const Color(0xFFF59E0B) : const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: Text(
                    isMissing ? 'Sửa' : 'Thiếu',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: isMissing ? const Color(0xFFB45309) : ResColors.textMuted,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyProductsCard() {
    return Container(
      width: double.infinity,
      decoration: AppDrawables.bgCard,
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Icon(Icons.inventory_2_outlined, size: 42, color: ResColors.textLight),
          const SizedBox(height: 10),
          const Text(
            'Chưa có sản phẩm nào trong danh sách kiểm tra',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: ResColors.textDark,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Bạn có thể bấm nút tùy chỉnh ở góc trên phải để thêm sản phẩm setup phòng.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: ResColors.textMuted),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: onManageProductsClick,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Thêm sản phẩm kiểm tra'),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar({
    required bool allReviewed,
    required int missingCount,
    required int remainingCount,
  }) {
    final Color btnColor;
    final String btnLabel;
    if (!allReviewed) {
      btnColor = const Color(0xFF475569);
      btnLabel = 'Còn $remainingCount sản phẩm chưa kiểm tra';
    } else if (missingCount > 0) {
      btnColor = const Color(0xFFD97706);
      btnLabel = 'Xác nhận hoàn tất (thiếu $missingCount món)';
    } else {
      btnColor = ResColors.success;
      btnLabel = '✅  Xác nhận Setup OK & Hoàn tất phòng';
    }

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: ResColors.border)),
        boxShadow: [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 10,
            offset: Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: isSubmitting ? null : onConfirmClick,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: btnColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: isSubmitting
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(
                          btnLabel,
                          style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  IconData _categoryIcon(String category) {
    final lower = category.toLowerCase();
    if (lower.contains('khăn') || lower.contains('vải')) {
      return Icons.dry_cleaning_outlined;
    }
    if (lower.contains('tắm') || lower.contains('cá nhân')) {
      return Icons.bathtub_outlined;
    }
    if (lower.contains('uống') || lower.contains('minibar')) {
      return Icons.local_cafe_outlined;
    }
    return Icons.bed_outlined;
  }
}
