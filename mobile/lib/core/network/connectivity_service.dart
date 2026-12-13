import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';

class ConnectivityService extends GetxService {
  final isOnline = true.obs;

  Future<ConnectivityService> init() async {
    try {
      final results = await Connectivity().checkConnectivity();
      isOnline.value = !results.contains(ConnectivityResult.none);
      Connectivity().onConnectivityChanged.listen((results) {
        isOnline.value = !results.contains(ConnectivityResult.none);
      });
    } catch (_) {
      isOnline.value = true;
    }
    return this;
  }
}
