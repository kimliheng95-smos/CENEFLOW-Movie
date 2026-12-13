import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/services/locale_service.dart';
import '../../core/theme/cineflow_theme.dart';
import '../../routes/app_routes.dart';
import '../../shared/widgets/cineflow_animated_logo.dart';
import 'auth_controller.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> with SingleTickerProviderStateMixin {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscure = true;

  late final AnimationController _cardAnim;
  late final Animation<double> _cardFade;
  late final Animation<Offset> _cardSlide;

  @override
  void initState() {
    super.initState();
    _cardAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _cardFade = CurvedAnimation(parent: _cardAnim, curve: Curves.easeOut);
    _cardSlide = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _cardAnim, curve: Curves.easeOutCubic));
    _cardAnim.forward();
  }

  @override
  void dispose() {
    _cardAnim.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = Get.find<AuthController>();
    final ok = await auth.login(_emailController.text, _passwordController.text);
    if (ok) {
      Get.offAllNamed(AppRoutes.home);
    }
  }

  void _fillDemoCustomer() {
    _emailController.text = 'customer@cineflow.local';
    _passwordController.text = 'Cineflow@2026!';
  }

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();
    final locale = Get.find<LocaleService>();

    return Obx(() {
      locale.lang.value;
      return Scaffold(
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.78),
              radius: 1.0,
              colors: [
                Color(0xFF2C123E),
                Color(0xFF11162C),
                CineflowTheme.bgPrimary,
              ],
            ),
          ),
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 10, 22, 28),
              child: Column(
                children: [
                  // Top Bar: Back + Language Toggle Pill
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _HeaderCircleBtn(
                        icon: Icons.arrow_back_rounded,
                        onTap: () {
                          if (Navigator.of(context).canPop()) {
                            Get.back();
                          } else {
                            Get.offAllNamed(AppRoutes.home);
                          }
                        },
                      ),
                      GestureDetector(
                        onTap: locale.toggleLanguage,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: const Color(0xAA191920),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFF32323D)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.language_rounded, size: 15, color: CineflowTheme.accentGold),
                              const SizedBox(width: 6),
                              Text(
                                locale.isKhmer ? 'ភាសាខ្មែរ' : 'English',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Hero Animated Brand Emblem
                  const CineflowAnimatedLogo(compact: true),
                  const SizedBox(height: 22),
                  // Animated Glass-Dark Form Card
                  FadeTransition(
                    opacity: _cardFade,
                    child: SlideTransition(
                      position: _cardSlide,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: const Color(0xEB121728),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: CineflowTheme.borderGlass),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x66000000),
                              blurRadius: 28,
                              offset: Offset(0, 14),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    locale.tr('Welcome Back', 'សូមស្វាគមន៍ត្រលប់មកវិញ'),
                                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                                  ),
                                ),
                                InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: _fillDemoCustomer,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: const Color(0x22F59E0B),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(color: const Color(0x55F59E0B)),
                                    ),
                                    child: Text(
                                      locale.tr('Demo', 'សាកល្បង'),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: CineflowTheme.accentGold,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              locale.tr(
                                'Sign in to reserve seats, pay via Bakong KHQR & keep your QR E-Tickets.',
                                'ចូលគណនីដើម្បីកក់កៅអី ទូទាត់តាម Bakong KHQR និងទទួលសំបុត្រ QR។',
                              ),
                              style: const TextStyle(
                                color: CineflowTheme.textSecondary,
                                fontSize: 12.5,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 22),
                            TextField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              decoration: InputDecoration(
                                labelText: locale.tr('Email Address', 'អ៊ីមែល'),
                                prefixIcon: const Icon(Icons.email_outlined, size: 20),
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextField(
                              controller: _passwordController,
                              obscureText: _obscure,
                              decoration: InputDecoration(
                                labelText: locale.tr('Password', 'ពាក្យសម្ងាត់'),
                                prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                    size: 20,
                                  ),
                                  onPressed: () => setState(() => _obscure = !_obscure),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Obx(() {
                              final err = auth.errorMessage.value;
                              if (err == null) return const SizedBox.shrink();
                              return Container(
                                width: double.infinity,
                                margin: const EdgeInsets.only(bottom: 14),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF3B131C),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: CineflowTheme.stateDanger.withValues(alpha: 0.45)),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.error_outline_rounded,
                                        size: 18, color: CineflowTheme.stateDanger),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        err,
                                        style: const TextStyle(
                                          color: Color(0xFFFCA5A5),
                                          fontSize: 12.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                            Obx(() => Container(
                                  width: double.infinity,
                                  height: 52,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(26),
                                    boxShadow: [
                                      if (!auth.isLoading.value)
                                        BoxShadow(
                                          color: CineflowTheme.accentCrimson.withValues(alpha: 0.35),
                                          blurRadius: 16,
                                          offset: const Offset(0, 6),
                                        ),
                                    ],
                                  ),
                                  child: ElevatedButton(
                                    onPressed: auth.isLoading.value ? null : _submit,
                                    child: auth.isLoading.value
                                        ? const SizedBox(
                                            height: 20,
                                            width: 20,
                                            child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                                          )
                                        : Text(locale.signIn),
                                  ),
                                )),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      const Expanded(child: Divider(color: Color(0xFF282832))),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          locale.tr('OR', 'ឬ'),
                          style: const TextStyle(color: CineflowTheme.textSecondary, fontSize: 12),
                        ),
                      ),
                      const Expanded(child: Divider(color: Color(0xFF282832))),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: CineflowTheme.textPrimary,
                        side: const BorderSide(color: Color(0xFF383846)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                      ),
                      onPressed: () => Get.toNamed(AppRoutes.register),
                      child: Text(
                        locale.tr('Create New Account', 'បង្កើតគណនីថ្មី'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: () => Get.offAllNamed(AppRoutes.home),
                    child: Text(
                      locale.tr('Browse Movies as Guest', 'បន្តមើលភាពយន្តជាភ្ញៀវ'),
                      style: const TextStyle(color: CineflowTheme.textSecondary, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }
}

class _HeaderCircleBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _HeaderCircleBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: const Color(0xAA191920),
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFF32323D)),
        ),
        child: Icon(icon, size: 19, color: Colors.white),
      ),
    );
  }
}
