import '../../core/storage/ticket_cache_service.dart';
import '../models/ticket_model.dart';
import '../providers/cineflow_api_provider.dart';

class TicketRepository {
  final CineflowApiProvider api;
  final TicketCacheService cache;

  TicketRepository({required this.api, required this.cache});

  Future<List<TicketModel>> fetchTickets() async {
    final res = await api.getTickets();
    final list = (res['data'] as List?) ?? const [];
    final tickets = list
        .whereType<Map>()
        .map((e) => TicketModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    await cache.saveTicketsJson(tickets.map((t) => t.toJson()).toList());
    return tickets;
  }

  Future<List<TicketModel>> loadCachedTicketsOffline() async {
    final raw = await cache.loadTicketsJson();
    return raw.map(TicketModel.fromJson).toList();
  }

  Future<TicketModel> fetchTicketDetail(String ticketCode) async {
    final res = await api.getTicketDetail(ticketCode);
    return TicketModel.fromJson(Map<String, dynamic>.from(res['data'] as Map));
  }

  Future<List<AppNotificationModel>> fetchNotifications() async {
    final res = await api.getNotifications();
    final list = (res['data'] as List?) ?? const [];
    return list
        .whereType<Map>()
        .map((e) => AppNotificationModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> markNotificationRead(int id) => api.markNotificationRead(id);
}
