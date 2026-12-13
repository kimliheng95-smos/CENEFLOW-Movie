import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../core/services/locale_service.dart';
import '../../core/theme/cineflow_theme.dart';
import '../../data/models/promotion_model.dart';
import '../home/home_controller.dart';

class OffersTabView extends StatelessWidget {
  const OffersTabView({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<HomeController>();
    final locale = Get.find<LocaleService>();

    return Obx(() {
      locale.lang.value;
      final promos = ctrl.promotions;
      final branches = ctrl.branches;

      return RefreshIndicator(
        color: CineflowTheme.accentCrimson,
        onRefresh: ctrl.loadInitial,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                child: Text(
                  locale.navOffers,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                ),
              ),
            ),
            // Hero Food & Beverage Banner inspired by Legend Cinema Screenshot 6
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF371B6E), Color(0xFFA9194D), Color(0xFFE07A22)],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: CineflowTheme.accentCrimson,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'FOOD & BEVERAGE',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                              letterSpacing: 0.8,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const Spacer(),
                        const Icon(Icons.fastfood_rounded, color: Colors.white, size: 32),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      locale.tr(
                        'Cinema Popcorn & Drinks Combos',
                        'រីករាយជាមួយឈុតពោតលីង និងភេសជ្ជៈពិសេស',
                      ),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      locale.tr(
                        'Best food selections & fresh caramel popcorn ready at our cinema counters.',
                        'ជ្រើសរើសឈុតអាហារសម្រន់ និងពោតលីងថ្មីៗនៅតាមសាខារោងកុន CINEFLOW។',
                      ),
                      style: const TextStyle(fontSize: 12.5, color: Color(0xFFF3F4F6), height: 1.4),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _ComboChip(title: locale.tr('Solo Combo', 'ឈុតទោល'), price: '\$4.50'),
                        _ComboChip(title: locale.tr('Couple Combo', 'ឈុតគូស្នេហ៍'), price: '\$8.50'),
                        _ComboChip(title: locale.tr('Family Bucket', 'ឈុតគ្រួសារ'), price: '\$12.00'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 22, 16, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      locale.tr('Active Promo Codes', 'កូដបញ្ចុះតម្លៃពិសេស'),
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      '${promos.length} ${locale.tr('offers', 'ការផ្ដល់ជូន')}',
                      style: const TextStyle(fontSize: 12, color: CineflowTheme.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
            if (promos.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: CineflowTheme.bgSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFF26262C)),
                    ),
                    child: Text(
                      locale.tr(
                        'No active promo codes right now. Check back soon!',
                        'មិនទាន់មានកូដបញ្ចុះតម្លៃថ្មីនៅឡើយទេ។',
                      ),
                      style: const TextStyle(color: CineflowTheme.textSecondary),
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverList.separated(
                  itemCount: promos.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, idx) => _PromoCard(promo: promos[idx], locale: locale),
                ),
              ),
            if (branches.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 22, 16, 10),
                  child: Text(
                    locale.tr('Choose Cinema Branch', 'ជ្រើសរើសរោងកុន'),
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                sliver: SliverList.separated(
                  itemCount: branches.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, idx) {
                    final branch = branches[idx];
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        ctrl.selectBranch(branch.id);
                        ctrl.selectTab(0);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: CineflowTheme.bgSurface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFF26262C)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 54,
                              height: 44,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                gradient: const LinearGradient(
                                  colors: [Color(0xFF3A161D), Color(0xFF1B1B22)],
                                ),
                              ),
                              child: const Icon(
                                Icons.theaters_rounded,
                                color: CineflowTheme.accentCrimson,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    branch.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    branch.address,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: CineflowTheme.textSecondary,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: CineflowTheme.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      );
    });
  }
}

class _ComboChip extends StatelessWidget {
  final String title;
  final String price;
  const _ComboChip({required this.title, required this.price});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0x55000000),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x55FFFFFF)),
      ),
      child: Text(
        '$title · $price',
        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.white),
      ),
    );
  }
}

class _PromoCard extends StatelessWidget {
  final PromotionModel promo;
  final LocaleService locale;
  const _PromoCard({required this.promo, required this.locale});

  String get _badgeText {
    if (promo.discountType == 'PERCENTAGE') {
      return '${promo.discountValue.toStringAsFixed(0)}% OFF';
    }
    return '\$${promo.discountValue.toStringAsFixed(2)} OFF';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: CineflowTheme.bgSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF282830)),
      ),
      child: Row(
        children: [
          Container(
            width: 78,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
            decoration: BoxDecoration(
              color: const Color(0x22D91E2A),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: CineflowTheme.accentCrimson.withValues(alpha: 0.6)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _badgeText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 13.5,
                    color: CineflowTheme.accentCrimson,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  promo.minOrderUsd > 0
                      ? 'Min \$${promo.minOrderUsd.toStringAsFixed(0)}'
                      : 'No min',
                  style: const TextStyle(fontSize: 10, color: CineflowTheme.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  promo.name,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                if (promo.description != null && promo.description!.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    promo.description!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: CineflowTheme.textSecondary, fontSize: 12),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: CineflowTheme.bgElevated,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        promo.code,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          letterSpacing: 1,
                          color: CineflowTheme.accentGold,
                        ),
                      ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        backgroundColor: CineflowTheme.accentCrimson,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        minimumSize: const Size(0, 30),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                      ),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: promo.code));
                        Get.snackbar(
                          locale.tr('Promo Code Copied', 'បានចម្លងកូដបញ្ចុះតម្លៃ'),
                          '${promo.code} ${locale.tr('ready for Checkout', 'រួចរាល់សម្រាប់ការទូទាត់')}',
                          snackPosition: SnackPosition.BOTTOM,
                          duration: const Duration(seconds: 2),
                        );
                      },
                      icon: const Icon(Icons.copy_rounded, size: 14),
                      label: Text(
                        locale.tr('Copy', 'ចម្លង'),
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
