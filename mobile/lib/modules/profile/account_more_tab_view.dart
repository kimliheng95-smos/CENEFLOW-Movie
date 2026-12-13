import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/services/locale_service.dart';
import '../../core/theme/cineflow_theme.dart';
import '../../routes/app_routes.dart';
import '../auth/auth_controller.dart';
import '../home/home_controller.dart';

class AccountMoreTabView extends StatelessWidget {
  const AccountMoreTabView({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();
    final locale = Get.find<LocaleService>();
    final homeCtrl = Get.find<HomeController>();

    return Obx(() {
      locale.lang.value;
      final user = auth.currentUser.value;

      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          Text(
            locale.accountTitle,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
          // Top Auth Row or Signed-in User Banner matching Legend Screenshot 7
          if (user == null)
            Row(
              children: [
                Expanded(
                  child: _CrimsonPillAction(
                    icon: Icons.login_rounded,
                    label: locale.signIn,
                    onTap: () => Get.toNamed(AppRoutes.login),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _CrimsonPillAction(
                    icon: Icons.add_box_rounded,
                    label: locale.register,
                    onTap: () => Get.toNamed(AppRoutes.register),
                  ),
                ),
              ],
            )
          else
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: CineflowTheme.bgSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF282832)),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: CineflowTheme.accentCrimson,
                    child: Text(
                      user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : 'C',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.fullName,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user.email,
                          style: const TextStyle(color: CineflowTheme.textSecondary, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right_rounded),
                    onPressed: () => Get.toNamed(AppRoutes.profile),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),
          // CINEFLOW Membership Card matching Legend Screenshot 7
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1D1B3E), CineflowTheme.bgSurface],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: CineflowTheme.borderGlass),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        locale.tr('CINEFLOW Membership', 'សមាជិកភាព CINEFLOW'),
                        style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        locale.tr(
                          'Unlock exclusive seat rewards, member pricing & priority KHQR checkouts.',
                          'ទទួលបានអត្ថប្រយោជន៍ជាច្រើនពីកាតសមាជិក និងការបញ្ចុះតម្លៃពិសេសនៅគ្រប់សាខា។',
                        ),
                        style: const TextStyle(
                          color: CineflowTheme.textSecondary,
                          fontSize: 12,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                        ),
                        onPressed: () => _showMembershipDialog(context, locale),
                        child: Text(
                          locale.tr('Learn More', 'ស្វែងយល់បន្ថែម'),
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    color: const Color(0x1FD91E2A),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.card_giftcard_rounded,
                    color: CineflowTheme.accentCrimson,
                    size: 40,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          // Language section
          _SectionLabel(locale.languageLabel),
          const SizedBox(height: 8),
          _AccountMenuTile(
            icon: Icons.language_rounded,
            title: locale.currentLanguageName,
            subtitle: locale.tr('Tap to switch Khmer / English', 'ចុចដើម្បីប្ដូរ ភាសាខ្មែរ / English'),
            onTap: () {
              locale.toggleLanguage();
              if (auth.isLoggedIn) {
                auth.updateProfile(language: locale.lang.value);
              }
            },
          ),
          const SizedBox(height: 18),
          // Tickets & Activity section
          _SectionLabel(locale.tr('Tickets & Activity', 'សំបុត្រ និងសកម្មភាព')),
          const SizedBox(height: 8),
          _AccountMenuTile(
            icon: Icons.confirmation_number_rounded,
            title: locale.tr('My E-Tickets', 'សំបុត្ររបស់ខ្ញុំ'),
            onTap: () => homeCtrl.selectTab(3),
          ),
          const SizedBox(height: 8),
          _AccountMenuTile(
            icon: Icons.receipt_long_rounded,
            title: locale.bookingHistoryLabel,
            onTap: () => Get.toNamed(AppRoutes.profile),
          ),
          const SizedBox(height: 18),
          // Notifications section
          _SectionLabel(locale.notificationsLabel),
          const SizedBox(height: 8),
          _AccountMenuTile(
            icon: Icons.notifications_rounded,
            title: locale.notificationsLabel,
            onTap: () => Get.toNamed(AppRoutes.notifications),
          ),
          const SizedBox(height: 18),
          // About section
          _SectionLabel(locale.tr('About Us', 'អំពីពួកយើង')),
          const SizedBox(height: 8),
          _AccountMenuTile(
            icon: Icons.info_outline_rounded,
            title: locale.tr('About CINEFLOW Cinema', 'អំពីរោងកុន CINEFLOW'),
            onTap: () => _showAboutDialog(context, locale),
          ),
          if (user != null) ...[
            const SizedBox(height: 22),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: CineflowTheme.stateDanger,
                side: const BorderSide(color: CineflowTheme.stateDanger),
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              ),
              onPressed: auth.logout,
              icon: const Icon(Icons.logout_rounded),
              label: Text(locale.signOut, style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ],
      );
    });
  }

  void _showMembershipDialog(BuildContext context, LocaleService locale) {
    Get.dialog(
      AlertDialog(
        backgroundColor: CineflowTheme.bgSurface,
        title: Text(locale.tr('CINEFLOW Club', 'សមាជិកភាព CINEFLOW')),
        content: Text(
          locale.tr(
            'Register a free account to hold seats for 5 minutes, pay seamlessly via Bakong KHQR, and store encrypted E-Tickets offline.',
            'ចុះឈ្មោះគណនីដោយឥតគិតថ្លៃ ដើម្បីកក់កៅអីទុក 5 នាទី ទូទាត់តាម Bakong KHQR និងរក្សាទុកសំបុត្រ QR ក្រៅបណ្ដាញ។',
          ),
          style: const TextStyle(color: CineflowTheme.textSecondary, height: 1.45),
        ),
        actions: [
          TextButton(onPressed: Get.back, child: Text(locale.tr('Close', 'បិទ'))),
        ],
      ),
    );
  }

  void _showAboutDialog(BuildContext context, LocaleService locale) {
    Get.dialog(
      AlertDialog(
        backgroundColor: CineflowTheme.bgSurface,
        title: const Text('CINEFLOW v1.0'),
        content: Text(
          locale.tr(
            'Modern Cambodia cinema ticketing platform with live seat locks, Bakong KHQR payments & QR check-in.',
            'កម្មវិធីកក់សំបុត្រភាពយន្តទំនើបនៅកម្ពុជា ជាមួយការចាក់សោរកៅអីផ្ទាល់ Bakong KHQR និងការស្កេនសំបុត្រ QR។',
          ),
          style: const TextStyle(color: CineflowTheme.textSecondary, height: 1.45),
        ),
        actions: [
          TextButton(onPressed: Get.back, child: Text(locale.tr('OK', 'យល់ព្រម'))),
        ],
      ),
    );
  }
}

class _CrimsonPillAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _CrimsonPillAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: CineflowTheme.accentCrimson,
      borderRadius: BorderRadius.circular(26),
      child: InkWell(
        borderRadius: BorderRadius.circular(26),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: Colors.white),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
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

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
        color: CineflowTheme.textPrimary,
      ),
    );
  }
}

class _AccountMenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  const _AccountMenuTile({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: CineflowTheme.bgSurface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF23232A)),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: CineflowTheme.bgElevated,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 17, color: CineflowTheme.accentCrimson),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: const TextStyle(color: CineflowTheme.textSecondary, fontSize: 11),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: CineflowTheme.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
