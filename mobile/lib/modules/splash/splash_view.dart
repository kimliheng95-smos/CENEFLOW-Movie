import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/services/locale_service.dart';
import '../../core/theme/cineflow_theme.dart';
import '../../routes/app_routes.dart';
import '../../shared/widgets/cineflow_animated_logo.dart';
import '../auth/auth_controller.dart';

class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> with SingleTickerProviderStateMixin {
  late final AnimationController _taglineCtrl;

  @override
  void initState() {
    super.initState();
    _taglineCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    Future<void>.delayed(const Duration(milliseconds: 350), () {
      if (mounted) _taglineCtrl.forward();
    });
    _init();
  }

  @override
  void dispose() {
    _taglineCtrl.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    final auth = Get.find<AuthController>();
    await Future.wait([
      auth.bootstrapSession(),
      Future<void>.delayed(const Duration(milliseconds: 1450)),
    ]);
    if (!mounted) return;
    Get.offAllNamed(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final locale = Get.isRegistered<LocaleService>() ? Get.find<LocaleService>() : null;

    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.25),
            radius: 1.05,
            colors: [
              Color(0xFF28113A),
              Color(0xFF10152B),
              CineflowTheme.bgPrimary,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(),
              const CineflowAnimatedLogo(compact: false),
              const SizedBox(height: 18),
              FadeTransition(
                opacity: CurvedAnimation(parent: _taglineCtrl, curve: Curves.easeOut),
                child: Text(
                  locale?.tr(
                        'IMAX · Dolby 3D · Seamless KHQR',
                        'IMAX · Dolby 3D · ទូទាត់ KHQR រហ័សទាន់ចិត្ត',
                      ) ??
                      'IMAX · Dolby 3D · Seamless KHQR',
                  style: const TextStyle(
                    color: CineflowTheme.textSecondary,
                    fontSize: 12.5,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.only(bottom: 36),
                child: SizedBox(
                  width: 110,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: const LinearProgressIndicator(
                      minHeight: 3,
                      backgroundColor: Color(0xFF26262E),
                      color: CineflowTheme.accentCrimson,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
