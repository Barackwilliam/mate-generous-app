import 'package:flutter/services.dart';

import '../i18n/strings.dart';

/// The nightly "Kesha la Usiku" reminder. The alarm and the notification live
/// in Android (MainActivity.kt / Reminder.kt); this only hands them the time
/// and the words in the user's language. Where there is no Android side
/// (tests, other platforms) every call quietly does nothing.
class NightlyReminder {
  const NightlyReminder([this._channel = const MethodChannel('kesha/reminder')]);
  final MethodChannel _channel;

  static const defaultHour = 21;
  static const defaultMinute = 0;

  Future<T?> _call<T>(String method, [Object? args]) async {
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<void> apply({required bool enabled, required int hour, required int minute, required S s}) =>
      _call<void>('set', {
        'enabled': enabled,
        'hour': hour,
        'minute': minute,
        'title': s.reminderTitle,
        'bodies': s.reminderBodies,
        'channel': s.reminderChannel,
      });

  /// Asks Android 13+ for permission to notify. True when notifications may show.
  Future<bool> requestPermission() async => await _call<bool>('requestPermission') ?? true;

  Future<bool> canNotify() async => await _call<bool>('canNotify') ?? true;

  Future<void> showNow() => _call<void>('showNow');
}
