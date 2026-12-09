import 'package:flutter/material.dart';
import '../api/api_client.dart';
import '../api/api_manager.dart';
import '../app_updater.dart';
import '../res/layout/activity_profile_layout.dart';
import '../session_store.dart';
import '../setup_checklist_store.dart';
import 'login_activity.dart';
import 'setup_product_manager_activity.dart';

class ProfileActivity extends StatefulWidget {
  const ProfileActivity({super.key});

  @override
  State<ProfileActivity> createState() => _ProfileActivityState();
}

class _ProfileActivityState extends State<ProfileActivity> {
  late final SessionStore _session;
  late final SetupChecklistStore _setupStore;
  late final ApiClient _api;
  int _activeSetupProductCount = 0;
  String _appVersionLabel = '';

  @override
  void initState() {
    super.initState();
    _session = SessionStore.instance;
    _setupStore = SetupChecklistStore.instance;
    _api = ApiManager.getInstance(_session).client;

    _loadSetupProductCount();
    _loadAppVersion();
    _fetchProfile();
  }

  Future<void> _loadAppVersion() async {
    final version = await AppUpdater.getCurrentVersion();
    if (!mounted) return;
    setState(() {
      _appVersionLabel = version.displayLabel;
    });
  }

  Future<void> _loadSetupProductCount() async {
    await _setupStore.init();
    if (!mounted) return;
    setState(() {
      _activeSetupProductCount = _setupStore.getActiveProducts(_session.hotelId).length;
    });
  }

  Future<void> _openSetupProductManager() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SetupProductManagerActivity()),
    );
    if (!mounted) return;
    _loadSetupProductCount();
  }

  void _fetchProfile() {
    _api.fetchUserProfile((name, role, hotelId, hotelName, error) {
      if (error == null && mounted) {
        if (name.isNotEmpty && name != 'null') _session.setStaffName(name);
        if (role.isNotEmpty && role != 'null') _session.setStaffRole(role);
        if (hotelName.isNotEmpty) _session.setHotel(_session.hotelId, hotelName);
        setState(() {});
      }
    });
  }

  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Đăng xuất'),
        content: const Text('Bạn có chắc chắn muốn đăng xuất khỏi ứng dụng?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
            onPressed: () async {
              Navigator.of(ctx).pop();
              await _session.logout();
              if (mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginActivity()),
                  (route) => false,
                );
              }
            },
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ActivityProfileLayout(
      staffName: _session.staffName,
      staffRole: _session.staffRole,
      email: _session.email,
      hotelName: _session.hotelName,
      activeSetupProductCount: _activeSetupProductCount,
      onManageSetupProductsClick: _openSetupProductManager,
      appVersionLabel: _appVersionLabel,
      onCheckUpdateClick: () => AppUpdater.checkAndPrompt(context, manual: true),
      onBackClick: () => Navigator.of(context).pop(),
      onLogoutClick: _confirmLogout,
    );
  }
}
