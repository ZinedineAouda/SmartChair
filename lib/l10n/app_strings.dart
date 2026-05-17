class AppStrings {
  static String get(String key, {String lang = 'en'}) {
    final isAr = lang == 'ar';
    switch (key) {
      case 'app_title': return isAr ? 'كرسي الذكاء' : 'Smart Chair';
      case 'dashboard': return isAr ? 'لوحة القيادة' : 'Dashboard';
      default: return key;
    }
  }
}