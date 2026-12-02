import 'package:flutter/material.dart';
import '../config/app_config.dart';
import '../state/app_controller.dart';
import '../theme/healthcare_theme.dart';
import '../widgets/healthcare_widgets.dart';
import '../widgets/update_dialog.dart';

class LoginScreen extends StatefulWidget {
  final AppController controller;

  const LoginScreen({super.key, required this.controller});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;
  bool _rememberDevice = true;
  bool _submitting = false;
  String? _errorText;

  @override
  void dispose() {
    _userCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _errorText = null;
    });
    try {
      await widget.controller.login(
        username: _userCtrl.text,
        password: _passCtrl.text,
        rememberDevice: _rememberDevice,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorText = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _manualCheckUpdate() async {
    final result = await widget.controller.checkForUpdates(silent: false);
    if (!mounted) return;
    if (result.hasUpdate) {
      await showAppUpdateDialog(
        context: context,
        updateService: widget.controller.updater,
        installed: result.installed,
        updateInfo: result.availableUpdate!,
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.errorMessage ??
                'Aplikasi sudah versi terbaru (${result.installed.displayVersion}).',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final update = widget.controller.updateCheck;
    return Scaffold(
      backgroundColor: HealthcareColors.background,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Soft curved hero backdrop
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(
                24,
                MediaQuery.of(context).padding.top + 32,
                24,
                56,
              ),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    HealthcareColors.primary,
                    HealthcareColors.primaryDark,
                  ],
                ),
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(36),
                ),
              ),
              child: Column(
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x2A000000),
                          blurRadius: 22,
                          offset: Offset(0, 10),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Image.asset(
                        'assets/images/app_icon.png',
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          GreetingHelper.currentIcon(),
                          size: 14,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${GreetingHelper.currentGreeting()} · POKJA IV',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'PKK Digital Kediren',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Administrasi kesehatan keluarga, posyandu & survei Desa Kediren',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.white.withValues(alpha: 0.86),
                    ),
                  ),
                ],
              ),
            ),

            // Floating soft login card overlapping header
            Transform.translate(
              offset: const Offset(0, -32),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (update?.hasUpdate == true) ...[
                        SafetyBanner(
                          title:
                              'Pembaruan v${update!.availableUpdate!.version} Tersedia',
                          subtitle:
                              'Ketuk untuk mengunduh dan memasang versi terbaru.',
                          tone: BannerTone.info,
                          onTap: () => showAppUpdateDialog(
                            context: context,
                            updateService: widget.controller.updater,
                            installed: update.installed,
                            updateInfo: update.availableUpdate!,
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      HealthcareCard(
                        padding: const EdgeInsets.all(22),
                        radius: 26,
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'Masuk ke Akun Anda',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: HealthcareColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Gunakan akun kader atau admin TP PKK Desa Kediren.',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: HealthcareColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 18),
                              TextFormField(
                                controller: _userCtrl,
                                textInputAction: TextInputAction.next,
                                decoration: const InputDecoration(
                                  labelText: 'Nama Pengguna (Username)',
                                  hintText: 'Masukkan username akun PKK',
                                  prefixIcon: Icon(Icons.person_outline_rounded),
                                ),
                                validator: (v) => (v == null || v.trim().isEmpty)
                                    ? 'Username wajib diisi'
                                    : null,
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _passCtrl,
                                obscureText: _obscure,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _submit(),
                                decoration: InputDecoration(
                                  labelText: 'Kata Sandi',
                                  hintText: 'Masukkan kata sandi',
                                  prefixIcon:
                                      const Icon(Icons.lock_outline_rounded),
                                  suffixIcon: IconButton(
                                    onPressed: () =>
                                        setState(() => _obscure = !_obscure),
                                    icon: Icon(
                                      _obscure
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                    ),
                                  ),
                                ),
                                validator: (v) => (v == null || v.isEmpty)
                                    ? 'Kata sandi wajib diisi'
                                    : null,
                              ),
                              const SizedBox(height: 8),
                              CheckboxListTile(
                                value: _rememberDevice,
                                onChanged: (v) =>
                                    setState(() => _rememberDevice = v ?? true),
                                contentPadding: EdgeInsets.zero,
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                                dense: true,
                                activeColor: HealthcareColors.primary,
                                title: const Text(
                                  'Simpan sesi aman di perangkat ini',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: HealthcareColors.textSecondary,
                                  ),
                                ),
                              ),
                              if (_errorText != null) ...[
                                const SizedBox(height: 8),
                                SafetyBanner(
                                  title: 'Gagal Masuk',
                                  subtitle: _errorText!,
                                  tone: BannerTone.alert,
                                ),
                              ],
                              const SizedBox(height: 14),
                              FilledButton(
                                onPressed: _submitting ? null : _submit,
                                child: _submitting
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.3,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text('Masuk Sekarang'),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Center(
                        child: TextButton.icon(
                          onPressed: widget.controller.checkingUpdate
                              ? null
                              : _manualCheckUpdate,
                          icon: const Icon(
                            Icons.system_update_alt_rounded,
                            size: 17,
                          ),
                          label: Text(
                            widget.controller.checkingUpdate
                                ? 'Memeriksa pembaruan...'
                                : 'Cek Pembaruan Aplikasi',
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Developer: ${AppConfig.developerName} · ${AppConfig.developerOrg}\n'
                        '${update?.installed.displayVersion ?? 'PKK Digital Android'}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: HealthcareColors.textMuted,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
