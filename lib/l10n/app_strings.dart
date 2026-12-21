class AppStrings {
  final bool isAr;
  const AppStrings(this.isAr);

  String get appName => isAr ? 'أفيو درايف' : 'Aveo Drive';
  String get control => isAr ? 'التحكم' : 'Control';
  String get connect => isAr ? 'اتصال' : 'Connect';
  String get phone => isAr ? 'الهاتف' : 'Phone';
  String get apps => isAr ? 'التطبيقات' : 'Apps';
  String get service => isAr ? 'الصيانة' : 'Service';
  String get settings => isAr ? 'الإعدادات' : 'Settings';

  String get carPlay => isAr ? 'كاربلاي' : 'CarPlay';
  String get obd => isAr ? 'أو بي دي' : 'OBD';
  String get obdOn => isAr ? 'متصل' : 'OBD ON';
  String get day => isAr ? 'نهاري' : 'Day';
  String get night => isAr ? 'ليلي' : 'Night';
  String get theme => isAr ? 'الثيم' : 'Theme';

  String get coolant => isAr ? 'الحرارة' : 'COOLANT';
  String get odometer => isAr ? 'العداد' : 'ODOMETER';
  String get battery => isAr ? 'البطارية' : 'BATTERY';
  String get load => isAr ? 'الحمل' : 'LOAD';

  String get mediaSync => isAr ? 'الميديا' : 'Media Sync';
  String get resetApps => isAr ? 'ضبط التطبيق' : 'Reset Apps';
  String get launcher => isAr ? 'اللانشر' : 'Launcher';
  String get obdReport => isAr ? 'تقرير OBD' : 'OBD Report';
  String get language => isAr ? 'اللغة' : 'Language';
  String get switchLangLabel => isAr ? 'English' : 'العربية';

  String get serviceTitle => isAr ? 'الصيانة والتنبيهات' : 'Car Service & Smart Alerts';
  String get oil => isAr ? 'الزيت والفلتر' : 'Engine Oil & Filter';
  String get airFilter => isAr ? 'فلاتر الهواء والتكييف' : 'Air & Cabin Filters';
  String get spark => isAr ? 'البوجيهات' : 'Spark Plugs';
  String get brakes => isAr ? 'تيل الفرامل' : 'Brake Pads';
  String get belt => isAr ? 'سير الكاتينة' : 'Timing Belt Kit';

  String get reset => isAr ? 'تصفير' : 'Reset';
  String get save => isAr ? 'حفظ' : 'Save';
  String get cancel => isAr ? 'إلغاء' : 'Cancel';
  String get dismiss => isAr ? 'إغلاق' : 'Dismiss';
  String get openService => isAr ? 'فتح الصيانة' : 'Open Service';
  String get overdue => isAr ? 'متأخر!' : 'OVERDUE';
  String get criticalAlert => isAr ? 'تحذير هام' : 'CRITICAL ALERT';
  String get serviceReminder => isAr ? 'تنبيه صيانة' : 'SERVICE REMINDER';
}
