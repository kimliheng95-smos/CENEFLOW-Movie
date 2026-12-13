import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/network/api_exception.dart';
import '../../data/models/seat_model.dart';
import '../../data/repositories/booking_repository.dart';
import '../../data/repositories/cinema_repository.dart';
import '../../routes/app_routes.dart';
import '../auth/auth_controller.dart';

class SeatMapController extends GetxController {
  final CinemaRepository cinemaRepo;
  final BookingRepository bookingRepo;
  final int showtimeId;

  SeatMapController({
    required this.cinemaRepo,
    required this.bookingRepo,
    required this.showtimeId,
  });

  final isLoading = true.obs;
  final isSubmitting = false.obs;
  final errorMessage = RxnString();
  final errorIsNoInternet = false.obs;
  final conflictSeats = <String>[].obs;

  final seatMap = Rxn<SeatMapData>();
  final selectedSeatIds = <int>{}.obs;

  @override
  void onInit() {
    super.onInit();
    loadSeatMap();
  }

  Future<void> loadSeatMap() async {
    isLoading.value = true;
    errorMessage.value = null;
    errorIsNoInternet.value = false;
    try {
      final data = await cinemaRepo.fetchSeatMap(showtimeId);
      seatMap.value = data;
      // Drop any local selections that are no longer selectable
      final availableIds = data.seats.where((s) => s.isSelectable).map((s) => s.seatId).toSet();
      selectedSeatIds.removeWhere((id) => !availableIds.contains(id));
    } on ApiException catch (e) {
      errorMessage.value = e.message;
      errorIsNoInternet.value = e.type == ApiErrorType.noInternet;
    } finally {
      isLoading.value = false;
    }
  }

  void toggleSeat(SeatModel seat) {
    if (!seat.isSelectable) return;
    conflictSeats.clear();
    if (selectedSeatIds.contains(seat.seatId)) {
      selectedSeatIds.remove(seat.seatId);
    } else {
      if (selectedSeatIds.length >= 8) {
        Get.snackbar('Seat Limit', 'Maximum 8 seats per booking.',
            snackPosition: SnackPosition.TOP);
        return;
      }
      selectedSeatIds.add(seat.seatId);
    }
  }

  List<SeatModel> get selectedSeats {
    final all = seatMap.value?.seats ?? const <SeatModel>[];
    return all.where((s) => selectedSeatIds.contains(s.seatId)).toList();
  }

  double get subtotalUsd => selectedSeats.fold(0.0, (sum, s) => sum + s.priceUsd);

  int get subtotalKhr => selectedSeats.fold(0, (sum, s) => sum + s.priceKhr);

  Future<void> holdAndProceed() async {
    if (selectedSeatIds.isEmpty || isSubmitting.value) return;

    final auth = Get.find<AuthController>();
    if (!auth.isLoggedIn) {
      Get.snackbar('Sign In Required', 'Please sign in to hold seats for 5 minutes.');
      Get.toNamed(AppRoutes.login);
      return;
    }

    isSubmitting.value = true;
    conflictSeats.clear();
    try {
      final hold = await bookingRepo.holdSeats(showtimeId, selectedSeatIds.toList());
      Get.toNamed(AppRoutes.bookingSummary, arguments: {
        'hold': hold,
        'seatMap': seatMap.value,
      });
    } on ApiException catch (e) {
      if (e.type == ApiErrorType.seatAlreadyReserved) {
        conflictSeats.assignAll(e.unavailableSeats);
        Get.snackbar(
          'Seat Already Reserved',
          'Seat(s) ${e.unavailableSeats.join(', ')} were just taken. Map refreshed.',
          backgroundColor: Colors.red.shade900,
          colorText: Colors.white,
        );
        await loadSeatMap();
      } else {
        Get.snackbar('Could Not Hold Seats', e.message,
            backgroundColor: Colors.red.shade900, colorText: Colors.white);
      }
    } finally {
      isSubmitting.value = false;
    }
  }
}
