import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'state/app_controller.dart';
import 'theme/healthcare_theme.dart';
import 'widgets/update_dialog.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);
  runApp(const PkkDigitalApp());
}

class PkkDigitalApp extends StatefulWidget {
  const PkkDigitalApp({super.key});

  @override
  State<PkkDigitalApp> createState() => _PkkDigitalAppState();
}

class _PkkDigitalAppState extends State<PkkDigitalApp> {
  final AppController _controller = AppController();
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  bool _updateDialogShown = false;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await _controller.initialize();
    _checkUpdateOnStartup();
  }

  /// Otomatis cek pembaruan APK saat aplikasi dibuka (non-blocking bila offline)
  /// dan tampilkan dialog update + progress download bila ada versi lebih baru.
  Future<void> _checkUpdateOnStartup() async {
    final result = await _controller.checkForUpdates(silent: true);
    if (!mounted || !result.hasUpdate || _updateDialogShown) return;
    _updateDialogShown = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final navContext = _navigatorKey.currentContext;
      if (navContext == null) return;
      showAppUpdateDialog(
        context: navContext,
        updateService: _controller.updater,
        installed: result.installed,
        updateInfo: result.availableUpdate!,
        onInstallStarted: () {
          _controller.addLog(
            title: 'Auto-Update APK',
            detail: 'Memasang versi v${result.availableUpdate!.version}',
            category: 'Update',
          );
        },
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'PKK Digital – Desa Kediren',
      debugShowCheckedModeBanner: false,
      theme: HealthcareTheme.build(),
      home: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          if (_controller.initializing) {
            return const _SplashScreen();
          }
          if (_controller.isAuthenticated) {
            return HomeShell(controller: _controller);
          }
          return LoginScreen(controller: _controller);
        },
      ),
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HealthcareColors.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: HealthcareColors.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: HealthcareColors.border),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Image.asset('assets/images/app_icon.png'),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'PKK Digital',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: HealthcareColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Desa Kediren · Pokja IV',
              style: TextStyle(
                fontSize: 13,
                color: HealthcareColors.textSecondary,
              ),
            ),
            const SizedBox(height: 22),
            const SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(
                strokeWidth: 2.6,
                color: HealthcareColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
