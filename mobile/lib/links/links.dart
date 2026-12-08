import 'package:flutter/services.dart';

/// Opens email, phone and WhatsApp links with the phone's own apps
/// (MainActivity.kt, channel "kesha/links"). False when nothing could open it,
/// so the caller can offer to copy the text instead.
class Links {
  const Links([this._channel = const MethodChannel('kesha/links')]);
  final MethodChannel _channel;

  Future<bool> open(String url) async {
    try {
      return await _channel.invokeMethod<bool>('open', {'url': url}) ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  static String email(String address) => 'mailto:$address';

  static String phone(String number) => 'tel:${number.replaceAll(RegExp(r'[^0-9+]'), '')}';

  /// wa.me wants the full international number without "+": 0712… becomes 255712….
  static String whatsapp(String number) {
    var digits = number.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('0')) digits = '255${digits.substring(1)}';
    return 'https://wa.me/$digits';
  }
}
