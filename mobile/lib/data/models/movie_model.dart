class GenreModel {
  final int id;
  final String slug;
  final String name;
  final String? nameKm;

  const GenreModel({
    required this.id,
    required this.slug,
    required this.name,
    this.nameKm,
  });

  factory GenreModel.fromJson(Map<String, dynamic> json) => GenreModel(
        id: (json['id'] as num?)?.toInt() ?? 0,
        slug: (json['slug'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        nameKm: json['name_km']?.toString(),
      );
}

class MovieModel {
  final int id;
  final String slug;
  final String title;
  final String? titleKm;
  final String? synopsis;
  final int durationMinutes;
  final String ageRating;
  final String language;
  final String? subtitleLanguage;
  final String? releaseDate;
  final String? posterUrl;
  final String? backdropUrl;
  final String? trailerUrl;
  final String status;
  final List<GenreModel> genres;

  const MovieModel({
    required this.id,
    required this.slug,
    required this.title,
    this.titleKm,
    this.synopsis,
    required this.durationMinutes,
    required this.ageRating,
    this.language = 'English',
    this.subtitleLanguage,
    this.releaseDate,
    this.posterUrl,
    this.backdropUrl,
    this.trailerUrl,
    required this.status,
    this.genres = const [],
  });

  factory MovieModel.fromJson(Map<String, dynamic> json) => MovieModel(
        id: (json['id'] as num?)?.toInt() ?? 0,
        slug: (json['slug'] ?? '').toString(),
        title: (json['title'] ?? '').toString(),
        titleKm: json['title_km']?.toString(),
        synopsis: json['synopsis']?.toString(),
        durationMinutes: (json['duration_minutes'] as num?)?.toInt() ?? 0,
        ageRating: (json['age_rating'] ?? 'PG-13').toString(),
        language: (json['language'] ?? 'English').toString(),
        subtitleLanguage: json['subtitle_language']?.toString(),
        releaseDate: json['release_date']?.toString(),
        posterUrl: json['poster_url']?.toString(),
        backdropUrl: json['backdrop_url']?.toString(),
        trailerUrl: json['trailer_url']?.toString(),
        status: (json['status'] ?? 'NOW_SHOWING').toString(),
        genres: (json['genres'] as List?)
                ?.whereType<Map>()
                .map((g) => GenreModel.fromJson(Map<String, dynamic>.from(g)))
                .toList() ??
            const [],
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'slug': slug,
        'title': title,
        'title_km': titleKm,
        'synopsis': synopsis,
        'duration_minutes': durationMinutes,
        'age_rating': ageRating,
        'language': language,
        'subtitle_language': subtitleLanguage,
        'release_date': releaseDate,
        'poster_url': posterUrl,
        'backdrop_url': backdropUrl,
        'trailer_url': trailerUrl,
        'status': status,
      };
}
