import 'package:flutter/services.dart';
import '../models/app_settings.dart';

class DeviceAppsService {
  static const _channel = MethodChannel('com.ameen.vpn/device_apps');
  List<InstalledApp>? _cache;

  Future<List<InstalledApp>> getInstalledApps({bool forceRefresh = false}) async {
    if (!forceRefresh && _cache != null) return _cache!;
    final raw = await _channel.invokeMethod<List<Object?>>(
      'getInstalledApps',
      {'includeIcons': true},
    );
    final result = <InstalledApp>[];
    for (final entry in raw ?? const []) {
      if (entry is Map) {
        final pkg = entry['packageName'] as String?;
        if (pkg == null || pkg.isEmpty) continue;
        result.add(InstalledApp(
          packageName: pkg,
          label: (entry['label'] as String?) ?? pkg,
          icon: entry['icon'] as Uint8List?,
        ));
      }
    }
    _cache = result;
    return result;
  }
}
