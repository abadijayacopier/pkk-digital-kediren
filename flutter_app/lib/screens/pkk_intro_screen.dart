import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../config/app_config.dart';

/// Animasi pembuka bertema PKK Nasional untuk PKK Digital Desa Kediren:
/// - Latar biru kebangsaan PKK dengan 10 berkas cahaya berputar (10 Program Pokok PKK)
/// - Partikel emas padi & kapas lembut melayang
/// - Logo perisai PKK Digital masuk dengan elastis + kilau cahaya emas (shimmer)
/// - 10 indikator bintang Program Pokok PKK menyala berurutan
/// - Tombol "Lewati" lembut di pojok kanan atas
class PkkIntroScreen extends StatefulWidget {
  final VoidCallback onFinished;

  const PkkIntroScreen({super.key, required this.onFinished});

  @override
  State<PkkIntroScreen> createState() => _PkkIntroScreenState();
}

class _PkkIntroScreenState extends State<PkkIntroScreen>
    with TickerProviderStateMixin {
  late final AnimationController _mainCtrl;
  late final AnimationController _ambientCtrl;
  bool _completed = false;

  late final Animation<double> _logoScale;
  late final Animation<double> _logoFade;
  late final Animation<double> _shimmerProgress;
  late final Animation<double> _eyebrowFade;
  late final Animation<Offset> _titleSlide;
  late final Animation<double> _titleFade;
  late final Animation<double> _subtitleFade;
  late final Animation<double> _taglineFade;
  late final Animation<double> _dotsProgress;

  static const _mottoHighlights = [
    'Penghayatan Pancasila',
    'Gotong Royong',
    'Kesehatan Keluarga',
    'Kelestarian Lingkungan',
    'Perencanaan Sehat',
  ];

  @override
  void initState() {
    super.initState();

    _mainCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3500),
    );

    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();

    _logoScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.45, end: 1.07)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 65,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.07, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 35,
      ),
    ]).animate(
      CurvedAnimation(parent: _mainCtrl, curve: const Interval(0.05, 0.42)),
    );

    _logoFade = CurvedAnimation(
      parent: _mainCtrl,
      curve: const Interval(0.04, 0.28, curve: Curves.easeOut),
    );

    _shimmerProgress = CurvedAnimation(
      parent: _mainCtrl,
      curve: const Interval(0.32, 0.66, curve: Curves.easeInOutCubic),
    );

    _eyebrowFade = CurvedAnimation(
      parent: _mainCtrl,
      curve: const Interval(0.24, 0.46, curve: Curves.easeOut),
    );

    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.35),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _mainCtrl,
        curve: const Interval(0.30, 0.54, curve: Curves.easeOutCubic),
      ),
    );

    _titleFade = CurvedAnimation(
      parent: _mainCtrl,
      curve: const Interval(0.30, 0.52, curve: Curves.easeOut),
    );

    _subtitleFade = CurvedAnimation(
      parent: _mainCtrl,
      curve: const Interval(0.42, 0.64, curve: Curves.easeOut),
    );

    _taglineFade = CurvedAnimation(
      parent: _mainCtrl,
      curve: const Interval(0.54, 0.76, curve: Curves.easeOut),
    );

    _dotsProgress = CurvedAnimation(
      parent: _mainCtrl,
      curve: const Interval(0.46, 0.92, curve: Curves.easeOutCubic),
    );

    _mainCtrl.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _finish();
      }
    });

    _mainCtrl.forward();
  }

  void _finish() {
    if (_completed) return;
    _completed = true;
    widget.onFinished();
  }

  @override
  void dispose() {
    _mainCtrl.dispose();
    _ambientCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Gradien Biru Kebangsaan PKK Nasional
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF0A2E6E),
                  Color(0xFF10499E),
                  Color(0xFF135D98),
                  Color(0xFF145E52),
                ],
                stops: [0.0, 0.42, 0.74, 1.0],
              ),
            ),
          ),

          // 2. CustomPainter: 10 Berkas Sinar Pokok PKK + Lingkaran Padi Emas + Partikel
          AnimatedBuilder(
            animation: Listenable.merge([_ambientCtrl, _mainCtrl]),
            builder: (_, _) => CustomPaint(
              painter: _PkkNationalBackdropPainter(
                ambientPhase: _ambientCtrl.value,
                revealProgress: _mainCtrl.value,
              ),
            ),
          ),

          // 3. Pita aksen tipis Merah-Putih di sisi paling atas
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Column(
              children: [
                Container(height: 3, color: const Color(0xFFD92B2B)),
                Container(
                  height: 2,
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              ],
            ),
          ),

          // 4. Tombol "Lewati" lembut di pojok kanan atas
          Positioned(
            top: topPad + 12,
            right: 16,
            child: TextButton(
              onPressed: _finish,
              style: TextButton.styleFrom(
                foregroundColor: Colors.white.withValues(alpha: 0.9),
                backgroundColor: Colors.white.withValues(alpha: 0.14),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                shape: const StadiumBorder(),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Lewati',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  SizedBox(width: 2),
                  Icon(Icons.chevron_right_rounded, size: 16),
                ],
              ),
            ),
          ),

          // 5. Konten Utama Tengah
          SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(26, 24, 26, bottomPad + 20),
              child: Column(
                children: [
                  const Spacer(flex: 2),

                  // Emblem Perisai PKK dengan Cincin Emas & Efek Shimmer
                  AnimatedBuilder(
                    animation: Listenable.merge([_mainCtrl, _ambientCtrl]),
                    builder: (_, child) {
                      final pulse =
                          1.0 + math.sin(_ambientCtrl.value * math.pi * 6) * 0.03;
                      return FadeTransition(
                        opacity: _logoFade,
                        child: ScaleTransition(
                          scale: _logoScale,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              // Cincin aura emas berdenyut
                              Transform.scale(
                                scale: pulse,
                                child: Container(
                                  width: 158,
                                  height: 158,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: const Color(0xFFFFD86B)
                                          .withValues(alpha: 0.38),
                                      width: 1.8,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFFFFD54F)
                                            .withValues(alpha: 0.24),
                                        blurRadius: 36,
                                        spreadRadius: 4,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              // Cincin luar putus-putus emas berputar pelan
                              Transform.rotate(
                                angle: _ambientCtrl.value * math.pi * 2,
                                child: CustomPaint(
                                  size: const Size(182, 182),
                                  painter: _GoldenWreathRingPainter(),
                                ),
                              ),
                              // Bingkai logo perisai PKK Digital + Shimmer sweep
                              Container(
                                width: 124,
                                height: 124,
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(34),
                                  border: Border.all(
                                    color: const Color(0xFFFFE082),
                                    width: 2.5,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x40051638),
                                      blurRadius: 28,
                                      offset: Offset(0, 14),
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(27),
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      child!,
                                      // Kilau emas melintas perisai
                                      if (_shimmerProgress.value > 0 &&
                                          _shimmerProgress.value < 1)
                                        Transform.translate(
                                          offset: Offset(
                                            (_shimmerProgress.value * 260) - 130,
                                            0,
                                          ),
                                          child: Transform.rotate(
                                            angle: 0.45,
                                            child: Container(
                                              width: 44,
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  colors: [
                                                    Colors.white
                                                        .withValues(alpha: 0.0),
                                                    const Color(0xFFFFF3C4)
                                                        .withValues(alpha: 0.65),
                                                    Colors.white
                                                        .withValues(alpha: 0.0),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                    child: Image.asset(
                      'assets/images/app_icon.png',
                      fit: BoxFit.cover,
                    ),
                  ),

                  const SizedBox(height: 28),

                  // Eyebrow Kebangsaan PKK Nasional
                  FadeTransition(
                    opacity: _eyebrowFade,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: const Color(0xFFFFD86B).withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0xFFE53935), Colors.white],
                                stops: [0.5, 0.5],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'TIM PENGGERAK PKK NASIONAL · POKJA IV',
                            style: TextStyle(
                              color: Color(0xFFFFECB3),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Judul Utama
                  SlideTransition(
                    position: _titleSlide,
                    child: FadeTransition(
                      opacity: _titleFade,
                      child: const Text(
                        'PKK DIGITAL KEDIREN',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 27,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.6,
                          height: 1.15,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Subjudul Wilayah
                  FadeTransition(
                    opacity: _subtitleFade,
                    child: Text(
                      'Desa Kediren · Kecamatan Lembeyan · Kabupaten Magetan',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.88),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Kartu Semboyan 10 Program Pokok PKK
                  FadeTransition(
                    opacity: _taglineFade,
                    child: AnimatedBuilder(
                      animation: _dotsProgress,
                      builder: (_, _) {
                        final litDots = (_dotsProgress.value * 10).ceil();
                        final mottoIdx = ((_dotsProgress.value *
                                    _mottoHighlights.length)
                                .floor())
                            .clamp(0, _mottoHighlights.length - 1);
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.11),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Column(
                            children: [
                              const Text(
                                '10 PROGRAM POKOK PKK',
                                style: TextStyle(
                                  color: Color(0xFFFFE082),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              const SizedBox(height: 8),
                              // 10 titik emas menyala berurutan
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(10, (i) {
                                  final active = i < litDots;
                                  return AnimatedContainer(
                                    duration: const Duration(milliseconds: 220),
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 3.5,
                                    ),
                                    width: active ? 10 : 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: active
                                          ? const Color(0xFFFFD54F)
                                          : Colors.white.withValues(alpha: 0.25),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                  );
                                }),
                              ),
                              const SizedBox(height: 10),
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 260),
                                child: Text(
                                  _mottoHighlights[mottoIdx],
                                  key: ValueKey(mottoIdx),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Keluarga Sehat · Lingkungan Lestari · Administrasi Modern',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.78),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),

                  const Spacer(flex: 2),

                  // Progress bar emas halus menuju masuk aplikasi
                  AnimatedBuilder(
                    animation: _mainCtrl,
                    builder: (_, _) => Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: SizedBox(
                            width: 170,
                            child: LinearProgressIndicator(
                              value: _mainCtrl.value,
                              minHeight: 4,
                              backgroundColor:
                                  Colors.white.withValues(alpha: 0.2),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                Color(0xFFFFD54F),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Developer: ${AppConfig.developerName} · ${AppConfig.developerOrg}',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.72),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Melukis 10 berkas sinar kebangsaan PKK + gelombang lingkaran + partikel emas lembut.
class _PkkNationalBackdropPainter extends CustomPainter {
  final double ambientPhase;
  final double revealProgress;

  _PkkNationalBackdropPainter({
    required this.ambientPhase,
    required this.revealProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.34);
    final maxRadius = size.longestSide * 0.75;

    // 10 berkas cahaya berputar lembut melambangkan 10 Program Pokok PKK
    final rayPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFFE082).withValues(alpha: 0.16 * revealProgress),
          Colors.white.withValues(alpha: 0.04 * revealProgress),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: maxRadius));

    final baseAngle = ambientPhase * math.pi * 2;
    const rayCount = 10;
    const sweep = math.pi / 18;
    for (var i = 0; i < rayCount; i++) {
      final angle = baseAngle + (i * 2 * math.pi / rayCount);
      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..arcTo(
          Rect.fromCircle(center: center, radius: maxRadius),
          angle - sweep / 2,
          sweep,
          false,
        )
        ..close();
      canvas.drawPath(path, rayPaint);
    }

    // Lingkaran gelombang konsentris meluas lembut
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    for (var i = 0; i < 3; i++) {
      final t = (ambientPhase * 3 + i / 3) % 1.0;
      final radius = 84 + t * 190;
      ringPaint.color =
          Colors.white.withValues(alpha: (1.0 - t) * 0.16 * revealProgress);
      canvas.drawCircle(center, radius, ringPaint);
    }

    // Partikel bintang emas melayang lembut
    final dotPaint = Paint();
    for (var i = 0; i < 18; i++) {
      final seed = i * 1.6180339;
      final x = ((seed * 137.5) % 100) / 100 * size.width;
      final yBase = ((seed * 251.3) % 100) / 100 * size.height;
      final y = (yBase - ambientPhase * size.height * 0.35) % size.height;
      final r = 1.4 + (i % 3) * 0.9;
      final alpha = (0.2 + 0.35 * math.sin((ambientPhase * 6 + i) * math.pi).abs()) *
          revealProgress;
      dotPaint.color = const Color(0xFFFFE082).withValues(alpha: alpha);
      canvas.drawCircle(Offset(x, y), r, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _PkkNationalBackdropPainter oldDelegate) {
    return oldDelegate.ambientPhase != ambientPhase ||
        oldDelegate.revealProgress != revealProgress;
  }
}

/// Cincin kelopak padi emas minimalis mengelilingi perisai logo.
class _GoldenWreathRingPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 6;
    final paint = Paint()
      ..color = const Color(0xFFFFD86B).withValues(alpha: 0.65)
      ..style = PaintingStyle.fill;

    const count = 20;
    for (var i = 0; i < count; i++) {
      final angle = (i * 2 * math.pi) / count;
      final x = center.dx + math.cos(angle) * radius;
      final y = center.dy + math.sin(angle) * radius;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle + math.pi / 2);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 4.5, height: 9),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
