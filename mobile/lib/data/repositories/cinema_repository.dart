import '../../core/storage/ticket_cache_service.dart';
import '../models/branch_model.dart';
import '../models/movie_model.dart';
import '../models/promotion_model.dart';
import '../models/seat_model.dart';
import '../models/showtime_model.dart';
import '../providers/cineflow_api_provider.dart';

class CinemaRepository {
  final CineflowApiProvider api;
  final TicketCacheService cache;

  CinemaRepository({required this.api, required this.cache});

  Future<List<PromotionModel>> fetchPromotions() async {
    final res = await api.getPromotions();
    final list = (res['data'] as List?) ?? const [];
    return list
        .whereType<Map>()
        .map((e) => PromotionModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<GenreModel>> fetchGenres() async {
    final res = await api.getGenres();
    final list = (res['data'] as List?) ?? const [];
    return list
        .whereType<Map>()
        .map((e) => GenreModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<MovieModel>> fetchMovies({
    String? status,
    String? genre,
    int? branchId,
    String? search,
    int perPage = 50,
  }) async {
    final res = await api.getMovies(
      status: status,
      genre: genre,
      branchId: branchId,
      search: search,
      perPage: perPage,
    );
    final list = (res['data'] as List?) ?? const [];
    final movies = list
        .whereType<Map>()
        .map((e) => MovieModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    if (status == 'NOW_SHOWING' && (search == null || search.isEmpty)) {
      await cache.saveMoviesJson(movies.map((m) => m.toJson()).toList());
    }
    return movies;
  }

  Future<List<MovieModel>> loadCachedMoviesOffline() async {
    final list = await cache.loadMoviesJson();
    return list.map(MovieModel.fromJson).toList();
  }

  Future<MovieModel> fetchMovieDetail(String slug) async {
    final res = await api.getMovieDetail(slug);
    return MovieModel.fromJson(Map<String, dynamic>.from(res['data'] as Map));
  }

  Future<List<BranchModel>> fetchBranches({int? movieId}) async {
    final res = await api.getBranches(movieId: movieId);
    final list = (res['data'] as List?) ?? const [];
    return list
        .whereType<Map>()
        .map((e) => BranchModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<ShowtimeModel>> fetchShowtimes({
    int? movieId,
    int? branchId,
    String? date,
    int perPage = 50,
  }) async {
    final res = await api.getShowtimes(
      movieId: movieId,
      branchId: branchId,
      date: date,
      perPage: perPage,
    );
    final list = (res['data'] as List?) ?? const [];
    return list
        .whereType<Map>()
        .map((e) => ShowtimeModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<SeatMapData> fetchSeatMap(int showtimeId) async {
    final res = await api.getShowtimeSeats(showtimeId);
    return SeatMapData.fromJson(Map<String, dynamic>.from(res['data'] as Map));
  }
}
