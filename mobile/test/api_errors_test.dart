import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mate_generous/api/api_client.dart';
import 'package:mate_generous/api/cache_store.dart';
import 'package:mate_generous/widgets/common.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// "No internet" must only be shown when the phone really has none, not
/// when our free server is asleep or restarting.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<ApiException> fail(http.Client client, {Future<bool> Function()? hasInternet}) async {
    final api = ApiClient(baseUrl: 'https://api.test', cache: MemoryCacheStore(), client: client, hasInternet: hasInternet);
    try {
      await api.me();
    } on ApiException catch (e) {
      return e;
    }
    throw StateError('expected a failure');
  }

  final unreachable = MockClient((_) async => throw http.ClientException('Connection failed'));

  test('a server that cannot be reached on a working connection is not "no internet"', () async {
    final e = await fail(unreachable, hasInternet: () async => true);
    expect(isOffline(e), isFalse);
    expect(isServerBusy(e), isTrue);
  });

  test('no connection at all is still "no internet"', () async {
    final e = await fail(unreachable, hasInternet: () async => false);
    expect(isOffline(e), isTrue);
  });

  test('the HTML page Render shows while starting counts as a busy server', () async {
    final e = await fail(MockClient((_) async => http.Response('<html>Service waking up</html>', 503)));
    expect(isServerBusy(e), isTrue);
    expect(isOffline(e), isFalse);
  });
}
