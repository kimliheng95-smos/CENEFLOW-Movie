import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/network/api_exception.dart';
import '../../core/services/locale_service.dart';
import '../../core/theme/cineflow_theme.dart';
import '../../core/utils/date_time_formatter.dart';
import '../../data/models/ticket_model.dart';
import '../../data/repositories/ticket_repository.dart';
import '../../routes/app_routes.dart';
import '../../shared/widgets/cineflow_state_widgets.dart';
import '../auth/auth_controller.dart';
import '../home/home_controller.dart';

class TicketsView extends StatefulWidget {
  final bool embedded;
  const TicketsView({super.key, this.embedded = false});

  @override
  State<TicketsView> createState() => _TicketsViewState();
}

class _TicketsViewState extends State<TicketsView> {
  bool _loading = false;
  bool _offlineCache = false;
  String? _error;
  List<TicketModel> _tickets = const [];
  Worker? _authWorker;

  @override
  void initState() {
    super.initState();
    final auth = Get.find<AuthController>();
    if (auth.isLoggedIn) {
      _loadTickets();
    }
    _authWorker = ever(auth.currentUser, (user) {
      if (user != null) {
        _loadTickets();
      } else if (mounted) {
        setState(() {
          _tickets = const [];
          _error = null;
        });
      }
    });
  }

  @override
  void dispose() {
    _authWorker?.dispose();
    super.dispose();
  }

  Future<void> _loadTickets() async {
    final auth = Get.find<AuthController>();
    if (!auth.isLoggedIn) return;

    setState(() {
      _loading = true;
      _error = null;
      _offlineCache = false;
    });
    final repo = Get.find<TicketRepository>();
    try {
      final list = await repo.fetchTickets();
      if (mounted) setState(() => _tickets = list);
    } on ApiException catch (e) {
      if (e.type == ApiErrorType.noInternet) {
        final cached = await repo.loadCachedTicketsOffline();
        if (mounted) {
          setState(() {
            _tickets = cached;
            _offlineCache = true;
            if (cached.isEmpty) _error = e.message;
          });
        }
      } else {
        if (mounted) setState(() => _error = e.message);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _handleBack(BuildContext context, {bool preferHomeTab = false}) {
    if (preferHomeTab && Get.isRegistered<HomeController>()) {
      Get.find<HomeController>().selectTab(0);
      return;
    }

    if (Navigator.of(context).canPop()) {
      Get.back();
    } else {
      Get.offAllNamed(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();
    final locale = Get.find<LocaleService>();

    final content = Obx(() {
      locale.lang.value;
      final isLoggedIn = auth.isLoggedIn;

      if (!isLoggedIn) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 38,
                  backgroundColor: CineflowTheme.bgElevated,
                  child: const Icon(
                    Icons.confirmation_number_outlined,
                    size: 36,
                    color: CineflowTheme.accentCrimson,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  locale.tr('Sign In to View E-Tickets', 'សូមចូលគណនីដើម្បីមើលសំបុត្រ'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  locale.tr(
                    'Your QR E-Tickets are stored offline and ready for cinema check-in.',
                    'សំបុត្រ QR របស់អ្នកត្រូវបានរក្សាទុក និងត្រៀមស្កេនចូលរោងកុន។',
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: CineflowTheme.textSecondary, fontSize: 13.5),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: 210,
                  child: ElevatedButton(
                    onPressed: () => Get.toNamed(AppRoutes.login),
                    child: Text(locale.signIn),
                  ),
                ),
              ],
            ),
          ),
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.embedded)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    tooltip: locale.tr('Back', 'ត្រឡប់ក្រោយ'),
                    onPressed: () => _handleBack(context, preferHomeTab: true),
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                  ),
                  Text(
                    locale.navTickets,
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
          if (_offlineCache) const OfflineBanner(),
          Expanded(
            child: _loading
                ? LoadingStateView(message: locale.tr('Loading your E-Tickets...', 'កំពុងផ្ទុកសំបុត្រ...'))
                : _error != null
                    ? ErrorStateView(message: _error!, isNoInternet: _offlineCache, onRetry: _loadTickets)
                    : _tickets.isEmpty
                        ? EmptyStateView(
                            icon: Icons.confirmation_number_outlined,
                            title: locale.tr('No Tickets Yet', 'មិនទាន់មានសំបុត្រនៅឡើយទេ'),
                            subtitle: locale.tr(
                              'Book a movie seat to receive your QR E-Ticket here.',
                              'កក់កៅអីភាពយន្តដើម្បីទទួលបានសំបុត្រ QR នៅទីនេះ។',
                            ),
                            actionLabel: locale.tr('Browse Movies', 'រកមើលភាពយន្ត'),
                            onAction: () {
                              if (widget.embedded && Get.isRegistered<HomeController>()) {
                                Get.find<HomeController>().selectTab(0);
                              } else {
                                Get.offAllNamed(AppRoutes.home);
                              }
                            },
                          )
                        : RefreshIndicator(
                            color: CineflowTheme.accentCrimson,
                            onRefresh: _loadTickets,
                            child: ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: _tickets.length,
                              separatorBuilder: (_, _) => const SizedBox(height: 12),
                              itemBuilder: (_, idx) {
                                final t = _tickets[idx];
                                final isActive = t.status == 'ACTIVE';
                                return Card(
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.all(16),
                                    leading: Icon(
                                      Icons.qr_code_2,
                                      size: 38,
                                      color: isActive
                                          ? CineflowTheme.accentGold
                                          : CineflowTheme.textSecondary,
                                    ),
                                    title: Text(
                                      t.movieTitle ?? t.ticketCode,
                                      style: const TextStyle(fontWeight: FontWeight.w700),
                                    ),
                                    subtitle: Text(
                                      '${t.branchName ?? ''} · Seats: ${t.seats}\n${DateTimeFormatter.formatShowtime(t.startsAtUtc)}',
                                      style: const TextStyle(color: CineflowTheme.textSecondary, height: 1.4),
                                    ),
                                    trailing: Chip(
                                      label: Text(t.status, style: const TextStyle(fontSize: 11)),
                                      backgroundColor: isActive
                                          ? const Color(0xFF064E3B)
                                          : CineflowTheme.bgElevated,
                                    ),
                                    onTap: () => Get.toNamed(AppRoutes.ticketDetail, arguments: t),
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      );
    });

    if (widget.embedded) return content;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack(context);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: locale.tr('Back', 'ត្រឡប់ក្រោយ'),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
            onPressed: () => _handleBack(context),
          ),
          title: Text(locale.tr('My E-Tickets', 'សំបុត្ររបស់ខ្ញុំ')),
        ),
        body: content,
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
            child: OutlinedButton.icon(
              onPressed: () => _handleBack(context),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
                side: const BorderSide(color: CineflowTheme.borderGlass),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.arrow_back_rounded, size: 18),
              label: Text(locale.tr('Back to Home', 'ត្រឡប់ទៅទំព័រដើម')),
            ),
          ),
        ),
      ),
    );
  }
}
