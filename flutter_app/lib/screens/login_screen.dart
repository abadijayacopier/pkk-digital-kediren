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
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 82,
                      height: 82,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: HealthcareColors.surface,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: HealthcareColors.border),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x142B6E57),
                            blurRadius: 20,
                            offset: Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Image.asset(
                          'assets/images/app_icon.png',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: HealthcarePillBadge(
                      text: '${GreetingHelper.currentGreeting()} · POKJA IV',
                      icon: GreetingHelper.currentIcon(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'PKK Digital Kediren',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: HealthcareColors.textPrimary,
                      letterSpacing: -0.6,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Administrasi kesehatan keluarga, posyandu, lingkungan sehat, dan survei lapangan Desa Kediren dalam satu ruang kerja modern.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: HealthcareColors.textSecondary,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (update?.hasUpdate == true) ...[
                    SafetyBanner(
                      title: 'Pembaruan v${update!.availableUpdate!.version} Tersedia',
                      subtitle: 'Ketuk untuk mengunduh dan memasang versi terbaru.',
                      tone: BannerTone.info,
                      onTap: () => showAppUpdateDialog(
                        context: context,
                        updateService: widget.controller.updater,
                        installed: update.installed,
                        updateInfo: update.availableUpdate!,
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  HealthcareCard(
                    padding: const EdgeInsets.all(20),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Masuk Akun Kader / Admin',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: HealthcareColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 14),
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
                              prefixIcon: const Icon(Icons.lock_outline_rounded),
                              suffixIcon: IconButton(
                                onPressed: () => setState(() => _obscure = !_obscure),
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
                          const SizedBox(height: 10),
                          CheckboxListTile(
                            value: _rememberDevice,
                            onChanged: (v) =>
                                setState(() => _rememberDevice = v ?? true),
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            dense: true,
                            activeColor: HealthcareColors.primary,
                            title: const Text(
                              'Simpan sesi aman di perangkat ini',
                              style: TextStyle(
                                fontSize: 13,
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
                                : const Text('Masuk ke PKK Digital'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TextButton.icon(
                        onPressed: widget.controller.checkingUpdate
                            ? null
                            : _manualCheckUpdate,
                        icon: const Icon(Icons.system_update_alt_rounded, size: 17),
                        label: Text(
                          widget.controller.checkingUpdate
                              ? 'Memeriksa pembaruan...'
                              : 'Cek Pembaruan APK',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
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
      ),
    );
  }
}
