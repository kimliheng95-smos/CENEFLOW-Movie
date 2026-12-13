import 'package:get/get.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/connectivity_service.dart';
import '../../core/services/locale_service.dart';
import '../../data/models/branch_model.dart';
import '../../data/models/movie_model.dart';
import '../../data/models/promotion_model.dart';
import '../../data/repositories/cinema_repository.dart';

class HomeController extends GetxController {
  final CinemaRepository _cinemaRepo;
  HomeController(this._cinemaRepo);

  final isLoading = true.obs;
  final isOfflineFallback = false.obs;
  final errorMessage = RxnString();
  final errorIsNoInternet = false.obs;

  final currentTabIndex = 0.obs;
  final showSearchBar = false.obs;

  final genres = <GenreModel>[].obs;
  final branches = <BranchModel>[].obs;
  final promotions = <PromotionModel>[].obs;
  final movies = <MovieModel>[].obs;
  final comingSoonMovies = <MovieModel>[].obs;
  final selectedStatus = 'NOW_SHOWING'.obs;
  final selectedGenreSlug = RxnString();
  final selectedBranchId = RxnInt();
  final selectedDateStr = RxnString();
  final searchQuery = ''.obs;

  @override
  void onInit() {
    super.onInit();
    selectedDateStr.value = todayDateStr;
    loadInitial();
  }

  String get todayDateStr {
    final now = Get.isRegistered<LocaleService>()
        ? Get.find<LocaleService>().phnomPenhNow()
        : DateTime.now().toUtc().add(const Duration(hours: 7));
    return _formatYmd(now);
  }

  String _formatYmd(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  Future<void> loadInitial() async {
    isLoading.value = true;
    errorMessage.value = null;
    errorIsNoInternet.value = false;
    isOfflineFallback.value = false;

    try {
      final results = await Future.wait([
        _cinemaRepo.fetchGenres(),
        _cinemaRepo.fetchBranches(),
        _cinemaRepo.fetchMovies(status: 'COMING_SOON'),
        _cinemaRepo.fetchPromotions(),
      ]);
      genres.assignAll(results[0] as List<GenreModel>);
      branches.assignAll(results[1] as List<BranchModel>);
      comingSoonMovies.assignAll(results[2] as List<MovieModel>);
      promotions.assignAll(results[3] as List<PromotionModel>);
      await loadMovies();
    } on ApiException catch (e) {
      if (e.type == ApiErrorType.noInternet) {
        final cached = await _cinemaRepo.loadCachedMoviesOffline();
        if (cached.isNotEmpty) {
          movies.assignAll(cached);
          isOfflineFallback.value = true;
        } else {
          errorIsNoInternet.value = true;
          errorMessage.value = e.message;
        }
      } else {
        errorMessage.value = e.message;
      }
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadMovies() async {
    isLoading.value = true;
    errorMessage.value = null;
    errorIsNoInternet.value = false;

    try {
      final list = await _cinemaRepo.fetchMovies(
        status: selectedStatus.value,
        genre: selectedGenreSlug.value,
        branchId: selectedBranchId.value,
        search: searchQuery.value,
      );
      movies.assignAll(list);
      isOfflineFallback.value = false;
    } on ApiException catch (e) {
      if (e.type == ApiErrorType.noInternet) {
        final cached = await _cinemaRepo.loadCachedMoviesOffline();
        if (cached.isNotEmpty) {
          movies.assignAll(cached);
          isOfflineFallback.value = true;
        } else {
          errorIsNoInternet.value = true;
          errorMessage.value = e.message;
        }
      } else {
        errorMessage.value = e.message;
      }
    } finally {
      isLoading.value = false;
    }
  }

  void selectTab(int index) {
    currentTabIndex.value = index;
  }

  void selectDate(String? dateStr) {
    selectedDateStr.value = dateStr ?? todayDateStr;
  }

  void selectBranch(int? branchId) {
    selectedBranchId.value = branchId;
    loadMovies();
  }

  void toggleSearchBar() {
    showSearchBar.value = !showSearchBar.value;
    if (!showSearchBar.value && searchQuery.value.isNotEmpty) {
      searchQuery.value = '';
      loadMovies();
    }
  }

  void clearFilters() {
    selectedGenreSlug.value = null;
    selectedBranchId.value = null;
    searchQuery.value = '';
    loadMovies();
  }

  List<MovieModel> get trendingFeatured => movies.take(5).toList();

  bool get showFullSections =>
      selectedStatus.value == 'NOW_SHOWING' &&
      selectedGenreSlug.value == null &&
      searchQuery.value.trim().isEmpty;

  bool get isOnline =>
      Get.isRegistered<ConnectivityService>() ? Get.find<ConnectivityService>().isOnline.value : true;
}
