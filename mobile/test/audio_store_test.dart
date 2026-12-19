import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mate_generous/api/api_client.dart';
import 'package:mate_generous/api/cache_store.dart';
import 'package:mate_generous/audio/audio_controller.dart';
import 'package:mate_generous/audio/audio_store.dart';
import 'package:mate_generous/screens/listen_screen.dart';
import 'package:mate_generous/state/app_state.dart';
import 'package:mate_generous/theme/palette.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const kesha = {'id': 1, 'name': 'Kesha la Usiku', 'name_en': 'Kesha la Usiku', 'slug': 'kesha-la-usiku', 'icon': 'cross'};

Map<String, dynamic> audioCard(int i, {bool locked = false}) => {
      'id': i,
      'slug': 'sauti-$i',
      'title': 'Sauti $i',
      'kind': 'audio',
      'category': kesha,
      'series': null,
      'author': {'name': 'Mch.'},
      'has_audio': true,
      'audio_duration_seconds': 120,
      'access_level': locked ? 'premium' : 'free',
      'is_locked': locked,
      'publish_at': DateTime.now().toIso8601String(),
    };

/// 12 free audio (newest first) and one locked one in between.
final items = [audioCard(1), audioCard(99, locked: true), for (var i = 2; i <= 12; i++) audioCard(i)];

class Net {
  bool online = true;
  final asked = <String>[];

  http.Client get client => MockClient((req) async {
        asked.add(req.url.path);
        if (!online) throw http.ClientException('no network');
        final path = req.url.path;
        if (path == '/api/contents/') return _json({'results': items, 'next': null});
        final m = RegExp(r'^/api/contents/([^/]+)/audio/$').firstMatch(path);
        if (m != null) return _json({'url': 'https://files.test/${m[1]}.mp3'});
        if (path.startsWith('/files/') || req.url.host == 'files.test') return http.Response.bytes(utf8.encode('MP3:$path'), 200);
        return http.Response('{"detail":"Not found"}', 404);
      });

  static http.Response _json(Object body) =>
      http.Response.bytes(utf8.encode(jsonEncode(body)), 200, headers: {'content-type': 'application/json; charset=utf-8'});
}

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('kesha_audio'));
  tearDown(() => dir.deleteSync(recursive: true));

  AudioStore storeFor(Net net, {CacheStore? cache}) {
    final client = net.client;
    final api = ApiClient(baseUrl: 'https://api.test', cache: cache ?? MemoryCacheStore(), client: client);
    return AudioStore(api, client: client, folder: () async => dir);
  }

  test('the 10 newest audio the reader may open are saved on the phone, locked ones are skipped', () async {
    final net = Net();
    final store = storeFor(net);
    await store.syncLatest();

    expect(store.wanted, [for (var i = 1; i <= 10; i++) 'sauti-$i']);
    expect(store.has('sauti-1') && store.has('sauti-10'), isTrue);
    expect(store.has('sauti-11'), isFalse, reason: 'only the newest 10 are downloaded by themselves');
    expect(store.has('sauti-99'), isFalse, reason: 'locked audio is never downloaded');
    expect(store.missing, 0);
    expect(await File('${dir.path}/sauti-3.audio').readAsString(), contains('sauti-3'));
    expect(dir.listSync().where((f) => f.path.endsWith('.part')), isEmpty);

    // Next sync downloads nothing again; a new install of the store sees the files.
    net.asked.clear();
    await store.syncLatest();
    expect(net.asked.where((p) => p.endsWith('.mp3')), isEmpty);
    final again = storeFor(net);
    await again.init();
    expect(again.has('sauti-7'), isTrue);
    expect((await again.file('sauti-7'))!.path, endsWith('sauti-7.audio'));
  });

  test('offline: nothing breaks, the store says so, and it finishes when the network is back', () async {
    final net = Net();
    final cache = MemoryCacheStore();
    final store = storeFor(net, cache: cache);
    // The list was saved earlier, but the audio never downloaded.
    await store.api.contents(audioOnly: true);
    net.online = false;
    await store.syncLatest();
    expect(store.offline, isTrue);
    expect(store.missing, 10);
    expect(dir.listSync(), isEmpty);

    net.online = true;
    await store.syncLatest();
    expect(store.offline, isFalse);
    expect(store.missing, 0);
  });

  test('an audio played once is kept for next time', () async {
    final store = storeFor(Net());
    expect(await store.download('sauti-12'), isTrue);
    expect(store.has('sauti-12'), isTrue);
  });

  testWidgets('listen tab: saved audio is marked, and offline it asks to turn the internet on', (tester) async {
    SharedPreferences.setMockInitialValues({'lang': 'sw'});
    final net = Net();
    final store = storeFor(net);
    await tester.runAsync(() async {
      await store.download('sauti-1');
      await store.api.contents(audioOnly: true);
      net.online = false;
      await store.syncLatest();
    });
    final state = AppState(store.api)..lang = 'sw';
    tester.view.physicalSize = const Size(390 * 3, 2600 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: state),
        ChangeNotifierProvider(create: (_) => AudioController(store.api, store: store)),
      ],
      child: MaterialApp(theme: AppTheme.of(Palette.dark, Brightness.dark), home: const ListenTab()),
    ));
    await tester.pumpAndSettle();

    expect(find.textContaining('Iko kwenye simu'), findsOneWidget);
    expect(find.text('Audio 9 bado hazijapakuliwa. Washa intaneti ili zipakuliwe.'), findsOneWidget);
  });

  testWidgets('first run with no internet: the app asks to turn the internet on to download', (tester) async {
    SharedPreferences.setMockInitialValues({'lang': 'sw'});
    final net = Net()..online = false;
    final store = storeFor(net);
    final state = AppState(store.api)..lang = 'sw';
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: state),
        ChangeNotifierProvider(create: (_) => AudioController(store.api, store: store)),
      ],
      child: MaterialApp(theme: AppTheme.of(Palette.dark, Brightness.dark), home: const ListenTab()),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Washa intaneti'), findsOneWidget);
    expect(find.textContaining('kupakua jumbe na audio'), findsOneWidget);
    expect(find.text('Jaribu tena'), findsOneWidget);
  });
}
