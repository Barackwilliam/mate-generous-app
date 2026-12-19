import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mate_generous/api/api_client.dart';
import 'package:mate_generous/api/cache_store.dart';
import 'package:mate_generous/audio/audio_controller.dart';
import 'package:flutter/services.dart';
import 'package:mate_generous/links/links.dart';
import 'package:mate_generous/main.dart';
import 'package:mate_generous/reminder/reminder.dart';
import 'package:mate_generous/screens/about_screen.dart';
import 'package:mate_generous/screens/account_screen.dart';
import 'package:mate_generous/screens/auth_screen.dart';
import 'package:mate_generous/screens/membership_screen.dart';
import 'package:mate_generous/screens/privacy_screen.dart';
import 'package:mate_generous/screens/reader_screen.dart';
import 'package:mate_generous/state/app_state.dart';
import 'package:mate_generous/theme/palette.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const kesha = {'id': 1, 'name': 'Kesha la Usiku', 'name_en': 'Kesha la Usiku', 'slug': 'kesha-la-usiku', 'icon': 'cross', 'accent_color': '#F5B544'};
const unabii = {'id': 2, 'name': 'Unabii', 'name_en': 'Prophecy', 'slug': 'unabii', 'icon': 'eye', 'accent_color': '#FFB0B8'};

Map<String, dynamic> card(String slug, String title, {String access = 'free', bool locked = false, Map cat = kesha}) => {
      'id': slug.hashCode,
      'slug': slug,
      'title': title,
      'kind': 'devotional',
      'category': cat,
      'series': null,
      'author': {'name': 'Mate Generous'},
      'cover_image': null,
      'scripture_reference': 'Zaburi 30:5',
      'summary': 'Muhtasari',
      'has_audio': false,
      'access_level': access,
      'is_locked': locked,
      'read_minutes': 6,
      'publish_at': DateTime.now().toIso8601String(),
    };

Map<String, dynamic> detail(String slug, String title, {String access = 'free', bool locked = false}) => {
      ...card(slug, title, access: access, locked: locked),
      'scripture_text': 'Kilio huweza kuja kukaa usiku, lakini asubuhi huwa furaha.',
      'body': locked ? null : '<p>Mwili wa ujumbe.</p><h2>Usiku una mwisho</h2>',
      'application': locked ? null : 'Mtafute Mungu leo.',
      'prayer': locked ? null : 'Bwana, nipe tumaini.',
      'preview': locked ? 'Kipande cha bure.' : null,
      'navigation': {'previous': null, 'next': {'slug': 'kesho', 'title': 'Nuru Gizani'}},
      'share': {'excerpt': 'Kipande', 'url': 'https://example.com/m/$slug'},
    };

final routes = <String, Object>{
  '/api/home/': {
    'tonight': detail('leo', 'Kilio Hudumu Usiku Mmoja'),
    'sections': [
      {'title': 'Jumbe za karibuni', 'kind': 'latest', 'items': [card('jana', 'Mungu wa Saa Nne')]},
    ],
  },
  '/api/categories/': [
    {...kesha, 'description': 'Ibada ya kila usiku', 'is_flagship': true},
    {...unabii, 'description': 'Danieli na Ufunuo', 'is_flagship': false},
  ],
  '/api/topics/': [
    {'name': 'Tumaini', 'slug': 'tumaini'},
  ],
  '/api/contents/leo/': detail('leo', 'Kilio Hudumu Usiku Mmoja'),
  '/api/contents/funge/': detail('funge', 'Nuru Gizani', access: 'premium', locked: true),
  '/api/auth/privacy/': {'lang': 'sw', 'updated': '2026-12-07', 'url': 'https://api.test/faragha/',
      'html': '<p>Sera hii inaeleza...</p><h2>Tunachokusanya</h2><ul><li>Akaunti</li></ul>'},
  '/api/about/': {
    'photo': null, 'name': 'Pastor Makore', 'role': 'Mwanzilishi wa Kesha la Usiku',
    'verse_text': 'Neno lako ni taa ya miguu yangu', 'verse_ref': 'Zaburi 119:105',
    'story': 'Kesha la Usiku lilianza kama kikundi kidogo cha maombi.', 'vision': 'Kila familia na Neno la Mungu.',
    'services': [{'icon': 'book', 'title': 'Ibada ya kila usiku'}, {'icon': 'unknown', 'title': 'Maombi'}],
    'email': 'info@kesha.example', 'phone': null, 'whatsapp': '0712 000 111', 'location': 'Dar es Salaam',
  },
  '/api/subscriptions/plans/': [
    {'id': 1, 'name': 'Mwezi 1', 'tier': 'standard', 'duration_days': 30, 'price': '5000'},
    {'id': 2, 'name': 'Mwaka 1', 'tier': 'standard', 'duration_days': 365, 'price': '0'},
  ],
};

int requests = 0;
final sent = <http.Request>[];

ApiClient fakeApi({CacheStore? cache, bool offline = false}) => ApiClient(
      baseUrl: 'https://api.test',
      cache: cache ?? MemoryCacheStore(),
      client: MockClient((req) async {
        requests++;
        sent.add(req);
        if (offline) throw http.ClientException('no network');
        final body = routes[req.url.path];
        if (body == null) return http.Response('{"detail":"Not found"}', 404);
        return http.Response.bytes(utf8.encode(jsonEncode(body)), 200, headers: {'content-type': 'application/json; charset=utf-8'});
      }),
    );

Future<AppState> appState({String lang = 'sw'}) async {
  SharedPreferences.setMockInitialValues({'lang': lang});
  final state = AppState(fakeApi());
  await state.load();
  return state;
}

Widget wrap(AppState state, Widget child) => MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: state),
        ChangeNotifierProvider(create: (_) => AudioController(state.api)),
      ],
      child: child,
    );

Widget page(AppState state, Widget screen) => wrap(
      state,
      MaterialApp(debugShowCheckedModeBanner: false, theme: AppTheme.of(Palette.dark, Brightness.dark), home: screen),
    );

/// A tall phone-width screen so whole pages are laid out without scrolling.
void tallPhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(390 * 3, 2200 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets("home shows Tonight's Message, sections and the menu", (tester) async {
    tallPhone(tester);
    final state = await appState();
    await tester.pumpWidget(wrap(state, const MateGenerousApp()));
    await tester.pumpAndSettle();

    expect(find.text('Kesha la Usiku'), findsWidgets);
    expect(find.text('Kilio Hudumu Usiku Mmoja'), findsOneWidget);
    expect(find.text('Neno la Leo'), findsOneWidget);
    expect(find.text('Soma ujumbe →'), findsOneWidget);
    expect(find.text('Zaburi 30:5'), findsWidgets);
    expect(find.text('Kilio huweza kuja kukaa usiku, lakini asubuhi huwa furaha.'), findsOneWidget); // the verse card
    expect(find.text('Jumbe za karibuni'), findsOneWidget);
    expect(find.text('Kutoka kwa Mchungaji'), findsOneWidget);
    expect(find.text('NYUMBANI'), findsOneWidget);
    expect(find.text('MAKTABA'), findsOneWidget);
  });

  testWidgets('SW/EN switch changes the whole app and is remembered', (tester) async {
    tallPhone(tester);
    final state = await appState();
    await tester.pumpWidget(wrap(state, const MateGenerousApp()));
    await tester.pumpAndSettle();

    // The language switch now lives in the side menu.
    expect(find.text('EN'), findsNothing);
    await tester.tap(find.byTooltip('Menyu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byType(Drawer))).pop();
    await tester.pumpAndSettle();
    expect(find.text('Word for Today'), findsOneWidget);
    expect(find.text('Read the message →'), findsOneWidget);
    expect(find.text('Latest messages'), findsOneWidget);
    expect(find.text('HOME'), findsOneWidget);
    expect(find.text('Prophecy'), findsOneWidget); // category name in English
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('lang'), 'en');
  });

  testWidgets('reader shows scripture, application, prayer and next', (tester) async {
    tallPhone(tester);
    final state = await appState();
    await tester.pumpWidget(page(state, const ReaderScreen(slug: 'leo')));
    await tester.pumpAndSettle();
    expect(find.text('– Zaburi 30:5 –'), findsOneWidget);
    expect(find.text('Matumizi ya vitendo'), findsOneWidget);
    expect(find.text('Sala'), findsOneWidget);
    expect(find.text('Nuru Gizani'), findsOneWidget);
  });

  testWidgets('locked premium item shows only the preview and how to unlock', (tester) async {
    tallPhone(tester);
    final state = await appState();
    await tester.pumpWidget(page(state, const ReaderScreen(slug: 'funge')));
    await tester.pumpAndSettle();
    expect(find.text('Kipande cha bure.'), findsOneWidget);
    expect(find.text('Ujumbe huu ni kwa wanachama wa Premium.'), findsOneWidget);
    expect(find.text('Sala'), findsNothing);
    expect(find.text('Ingia au jisajili'), findsOneWidget);
  });

  testWidgets('saving as a visitor opens sign in', (tester) async {
    tallPhone(tester);
    final state = await appState();
    await tester.pumpWidget(page(state, const ReaderScreen(slug: 'leo')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Hifadhi'));
    await tester.pumpAndSettle();
    expect(find.text('Barua pepe au namba ya simu'), findsOneWidget);
    expect(find.text('Karibu tena!'), findsOneWidget);
  });

  testWidgets('explore lists the flagship first, then departments and topics', (tester) async {
    tallPhone(tester);
    final state = await appState();
    await tester.pumpWidget(wrap(state, const MateGenerousApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('MAKUNDI'));
    await tester.pumpAndSettle();
    expect(find.text('Gundua'), findsWidgets);
    expect(find.text('Kesha la Usiku'), findsWidgets);
    expect(find.text('Unabii'), findsWidgets);
    expect(find.text('Tumaini'), findsOneWidget);
  });

  testWidgets('library asks a visitor to sign in', (tester) async {
    tallPhone(tester);
    final state = await appState();
    await tester.pumpWidget(wrap(state, const MateGenerousApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('MAKTABA'));
    await tester.pumpAndSettle();
    expect(find.text('Maktaba Yangu'), findsWidgets);
    expect(find.text('Ingia au jisajili'), findsOneWidget);
  });

  testWidgets('membership screen: no prices, no payment, no way out of the app (Google Play rules)', (tester) async {
    tallPhone(tester);
    final state = await appState();
    await tester.pumpWidget(page(state, const MembershipScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Uanachama wa Kesha la Usiku'), findsOneWidget);
    expect(find.text('Tayari ni mwanachama?'), findsOneWidget);
    for (final banned in ['Tsh', 'TSh', 'M-Pesa', 'Airtel', 'Mixx', 'Lipia', 'lipia', 'Jiunge', 'Bei', 'http']) {
      expect(find.textContaining(banned), findsNothing, reason: banned);
    }
    expect(sent.where((r) => r.url.path == '/api/subscriptions/plans/'), isEmpty);
  });

  testWidgets('privacy policy opens in the app', (tester) async {
    tallPhone(tester);
    final state = await appState();
    await tester.pumpWidget(page(state, const PrivacyScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Sera ya Faragha'), findsOneWidget);
    expect(find.textContaining('Tunachokusanya', findRichText: true), findsOneWidget);
  });

  testWidgets('about us: pastor, story, services and contacts from the dashboard; menu opens it', (tester) async {
    tallPhone(tester);
    final state = await appState();
    await tester.pumpWidget(wrap(state, const MateGenerousApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Menyu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kuhusu Sisi').last); // the menu item (Home also has a pastor card)
    await tester.pumpAndSettle();
    expect(find.text('PASTOR MAKORE'), findsOneWidget);
    expect(find.text('MCHUNGAJI'), findsOneWidget);
    expect(find.text('ZABURI 119:105'), findsOneWidget);
    expect(find.text('Hadithi Yetu'), findsOneWidget);
    expect(find.text('Ibada ya kila usiku'), findsOneWidget);
    expect(find.text('Maombi'), findsOneWidget); // unknown icon still shows
    expect(find.text('info@kesha.example'), findsOneWidget);
    expect(find.text('Simu'), findsNothing); // empty contacts are hidden
    // No app opens it here: the address is copied instead.
    final opened = <String>[];
    String? clip;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('kesha/links'), (call) async {
      opened.add((call.arguments as Map)['url'] as String);
      return false;
    });
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') clip = (call.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('kesha/links'), null);
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null);
    });
    await tester.ensureVisible(find.text('info@kesha.example'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('info@kesha.example'));
    await tester.pumpAndSettle();
    expect(opened, ['mailto:info@kesha.example']);
    expect(clip, 'info@kesha.example');
    expect(find.text('Imenakiliwa: info@kesha.example'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('links: phone, email and WhatsApp numbers become the right links', () {
    expect(Links.whatsapp('0712 000 111'), 'https://wa.me/255712000111');
    expect(Links.whatsapp('+255 712 000 111'), 'https://wa.me/255712000111');
    expect(Links.phone('+255 712 000 111'), 'tel:+255712000111');
    expect(Links.email('a@b.co'), 'mailto:a@b.co');
  });

  testWidgets('light theme renders the reader on cream paper', (tester) async {
    tallPhone(tester);
    final state = await appState();
    await state.setThemeMode(ThemeMode.light);
    await tester.pumpWidget(wrap(
      state,
      MaterialApp(theme: AppTheme.of(Palette.light, Brightness.light), home: const ReaderScreen(slug: 'leo')),
    ));
    await tester.pumpAndSettle();
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor ?? Theme.of(tester.element(find.byType(Scaffold).first)).scaffoldBackgroundColor,
        Palette.light.bg);
  });

  for (final lang in ['sw', 'en']) {
    testWidgets('every screen fits a small 360px phone in $lang', (tester) async {
      tester.view.physicalSize = const Size(360 * 3, 2400 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final state = await appState(lang: lang);
      for (final screen in <Widget>[
        const ReaderScreen(slug: 'leo'),
        const ReaderScreen(slug: 'funge'),
        const MembershipScreen(),
        const PrivacyScreen(),
        const AboutScreen(),
        const AuthScreen(),
        const AccountScreen(),
      ]) {
        await tester.pumpWidget(page(state, screen));
        await tester.pumpAndSettle();
      }
      await tester.pumpWidget(wrap(state, const MateGenerousApp()));
      await tester.pumpAndSettle();
      for (final tab in lang == 'en' ? ['EXPLORE', 'LISTEN', 'LIBRARY'] : ['MAKUNDI', 'SIKILIZA', 'MAKTABA']) {
        await tester.tap(find.text(tab).last);
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('header: menu left, KESHA LA USIKU centred, search right; menu has the main places', (tester) async {
    tallPhone(tester);
    final state = await appState();
    await tester.pumpWidget(wrap(state, const MateGenerousApp()));
    await tester.pumpAndSettle();
    final menu = tester.getCenter(find.byTooltip('Menyu'));
    final title = tester.getCenter(find.text('KESHA LA USIKU').first);
    final search = tester.getCenter(find.byTooltip('Tafuta'));
    expect(menu.dx < title.dx && title.dx < search.dx, isTrue);
    expect((title.dx - 390 / 2).abs() < 2, isTrue); // centred on the screen
    await tester.tap(find.byTooltip('Menyu'));
    await tester.pumpAndSettle();
    expect(find.byType(Drawer), findsOneWidget);
    expect(find.text('Uanachama'), findsOneWidget);
    expect(find.text('Akaunti na Mipangilio'), findsOneWidget);
    expect(find.text('Lugha'), findsOneWidget);
    await tester.tap(find.text('Makundi').last);
    await tester.pumpAndSettle();
    expect(find.byType(Drawer), findsNothing);
    expect(find.text('Gundua'), findsWidgets);
  });

  testWidgets('sharing is for members: a visitor is asked to sign in', (tester) async {
    tallPhone(tester);
    final state = await appState();
    await tester.pumpWidget(page(state, const ReaderScreen(slug: 'leo')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Shiriki'));
    await tester.pumpAndSettle();
    expect(find.text('Kushiriki ni huduma ya wanachama'), findsOneWidget);
    expect(find.text('Ingia au jisajili'), findsOneWidget);
  });

  testWidgets('sharing is for members: a signed-in free user sees their membership, not a price', (tester) async {
    tallPhone(tester);
    routes['/api/auth/me/'] = {'email': 'neema@example.com', 'full_name': 'Neema Joseph'};
    routes['/api/subscriptions/me/'] = {'tier': null, 'expires_at': null, 'history': []};
    SharedPreferences.setMockInitialValues({'lang': 'sw', 'refresh': 'r', 'access': 'a'});
    final state = AppState(fakeApi());
    await state.load();
    expect(state.isMember, isFalse);
    await tester.pumpWidget(page(state, const ReaderScreen(slug: 'leo')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Shiriki'));
    await tester.pumpAndSettle();
    expect(find.text('Uanachama wangu'), findsOneWidget);
    expect(find.textContaining('Jiunge'), findsNothing);
  });

  test('a member is recognised from the subscription engine', () async {
    routes['/api/auth/me/'] = {'email': 'neema@example.com', 'full_name': 'Neema Joseph'};
    routes['/api/subscriptions/me/'] = {'tier': 'standard', 'expires_at': '2027-11-20T18:00:00Z', 'history': []};
    SharedPreferences.setMockInitialValues({'lang': 'sw', 'refresh': 'r', 'access': 'a'});
    final state = AppState(fakeApi());
    await state.load();
    expect(state.isMember, isTrue);
    await state.signOut();
    expect(state.isMember, isFalse);
  });

  test('offline-first: a saved copy is served when the server is unreachable', () async {
    SharedPreferences.setMockInitialValues({'lang': 'sw'});
    final cache = MemoryCacheStore();
    await fakeApi(cache: cache).home(); // first run online: saved on the phone
    final offline = fakeApi(cache: cache, offline: true);
    final home = await offline.home();
    expect(home.tonight!.title, 'Kilio Hudumu Usiku Mmoja');
  });

  test('prefetch downloads home, departments and every message for offline reading', () async {
    SharedPreferences.setMockInitialValues({'lang': 'sw'});
    final cache = MemoryCacheStore();
    routes['/api/contents/'] = {'next': null, 'results': [card('leo', 'Kilio Hudumu Usiku Mmoja'), card('funge', 'Nuru Gizani')]};
    routes['/api/series/'] = {'next': null, 'results': []};
    await fakeApi(cache: cache).prefetch();
    final offline = fakeApi(cache: cache, offline: true);
    expect((await offline.categories()).length, 2);
    expect((await offline.content('funge')).title, 'Nuru Gizani');
    expect((await offline.content('leo')).prayer, isNotNull);
  });

  test('a saved copy shows at once, and a newer server answer is announced', () async {
    SharedPreferences.setMockInitialValues({'lang': 'sw'});
    final cache = MemoryCacheStore();
    final api = fakeApi(cache: cache);
    await api.categories();
    await cache.write('g:categories/', '[]'); // pretend the saved copy is old
    final fresh = fakeApi(cache: cache);
    var ticks = 0;
    fresh.revision.addListener(() => ticks++);
    expect(await fresh.categories(), isEmpty); // instant, from the phone
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(ticks, 1); // background refresh found the newer list
    expect((await fresh.categories()).length, 2);
  });

  test('font size stays within limits and is remembered', () async {
    final state = await appState();
    await state.setFontScale(5);
    expect(state.fontScale, AppState.maxFont);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getDouble('fontScale'), AppState.maxFont);
  });
  test('a new install starts in English until the reader picks Kiswahili', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState(fakeApi());
    await state.load();
    expect(state.lang, 'en');
  });

  test('nightly reminder: on at 21:00 by default, follows the language and can be switched off', () async {
    final calls = <MethodCall>[];
    const channel = MethodChannel('kesha/reminder-test');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return call.method == 'requestPermission' ? true : null;
    });
    SharedPreferences.setMockInitialValues({'lang': 'sw'});
    final state = AppState(fakeApi(), reminder: const NightlyReminder(channel));
    await state.load();
    final first = calls.firstWhere((c) => c.method == 'set').arguments as Map;
    expect(first['enabled'], isTrue);
    expect((first['hour'], first['minute']), (21, 0));
    expect((first['bodies'] as List).length, 7);
    expect(first['bodies'][0], startsWith('Ujumbe wa leo'));

    await state.setLang('en');
    expect((calls.lastWhere((c) => c.method == 'set').arguments as Map)['bodies'][0], startsWith("Tonight's message"));

    await state.setReminder(hour: 20, minute: 30);
    expect(calls.last.method, 'requestPermission');
    final moved = calls.lastWhere((c) => c.method == 'set').arguments as Map;
    expect((moved['hour'], moved['minute']), (20, 30));

    await state.setReminder(on: false);
    expect((calls.lastWhere((c) => c.method == 'set').arguments as Map)['enabled'], isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect((prefs.getBool('reminderOn'), prefs.getInt('reminderHour')), (false, 20));
  });

  testWidgets('account: reminder card shows the time; delete account asks for the password and signs out', (tester) async {
    tallPhone(tester);
    routes['/api/auth/me/'] = {'email': 'neema@example.com', 'full_name': 'Neema Joseph'};
    routes['/api/subscriptions/me/'] = {'tier': null, 'expires_at': null, 'history': []};
    routes['/api/auth/me/delete/'] = {};
    SharedPreferences.setMockInitialValues({'lang': 'sw', 'refresh': 'r', 'access': 'a'});
    final state = AppState(fakeApi());
    await state.load();
    await tester.pumpWidget(page(state, const AccountScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Ukumbusho wa kila usiku'), findsOneWidget);
    expect(find.text('Kila siku saa 21:00'), findsOneWidget);

    await tester.ensureVisible(find.text('Futa akaunti'));
    await tester.tap(find.text('Futa akaunti'));
    await tester.pumpAndSettle();
    expect(find.text('Weka nenosiri lako kuthibitisha'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'Siri-Yangu-1');
    await tester.tap(find.text('Futa kabisa'));
    await tester.pumpAndSettle();
    final del = sent.lastWhere((r) => r.url.path == '/api/auth/me/delete/');
    expect(del.method, 'POST');
    expect(jsonDecode(del.body), {'password': 'Siri-Yangu-1'});
    expect(state.user, isNull);
    expect(state.isSignedIn, isFalse);
  });
}
