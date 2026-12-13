import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/services/locale_service.dart';
import '../../core/theme/cineflow_theme.dart';
import '../../data/models/movie_model.dart';
import '../../routes/app_routes.dart';
import '../../shared/widgets/cineflow_state_widgets.dart';
import '../../shared/widgets/legend_date_strip.dart';
import '../cinemas/cinemas_tab_view.dart';
import '../offers/offers_tab_view.dart';
import '../profile/account_more_tab_view.dart';
import '../tickets/tickets_view.dart';
import 'home_controller.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<HomeController>();
    final locale = Get.find<LocaleService>();

    return Obx(() {
      locale.lang.value;
      final tabIdx = ctrl.currentTabIndex.value;

      return Scaffold(
        backgroundColor: CineflowTheme.bgPrimary,
        body: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: tabIdx,
            children: const [
              _HomeDiscoverTab(),
              OffersTabView(),
              CinemasTabView(),
              TicketsView(embedded: true),
              AccountMoreTabView(),
            ],
          ),
        ),
        bottomNavigationBar: _CineflowFloatingDock(
          currentIndex: tabIdx,
          locale: locale,
          onSelect: ctrl.selectTab,
        ),
      );
    });
  }
}

class _HomeDiscoverTab extends StatelessWidget {
  const _HomeDiscoverTab();

  void _openMovieDetails(MovieModel movie, String? selectedDate) {
    Get.toNamed(
      AppRoutes.movieDetails,
      arguments: {
        'movie': movie,
        'date': selectedDate,
        'branchId': Get.find<HomeController>().selectedBranchId.value,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<HomeController>();
    final locale = Get.find<LocaleService>();

    return Column(
      children: [
        // Distinct Asymmetric Brand Header + Branch Pill + Search/Notification Glass Icons
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [CineflowTheme.accentCrimson, CineflowTheme.accentViolet],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: CineflowTheme.accentCrimson.withValues(alpha: 0.35),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'CINEFLOW',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.8,
                        color: CineflowTheme.textPrimary,
                      ),
                    ),
                    Obx(() {
                      final branchId = ctrl.selectedBranchId.value;
                      final branchLabel = branchId == null
                          ? locale.tr('Phnom Penh · All Branches', 'ភ្នំពេញ · គ្រប់សាខា')
                          : ctrl.branches
                                  .where((b) => b.id == branchId)
                                  .map((b) => b.name)
                                  .firstOrNull ??
                              locale.allCinemas;
                      return GestureDetector(
                        onTap: () => ctrl.selectTab(2),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.location_on_rounded, size: 12, color: CineflowTheme.accentGold),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text(
                                branchLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: CineflowTheme.accentGold,
                                ),
                              ),
                            ),
                            const Icon(Icons.keyboard_arrow_down_rounded, size: 14, color: CineflowTheme.accentGold),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
              Obx(() => _TopCircleIcon(
                    icon: ctrl.showSearchBar.value ? Icons.close_rounded : Icons.search_rounded,
                    active: ctrl.showSearchBar.value,
                    onTap: ctrl.toggleSearchBar,
                  )),
              const SizedBox(width: 8),
              _TopCircleIcon(
                icon: Icons.notifications_none_rounded,
                onTap: () => Get.toNamed(AppRoutes.notifications),
              ),
            ],
          ),
        ),
        Obx(() {
          if (!ctrl.showSearchBar.value) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: TextField(
              autofocus: true,
              onChanged: (v) {
                ctrl.searchQuery.value = v;
                ctrl.loadMovies();
              },
              decoration: InputDecoration(
                hintText: locale.searchMovies,
                prefixIcon: const Icon(Icons.search_rounded, color: CineflowTheme.accentCrimson),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              ),
            ),
          );
        }),
        Obx(() {
          if (!ctrl.isOnline || ctrl.isOfflineFallback.value) {
            return OfflineBanner(onOpenTickets: () => ctrl.selectTab(3));
          }
          return const SizedBox.shrink();
        }),
        Obx(() {
          final branchId = ctrl.selectedBranchId.value;
          if (branchId == null) return const SizedBox.shrink();
          final branchName =
              ctrl.branches.where((b) => b.id == branchId).map((b) => b.name).firstOrNull ?? '';
          if (branchName.isEmpty) return const SizedBox.shrink();
          return Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: CineflowTheme.bgElevated,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: CineflowTheme.accentViolet.withValues(alpha: 0.65)),
            ),
            child: Row(
              children: [
                const Icon(Icons.theaters_rounded, size: 15, color: CineflowTheme.accentGold),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    branchName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                ),
                GestureDetector(
                  onTap: () => ctrl.selectBranch(null),
                  child: Text(
                    locale.allCinemas,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: CineflowTheme.accentCrimson,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
        Expanded(
          child: Obx(() {
            locale.lang.value;
            if (ctrl.isLoading.value) {
              return LoadingStateView(message: locale.tr('Loading movies...', 'កំពុងផ្ទុកភាពយន្ត...'));
            }
            if (ctrl.errorMessage.value != null) {
              return ErrorStateView(
                message: ctrl.errorMessage.value!,
                isNoInternet: ctrl.errorIsNoInternet.value,
                onRetry: ctrl.loadInitial,
              );
            }
            if (ctrl.movies.isEmpty) {
              return EmptyStateView(
                icon: Icons.movie_filter_outlined,
                title: locale.tr('No Movies Found', 'មិនមានភាពយន្ត'),
                subtitle: locale.tr('No movies match your current filters.', 'គ្មានភាពយន្តត្រូវនឹងតម្រងបច្ចុប្បន្នទេ។'),
                actionLabel: locale.tr('Clear Filters', 'សម្អាតតម្រង'),
                onAction: ctrl.clearFilters,
              );
            }

            final selectedDate = ctrl.selectedDateStr.value ?? ctrl.todayDateStr;
            final showCarousel = ctrl.showFullSections && ctrl.trendingFeatured.isNotEmpty;

            return RefreshIndicator(
              color: CineflowTheme.accentCrimson,
              onRefresh: ctrl.loadInitial,
              child: CustomScrollView(
                slivers: [
                  if (showCarousel)
                    SliverToBoxAdapter(
                      child: _SpotlightHeroCarousel(
                        movies: ctrl.trendingFeatured,
                        locale: locale,
                        onBuyTicket: (m) => _openMovieDetails(m, selectedDate),
                      ),
                    ),
                  // Underline Status Tabs + Counts (Distinct from Legend's solid pill)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                      child: _CineflowStatusTabs(
                        isNowShowing: ctrl.selectedStatus.value == 'NOW_SHOWING',
                        nowLabel: locale.nowShowing,
                        soonLabel: locale.comingSoon,
                        soonCount: ctrl.comingSoonMovies.length,
                        onSelect: (now) {
                          final target = now ? 'NOW_SHOWING' : 'COMING_SOON';
                          if (ctrl.selectedStatus.value != target) {
                            ctrl.selectedStatus.value = target;
                            ctrl.loadMovies();
                          }
                        },
                      ),
                    ),
                  ),
                  // Horizontal Genre Pills
                  if (ctrl.genres.isNotEmpty)
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: 40,
                        child: ListView(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          scrollDirection: Axis.horizontal,
                          children: [
                            _GenreChip(
                              label: locale.tr('All Genres', 'គ្រប់ប្រភេទ'),
                              selected: ctrl.selectedGenreSlug.value == null,
                              onTap: () {
                                ctrl.selectedGenreSlug.value = null;
                                ctrl.loadMovies();
                              },
                            ),
                            ...ctrl.genres.map(
                              (g) => Padding(
                                padding: const EdgeInsets.only(left: 8),
                                child: _GenreChip(
                                  label: locale.isKhmer ? (g.nameKm ?? g.name) : g.name,
                                  selected: ctrl.selectedGenreSlug.value == g.slug,
                                  onTap: () {
                                    ctrl.selectedGenreSlug.value = g.slug;
                                    ctrl.loadMovies();
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (ctrl.selectedStatus.value == 'NOW_SHOWING')
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 12, bottom: 14),
                        child: LegendDateStrip(
                          selectedDateStr: selectedDate,
                          onSelectDate: ctrl.selectDate,
                        ),
                      ),
                    )
                  else
                    const SliverToBoxAdapter(child: SizedBox(height: 12)),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            ctrl.selectedStatus.value == 'NOW_SHOWING'
                                ? locale.tr('On Screens Now', 'កំពុងបញ្ចាំងលើអេក្រង់')
                                : locale.comingSoon,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: CineflowTheme.bgSurface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: CineflowTheme.borderGlass),
                            ),
                            child: Text(
                              '${ctrl.movies.length} ${locale.tr('titles', 'រឿង')}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: CineflowTheme.accentGold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    sliver: SliverGrid(
                      delegate: SliverChildBuilderDelegate(
                        (_, idx) => _CineflowPosterCard(
                          movie: ctrl.movies[idx],
                          locale: locale,
                          onTap: () => _openMovieDetails(ctrl.movies[idx], selectedDate),
                        ),
                        childCount: ctrl.movies.length,
                      ),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 0.55,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 16,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _TopCircleIcon extends StatelessWidget {
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  const _TopCircleIcon({
    required this.icon,
    this.active = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: active ? CineflowTheme.accentCrimson : CineflowTheme.bgSurface,
          shape: BoxShape.circle,
          border: Border.all(
            color: active ? CineflowTheme.accentCrimson : CineflowTheme.borderGlass,
          ),
        ),
        child: Icon(icon, size: 19, color: Colors.white),
      ),
    );
  }
}

class _SpotlightHeroCarousel extends StatefulWidget {
  final List<MovieModel> movies;
  final LocaleService locale;
  final ValueChanged<MovieModel> onBuyTicket;

  const _SpotlightHeroCarousel({
    required this.movies,
    required this.locale,
    required this.onBuyTicket,
  });

  @override
  State<_SpotlightHeroCarousel> createState() => _SpotlightHeroCarouselState();
}

class _SpotlightHeroCarouselState extends State<_SpotlightHeroCarousel> {
  late final PageController _pageCtrl;
  Timer? _autoSlideTimer;
  bool _isUserInteracting = false;
  int _activeIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageCtrl = PageController(viewportFraction: 0.91);
    _startAutoSlide();
  }

  @override
  void didUpdateWidget(covariant _SpotlightHeroCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.movies.length != widget.movies.length) {
      if (_activeIndex >= widget.movies.length) {
        _activeIndex = 0;
      }
      _startAutoSlide();
    }
  }

  void _startAutoSlide() {
    _autoSlideTimer?.cancel();
    if (widget.movies.length <= 1) return;
    _autoSlideTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !_pageCtrl.hasClients || _isUserInteracting) return;
      final nextIndex = (_activeIndex + 1) % widget.movies.length;
      _pageCtrl.animateToPage(
        nextIndex,
        duration: const Duration(milliseconds: 550),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 224,
          child: NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              if (notification is ScrollStartNotification && notification.dragDetails != null) {
                _isUserInteracting = true;
              } else if (notification is ScrollEndNotification && _isUserInteracting) {
                _isUserInteracting = false;
                _startAutoSlide();
              }
              return false;
            },
            child: PageView.builder(
              controller: _pageCtrl,
              itemCount: widget.movies.length,
              onPageChanged: (i) => setState(() => _activeIndex = i),
            itemBuilder: (_, idx) {
              final m = widget.movies[idx];
              final img = m.backdropUrl ?? m.posterUrl;
              return GestureDetector(
                onTap: () => widget.onBuyTicket(m),
                child: Container(
                  margin: const EdgeInsets.only(right: 12),
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: CineflowTheme.bgSurface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: CineflowTheme.borderGlass),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x55000000),
                        blurRadius: 18,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (img != null)
                        Image.network(
                          img,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Center(
                            child: Icon(Icons.movie_rounded, size: 48, color: CineflowTheme.textSecondary),
                          ),
                        ),
                      Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0x33090B14), Color(0x88090B14), Color(0xF5090B14)],
                          ),
                        ),
                      ),
                      Positioned(
                        top: 12,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [CineflowTheme.accentViolet, CineflowTheme.accentCrimson],
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.local_fire_department_rounded, size: 12, color: Colors.white),
                              const SizedBox(width: 4),
                              Text(
                                widget.locale.tr('HOT', 'ពេញនិយម'),
                                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.white),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        top: 12,
                        right: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xAA090B14),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0x33FFFFFF)),
                          ),
                          child: Text(
                            '${m.durationMinutes} min · ${m.ageRating}',
                            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: 12,
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xCC111629),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0x443B4A75)),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      m.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      m.genres.isNotEmpty
                                          ? m.genres.map((g) => widget.locale.isKhmer ? (g.nameKm ?? g.name) : g.name).take(2).join(' · ')
                                          : widget.locale.formatReleaseDate(m.releaseDate),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: CineflowTheme.accentCyan,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(20),
                                  onTap: () => widget.onBuyTicket(m),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                                    decoration: BoxDecoration(
                                      gradient: CineflowTheme.brandGradient,
                                      borderRadius: BorderRadius.circular(20),
                                      boxShadow: [
                                        BoxShadow(
                                          color: CineflowTheme.accentCrimson.withValues(alpha: 0.4),
                                          blurRadius: 10,
                                        ),
                                      ],
                                    ),
                                    child: Text(
                                      widget.locale.buyTicket,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(widget.movies.length, (i) {
            final active = i == _activeIndex;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              height: 5,
              width: active ? 22 : 6,
              decoration: BoxDecoration(
                color: active ? CineflowTheme.accentCyan : const Color(0xFF334155),
                borderRadius: BorderRadius.circular(3),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _CineflowStatusTabs extends StatelessWidget {
  final bool isNowShowing;
  final String nowLabel;
  final String soonLabel;
  final int soonCount;
  final ValueChanged<bool> onSelect;

  const _CineflowStatusTabs({
    required this.isNowShowing,
    required this.nowLabel,
    required this.soonLabel,
    required this.soonCount,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: CineflowTheme.borderGlass)),
      ),
      child: Row(
        children: [
          _TabItem(
            label: nowLabel,
            active: isNowShowing,
            onTap: () => onSelect(true),
          ),
          _TabItem(
            label: soonCount > 0 ? '$soonLabel ($soonCount)' : soonLabel,
            active: !isNowShowing,
            onTap: () => onSelect(false),
          ),
        ],
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _TabItem({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                  color: active ? CineflowTheme.textPrimary : CineflowTheme.textSecondary,
                ),
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 3,
              width: active ? 76 : 0,
              decoration: BoxDecoration(
                gradient: CineflowTheme.brandGradient,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GenreChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _GenreChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? CineflowTheme.accentViolet.withValues(alpha: 0.25) : CineflowTheme.bgSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? CineflowTheme.accentViolet : CineflowTheme.borderGlass,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
            color: selected ? Colors.white : CineflowTheme.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _CineflowPosterCard extends StatelessWidget {
  final MovieModel movie;
  final LocaleService locale;
  final VoidCallback onTap;

  const _CineflowPosterCard({
    required this.movie,
    required this.locale,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final releaseLabel = locale.formatReleaseDate(movie.releaseDate);
    final genreLabel = movie.genres.isNotEmpty
        ? (locale.isKhmer
            ? (movie.genres.first.nameKm ?? movie.genres.first.name)
            : movie.genres.first.name)
        : movie.language;

    return GestureDetector(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: CineflowTheme.bgSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: CineflowTheme.borderGlass),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  movie.posterUrl != null
                      ? Image.network(
                          movie.posterUrl!,
                          fit: BoxFit.cover,
                          loadingBuilder: (_, child, progress) => progress == null
                              ? child
                              : const Center(
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: CineflowTheme.accentCrimson,
                                  ),
                                ),
                          errorBuilder: (_, _, _) => const Center(
                            child: Icon(Icons.movie, size: 42, color: CineflowTheme.textSecondary),
                          ),
                        )
                      : const Center(
                          child: Icon(Icons.movie, size: 42, color: CineflowTheme.textSecondary),
                        ),
                  // Subtle bottom scrim + runtime & age rating overlay badges
                  Positioned(
                    left: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xBB090B14),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: CineflowTheme.accentCyan.withValues(alpha: 0.7)),
                      ),
                      child: Text(
                        movie.ageRating,
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: CineflowTheme.accentCyan,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 8,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xCC090B14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${movie.durationMinutes}m',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: CineflowTheme.accentGold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            movie.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13.5,
              height: 1.2,
              color: CineflowTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '$genreLabel · ${releaseLabel.isNotEmpty ? releaseLabel : movie.language}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: CineflowTheme.textSecondary, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _CineflowFloatingDock extends StatelessWidget {
  final int currentIndex;
  final LocaleService locale;
  final ValueChanged<int> onSelect;

  const _CineflowFloatingDock({
    required this.currentIndex,
    required this.locale,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final items = <(IconData, IconData, String)>[
      (Icons.home_outlined, Icons.home_rounded, locale.navHome),
      (Icons.local_offer_outlined, Icons.local_offer_rounded, locale.navOffers),
      (Icons.location_on_outlined, Icons.location_on_rounded, locale.navCinemas),
      (Icons.confirmation_number_outlined, Icons.confirmation_number_rounded, locale.navTickets),
      (Icons.grid_view_outlined, Icons.grid_view_rounded, locale.navMore),
    ];

    return Container(
      color: CineflowTheme.bgPrimary,
      child: SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(12, 4, 12, 10),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            color: CineflowTheme.bgSurface,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: CineflowTheme.borderGlass),
            boxShadow: const [
              BoxShadow(
                color: Color(0x66000000),
                blurRadius: 20,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: List.generate(items.length, (i) {
              final selected = i == currentIndex;
              final item = items[i];
              return Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => onSelect(i),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        selected ? item.$2 : item.$1,
                        size: 22,
                        color: selected ? CineflowTheme.accentCrimson : CineflowTheme.textSecondary,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.$3,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                          color: selected ? CineflowTheme.textPrimary : CineflowTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: selected ? 18 : 0,
                        height: 3,
                        decoration: BoxDecoration(
                          gradient: CineflowTheme.brandGradient,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
