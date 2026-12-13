import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/theme/cineflow_theme.dart';
import '../../data/models/ticket_model.dart';
import '../../data/repositories/ticket_repository.dart';
import '../../shared/widgets/cineflow_state_widgets.dart';

class NotificationsView extends StatefulWidget {
  const NotificationsView({super.key});

  @override
  State<NotificationsView> createState() => _NotificationsViewState();
}

class _NotificationsViewState extends State<NotificationsView> {
  bool _loading = true;
  String? _error;
  List<AppNotificationModel> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await Get.find<TicketRepository>().fetchNotifications();
      if (mounted) setState(() => _items = list);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: _loading
          ? const LoadingStateView(message: 'Loading notifications...')
          : _error != null
              ? ErrorStateView(message: _error!, onRetry: _load)
              : _items.isEmpty
                  ? const EmptyStateView(
                      icon: Icons.notifications_none_outlined,
                      title: 'No Notifications',
                      subtitle: 'Booking confirmations and showtime alerts appear here.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, idx) {
                        final n = _items[idx];
                        return Card(
                          child: ListTile(
                            leading: Icon(
                              Icons.notifications_active_outlined,
                              color: n.readAtUtc == null
                                  ? CineflowTheme.accentGold
                                  : CineflowTheme.textSecondary,
                            ),
                            title: Text(n.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                            subtitle: Text(n.body, style: const TextStyle(color: CineflowTheme.textSecondary)),
                            onTap: () async {
                              if (n.readAtUtc == null) {
                                await Get.find<TicketRepository>().markNotificationRead(n.id);
                                _load();
                              }
                            },
                          ),
                        );
                      },
                    ),
    );
  }
}
