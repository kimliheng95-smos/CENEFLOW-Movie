import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/theme/cineflow_theme.dart';
import '../../data/models/booking_model.dart';
import '../../data/repositories/booking_repository.dart';
import '../../shared/widgets/cineflow_state_widgets.dart';
import '../auth/auth_controller.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  bool _loadingHistory = true;
  List<BookingModel> _bookings = const [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() => _loadingHistory = true);
    try {
      final list = await Get.find<BookingRepository>().fetchBookings();
      if (mounted) setState(() => _bookings = list);
    } catch (_) {
      // Graceful offline fallback
    } finally {
      if (mounted) setState(() => _loadingHistory = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();
    return Scaffold(
      appBar: AppBar(title: const Text('Profile & Booking History')),
      body: Obx(() {
        final user = auth.currentUser.value;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user?.fullName ?? 'Guest',
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(user?.email ?? '', style: const TextStyle(color: CineflowTheme.textSecondary)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Text('Language: '),
                        ChoiceChip(
                          label: const Text('English'),
                          selected: (user?.preferredLanguage ?? 'en') == 'en',
                          onSelected: (_) => auth.updateProfile(language: 'en'),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text('ភាសាខ្មែរ'),
                          selected: user?.preferredLanguage == 'km',
                          onSelected: (_) => auth.updateProfile(language: 'km'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text('Booking History', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            if (_loadingHistory)
              const LoadingStateView(message: 'Loading booking history...')
            else if (_bookings.isEmpty)
              const EmptyStateView(
                icon: Icons.receipt_long_outlined,
                title: 'No Bookings Yet',
                subtitle: 'Your completed and pending orders will appear here.',
              )
            else
              ..._bookings.map((b) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      title: Text('${b.movieTitle ?? b.bookingCode} (${b.status})'),
                      subtitle: Text(
                        '${b.bookingCode} · Seats: ${b.seatCodes.join(', ')} · \$${b.totalUsd}',
                        style: const TextStyle(color: CineflowTheme.textSecondary),
                      ),
                    ),
                  )),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: auth.logout,
              icon: const Icon(Icons.logout, color: CineflowTheme.stateDanger),
              label: const Text('Sign Out', style: TextStyle(color: CineflowTheme.stateDanger)),
            ),
          ],
        );
      }),
    );
  }
}
