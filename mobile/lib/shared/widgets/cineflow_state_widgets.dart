import 'package:flutter/material.dart';
import '../../core/theme/cineflow_theme.dart';
import '../../core/utils/date_time_formatter.dart';

class OfflineBanner extends StatelessWidget {
  final VoidCallback? onOpenTickets;
  const OfflineBanner({super.key, this.onOpenTickets});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: const Color(0xFF78350F),
      child: Row(
        children: [
          const Icon(Icons.wifi_off, color: CineflowTheme.accentGold, size: 18),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Offline mode — Saved E-Tickets remain available. Booking disabled.',
              style: TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
          if (onOpenTickets != null)
            TextButton(
              onPressed: onOpenTickets,
              child: const Text('My Tickets', style: TextStyle(color: CineflowTheme.accentGold)),
            ),
        ],
      ),
    );
  }
}

class LoadingStateView extends StatelessWidget {
  final String message;
  const LoadingStateView({super.key, this.message = 'Loading cinema experience...'});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: CineflowTheme.accentCrimson),
            const SizedBox(height: 16),
            Text(
              message,
              style: const TextStyle(color: CineflowTheme.textSecondary, fontSize: 14),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class EmptyStateView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyStateView({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 34,
              backgroundColor: CineflowTheme.bgElevated,
              child: Icon(icon, size: 32, color: CineflowTheme.textSecondary),
            ),
            const SizedBox(height: 16),
            Text(title,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(subtitle,
                style: const TextStyle(color: CineflowTheme.textSecondary, fontSize: 14),
                textAlign: TextAlign.center),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 20),
              SizedBox(
                width: 200,
                child: ElevatedButton(
                  onPressed: onAction,
                  child: Text(actionLabel!),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ErrorStateView extends StatelessWidget {
  final String title;
  final String message;
  final bool isNoInternet;
  final VoidCallback onRetry;

  const ErrorStateView({
    super.key,
    this.title = 'Something went wrong',
    required this.message,
    this.isNoInternet = false,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 34,
              backgroundColor: const Color(0xFF3F1D24),
              child: Icon(
                isNoInternet ? Icons.cloud_off_rounded : Icons.error_outline_rounded,
                size: 32,
                color: CineflowTheme.stateDanger,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              isNoInternet ? 'No Internet Connection' : title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: const TextStyle(color: CineflowTheme.textSecondary, fontSize: 14),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: 180,
              child: ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Try Again'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class HoldCountdownBadge extends StatelessWidget {
  final int remainingSeconds;
  const HoldCountdownBadge({super.key, required this.remainingSeconds});

  @override
  Widget build(BuildContext context) {
    final urgent = remainingSeconds <= 60;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: urgent ? const Color(0xFF450A0A) : CineflowTheme.bgElevated,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: urgent ? CineflowTheme.stateDanger : CineflowTheme.accentGold,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.timer_outlined,
            size: 16,
            color: urgent ? CineflowTheme.stateDanger : CineflowTheme.accentGold,
          ),
          const SizedBox(width: 6),
          Text(
            DateTimeFormatter.formatCountdown(remainingSeconds),
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: urgent ? CineflowTheme.stateDanger : CineflowTheme.accentGold,
            ),
          ),
        ],
      ),
    );
  }
}
