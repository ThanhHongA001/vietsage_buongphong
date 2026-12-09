import 'package:flutter_test/flutter_test.dart';
import 'package:vietsage_buongphong/app_updater.dart';

void main() {
  group('AppUpdater Version Comparison Tests', () {
    test('detects newer major, minor, and patch versions', () {
      expect(
        AppUpdater.isNewerVersion(
          remoteTag: 'v1.0.9',
          currentVersion: '1.0.8',
          currentBuildNumber: 9,
        ),
        isTrue,
      );
      expect(
        AppUpdater.isNewerVersion(
          remoteTag: 'v1.1.0',
          currentVersion: '1.0.9',
          currentBuildNumber: 10,
        ),
        isTrue,
      );
      expect(
        AppUpdater.isNewerVersion(
          remoteTag: '2.0.0',
          currentVersion: '1.9.9',
          currentBuildNumber: 99,
        ),
        isTrue,
      );
    });

    test('returns false for equal or older versions', () {
      expect(
        AppUpdater.isNewerVersion(
          remoteTag: 'v1.0.8',
          currentVersion: '1.0.8',
          currentBuildNumber: 9,
        ),
        isFalse,
      );
      expect(
        AppUpdater.isNewerVersion(
          remoteTag: 'v1.0.7',
          currentVersion: '1.0.8',
          currentBuildNumber: 9,
        ),
        isFalse,
      );
    });

    test('detects higher build number when semantic version matches', () {
      expect(
        AppUpdater.isNewerVersion(
          remoteTag: 'v1.0.8',
          remoteBuildNumber: 10,
          currentVersion: '1.0.8',
          currentBuildNumber: 9,
        ),
        isTrue,
      );
      expect(
        AppUpdater.isNewerVersion(
          remoteTag: 'v1.0.8+10',
          currentVersion: '1.0.8',
          currentBuildNumber: 9,
        ),
        isTrue,
      );
    });

    test('parses GitHub release JSON with APK asset correctly', () {
      final releaseJson = {
        'tag_name': 'v1.0.9',
        'name': 'VietSage Buồng phòng v1.0.9 (Build 10)',
        'body': 'Bổ sung tính năng tự cập nhật và kiểm tra setup phòng.',
        'draft': false,
        'html_url': 'https://github.com/ThanhHongA001/vietsage_buongphong/releases/tag/v1.0.9',
        'assets': [
          {
            'name': 'notes.txt',
            'browser_download_url': 'https://example.com/notes.txt',
            'size': 100,
          },
          {
            'name': 'VietSageBuongPhong-v1.0.9.apk',
            'browser_download_url':
                'https://github.com/ThanhHongA001/vietsage_buongphong/releases/download/v1.0.9/VietSageBuongPhong-v1.0.9.apk',
            'size': 67108864,
          },
        ],
      };

      const current = AppVersionInfo(versionName: '1.0.8', buildNumber: 9);
      final info = AppUpdater.parseGitHubReleaseJson(releaseJson, current);

      expect(info, isNotNull);
      expect(info!.latestVersion, equals('1.0.9'));
      expect(info.latestBuildNumber, equals(10));
      expect(info.apkFileName, equals('VietSageBuongPhong-v1.0.9.apk'));
      expect(info.apkDownloadUrl, endsWith('VietSageBuongPhong-v1.0.9.apk'));
      expect(info.formattedSize, equals('64.0 MB'));
    });

    test('ignores draft releases and same/older releases', () {
      const current = AppVersionInfo(versionName: '1.0.9', buildNumber: 10);

      final draftJson = {
        'tag_name': 'v1.1.0',
        'draft': true,
        'assets': [],
      };
      expect(AppUpdater.parseGitHubReleaseJson(draftJson, current), isNull);

      final sameJson = {
        'tag_name': 'v1.0.9',
        'name': 'v1.0.9 (Build 10)',
        'draft': false,
        'assets': [],
      };
      expect(AppUpdater.parseGitHubReleaseJson(sameJson, current), isNull);
    });
  });
}
