class TicketModel {
  final int id;
  final String ticketCode;
  final String? bookingCode;
  final String status;
  final String seats;
  final String? qrPayload;
  final String? issuedAtUtc;
  final String? checkedInAtUtc;
  final String? movieTitle;
  final String? posterUrl;
  final String? theaterName;
  final String? screenType;
  final String? branchName;
  final String? branchAddress;
  final String? startsAtUtc;

  const TicketModel({
    required this.id,
    required this.ticketCode,
    this.bookingCode,
    required this.status,
    required this.seats,
    this.qrPayload,
    this.issuedAtUtc,
    this.checkedInAtUtc,
    this.movieTitle,
    this.posterUrl,
    this.theaterName,
    this.screenType,
    this.branchName,
    this.branchAddress,
    this.startsAtUtc,
  });

  factory TicketModel.fromJson(Map<String, dynamic> json) {
    final st = json['showtime'] as Map?;
    return TicketModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      ticketCode: (json['ticket_code'] ?? '').toString(),
      bookingCode: json['booking_code']?.toString(),
      status: (json['status'] ?? 'ACTIVE').toString(),
      seats: (json['seats'] ?? '').toString(),
      qrPayload: json['qr_payload']?.toString(),
      issuedAtUtc: json['issued_at']?.toString(),
      checkedInAtUtc: json['checked_in_at']?.toString(),
      movieTitle: st?['movie_title']?.toString(),
      posterUrl: st?['poster_url']?.toString(),
      theaterName: st?['theater_name']?.toString(),
      screenType: st?['screen_type']?.toString(),
      branchName: st?['branch_name']?.toString(),
      branchAddress: st?['branch_address']?.toString(),
      startsAtUtc: st?['starts_at_utc']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'ticket_code': ticketCode,
        'booking_code': bookingCode,
        'status': status,
        'seats': seats,
        'qr_payload': qrPayload,
        'issued_at': issuedAtUtc,
        'checked_in_at': checkedInAtUtc,
        'showtime': {
          'movie_title': movieTitle,
          'poster_url': posterUrl,
          'theater_name': theaterName,
          'screen_type': screenType,
          'branch_name': branchName,
          'branch_address': branchAddress,
          'starts_at_utc': startsAtUtc,
        },
      };
}

class AppNotificationModel {
  final int id;
  final String type;
  final String title;
  final String body;
  final String? readAtUtc;
  final String? createdAtUtc;

  const AppNotificationModel({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    this.readAtUtc,
    this.createdAtUtc,
  });

  factory AppNotificationModel.fromJson(Map<String, dynamic> json) =>
      AppNotificationModel(
        id: (json['id'] as num?)?.toInt() ?? 0,
        type: (json['type'] ?? '').toString(),
        title: (json['title'] ?? '').toString(),
        body: (json['body'] ?? '').toString(),
        readAtUtc: json['read_at']?.toString(),
        createdAtUtc: json['created_at']?.toString(),
      );
}
