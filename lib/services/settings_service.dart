import 'package:shared_preferences/shared_preferences.dart';

/// Service for managing application settings with persistent storage.
class SettingsService {
  static const String _darkModeKey = 'app_dark_mode';
  static const String _currencyKey = 'app_currency';
  static const String _notificationExpirationKey = 'app_notify_expiration';
  static const String _notificationStockKey = 'app_notify_stock';
  static const String _notificationBudgetKey = 'app_notify_budget';
  static const String _languageKey = 'app_language';

  late SharedPreferences _prefs;

  /// Initialize the settings service
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  /// Get dark mode preference
  bool getDarkMode() {
    return _prefs.getBool(_darkModeKey) ?? false;
  }

  /// Set dark mode preference
  Future<void> setDarkMode(bool isDark) async {
    await _prefs.setBool(_darkModeKey, isDark);
  }

  /// Get currency setting
  String getCurrency() {
    return _prefs.getString(_currencyKey) ?? 'PHP';
  }

  /// Set currency setting
  Future<void> setCurrency(String currency) async {
    await _prefs.setString(_currencyKey, currency);
  }

  /// Get expiration notification preference
  bool getExpirationNotifications() {
    return _prefs.getBool(_notificationExpirationKey) ?? true;
  }

  /// Set expiration notification preference
  Future<void> setExpirationNotifications(bool enabled) async {
    await _prefs.setBool(_notificationExpirationKey, enabled);
  }

  /// Get low stock notification preference
  bool getStockNotifications() {
    return _prefs.getBool(_notificationStockKey) ?? true;
  }

  /// Set low stock notification preference
  Future<void> setStockNotifications(bool enabled) async {
    await _prefs.setBool(_notificationStockKey, enabled);
  }

  /// Get budget notification preference
  bool getBudgetNotifications() {
    return _prefs.getBool(_notificationBudgetKey) ?? true;
  }

  /// Set budget notification preference
  Future<void> setBudgetNotifications(bool enabled) async {
    await _prefs.setBool(_notificationBudgetKey, enabled);
  }

  /// Get language setting
  String getLanguage() {
    return _prefs.getString(_languageKey) ?? 'en';
  }

  /// Set language setting
  Future<void> setLanguage(String language) async {
    await _prefs.setString(_languageKey, language);
  }

  /// Get all settings as a map
  Map<String, dynamic> getAllSettings() {
    return {
      'darkMode': getDarkMode(),
      'currency': getCurrency(),
      'expirationNotifications': getExpirationNotifications(),
      'stockNotifications': getStockNotifications(),
      'budgetNotifications': getBudgetNotifications(),
      'language': getLanguage(),
    };
  }

  /// Clear all settings (reset to defaults)
  Future<void> clearAllSettings() async {
    await _prefs.clear();
  }

  /// Remove specific setting
  Future<void> removeSetting(String key) async {
    await _prefs.remove(key);
  }
}
