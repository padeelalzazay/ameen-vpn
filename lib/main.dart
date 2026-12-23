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

class _AmeenVpnAppState extends State<AmeenVpnApp> {
  final VpnController _controller = VpnController();

  @override
  void initState() {
    super.initState();
    _controller.init();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final settings = _controller.settings;
        final strings = AppStrings(settings.isArabic);

        return MaterialApp(
          title: 'Ameen VPN',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: settings.themeMode,
          locale: Locale(settings.languageCode),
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
