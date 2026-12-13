import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/services/locale_service.dart';
import '../../core/theme/cineflow_theme.dart';
import '../../data/models/branch_model.dart';
import '../home/home_controller.dart';

class CinemasTabView extends StatefulWidget {
  const CinemasTabView({super.key});

  @override
  State<CinemasTabView> createState() => _CinemasTabViewState();
}

class _CinemasTabViewState extends State<CinemasTabView> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<HomeController>();
    final locale = Get.find<LocaleService>();

    return Obx(() {
      locale.lang.value;
      final q = _query.trim().toLowerCase();
      final filtered = ctrl.branches.where((b) {
        if (q.isEmpty) return true;
        return b.name.toLowerCase().contains(q) ||
            b.address.toLowerCase().contains(q) ||
            b.city.toLowerCase().contains(q);
      }).toList();

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Text(
              locale.navCinemas,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: locale.searchCinemas,
                suffixIcon: const Icon(Icons.search_rounded, color: CineflowTheme.textPrimary),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF33333C)),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Text(
                      locale.tr('No matching cinema branches.', 'មិនមានរោងកុនត្រូវនឹងការស្វែងរកទេ។'),
                      style: const TextStyle(color: CineflowTheme.textSecondary),
                    ),
                  )
                : RefreshIndicator(
                    color: CineflowTheme.accentCrimson,
                    onRefresh: ctrl.loadInitial,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 14),
                      itemBuilder: (_, idx) => _BranchShowcaseCard(
                        branch: filtered[idx],
                        index: idx,
                        locale: locale,
                        onTap: () {
                          ctrl.selectBranch(filtered[idx].id);
                          ctrl.selectTab(0);
                        },
                      ),
                    ),
                  ),
          ),
        ],
      );
    });
  }
}

class _BranchShowcaseCard extends StatelessWidget {
  final BranchModel branch;
  final int index;
  final LocaleService locale;
  final VoidCallback onTap;

  const _BranchShowcaseCard({
    required this.branch,
    required this.index,
    required this.locale,
    required this.onTap,
  });

  static const _gradientPalettes = <List<Color>>[
    [Color(0xFF2A1D54), Color(0xFF121728)],
    [Color(0xFF173654), Color(0xFF101626)],
    [Color(0xFF4B1638), Color(0xFF141628)],
    [Color(0xFF143C3D), Color(0xFF111827)],
  ];

  static const _hallFeatures = <String>[
    'IMAX Laser · VIP Hall · Dolby Atmos',
    'Prime 3D · Gold Lounge · Digital 2D',
    'Twin Couple Seats · 4K Projection',
    'Giant Screen · Dolby 7.1 Surround',
  ];

  @override
  Widget build(BuildContext context) {
    final colors = _gradientPalettes[index % _gradientPalettes.length];
    final features = _hallFeatures[index % _hallFeatures.length];

    return GestureDetector(
      onTap: onTap,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: CineflowTheme.bgSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF26262C)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cinema Lobby Hero Panel matching Legend Screenshot 5
            Container(
              height: 155,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: colors,
                ),
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: -18,
                    bottom: -18,
                    child: Icon(
                      Icons.movie_filter_rounded,
                      size: 130,
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0x66000000),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0x33FFFFFF)),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.local_movies_rounded, color: CineflowTheme.accentCrimson, size: 18),
                              SizedBox(width: 6),
                              Text(
                                'CINEFLOW LOBBY',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                  letterSpacing: 1.4,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          features,
                          style: const TextStyle(color: Color(0xFFD1D5DB), fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: CineflowTheme.accentCrimson,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        locale.tr('View Movies', 'មើលភាពយន្ត'),
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    branch.name,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 1),
                        child: Icon(Icons.location_on, size: 16, color: CineflowTheme.accentCrimson),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          branch.address,
                          style: const TextStyle(
                            color: CineflowTheme.textSecondary,
                            fontSize: 12.5,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
