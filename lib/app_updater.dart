import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'res/values/colors.dart';

class AppVersionInfo {
  final String versionName;
  final int buildNumber;

  const AppVersionInfo({
    required this.versionName,
    required this.buildNumber,
  });

  String get displayLabel => 'v$versionName (Build $buildNumber)';
}

class AppUpdateInfo {
  final String latestVersion;
  final int? latestBuildNumber;
  final String currentVersion;
  final int currentBuildNumber;
  final String releaseTitle;
  final String releaseNotes;
  final String apkDownloadUrl;
  final String apkFileName;
  final int apkSizeBytes;
  final String releasePageUrl;

  const AppUpdateInfo({
    required this.latestVersion,
    this.latestBuildNumber,
    required this.currentVersion,
    required this.currentBuildNumber,
    required this.releaseTitle,
    required this.releaseNotes,
    required this.apkDownloadUrl,
    required this.apkFileName,
    required this.apkSizeBytes,
    required this.releasePageUrl,
  });

  String get formattedSize {
    if (apkSizeBytes <= 0) return '';
    final mb = apkSizeBytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }
}

class AppUpdater {
  AppUpdater._();

  static const String githubOwner = 'ThanhHongA001';
  static const String githubRepo = 'vietsage_buongphong';
  static const String latestReleaseApiUrl =
      'https://api.github.com/repos/$githubOwner/$githubRepo/releases/latest';
  static const String releasesPageUrl =
      'https://github.com/$githubOwner/$githubRepo/releases/latest';

  /// Fallback version (used on non-Android platforms or tests).
  /// Keep in sync with pubspec.yaml; Android reads real PackageInfo natively.
  static const String fallbackVersionName = '1.0.8';
  static const int fallbackBuildNumber = 9;

  static const MethodChannel _channel =
      MethodChannel('com.vietsage.buongphong/app_updater');

  static bool _hasCheckedThisSession = false;
  static bool _isDialogShowing = false;

  /// Đọc phiên bản hiện tại của ứng dụng (đọc trực tiếp từ Android PackageManager).
  static Future<AppVersionInfo> getCurrentVersion() async {
    if (!kIsWeb && Platform.isAndroid) {
      try {
        final raw = await _channel.invokeMapMethod<String, dynamic>('getAppVersion');
        if (raw != null) {
          final vName = (raw['versionName'] ?? fallbackVersionName).toString().trim();
          final vCodeRaw = raw['versionCode'];
          final vCode = vCodeRaw is int
              ? vCodeRaw
              : int.tryParse(vCodeRaw?.toString() ?? '') ?? fallbackBuildNumber;
          if (vName.isNotEmpty) {
            return AppVersionInfo(versionName: vName, buildNumber: vCode);
          }
        }
      } catch (e) {
        debugPrint('[AppUpdater] getAppVersion fallback: $e');
      }
    }
    return const AppVersionInfo(
      versionName: fallbackVersionName,
      buildNumber: fallbackBuildNumber,
    );
  }

  /// Chuẩn hóa chuỗi phiên bản (bỏ tiền tố v/V và tách build number nếu có).
  static (List<int>, int?) parseVersionParts(String rawVersion) {
    var cleaned = rawVersion.trim();
    if (cleaned.startsWith('v') || cleaned.startsWith('V')) {
      cleaned = cleaned.substring(1);
    }

    int? buildNum;
    if (cleaned.contains('+')) {
      final plusSplit = cleaned.split('+');
      cleaned = plusSplit[0].trim();
      buildNum = int.tryParse(plusSplit.sublist(1).join('+').replaceAll(RegExp(r'[^0-9]'), ''));
    }

    // Bỏ hậu tố pre-release nếu có (VD: 1.0.9-beta)
    if (cleaned.contains('-')) {
      cleaned = cleaned.split('-')[0].trim();
    }

    final parts = cleaned
        .split('.')
        .map((seg) => int.tryParse(seg.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
        .toList();

    while (parts.length < 3) {
      parts.add(0);
    }
    return (parts.take(3).toList(), buildNum);
  }

  /// Trích xuất số build từ release body/title (VD: "Build 10" hoặc "build: 10").
  static int? extractBuildNumber(String tagName, String title, String body) {
    final (_, tagBuild) = parseVersionParts(tagName);
    if (tagBuild != null) return tagBuild;

    final combined = '$title\n$body';
    final match = RegExp(r'(?:build[\s:#-]*|\+)(\d+)', caseSensitive: false).firstMatch(combined);
    if (match != null) {
      return int.tryParse(match.group(1)!);
    }
    return null;
  }

  /// So sánh phiên bản từ GitHub với phiên bản đang cài trên máy.
  static bool isNewerVersion({
    required String remoteTag,
    int? remoteBuildNumber,
    required String currentVersion,
    required int currentBuildNumber,
  }) {
    final (remoteParts, parsedRemoteBuild) = parseVersionParts(remoteTag);
    final (currentParts, parsedCurrentBuild) = parseVersionParts(currentVersion);

    for (int i = 0; i < 3; i++) {
      if (remoteParts[i] > currentParts[i]) return true;
      if (remoteParts[i] < currentParts[i]) return false;
    }

    final effectiveRemoteBuild = remoteBuildNumber ?? parsedRemoteBuild;
    final effectiveCurrentBuild = parsedCurrentBuild ?? currentBuildNumber;
    if (effectiveRemoteBuild != null && effectiveRemoteBuild > effectiveCurrentBuild) {
      return true;
    }
    return false;
  }

  /// Phân tích JSON phản hồi từ GitHub Releases API.
  static AppUpdateInfo? parseGitHubReleaseJson(
    Map<String, dynamic> json,
    AppVersionInfo current,
  ) {
    if (json['draft'] == true) return null;

    final tagName = (json['tag_name'] ?? '').toString().trim();
    if (tagName.isEmpty) return null;

    final title = (json['name'] ?? tagName).toString().trim();
    final body = (json['body'] ?? '').toString().trim();
    final htmlUrl = (json['html_url'] ?? releasesPageUrl).toString().trim();

    final remoteBuild = extractBuildNumber(tagName, title, body);
    final hasUpdate = isNewerVersion(
      remoteTag: tagName,
      remoteBuildNumber: remoteBuild,
      currentVersion: current.versionName,
      currentBuildNumber: current.buildNumber,
    );
    if (!hasUpdate) return null;

    String apkUrl = '';
    String apkName = 'VietSageBuongPhong_$tagName.apk';
    int apkSize = 0;

    final assets = json['assets'];
    if (assets is List) {
      for (final asset in assets) {
        if (asset is Map) {
          final name = (asset['name'] ?? '').toString();
          final downloadUrl = (asset['browser_download_url'] ?? '').toString();
          if (name.toLowerCase().endsWith('.apk') && downloadUrl.isNotEmpty) {
            apkUrl = downloadUrl;
            apkName = name;
            apkSize = asset['size'] is int
                ? asset['size'] as int
                : int.tryParse(asset['size']?.toString() ?? '') ?? 0;
            break;
          }
        }
      }
    }

    final cleanVersion = tagName.replaceFirst(RegExp(r'^[vV]'), '').split('+').first;

    return AppUpdateInfo(
      latestVersion: cleanVersion,
      latestBuildNumber: remoteBuild,
      currentVersion: current.versionName,
      currentBuildNumber: current.buildNumber,
      releaseTitle: title.isNotEmpty ? title : 'Phiên bản v$cleanVersion',
      releaseNotes: body,
      apkDownloadUrl: apkUrl,
      apkFileName: apkName,
      apkSizeBytes: apkSize,
      releasePageUrl: htmlUrl,
    );
  }

  /// Gọi GitHub API kiểm tra xem có phiên bản mới hay không.
  static Future<AppUpdateInfo?> checkForUpdate() async {
    final current = await getCurrentVersion();
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 10);

    try {
      final req = await client.getUrl(Uri.parse(latestReleaseApiUrl));
      req.headers.set('Accept', 'application/vnd.github+json');
      req.headers.set('User-Agent', 'VietSageBuongPhong-Updater');

      final resp = await req.close().timeout(const Duration(seconds: 12));
      if (resp.statusCode != 200) {
        debugPrint('[AppUpdater] GitHub release check status: ${resp.statusCode}');
        return null;
      }

      final bodyStr = await resp.transform(utf8.decoder).join();
      final decoded = jsonDecode(bodyStr);
      if (decoded is Map<String, dynamic>) {
        return parseGitHubReleaseJson(decoded, current);
      }
      return null;
    } catch (e) {
      debugPrint('[AppUpdater] checkForUpdate error: $e');
      return null;
    } finally {
      client.close();
    }
  }

  /// Kiểm tra cập nhật và hiển thị hộp thoại hỏi người dùng nếu có phiên bản mới.
  /// [manual] = true khi người dùng tự bấm "Kiểm tra cập nhật" trong Hồ sơ.
  static Future<void> checkAndPrompt(
    BuildContext context, {
    bool manual = false,
  }) async {
    if (_isDialogShowing) return;
    if (!manual && _hasCheckedThisSession) return;
    _hasCheckedThisSession = true;

    if (manual) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đang kiểm tra phiên bản mới từ GitHub...'),
          duration: Duration(seconds: 2),
        ),
      );
    }

    final updateInfo = await checkForUpdate();
    if (!context.mounted) return;

    if (updateInfo == null) {
      if (manual) {
        final current = await getCurrentVersion();
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Bạn đang sử dụng phiên bản mới nhất (${current.displayLabel}).'),
            backgroundColor: ResColors.success,
          ),
        );
      }
      return;
    }

    _showUpdateAvailableDialog(context, updateInfo);
  }

  static void _showUpdateAvailableDialog(
    BuildContext context,
    AppUpdateInfo info,
  ) {
    if (_isDialogShowing) return;
    _isDialogShowing = true;

    final notesText = info.releaseNotes.isNotEmpty
        ? info.releaseNotes
        : 'Bản cập nhật mới cải thiện hiệu năng và bổ sung tính năng cho ứng dụng VietSage Buồng phòng.';

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: ResColors.brandLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.system_update_rounded,
                color: ResColors.brand,
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Có phiên bản mới v${info.latestVersion}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: ResColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hiện tại: v${info.currentVersion}  →  Mới nhất: v${info.latestVersion}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: ResColors.brand,
                      ),
                    ),
                    if (info.formattedSize.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        'Dung lượng tệp cài đặt: ${info.formattedSize}',
                        style: const TextStyle(fontSize: 12.5, color: ResColors.textMuted),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Nội dung cập nhật:',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.bold,
                  color: ResColors.textDark,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                notesText,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: ResColors.text,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
            },
            child: const Text('Để sau'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: ResColors.success,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.of(ctx).pop();
              _startUpdateFlow(context, info);
            },
            icon: const Icon(Icons.download_rounded, size: 18),
            label: const Text('OK • Cập nhật ngay'),
          ),
        ],
      ),
    ).whenComplete(() {
      _isDialogShowing = false;
    });
  }

  static Future<void> _startUpdateFlow(
    BuildContext context,
    AppUpdateInfo info,
  ) async {
    // Trên Android có link APK trực tiếp -> tải ngay trong app và gọi trình cài đặt
    if (!kIsWeb && Platform.isAndroid && info.apkDownloadUrl.isNotEmpty) {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _ApkDownloadDialog(info: info),
      );
      return;
    }

    // Fallback (iOS hoặc bản release chưa có file APK): mở trang Release trên trình duyệt
    final uri = Uri.tryParse(info.releasePageUrl);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  static Future<String> getUpdateCacheDir() async {
    final path = await _channel.invokeMethod<String>('getUpdateCacheDir');
    if (path == null || path.isEmpty) {
      throw Exception('Không tạo được thư mục lưu bản cập nhật');
    }
    return path;
  }

  static Future<bool> canRequestPackageInstalls() async {
    if (kIsWeb || !Platform.isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('canRequestPackageInstalls') ?? false;
    } catch (_) {
      return true;
    }
  }

  static Future<void> openUnknownSourcesSettings() async {
    if (kIsWeb || !Platform.isAndroid) return;
    await _channel.invokeMethod<void>('openUnknownSourcesSettings');
  }

  static Future<void> installApk(String filePath) async {
    if (kIsWeb || !Platform.isAndroid) return;
    await _channel.invokeMethod<void>('installApk', {'filePath': filePath});
  }
}

class _ApkDownloadDialog extends StatefulWidget {
  final AppUpdateInfo info;

  const _ApkDownloadDialog({required this.info});

  @override
  State<_ApkDownloadDialog> createState() => _ApkDownloadDialogState();
}

class _ApkDownloadDialogState extends State<_ApkDownloadDialog> {
  double _progress = 0;
  int _receivedBytes = 0;
  int _totalBytes = 0;
  bool _isDownloading = true;
  bool _isDownloaded = false;
  bool _needsInstallPermission = false;
  String? _downloadedFilePath;
  String? _errorMessage;
  bool _cancelled = false;
  HttpClient? _httpClient;

  @override
  void initState() {
    super.initState();
    _totalBytes = widget.info.apkSizeBytes;
    _downloadAndInstall();
  }

  @override
  void dispose() {
    _cancelled = true;
    _httpClient?.close(force: true);
    super.dispose();
  }

  Future<void> _downloadAndInstall() async {
    setState(() {
      _isDownloading = true;
      _isDownloaded = false;
      _needsInstallPermission = false;
      _errorMessage = null;
      _progress = 0;
      _receivedBytes = 0;
    });

    File? partFile;
    try {
      final cacheDirPath = await AppUpdater.getUpdateCacheDir();
      final cacheDir = Directory(cacheDirPath);
      if (cacheDir.existsSync()) {
        // Dọn các tệp APK cũ trước khi tải bản mới
        for (final entity in cacheDir.listSync()) {
          if (entity is File) {
            try {
              entity.deleteSync();
            } catch (_) {}
          }
        }
      }

      final safeFileName = widget.info.apkFileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final finalPath = '$cacheDirPath/$safeFileName';
      partFile = File('$finalPath.part');

      _httpClient = HttpClient()..connectionTimeout = const Duration(seconds: 20);
      final req = await _httpClient!.getUrl(Uri.parse(widget.info.apkDownloadUrl));
      req.headers.set('User-Agent', 'VietSageBuongPhong-Updater');
      final resp = await req.close();

      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        throw Exception('Máy chủ GitHub trả về mã lỗi ${resp.statusCode}');
      }

      final contentLength = resp.contentLength > 0 ? resp.contentLength : widget.info.apkSizeBytes;
      final sink = partFile.openWrite();
      int received = 0;

      await for (final chunk in resp) {
        if (_cancelled) {
          await sink.close();
          if (partFile.existsSync()) partFile.deleteSync();
          return;
        }
        sink.add(chunk);
        received += chunk.length;
        if (mounted) {
          setState(() {
            _receivedBytes = received;
            _totalBytes = contentLength > 0 ? contentLength : received;
            _progress = _totalBytes > 0 ? (received / _totalBytes).clamp(0.0, 1.0) : 0;
          });
        }
      }

      await sink.flush();
      await sink.close();

      final targetFile = File(finalPath);
      if (targetFile.existsSync()) {
        targetFile.deleteSync();
      }
      await partFile.rename(finalPath);

      if (!mounted || _cancelled) return;

      setState(() {
        _isDownloading = false;
        _isDownloaded = true;
        _downloadedFilePath = finalPath;
        _progress = 1.0;
      });

      await _triggerInstall();
    } catch (e) {
      if (partFile != null && partFile.existsSync()) {
        try {
          partFile.deleteSync();
        } catch (_) {}
      }
      if (!mounted || _cancelled) return;
      setState(() {
        _isDownloading = false;
        _errorMessage = 'Tải bản cập nhật thất bại: $e';
      });
    } finally {
      _httpClient?.close();
      _httpClient = null;
    }
  }

  Future<void> _triggerInstall() async {
    final path = _downloadedFilePath;
    if (path == null || path.isEmpty) return;

    final canInstall = await AppUpdater.canRequestPackageInstalls();
    if (!mounted) return;

    if (!canInstall) {
      setState(() => _needsInstallPermission = true);
      return;
    }

    setState(() => _needsInstallPermission = false);
    try {
      await AppUpdater.installApk(path);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Không mở được trình cài đặt: $e';
      });
    }
  }

  String _formatMb(int bytes) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final percent = (_progress * 100).round();

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        _isDownloading
            ? 'Đang tải v${widget.info.latestVersion}...'
            : (_errorMessage != null
                ? 'Lỗi cập nhật'
                : (_needsInstallPermission
                    ? 'Cấp quyền cài đặt'
                    : 'Sẵn sàng cài đặt v${widget.info.latestVersion}')),
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_isDownloading) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: _totalBytes > 0 ? _progress : null,
                minHeight: 10,
                backgroundColor: const Color(0xFFE2E8F0),
                valueColor: const AlwaysStoppedAnimation<Color>(ResColors.brand),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _totalBytes > 0
                      ? '${_formatMb(_receivedBytes)} / ${_formatMb(_totalBytes)}'
                      : _formatMb(_receivedBytes),
                  style: const TextStyle(fontSize: 13, color: ResColors.textMuted),
                ),
                Text(
                  '$percent%',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: ResColors.brand,
                  ),
                ),
              ],
            ),
          ] else if (_errorMessage != null) ...[
            Text(
              _errorMessage!,
              style: const TextStyle(fontSize: 13.5, color: Color(0xFF991B1B), height: 1.4),
            ),
          ] else if (_needsInstallPermission) ...[
            const Text(
              'Bản cập nhật đã tải xong!\n\nVui lòng bật quyền "Cho phép từ nguồn này" cho VietSage Buồng phòng trong phần Cài đặt, sau đó quay lại và bấm "Cài đặt ngay".',
              style: TextStyle(fontSize: 13.5, height: 1.45, color: ResColors.textDark),
            ),
          ] else if (_isDownloaded) ...[
            const Text(
              'Đã tải xong tệp cập nhật. Nếu hộp thoại cài đặt của Android chưa tự hiện lên, hãy bấm "Cài đặt ngay" bên dưới.',
              style: TextStyle(fontSize: 13.5, height: 1.45, color: ResColors.textDark),
            ),
          ],
        ],
      ),
      actions: [
        if (_isDownloading)
          TextButton(
            onPressed: () {
              _cancelled = true;
              _httpClient?.close(force: true);
              Navigator.of(context).pop();
            },
            child: const Text('Hủy tải'),
          )
        else ...[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Đóng'),
          ),
          if (_errorMessage != null)
            ElevatedButton(
              onPressed: _downloadAndInstall,
              child: const Text('Thử lại'),
            )
          else if (_needsInstallPermission) ...[
            OutlinedButton(
              onPressed: () async {
                await AppUpdater.openUnknownSourcesSettings();
              },
              child: const Text('Mở Cài đặt'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: ResColors.success),
              onPressed: _triggerInstall,
              child: const Text('Cài đặt ngay'),
            ),
          ] else if (_isDownloaded)
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: ResColors.success),
              onPressed: _triggerInstall,
              child: const Text('Cài đặt ngay'),
            ),
        ],
      ],
    );
  }
}
