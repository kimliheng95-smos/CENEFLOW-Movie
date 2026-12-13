import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../core/network/api_exception.dart';
import '../../core/services/locale_service.dart';
import '../../core/theme/cineflow_theme.dart';
import '../../core/utils/date_time_formatter.dart';
import '../../data/models/branch_model.dart';
import '../../data/models/movie_model.dart';
import '../../data/models/showtime_model.dart';
import '../../data/repositories/cinema_repository.dart';
import '../../routes/app_routes.dart';
import '../../shared/widgets/cineflow_state_widgets.dart';
import '../../shared/widgets/legend_date_strip.dart';
import '../home/home_controller.dart';

class MovieDetailsView extends StatefulWidget {
  const MovieDetailsView({super.key});

  @override
  State<MovieDetailsView> createState() => _MovieDetailsViewState();
}

class _MovieDetailsViewState extends State<MovieDetailsView> {
  late final MovieModel _movie;
  late String _selectedDateStr;
  int? _selectedBranchId;

  bool _loadingShowtimes = false;
  bool _noInternet = false;
  String? _showtimeError;
  List<ShowtimeModel> _showtimes = const [];
  List<BranchModel> _branches = const [];

  @override
  void initState() {
    super.initState();
    final rawArgs = Get.arguments;
    final locale = Get.find<LocaleService>();
    final defaultDate = LegendDateStrip.formatYmd(locale.phnomPenhNow());

    if (rawArgs is MovieModel) {
      _movie = rawArgs;
      _selectedDateStr = defaultDate;
    } else if (rawArgs is Map) {
      _movie = rawArgs['movie'] as MovieModel;
      _selectedDateStr = (rawArgs['date'] as String?) ?? defaultDate;
      _selectedBranchId = rawArgs['branchId'] as int?;
    } else {
      throw ArgumentError('MovieDetailsView expects MovieModel or arguments map.');
    }

    if (Get.isRegistered<HomeController>()) {
      _branches = List<BranchModel>.from(Get.find<HomeController>().branches);
    }

    if (_movie.status == 'NOW_SHOWING') {
      _loadShowtimesAndBranches();
    }
  }

  Future<void> _loadShowtimesAndBranches() async {
    setState(() {
      _loadingShowtimes = true;
      _noInternet = false;
      _showtimeError = null;
    });

    final repo = Get.find<CinemaRepository>();
    try {
      final results = await Future.wait([
        if (_branches.isEmpty) repo.fetchBranches(movieId: _movie.id) else Future.value(_branches),
        repo.fetchShowtimes(
          movieId: _movie.id,
          branchId: _selectedBranchId,
          date: _selectedDateStr,
          perPage: 50,
        ),
      ]);
      if (mounted) {
        setState(() {
          _branches = results[0] as List<BranchModel>;
          _showtimes = results[1] as List<ShowtimeModel>;
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _showtimeError = e.message;
          _noInternet = e.type == ApiErrorType.noInternet;
        });
      }
    } finally {
      if (mounted) setState(() => _loadingShowtimes = false);
    }
  }

  String _formatDuration(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h <= 0) return '${m}m';
    return '${h}h ${m}m';
  }

  void _shareMovie(LocaleService locale) {
    final msg = '${_movie.title} (${_movie.ageRating}) · CINEFLOW Cinema';
    Clipboard.setData(ClipboardData(text: msg));
    Get.snackbar(
      locale.tr('Movie Link Copied', 'បានចម្លងព័ត៌មានភាពយន្ត'),
      msg,
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(seconds: 2),
    );
  }

  void _showTrailerPreview(LocaleService locale) {
    Get.dialog(
      AlertDialog(
        backgroundColor: CineflowTheme.bgSurface,
        title: Text(_movie.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _movie.synopsis ?? locale.tr('Official trailer preview.', 'ឈុតខ្លីផ្លូវការនៃភាពយន្ត។'),
              style: const TextStyle(color: CineflowTheme.textSecondary, height: 1.45, fontSize: 13),
            ),
            if (_movie.trailerUrl != null && _movie.trailerUrl!.isNotEmpty) ...[
              const SizedBox(height: 12),
              SelectableText(
                _movie.trailerUrl!,
                style: const TextStyle(color: CineflowTheme.accentGold, fontSize: 12),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(onPressed: Get.back, child: Text(locale.tr('Close', 'បិទ'))),
        ],
      ),
    );
  }

  Future<void> _pickBranchSheet(LocaleService locale) async {
    await Get.bottomSheet(
      Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        decoration: const BoxDecoration(
          color: CineflowTheme.bgSurface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          border: Border(top: BorderSide(color: CineflowTheme.borderGlass)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                locale.allCinemas,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              ListTile(
                leading: const Icon(Icons.public_rounded, color: CineflowTheme.accentCrimson),
                title: Text(locale.allCinemas),
                trailing: _selectedBranchId == null
                    ? const Icon(Icons.check_circle, color: CineflowTheme.accentCrimson)
                    : null,
                onTap: () {
                  setState(() => _selectedBranchId = null);
                  Get.back();
                  _loadShowtimesAndBranches();
                },
              ),
              ..._branches.map(
                (b) => ListTile(
                  leading: const Icon(Icons.location_on, color: CineflowTheme.accentGold),
                  title: Text(b.name),
                  subtitle: Text(b.address, maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: _selectedBranchId == b.id
                      ? const Icon(Icons.check_circle, color: CineflowTheme.accentCrimson)
                      : null,
                  onTap: () {
                    setState(() => _selectedBranchId = b.id);
                    Get.back();
                    _loadShowtimesAndBranches();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Map<String, List<ShowtimeModel>> _groupByBranch(List<ShowtimeModel> list) {
    final map = <String, List<ShowtimeModel>>{};
    for (final st in list) {
      final branchLabel = st.branchName ?? 'CINEFLOW Cinema';
      map.putIfAbsent(branchLabel, () => []).add(st);
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final locale = Get.find<LocaleService>();
    final heroImg = _movie.backdropUrl ?? _movie.posterUrl;

    return Obx(() {
      locale.lang.value;
      final selectedBranchLabel = _selectedBranchId == null
          ? locale.allCinemas
          : _branches
                  .where((b) => b.id == _selectedBranchId)
                  .map((b) => b.name)
                  .firstOrNull ??
              locale.allCinemas;

      return Scaffold(
        backgroundColor: CineflowTheme.bgPrimary,
        body: CustomScrollView(
          slivers: [
            // Signature Backdrop + Overlapping Poster Thumbnail + Trailer Button
            SliverAppBar(
              expandedHeight: 270,
              pinned: true,
              backgroundColor: CineflowTheme.bgPrimary,
              leadingWidth: 58,
              leading: Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Center(
                  child: _CircleHeaderButton(
                    icon: Icons.arrow_back_rounded,
                    onTap: Get.back,
                  ),
                ),
              ),
              title: const Text(
                'CINEFLOW',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: 2),
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: _CircleHeaderButton(
                    icon: Icons.ios_share_rounded,
                    onTap: () => _shareMovie(locale),
                  ),
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    Container(
                      color: CineflowTheme.bgSurface,
                      child: heroImg != null
                          ? Image.network(
                              heroImg,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const Center(
                                child: Icon(Icons.local_movies, size: 54, color: CineflowTheme.textSecondary),
                              ),
                            )
                          : const Center(
                              child: Icon(Icons.local_movies, size: 54, color: CineflowTheme.textSecondary),
                            ),
                    ),
                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x55090B14), Color(0x88090B14), CineflowTheme.bgPrimary],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: 14,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            width: 86,
                            height: 124,
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              color: CineflowTheme.bgSurface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: const Color(0x55FFFFFF)),
                              boxShadow: const [
                                BoxShadow(color: Color(0x88000000), blurRadius: 16, offset: Offset(0, 6)),
                              ],
                            ),
                            child: (_movie.posterUrl ?? heroImg) != null
                                ? Image.network(_movie.posterUrl ?? heroImg!, fit: BoxFit.cover)
                                : const Icon(Icons.movie, color: CineflowTheme.textSecondary),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: CineflowTheme.bgSurface,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: CineflowTheme.accentCyan.withValues(alpha: 0.7)),
                                  ),
                                  child: Text(
                                    _movie.ageRating,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: CineflowTheme.accentCyan,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _movie.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                    height: 1.15,
                                  ),
                                ),
                                if (_movie.titleKm != null && _movie.titleKm!.isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    _movie.titleKm!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 13.5, color: CineflowTheme.accentGold),
                                  ),
                                ],
                                const SizedBox(height: 10),
                                GestureDetector(
                                  onTap: () => _showTrailerPreview(locale),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      gradient: CineflowTheme.brandGradient,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 16),
                                        const SizedBox(width: 4),
                                        Text(
                                          locale.tr('Watch Trailer', 'មើលឈុតខ្លី'),
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w800,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Sleek Indigo Stat Pills + Synopsis
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _StatPill(icon: Icons.access_time_rounded, text: _formatDuration(_movie.durationMinutes)),
                        _StatPill(
                          icon: Icons.calendar_today_outlined,
                          text: locale.formatReleaseDate(_movie.releaseDate),
                        ),
                        _StatPill(icon: Icons.volume_up_rounded, text: _movie.language),
                        ..._movie.genres.map(
                          (g) => _StatPill(
                            icon: Icons.local_movies_outlined,
                            text: locale.isKhmer ? (g.nameKm ?? g.name) : g.name,
                            accent: CineflowTheme.accentViolet,
                          ),
                        ),
                      ],
                    ),
                    if (_movie.synopsis != null && _movie.synopsis!.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Text(
                        _movie.synopsis!,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: CineflowTheme.textSecondary,
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),

            if (_movie.status != 'NOW_SHOWING')
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: CineflowTheme.bgSurface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: CineflowTheme.borderGlass),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.upcoming_rounded, size: 36, color: CineflowTheme.accentGold),
                        const SizedBox(height: 10),
                        Text(
                          locale.comingSoon,
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          locale.tr(
                            'Tickets & showtimes will open shortly before release.',
                            'សំបុត្រ និងម៉ោងចាក់បញ្ចាំងនឹងបើកលក់ឆាប់ៗមុនថ្ងៃចេញផ្សាយ។',
                          ),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: CineflowTheme.textSecondary, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else ...[
              // Branch Selector + Capsule Date Strip
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => _pickBranchSheet(locale),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                          decoration: BoxDecoration(
                            color: CineflowTheme.bgSurface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: CineflowTheme.borderGlass),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.location_on_rounded, size: 18, color: CineflowTheme.accentGold),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  selectedBranchLabel,
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                                ),
                              ),
                              const Icon(Icons.keyboard_arrow_down_rounded, color: CineflowTheme.textPrimary),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    LegendDateStrip(
                      daysCount: 3,
                      selectedDateStr: _selectedDateStr,
                      onSelectDate: (ymd) {
                        setState(() => _selectedDateStr = ymd);
                        _loadShowtimesAndBranches();
                      },
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),

              if (_loadingShowtimes)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: LoadingStateView(
                      message: locale.tr('Loading showtimes...', 'កំពុងផ្ទុកម៉ោងចាក់បញ្ចាំង...'),
                    ),
                  ),
                )
              else if (_showtimeError != null)
                SliverToBoxAdapter(
                  child: ErrorStateView(
                    message: _showtimeError!,
                    isNoInternet: _noInternet,
                    onRetry: _loadShowtimesAndBranches,
                  ),
                )
              else if (_showtimes.isEmpty)
                SliverToBoxAdapter(
                  child: EmptyStateView(
                    icon: Icons.event_busy_outlined,
                    title: locale.tr('No Showtimes Scheduled', 'មិនមានម៉ោងចាក់បញ្ចាំង'),
                    subtitle: locale.tr(
                      'Try choosing another cinema branch or date above.',
                      'សូមជ្រើសរើសសាខារោងកុន ឬថ្ងៃផ្សេងទៀតខាងលើ។',
                    ),
                  ),
                )
              else ...[
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                  sliver: SliverList.separated(
                    itemCount: _groupByBranch(_showtimes).length,
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (_, idx) {
                      final grouped = _groupByBranch(_showtimes);
                      final branchName = grouped.keys.elementAt(idx);
                      return _BranchShowtimesCard(
                        branchName: branchName,
                        movie: _movie,
                        locale: locale,
                        showtimes: grouped[branchName]!,
                      );
                    },
                  ),
                ),
              ],
            ],
          ],
        ),
      );
    });
  }
}

class _CircleHeaderButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _CircleHeaderButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: const Color(0xBB121728),
          shape: BoxShape.circle,
          border: Border.all(color: CineflowTheme.borderGlass),
        ),
        child: Icon(icon, size: 19, color: Colors.white),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color accent;

  const _StatPill({
    required this.icon,
    required this.text,
    this.accent = CineflowTheme.accentCyan,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: CineflowTheme.bgSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CineflowTheme.borderGlass),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: accent),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(color: CineflowTheme.textPrimary, fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _BranchShowtimesCard extends StatelessWidget {
  final String branchName;
  final MovieModel movie;
  final LocaleService locale;
  final List<ShowtimeModel> showtimes;

  const _BranchShowtimesCard({
    required this.branchName,
    required this.movie,
    required this.locale,
    required this.showtimes,
  });

  Map<String, List<ShowtimeModel>> _groupByScreen(List<ShowtimeModel> list) {
    final map = <String, List<ShowtimeModel>>{};
    for (final st in list) {
      final key = '${st.screenType ?? '2D'}|${st.theaterName ?? 'Hall 1'}';
      map.putIfAbsent(key, () => []).add(st);
    }
    return map;
  }

  Color _badgeColor(String format) {
    if (format.contains('IMAX')) return CineflowTheme.accentViolet;
    if (format.contains('VIP')) return CineflowTheme.accentGold;
    if (format.contains('3D')) return CineflowTheme.accentCyan;
    return CineflowTheme.accentCrimson;
  }

  @override
  Widget build(BuildContext context) {
    final screenGroups = _groupByScreen(showtimes);
    return Container(
      decoration: BoxDecoration(
        color: CineflowTheme.bgSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: CineflowTheme.borderGlass),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: true,
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          iconColor: CineflowTheme.accentGold,
          collapsedIconColor: CineflowTheme.textSecondary,
          title: Row(
            children: [
              const Icon(Icons.theaters_rounded, size: 18, color: CineflowTheme.accentCrimson),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  branchName,
                  style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          children: screenGroups.entries.map((entry) {
            final first = entry.value.first;
            final screenType = (first.screenType ?? '2D').replaceAll('_', ' ');
            final hallName = first.theaterName ?? 'Hall 1';
            final formatColor = _badgeColor(screenType);

            return Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: CineflowTheme.bgElevated,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF2E395E)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: formatColor.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: formatColor.withValues(alpha: 0.7)),
                        ),
                        child: Text(
                          screenType,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: formatColor,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '$hallName · ${movie.language}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: CineflowTheme.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: entry.value.map((st) {
                      return InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => Get.toNamed(AppRoutes.seatMap, arguments: st.id),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            color: CineflowTheme.bgPrimary,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: CineflowTheme.borderGlass),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                DateTimeFormatter.formatTimeOnly(st.startsAtUtc),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                  color: CineflowTheme.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '\$${st.basePriceUsd} · ${st.availableSeatsCount} ${locale.tr('left', 'ទំនេរ')}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: CineflowTheme.accentCyan,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
