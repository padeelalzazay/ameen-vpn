import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;

import 'core/app_strings.dart';
import 'core/app_theme.dart';
import 'services/vpn_controller.dart';
import 'ui/main_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AmeenVpnApp());
}

class AmeenVpnApp extends StatefulWidget {
  const AmeenVpnApp({super.key});

  @override
  State<AmeenVpnApp> createState() => _AmeenVpnAppState();
}

class _AmeenVpnAppState extends State<AmeenVpnApp> with WidgetsBindingObserver {
  final VpnController _controller = VpnController();
  late Locale _systemLocale;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _systemLocale = WidgetsBinding.instance.platformDispatcher.locale;
    _controller.init();
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    final next = (locales != null && locales.isNotEmpty)
        ? locales.first
        : WidgetsBinding.instance.platformDispatcher.locale;
    if (next != _systemLocale) {
      setState(() => _systemLocale = next);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final settings = _controller.settings;
        final isAr = settings.resolveIsArabic(_systemLocale);
        final strings = AppStrings(isAr);

        return MaterialApp(
          title: 'Ameen VPN',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: settings.themeMode,
          locale: settings.resolveLocale(_systemLocale),
          supportedLocales: const [
            Locale('ar'),
            Locale('en'),
          ],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          home: _controller.isLoading
              ? const Scaffold(
                  body: Center(
                    child: CircularProgressIndicator(color: AppTheme.emerald),
                  ),
                )
              : MainShell(controller: _controller, strings: strings),
        );
      },
    );
  }
}
