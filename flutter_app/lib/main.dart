import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'screens/pkk_intro_screen.dart';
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
  bool _introCompleted = false;
  bool _updateDialogShown = false;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await _controller.initialize();
    _maybeCheckUpdateAfterIntro();
  }

  void _handleIntroFinished() {
    if (!mounted) return;
    setState(() => _introCompleted = true);
    _maybeCheckUpdateAfterIntro();
  }

  /// Otomatis cek pembaruan APK setelah animasi pembuka selesai
  /// dan tampilkan dialog update + progress download bila ada versi lebih baru.
  Future<void> _maybeCheckUpdateAfterIntro() async {
    if (!_introCompleted || _controller.initializing || _updateDialogShown) {
      return;
    }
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
          final Widget activeScreen;
          if (!_introCompleted || _controller.initializing) {
            activeScreen = PkkIntroScreen(
              key: const ValueKey('pkk_intro'),
              onFinished: _handleIntroFinished,
            );
          } else if (_controller.isAuthenticated) {
            activeScreen = HomeShell(
              key: const ValueKey('home_shell'),
              controller: _controller,
            );
          } else {
            activeScreen = LoginScreen(
              key: const ValueKey('login_screen'),
              controller: _controller,
            );
          }

          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 520),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: child,
            ),
            child: activeScreen,
          );
        },
      ),
    );
  }
}
