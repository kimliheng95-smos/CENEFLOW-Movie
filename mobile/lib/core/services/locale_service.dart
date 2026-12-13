import 'package:get/get.dart';
import '../config/app_config.dart';

class LocaleService extends GetxService {
  final lang = 'km'.obs;

  bool get isKhmer => lang.value == 'km';

  void setLanguage(String code) {
    lang.value = code == 'en' ? 'en' : 'km';
  }

  void toggleLanguage() {
    lang.value = isKhmer ? 'en' : 'km';
  }

  String tr(String en, String km) => isKhmer ? km : en;

  // Navigation tabs
  String get navHome => tr('Home', 'ទំព័រដើម');
  String get navOffers => tr('Offers', 'ការផ្ដល់ជូន');
  String get navCinemas => tr('Cinemas', 'ទីតាំង');
  String get navTickets => tr('Tickets', 'សំបុត្រ');
  String get navMore => tr('More', 'ផ្សេងៗទៀត');

  // Home & Discovery
  String get nowShowing => tr('Now Showing', 'កំពុងចាក់បញ្ចាំង');
  String get comingSoon => tr('Coming Soon', 'ចាក់បញ្ចាំងឆាប់ៗ');
  String get buyTicket => tr('Buy Ticket', 'ទិញសំបុត្រ');
  String get allShowing => tr('All Showing', 'ការបង្ហាញទាំងអស់');
  String get allCinemas => tr('All Cinemas', 'ទីតាំងទាំងអស់');
  String get searchMovies => tr('Search movies...', 'ស្វែងរកភាពយន្ត...');
  String get searchCinemas => tr('Search cinema...', 'ស្វែងរករោងកុន...');

  // Movie Details
  String get genre => tr('Genre', 'ប្រភេទ');
  String get duration => tr('Duration', 'រយៈពេល');
  String get release => tr('Release', 'ចេញផ្សាយ');
  String get classification => tr('Rating', 'ការចាត់ថ្នាក់');

  // Seat Map & Checkout
  String get selectedSeats => tr('Selected Seats', 'កៅអីដែលបានជ្រើសរើស');
  String get summary => tr('Summary', 'សង្ខេប');
  String get btnContinue => tr('Continue', 'បន្ត');

  // Account & More
  String get accountTitle => tr('Account', 'គណនី');
  String get signIn => tr('Sign In', 'ចូល');
  String get register => tr('Register', 'ចុះឈ្មោះ');
  String get languageLabel => tr('Language', 'ភាសា');
  String get currentLanguageName => isKhmer ? 'ភាសាខ្មែរ' : 'English';
  String get notificationsLabel => tr('Notifications', 'ការជូនដំណឹង');
  String get bookingHistoryLabel => tr('Booking History', 'ប្រវត្តិការកក់');
  String get signOut => tr('Sign Out', 'ចាកចេញ');

  String weekdayLabel(DateTime localDate, int offsetFromToday) {
    if (offsetFromToday == 0) return tr('Today', 'ថ្ងៃនេះ');
    const enDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const kmDays = ['ចន្ទ', 'អង្គារ', 'ពុធ', 'ព្រហ', 'សុក្រ', 'សៅរ៍', 'អាទិត្យ'];
    final idx = (localDate.weekday - 1).clamp(0, 6);
    return isKhmer ? kmDays[idx] : enDays[idx];
  }

  String monthShort(int month) {
    const enMonths = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    const kmMonths = ['មករា', 'កុម្ភៈ', 'មីនា', 'មេសា', 'ឧសភា', 'មិថុនា', 'កក្កដា', 'សីហា', 'កញ្ញា', 'តុលា', 'វិច្ឆិកា', 'ធ្នូ'];
    final idx = (month - 1).clamp(0, 11);
    return isKhmer ? kmMonths[idx] : enMonths[idx];
  }

  String formatReleaseDate(String? isoDate) {
    if (isoDate == null || isoDate.isEmpty) return '';
    final dt = DateTime.tryParse(isoDate);
    if (dt == null) return isoDate;
    return '${dt.day.toString().padLeft(2, '0')} ${monthShort(dt.month)}, ${dt.year}';
  }

  DateTime phnomPenhNow() =>
      DateTime.now().toUtc().add(const Duration(hours: AppConfig.phnomPenhUtcOffsetHours));
}
