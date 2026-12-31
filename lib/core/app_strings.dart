import 'package:openvpn_flutter/openvpn_flutter.dart';

class AppStrings {
  final bool isAr;
  const AppStrings(this.isAr);

  String get appName => isAr ? 'آمن VPN' : 'Ameen VPN';
  String get appTagline => isAr ? 'عميل OpenVPN بسيط وآمن' : 'Simple & Secure OpenVPN';
  String get encryptedBadge => isAr ? 'تشفير محلي' : 'Encrypted';

  // Nav
  String get navHome => isAr ? 'الاتصال' : 'Connect';
  String get navServers => isAr ? 'السيرفرات' : 'Servers';
  String get navLogs => isAr ? 'السجل' : 'Logs';
  String get navSettings => isAr ? 'الإعدادات' : 'Settings';

  // Home
  String get tapToConnect => isAr ? 'اضغط للاتصال' : 'Tap to connect';
  String get tapToDisconnect => isAr ? 'اضغط لقطع الاتصال' : 'Tap to disconnect';
  String get tapToCancel => isAr ? 'اضغط للإلغاء' : 'Tap to cancel';
  String get protected => isAr ? 'متصل ومحمّي' : 'Connected & Protected';
  String get unprotected => isAr ? 'غير متصل' : 'Not Connected';
  String get download => isAr ? 'التنزيل' : 'Download';
  String get upload => isAr ? 'الرفع' : 'Upload';
  String get duration => isAr ? 'المدة' : 'Duration';
  String get activeServer => isAr ? 'السيرفر المحدد' : 'Selected Server';
  String get noServerTitle => isAr ? 'لا يوجد سيرفر مضاف بعد' : 'No server added yet';
  String get noServerSubtitle => isAr
      ? 'استورد ملف .ovpn أو الصق الإعدادات للبدء'
      : 'Import an .ovpn file or paste a config to start';
  String get importFile => isAr ? 'استيراد ملف' : 'Import File';
  String get pasteConfig => isAr ? 'لصق إعدادات' : 'Paste Config';
  String get switchServer => isAr ? 'تغيير' : 'Switch';
  String get autoDisconnect => isAr ? 'فصل تلقائي' : 'Auto Timer';
  String get splitTunnel => isAr ? 'تقسيم الأنفاق' : 'Split Tunnel';
  String get killSwitch => isAr ? 'مفتاح الإيقاف' : 'Kill Switch';
  String get timerOff => isAr ? 'معطّل' : 'Off';
  String get remaining => isAr ? 'متبقٍّ' : 'Left';
  String get minutesShort => isAr ? 'د' : 'm';
  String get hoursShort => isAr ? 'س' : 'h';

  // Stages
  String stageLabel(VPNStage stage) {
    return switch (stage) {
      VPNStage.prepare => isAr ? 'جارٍ طلب صلاحية VPN...' : 'Requesting VPN permission...',
      VPNStage.vpn_generate_config => isAr ? 'جارٍ تجهيز الإعدادات...' : 'Preparing config...',
      VPNStage.resolve => isAr ? 'جارٍ البحث عن السيرفر...' : 'Resolving server host...',
      VPNStage.tcp_connect || VPNStage.udp_connect => isAr ? 'جارٍ فتح الاتصال...' : 'Connecting to server...',
      VPNStage.wait_connection => isAr ? 'بانتظار رد السيرفر...' : 'Waiting for server...',
      VPNStage.authenticating || VPNStage.authentication => isAr ? 'جارٍ التحقق من الهوية...' : 'Authenticating...',
      VPNStage.get_config => isAr ? 'جارٍ جلب إعدادات النفق...' : 'Fetching tunnel config...',
      VPNStage.assign_ip => isAr ? 'جارٍ تعيين عنوان IP...' : 'Assigning IP address...',
      VPNStage.add_routes => isAr ? 'جارٍ توجيه المسارات...' : 'Applying routes...',
      VPNStage.connecting => isAr ? 'جارٍ الاتصال...' : 'Connecting...',
      VPNStage.connected => isAr ? 'متصل ومحمّي' : 'Connected & Protected',
      VPNStage.reconnect => isAr ? 'انقطع الاتصال، جارٍ إعادة المحاولة...' : 'Reconnecting...',
      VPNStage.no_network => isAr ? 'لا يوجد اتصال بالإنترنت، بانتظار الشبكة...' : 'Waiting for network...',
      VPNStage.paused => isAr ? 'متوقف مؤقتاً (الشاشة مغلقة)' : 'Paused (screen off)',
      VPNStage.auth_pending => isAr ? 'بانتظار مصادقة إضافية...' : 'Authentication pending...',
      VPNStage.disconnecting || VPNStage.exiting => isAr ? 'جارٍ قطع الاتصال...' : 'Disconnecting...',
      VPNStage.disconnected => isAr ? 'غير متصل' : 'Not Connected',
      VPNStage.denied => isAr ? 'تم رفض صلاحية VPN' : 'VPN permission denied',
      VPNStage.auth_failed => isAr ? 'فشل التحقق من بيانات الدخول' : 'Authentication failed',
      VPNStage.error => isAr ? 'تعذّر الاتصال، راجع السجل للتفاصيل' : 'Connection error — check logs',
      VPNStage.unknown => isAr ? 'حالة غير معروفة' : 'Unknown status',
    };
  }

  // Servers
  String get serversTitle => isAr ? 'ملفات السيرفرات' : 'Server Profiles';
  String get addServer => isAr ? 'إضافة سيرفر' : 'Add Server';
  String get editServer => isAr ? 'تعديل السيرفر' : 'Edit Server';
  String get serverName => isAr ? 'اسم السيرفر' : 'Profile Name';
  String get serverNameHint => isAr ? 'مثال: ألمانيا - سريع' : 'e.g. Germany Fast';
  String get ovpnConfig => isAr ? 'محتوى ملف .ovpn' : '.ovpn Configuration';
  String get ovpnConfigHint => isAr ? 'الصق محتوى ملف OpenVPN هنا...' : 'Paste OpenVPN config content here...';
  String get username => isAr ? 'اسم المستخدم (اختياري)' : 'Username (optional)';
  String get password => isAr ? 'كلمة المرور (اختياري)' : 'Password (optional)';
  String get keyPassphrase => isAr ? 'كلمة سر المفتاح الخاص (إن وجدت)' : 'Private Key Passphrase (optional)';
  String get authRequiredNote => isAr
      ? 'هذا الملف يطلب اسم مستخدم وكلمة مرور (auth-user-pass).'
      : 'This config requires username and password (auth-user-pass).';
  String get encryptedKeyNote => isAr
      ? 'المفتاح الخاص داخل الملف مشفّر — أدخل كلمة سره.'
      : 'The private key looks encrypted — enter its passphrase.';
  String get credsEncryptedNote => isAr
      ? 'تُحفظ الإعدادات وكلمات المرور محلياً بتشفير AES-GCM عبر Android Keystore.'
      : 'Configs and credentials are stored locally with AES-GCM via Android Keystore.';
  String get save => isAr ? 'حفظ' : 'Save';
  String get cancel => isAr ? 'إلغاء' : 'Cancel';
  String get delete => isAr ? 'حذف' : 'Delete';
  String get edit => isAr ? 'تعديل' : 'Edit';
  String get deleteConfirmTitle => isAr ? 'حذف السيرفر؟' : 'Delete profile?';
  String deleteConfirmBody(String name) => isAr
      ? 'سيتم حذف "$name" وبياناته المشفّرة نهائياً من الجهاز.'
      : '"$name" and its encrypted credentials will be removed from this device.';
  String get active => isAr ? 'نشط' : 'Active';
  String get connect => isAr ? 'اتصال' : 'Connect';
  String get authBadge => isAr ? 'دخول بكلمة مرور' : 'Auth';
  String get certBadge => isAr ? 'شهادة مدمجة' : 'Cert';
  String get fileImportError => isAr ? 'تعذّر قراءة الملف كملف نصي UTF-8' : 'Could not read file as UTF-8 text';
  String get configSaved => isAr ? 'تم حفظ السيرفر بأمان' : 'Profile saved securely';
  String get configDeleted => isAr ? 'تم حذف السيرفر' : 'Profile deleted';
  String get pickAnotherFile => isAr ? 'اختيار ملف .ovpn' : 'Choose .ovpn file';
  String get serverDetails => isAr ? 'تفاصيل الإعداد' : 'Config Summary';
  String get cannotSwitchNotice => isAr
      ? 'اختر سيرفراً للاتصال به فوراً أو لإعداده كافتراضي.'
      : 'Tap a server to set it active or connect immediately.';
  String get validationEmpty => isAr ? 'المحتوى فارغ' : 'Configuration is empty';
  String get validationNoRemote => isAr
      ? 'لم يتم العثور على سطر remote صالح في الإعدادات'
      : 'No valid remote server line found in config';
  String get validationNoCertOrAuth => isAr
      ? 'الملف لا يحتوي على شهادة عميل أو auth-user-pass'
      : 'Config has neither client certificate nor auth-user-pass';

  // Logs
  String get logsTitle => isAr ? 'سجل الاتصال المباشر' : 'Live Engine Logs';
  String get logsEmpty => isAr ? 'لا توجد سجلات بعد. ابدأ اتصالاً لعرض التفاصيل.' : 'No logs yet. Start a connection to inspect events.';
  String get searchLogs => isAr ? 'بحث في السجل...' : 'Search logs...';
  String get copyLogs => isAr ? 'نسخ السجل' : 'Copy logs';
  String get clearLogs => isAr ? 'مسح السجل' : 'Clear logs';
  String get logsCopied => isAr ? 'تم نسخ السجل' : 'Logs copied';
  String get filterAll => isAr ? 'الكل' : 'All';
  String get filterInfo => isAr ? 'معلومات' : 'Info';
  String get filterWarning => isAr ? 'تحذير' : 'Warn';
  String get filterError => isAr ? 'أخطاء' : 'Error';

  // Settings
  String get settingsTitle => isAr ? 'الإعدادات' : 'Settings';
  String get sectionAppearance => isAr ? 'المظهر واللغة' : 'Appearance & Language';
  String get themeTitle => isAr ? 'السمة' : 'Theme';
  String get themeSystem => isAr ? 'تلقائي' : 'System';
  String get themeDark => isAr ? 'داكن' : 'Dark';
  String get themeLight => isAr ? 'فاتح' : 'Light';
  String get languageTitle => isAr ? 'اللغة' : 'Language';
  String get sectionSecurity => isAr ? 'الأمان والنفق' : 'Security & Tunnel';
  String get splitTunnelTitle => isAr ? 'تقسيم الأنفاق (التطبيقات)' : 'Split Tunneling';
  String get killSwitchTitle => isAr ? 'Always-on و Kill Switch' : 'Always-on & Kill Switch';
  String get killSwitchSubtitle => isAr
      ? 'افتح إعدادات VPN في النظام لتفعيل "الاتصال الدائم" و"حظر الاتصالات بدون VPN"'
      : 'Open Android VPN settings to enable Always-on VPN & Block connections without VPN';
  String get defaultTimerTitle => isAr ? 'مؤقت الفصل التلقائي' : 'Auto-Disconnect Timer';
  String get defaultTimerSubtitle => isAr
      ? 'يفصل النفق تلقائياً حتى لو كان التطبيق مغلقاً'
      : 'Automatically disconnects even if the app is closed';
  String get disconnectOnCloseTitle => isAr ? 'الفصل عند إغلاق التطبيق' : 'Disconnect on app close';
  String get disconnectOnCloseSubtitle => isAr
      ? 'إيقاف VPN تلقائياً عند إزالة التطبيق من القائمة الأخيرة'
      : 'Stop the tunnel when swiped away from recents';
  String get trafficNotifTitle => isAr ? 'عرض السرعة في الإشعار' : 'Live traffic in notification';
  String get trafficNotifSubtitle => isAr
      ? 'عطّله إذا كنت تفضّل إشعاراً ثابتاً بدون تحديث مستمر'
      : 'Turn off for a static notification without live updates';
  String get sectionAbout => isAr ? 'عن التطبيق والخصوصية' : 'About & Privacy';
  String get engineInfoTitle => isAr ? 'المحرك المستخدم' : 'VPN Engine';
  String get engineInfoValue => 'OpenVPN 2.7 • OpenSSL 3.5 • 16 KB ready';
  String get logsSettingsSubtitle => isAr
      ? 'عرض سجل أحداث محرك OpenVPN والأخطاء والبحث فيها'
      : 'Inspect, search, and copy live OpenVPN engine logs';
  String get langSystem => isAr ? 'الجهاز' : 'Device';
  String get privacyTitle => isAr ? 'سياسة الخصوصية المحلية' : 'Local-First Privacy';
  String get privacyValue => isAr
      ? 'يعمل التطبيق بدون إعلانات أو تتبّع. ملفات .ovpn الخاصة بك وكلمات المرور تُحفظ مشفّرة على جهازك فقط.'
      : 'Zero ads or telemetry. Your private .ovpn configs and credentials stay encrypted on your device only.';
  String get noteClientOnly => isAr
      ? 'يمكنك الاتصال بخوادم VPN Gate العامة المجانية تلقائياً، أو استيراد ملف .ovpn من سيرفرك الخاص أو مزوّدك الموثوق للأمان الأقصى.'
      : 'Connect to free public VPN Gate servers automatically, or import your own .ovpn profile for maximum privacy.';

  // VPN Gate
  String get tabFreeServers => isAr ? 'سيرفرات مجانية' : 'Free Servers';
  String get tabMyProfiles => isAr ? 'ملفاتي (.ovpn)' : 'My Files';
  String get searchServers => isAr ? 'ابحث باسم الدولة أو IP...' : 'Search country or IP...';
  String get sortSpeed => isAr ? 'الأسرع' : 'Fastest';
  String get sortPing => isAr ? 'الأقل بنج' : 'Low Ping';
  String get sortScore => isAr ? 'الأفضل' : 'Top Score';
  String get loadingServers => isAr ? 'جارٍ تحميل الخوادم من VPN Gate...' : 'Fetching servers from VPN Gate...';
  String get serversLoadError => isAr
      ? 'تعذّر جلب قائمة السيرفرات من vpngate.net'
      : 'Could not load servers from vpngate.net';
  String get retry => isAr ? 'إعادة المحاولة' : 'Retry';
  String get refresh => isAr ? 'تحديث القائمة' : 'Refresh';
  String get allCountries => isAr ? 'كل الدول' : 'All';
  String get publicServersNote => isAr
      ? 'سيرفرات VPN Gate عامة يديرها متطوعون (مناسبة للتصفح العام والتجربة، وتجنّب تمرير بيانات بنكية أو حساسة).'
      : 'Public volunteer servers by VPN Gate (great for testing & general browsing; avoid sensitive/banking data).';
  String get noMatchingServers => isAr ? 'لا توجد سيرفرات مطابقة للبحث' : 'No matching servers found';
  String get saveToMyFiles => isAr ? 'حفظ في ملفاتي' : 'Save to My Files';
  String get savedToMyFiles => isAr ? 'تم حفظ السيرفر في ملفاتي المشفّرة' : 'Saved to your encrypted files';
  String get sessionsLabel => isAr ? 'مستخدم' : 'users';
  String get freeBadge => isAr ? 'مجاني • VPN Gate' : 'Free • VPN Gate';
  String get autoPickFastest => isAr ? 'اختيار أسرع سيرفر تلقائياً' : 'Auto-pick fastest server';
  String get noServersAvailable => isAr ? 'لم يتم تحميل سيرفرات بعد' : 'No servers loaded yet';
  String serverCountLabel(int count) => isAr ? '$count سيرفر متاح' : '$count servers online';
  String get fetchingAutoStatus => isAr ? 'جارٍ جلب أسرع الخوادم تلقائياً...' : 'Loading fastest servers...';
  String get tapRefreshServers => isAr ? 'تحديث السيرفرات' : 'Refresh servers';

  // Split tunneling
  String get splitAll => isAr ? 'كل التطبيقات' : 'All apps';
  String get splitBypass => isAr ? 'استثناء المختارة' : 'Bypass selected';
  String get splitAllow => isAr ? 'المختارة فقط' : 'Only selected';
  String get splitAllDesc => isAr ? 'يمر اتصال جميع التطبيقات عبر VPN' : 'All apps use the VPN tunnel';
  String get splitBypassDesc => isAr
      ? 'التطبيقات المحددة تتصل مباشرة بدون VPN'
      : 'Selected apps connect directly outside VPN';
  String get splitAllowDesc => isAr
      ? 'التطبيقات المحددة فقط تمر عبر VPN'
      : 'Only selected apps route through VPN';
  String get searchApps => isAr ? 'بحث عن تطبيق...' : 'Search apps...';
  String get clearSelection => isAr ? 'إلغاء التحديد' : 'Clear';
  String get splitReconnectHint => isAr
      ? 'تُطبّق التغييرات عند الاتصال التالي أو إعادة الاتصال.'
      : 'Changes take effect on the next connection.';
  String splitSummary(String mode, int count) {
    if (mode == 'all') return splitAll;
    if (mode == 'bypass') {
      return isAr ? 'استثناء $count تطبيق' : 'Bypassing $count apps';
    }
    return isAr ? '$count تطبيق عبر VPN فقط' : '$count apps allowed only';
  }
  String get noAppsFound => isAr ? 'لم يتم العثور على تطبيقات مطابقة' : 'No matching apps found';
  String get loadingApps => isAr ? 'جارٍ تحميل التطبيقات...' : 'Loading apps...';
  String get openVpnSettingsFailed => isAr
      ? 'تعذّر فتح إعدادات VPN على هذا الجهاز'
      : 'Could not open system VPN settings on this device';
  String get timerDialogTitle => isAr ? 'اختر مدة الفصل التلقائي' : 'Select Auto-Disconnect Timer';
  String get customMinutes => isAr ? 'مدة مخصصة (بالدقائق)' : 'Custom (minutes)';
  String get apply => isAr ? 'تطبيق' : 'Apply';

  String formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  String formatSpeed(int bytesPerSec) => '${formatBytes(bytesPerSec)}/s';

  String formatTimerMinutes(int minutes) {
    if (minutes <= 0) return timerOff;
    if (minutes % 60 == 0) {
      final h = minutes ~/ 60;
      return '$h$hoursShort';
    }
    return '$minutes$minutesShort';
  }
}
