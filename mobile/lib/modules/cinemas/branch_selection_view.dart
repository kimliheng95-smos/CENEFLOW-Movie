import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/cineflow_theme.dart';
import '../../data/models/branch_model.dart';
import '../../data/models/movie_model.dart';
import '../../data/repositories/cinema_repository.dart';
import '../../routes/app_routes.dart';
import '../../shared/widgets/cineflow_state_widgets.dart';

class BranchSelectionView extends StatefulWidget {
  const BranchSelectionView({super.key});

  @override
  State<BranchSelectionView> createState() => _BranchSelectionViewState();
}

class _BranchSelectionViewState extends State<BranchSelectionView> {
  late final MovieModel _movie;
  bool _loading = true;
  String? _error;
  bool _noInternet = false;
  List<BranchModel> _branches = const [];

  @override
  void initState() {
    super.initState();
    _movie = Get.arguments as MovieModel;
    _loadBranches();
  }

  Future<void> _loadBranches() async {
    setState(() {
      _loading = true;
      _error = null;
      _noInternet = false;
    });

    try {
      final list = await Get.find<CinemaRepository>().fetchBranches(movieId: _movie.id);
      setState(() => _branches = list);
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
      appBar: AppBar(title: const Text('Select Cinema Branch')),
      body: _loading
          ? const LoadingStateView(message: 'Finding cinema branches...')
          : _error != null
              ? ErrorStateView(message: _error!, isNoInternet: _noInternet, onRetry: _loadBranches)
              : _branches.isEmpty
                  ? EmptyStateView(
                      icon: Icons.location_off_outlined,
                      title: 'No Branches Showing',
                      subtitle: 'No upcoming showtimes for ${_movie.title} right now.',
                      actionLabel: 'Back',
                      onAction: Get.back,
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _branches.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (_, idx) {
                        final branch = _branches[idx];
                        return Card(
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(16),
                            leading: const CircleAvatar(
                              backgroundColor: CineflowTheme.bgElevated,
                              child: Icon(Icons.theaters, color: CineflowTheme.accentGold),
                            ),
                            title: Text(branch.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(branch.address, style: const TextStyle(color: CineflowTheme.textSecondary)),
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Get.toNamed(
                              AppRoutes.showtimes,
                              arguments: {'movie': _movie, 'branch': branch},
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}
