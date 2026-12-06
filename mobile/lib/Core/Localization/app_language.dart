import 'package:flutter/material.dart';
import 'app_strings.dart';

/// App-wide language state supporting instant switching between English ('en')
/// and Urdu ('ur') with RTL layout support.
class AppLanguageController extends ChangeNotifier {
  AppLanguageController._();

  static final AppLanguageController instance = AppLanguageController._();

  String _languageCode = 'en';

  String get languageCode => _languageCode;
  bool get isUrdu => _languageCode == 'ur';
  Locale get locale => Locale(_languageCode);
  TextDirection get textDirection =>
      isUrdu ? TextDirection.rtl : TextDirection.ltr;

  void setLanguage(String code) {
    final normalized = code == 'ur' ? 'ur' : 'en';
    if (_languageCode == normalized) return;
    _languageCode = normalized;
    notifyListeners();
  }

  void toggle() {
    setLanguage(isUrdu ? 'en' : 'ur');
  }
}

class AppLanguageScope extends InheritedNotifier<AppLanguageController> {
  const AppLanguageScope({
    super.key,
    required AppLanguageController notifier,
    required super.child,
  }) : super(notifier: notifier);

  static AppLanguageController of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<AppLanguageScope>()
          ?.notifier ??
      AppLanguageController.instance;
}

extension AppLocalizationContext on BuildContext {
  AppLanguageController get language => AppLanguageScope.of(this);
  bool get isUrdu => language.isUrdu;

  String l10n(String en, String ur) => isUrdu ? ur : en;

  String money(dynamic amount) => AppStrings.formatMoney(amount, isUrdu: isUrdu);

  String unitLabel(dynamic unit) =>
      AppStrings.unit(unit?.toString() ?? '', isUrdu: isUrdu);
}
