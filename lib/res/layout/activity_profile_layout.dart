import 'package:flutter/material.dart';
import '../../drawable/drawables.dart';
import '../values/colors.dart';

class ActivityProfileLayout extends StatelessWidget {
  final String staffName;
  final String staffRole;
  final String email;
  final String hotelName;
  final String? hotelId;
  final VoidCallback onBackClick;
  final VoidCallback? onEditNameClick;
  final VoidCallback? onSelectRoleClick;
  final VoidCallback? onManageSetupProductsClick;
  final int activeSetupProductCount;
  final VoidCallback? onCheckUpdateClick;
  final String appVersionLabel;
  final VoidCallback onLogoutClick;

  const ActivityProfileLayout({
    super.key,
    required this.staffName,
    required this.staffRole,
    required this.email,
    required this.hotelName,
    this.hotelId,
    required this.onBackClick,
    this.onEditNameClick,
    this.onSelectRoleClick,
    this.onManageSetupProductsClick,
    this.activeSetupProductCount = 0,
    this.onCheckUpdateClick,
    this.appVersionLabel = '',
    required this.onLogoutClick,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ResColors.background,
      appBar: AppBar(
        backgroundColor: ResColors.brand,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: onBackClick,
        ),
        title: const Text(
          'Hồ Sơ Cá Nhân',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
        child: Column(
          children: [
            // Avatar & Name Header
            Center(
              child: Column(
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: ResColors.brand, width: 2.5),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(12),
                    child: ClipOval(
                      child: AppDrawables.appLogo(size: 60),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    staffName.isNotEmpty ? staffName : 'Nhân viên buồng phòng',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: ResColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: ResColors.brandLight,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      staffRole.isNotEmpty ? staffRole : 'Nhân viên buồng phòng',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: ResColors.brand,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Section 1: Information Details Card (Đẩy Khách sạn lên đầu, rồi Email, Họ tên, Chức danh tĩnh không cho sửa)
            Container(
              decoration: AppDrawables.bgCard,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Khách sạn (Đẩy lên đầu)
                  _buildStackedStaticRow(
                    label: 'Khách sạn',
                    value: hotelName.isNotEmpty ? hotelName : 'VietSage Hotel',
                  ),
                  const Divider(height: 24, color: Color(0xFFF1F5F9)),

                  // 2. Email tài khoản
                  _buildStackedStaticRow(
                    label: 'Email tài khoản',
                    value: email.isNotEmpty ? email : 'Chưa thiết lập',
                  ),
                  const Divider(height: 24, color: Color(0xFFF1F5F9)),

                  // 3. Họ và tên (Tĩnh, không cho sửa theo yêu cầu)
                  _buildStackedStaticRow(
                    label: 'Họ và tên',
                    value: staffName.isNotEmpty ? staffName : 'Nhân viên buồng phòng',
                  ),
                  const Divider(height: 24, color: Color(0xFFF1F5F9)),

                  // 4. Bộ phận / Chức danh (Tĩnh, không cho sửa theo yêu cầu)
                  _buildStackedStaticRow(
                    label: 'Bộ phận / Chức danh',
                    value: staffRole.isNotEmpty ? staffRole : 'Nhân viên buồng phòng',
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Section 1.5: Quản lý danh sách sản phẩm kiểm tra setup phòng
            if (onManageSetupProductsClick != null) ...[
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onManageSetupProductsClick,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    decoration: AppDrawables.bgCard,
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: ResColors.brandLight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.checklist_rtl_rounded,
                            color: ResColors.brand,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Danh sách sản phẩm kiểm tra setup',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: ResColors.textDark,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Đang áp dụng $activeSetupProductCount sản phẩm khi hoàn tất phòng',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: ResColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: ResColors.textMuted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ] else
              const SizedBox(height: 10),

            // Section 1.6: Kiểm tra cập nhật ứng dụng từ GitHub
            if (onCheckUpdateClick != null) ...[
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onCheckUpdateClick,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    decoration: AppDrawables.bgCard,
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: ResColors.infoLight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.system_update_rounded,
                            color: ResColors.info,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Kiểm tra cập nhật ứng dụng',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: ResColors.textDark,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                appVersionLabel.isNotEmpty
                                    ? 'Phiên bản hiện tại: $appVersionLabel'
                                    : 'Tự động tải phiên bản mới nhất từ GitHub',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: ResColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: ResColors.textMuted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Section 2: Logout Button Card
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: onLogoutClick,
                icon: const Icon(AppDrawables.icLogout, color: Color(0xFFDC2626), size: 20),
                label: const Text(
                  'ĐĂNG XUẤT TÀI KHOẢN',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFDC2626),
                    letterSpacing: 0.5,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFEE2E2),
                  elevation: 0,
                  side: const BorderSide(color: Color(0xFFFECACA), width: 1),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),

            const SizedBox(height: 32),

            // Footer: Tách thành 2 dòng và căn lề giữa ở cuối màn hình
            const Center(
              child: Column(
                children: [
                  Text(
                    'VietSage Housekeeping',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: ResColors.textMuted,
                      letterSpacing: 0.3,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Ứng dụng buồng phòng',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: ResColors.textLight,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Row thông tin tĩnh: Label ở trên, Value ở dưới
  Widget _buildStackedStaticRow({
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 13.5, color: ResColors.textMuted),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: ResColors.textDark,
            ),
          ),
        ],
      ),
    );
  }
}
