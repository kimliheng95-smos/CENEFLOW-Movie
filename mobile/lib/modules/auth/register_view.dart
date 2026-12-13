import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/services/locale_service.dart';
import '../../core/theme/cineflow_theme.dart';
import '../../routes/app_routes.dart';
import '../../shared/widgets/cineflow_animated_logo.dart';
import 'auth_controller.dart';

class RegisterView extends StatefulWidget {
  const RegisterView({super.key});

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscurePass = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = Get.find<AuthController>();
    final ok = await auth.register(
      fullName: _nameCtrl.text,
      email: _emailCtrl.text,
      phone: _phoneCtrl.text,
      password: _passCtrl.text,
      passwordConfirmation: _confirmCtrl.text,
    );
    if (ok) {
      Get.offAllNamed(AppRoutes.home);
    }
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
              center: Alignment(0, -0.82),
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
                  Align(
                    alignment: Alignment.centerLeft,
                    child: GestureDetector(
                      onTap: Get.back,
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: const Color(0xAA191920),
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFF32323D)),
                        ),
                        child: const Icon(Icons.arrow_back_rounded, size: 19, color: Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  CineflowAnimatedLogo(
                    compact: true,
                    subtitle: locale.tr('CREATE ACCOUNT', 'ចុះឈ្មោះគណនី'),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xEB121728),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: CineflowTheme.borderGlass),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          locale.tr('Join CINEFLOW Club', 'ចូលរួមជាមួយ CINEFLOW'),
                          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _nameCtrl,
                          decoration: InputDecoration(
                            labelText: locale.tr('Full Name', 'ឈ្មោះពេញ'),
                            prefixIcon: const Icon(Icons.person_outline_rounded, size: 20),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          decoration: InputDecoration(
                            labelText: locale.tr('Email Address', 'អ៊ីមែល'),
                            prefixIcon: const Icon(Icons.email_outlined, size: 20),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _phoneCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: InputDecoration(
                            labelText: locale.tr('Phone Number (Optional)', 'លេខទូរស័ព្ទ (បើមាន)'),
                            prefixIcon: const Icon(Icons.phone_outlined, size: 20),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _passCtrl,
                          obscureText: _obscurePass,
                          decoration: InputDecoration(
                            labelText: locale.tr('Password (min 8 chars)', 'ពាក្យសម្ងាត់ (យ៉ាងតិច 8 តួ)'),
                            prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePass ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                size: 20,
                              ),
                              onPressed: () => setState(() => _obscurePass = !_obscurePass),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _confirmCtrl,
                          obscureText: _obscureConfirm,
                          decoration: InputDecoration(
                            labelText: locale.tr('Confirm Password', 'បញ្ជាក់ពាក្យសម្ងាត់'),
                            prefixIcon: const Icon(Icons.verified_user_outlined, size: 20),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                size: 20,
                              ),
                              onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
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
                            child: Text(err, style: const TextStyle(color: Color(0xFFFCA5A5), fontSize: 12.5)),
                          );
                        }),
                        Obx(() => SizedBox(
                              width: double.infinity,
                              height: 52,
                              child: ElevatedButton(
                                onPressed: auth.isLoading.value ? null : _submit,
                                child: auth.isLoading.value
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                                      )
                                    : Text(locale.tr('Register & Continue', 'ចុះឈ្មោះ និងបន្ត')),
                              ),
                            )),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextButton(
                    onPressed: Get.back,
                    child: Text(
                      locale.tr('Already have an account? Sign In', 'មានគណនីរួចហើយ? ចូលប្រើប្រាស់'),
                      style: const TextStyle(color: CineflowTheme.accentGold, fontWeight: FontWeight.w700),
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
