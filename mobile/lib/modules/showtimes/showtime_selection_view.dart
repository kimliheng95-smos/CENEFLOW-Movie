import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../core/config/app_config.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/cineflow_theme.dart';
import '../../core/utils/date_time_formatter.dart';
import '../../data/models/branch_model.dart';
import '../../data/models/movie_model.dart';
import '../../data/models/showtime_model.dart';
import '../../data/repositories/cinema_repository.dart';
import '../../routes/app_routes.dart';
import '../../shared/widgets/cineflow_state_widgets.dart';

class ShowtimeSelectionView extends StatefulWidget {
  const ShowtimeSelectionView({super.key});

  @override
  State<ShowtimeSelectionView> createState() => _ShowtimeSelectionViewState();
}

class _ShowtimeSelectionViewState extends State<ShowtimeSelectionView> {
  late final MovieModel _movie;
  late final BranchModel _branch;
  late final List<DateTime> _localDates;
  String? _selectedDateStr;
  bool _loading = true;
  String? _error;
  bool _noInternet = false;
  List<ShowtimeModel> _showtimes = const [];

  @override
  void initState() {
    super.initState();
    final args = Map<String, dynamic>.from(Get.arguments as Map);
    _movie = args['movie'] as MovieModel;
    _branch = args['branch'] as BranchModel;
    final nowPhnomPenh =
        DateTime.now().toUtc().add(const Duration(hours: AppConfig.phnomPenhUtcOffsetHours));
    _localDates = List.generate(3, (i) => nowPhnomPenh.add(Duration(days: i)));
    _loadShowtimes();
  }

  Future<void> _loadShowtimes() async {
    setState(() {
      _loading = true;
      _error = null;
      _noInternet = false;
    });
    try {
      final list = await Get.find<CinemaRepository>().fetchShowtimes(
        movieId: _movie.id,
        branchId: _branch.id,
        date: _selectedDateStr,
      );
      setState(() => _showtimes = list);
    } on ApiException catch (e) {
      setState(() {
        _error = e.message;
        _noInternet = e.type == ApiErrorType.noInternet;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_branch.name)),
      body: Column(
        children: [
          SizedBox(
            height: 54,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              scrollDirection: Axis.horizontal,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('All Dates'),
                    selected: _selectedDateStr == null,
                    onSelected: (_) {
                      setState(() => _selectedDateStr = null);
                      _loadShowtimes();
                    },
                  ),
                ),
                ..._localDates.asMap().entries.map((entry) {
                  final d = entry.value;
                  final dateParam = DateFormat('yyyy-MM-dd').format(d);
                  final label = entry.key == 0
                      ? 'Today (${DateFormat('dd MMM').format(d)})'
                      : entry.key == 1
                          ? 'Tomorrow (${DateFormat('dd MMM').format(d)})'
                          : DateFormat('EEE, dd MMM').format(d);
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(label),
                      selected: _selectedDateStr == dateParam,
                      onSelected: (_) {
                        setState(() => _selectedDateStr = dateParam);
                        _loadShowtimes();
                      },
                    ),
                  );
                }),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const LoadingStateView(message: 'Loading showtimes...')
                : _error != null
                    ? ErrorStateView(message: _error!, isNoInternet: _noInternet, onRetry: _loadShowtimes)
                    : _showtimes.isEmpty
                        ? EmptyStateView(
                            icon: Icons.event_busy_outlined,
                            title: 'No Showtimes Available',
                            subtitle: 'Try selecting All Dates or another cinema branch.',
                            actionLabel: 'Show All Dates',
                            onAction: () {
                              setState(() => _selectedDateStr = null);
                              _loadShowtimes();
                            },
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: _showtimes.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 12),
                            itemBuilder: (_, idx) {
                              final st = _showtimes[idx];
                              return Card(
                                child: ListTile(
                                  contentPadding: const EdgeInsets.all(16),
                                  title: Text(
                                    DateTimeFormatter.formatShowtime(st.startsAtUtc),
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                                  ),
                                  subtitle: Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      '${st.theaterName ?? 'Hall'} (${st.screenType ?? '2D'}) · ${st.availableSeatsCount} seats free',
                                      style: const TextStyle(color: CineflowTheme.textSecondary),
                                    ),
                                  ),
                                  trailing: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: CineflowTheme.accentCrimson.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: CineflowTheme.accentCrimson),
                                    ),
                                    child: Text(
                                      'From \$${st.basePriceUsd}',
                                      style: const TextStyle(fontWeight: FontWeight.w700, color: CineflowTheme.textPrimary),
                                    ),
                                  ),
                                  onTap: () => Get.toNamed(AppRoutes.seatMap, arguments: st.id),
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}
