import 'package:package_info_plus/package_info_plus.dart';

/// Supplies the app version shown in Settings.
///
/// The real metadata comes from the platform package (pubspec version + build
/// number). Tests inject a fake so they never depend on the platform channel.
abstract interface class AppInfoRepository {
  Future<String?> appVersion();
}

class PackageInfoAppInfoRepository implements AppInfoRepository {
  const PackageInfoAppInfoRepository();

  @override
  Future<String?> appVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (info.version.isEmpty) return null;
      return info.buildNumber.isEmpty
          ? info.version
          : '${info.version} (${info.buildNumber})';
    } catch (_) {
      // The platform channel is unavailable in some test/desktop shells; the
      // row shows a localized "unavailable" value instead of inventing one.
      return null;
    }
  }
}
