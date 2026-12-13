import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/storage_keys.dart';

/// Persists confirmed E-Tickets & discovery previews locally so customers can
/// present QR codes cleanly in offline cinema lobbies without internet.
class TicketCacheService {
  Future<void> saveTicketsJson(List<Map<String, dynamic>> tickets) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(StorageKeys.cachedTicketsJson, jsonEncode(tickets));
  }

  Future<List<Map<String, dynamic>>> loadTicketsJson() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(StorageKeys.cachedTicketsJson);
    if (raw == null || raw.isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is List) {
      return decoded.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return const [];
  }

  Future<void> saveMoviesJson(List<Map<String, dynamic>> movies) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(StorageKeys.cachedMoviesJson, jsonEncode(movies));
  }

  Future<List<Map<String, dynamic>>> loadMoviesJson() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(StorageKeys.cachedMoviesJson);
    if (raw == null || raw.isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is List) {
      return decoded.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return const [];
  }
}
