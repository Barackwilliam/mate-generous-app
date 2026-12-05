import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../i18n/strings.dart';
import '../reminder/reminder.dart';

/// App-wide state: who is signed in, language and reading preferences.
class AppState extends ChangeNotifier {
  AppState(this.api, {this.reminder = const NightlyReminder()});

  final ApiClient api;
  final NightlyReminder reminder;

  /// The nightly Kesha reminder: on by default at 21:00.
  bool reminderOn = true;
  int reminderHour = NightlyReminder.defaultHour;
  int reminderMinute = NightlyReminder.defaultMinute;
  AppUser? user;
  ThemeMode themeMode = ThemeMode.dark;
  double fontScale = 1.0;
  String lang = 'sw';

  /// "standard", "premium", or null (free). Used for member-only features such as sharing.
  String? tier;
  bool get isMember => tier != null;

  /// The reader keeps its own look: cream paper by default, as in the design.
  bool readerLight = true;

  static const minFont = 0.85;
  static const maxFont = 1.6;

  bool get isSignedIn => api.isSignedIn;
  S get s => S(lang);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    themeMode = ThemeMode.values[prefs.getInt('themeMode') ?? ThemeMode.dark.index];
    fontScale = prefs.getDouble('fontScale') ?? 1.0;
    lang = prefs.getString('lang') ?? 'sw';
    readerLight = prefs.getBool('readerLight') ?? true;
    reminderOn = prefs.getBool('reminderOn') ?? true;
    reminderHour = prefs.getInt('reminderHour') ?? NightlyReminder.defaultHour;
    reminderMinute = prefs.getInt('reminderMinute') ?? NightlyReminder.defaultMinute;
    _applyReminder();
    await api.loadTokens();
    if (api.isSignedIn) {
      try {
        user = await api.me();
      } catch (_) {
        // Offline at start-up: stay signed in and try again later.
      }
      await refreshAccess();
    }
    notifyListeners();
  }

  Future<void> setLang(String value) async {
    lang = value == 'en' ? 'en' : 'sw';
    notifyListeners();
    _applyReminder(); // the notification speaks the chosen language
    (await SharedPreferences.getInstance()).setString('lang', lang);
  }

  Future<void> _applyReminder() =>
      reminder.apply(enabled: reminderOn, hour: reminderHour, minute: reminderMinute, s: s);

  /// Turns the reminder on or off, or moves it. Turning it on asks Android
  /// for permission to notify; returns false when notifications are blocked.
  Future<bool> setReminder({bool? on, int? hour, int? minute}) async {
    reminderOn = on ?? reminderOn;
    reminderHour = hour ?? reminderHour;
    reminderMinute = minute ?? reminderMinute;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('reminderOn', reminderOn);
    await prefs.setInt('reminderHour', reminderHour);
    await prefs.setInt('reminderMinute', reminderMinute);
    await _applyReminder();
    return reminderOn ? reminder.requestPermission() : true;
  }

  /// On first launch, ask once for permission so the default reminder can show.
  Future<void> askReminderPermissionOnce() async {
    final prefs = await SharedPreferences.getInstance();
    if (!reminderOn || (prefs.getBool('reminderAsked') ?? false)) return;
    await prefs.setBool('reminderAsked', true);
    await reminder.requestPermission();
  }

  Future<void> setReaderLight(bool value) async {
    readerLight = value;
    notifyListeners();
    (await SharedPreferences.getInstance()).setBool('readerLight', value);
  }

  /// Re-read the user's plan (after sign-in, or when a screen needs it).
  Future<void> refreshAccess() async {
    if (!api.isSignedIn) {
      tier = null;
      return;
    }
    try {
      tier = (await api.access()).tier;
      notifyListeners();
    } catch (_) {}
  }

  /// Download the essentials in the background (first run, and after sign-in).
  void syncInBackground() => api.prefetch().catchError((_) {});

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    notifyListeners();
    (await SharedPreferences.getInstance()).setInt('themeMode', mode.index);
  }

  Future<void> setFontScale(double value) async {
    fontScale = value.clamp(minFont, maxFont);
    notifyListeners();
    (await SharedPreferences.getInstance()).setDouble('fontScale', fontScale);
  }

  Future<void> login(String identifier, String password) async {
    user = await api.login(identifier, password);
    notifyListeners();
    await refreshAccess();
    syncInBackground();
  }

  Future<void> register({required String fullName, required String email, String? phone, required String password}) async {
    user = await api.register(fullName: fullName, email: email, phone: phone, password: password);
    notifyListeners();
    await refreshAccess();
    syncInBackground();
  }

  Future<void> resetPassword(String identifier, String code, String newPassword) async {
    user = await api.resetPassword(identifier, code, newPassword);
    notifyListeners();
    await refreshAccess();
    syncInBackground();
  }

  Future<void> updateProfile({required String fullName, String? phone}) async {
    user = await api.updateMe(fullName: fullName, phone: phone);
    notifyListeners();
  }

  /// Deletes the account on the server (password required), then signs out.
  Future<void> deleteAccount(String password) async {
    await api.deleteAccount(password);
    await signOut();
  }

  Future<void> signOut() async {
    await api.signOut();
    user = null;
    tier = null;
    notifyListeners();
    syncInBackground();
  }
}

extension AppStateX on BuildContext {
  /// The words in the current language. Rebuilds when the language changes.
  S get s => S(select<AppState, String>((a) => a.lang));
}
