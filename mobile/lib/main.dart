import 'dart:async';
import 'dart:io';

import 'package:just_audio_background/just_audio_background.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'api/api_client.dart';
import 'audio/audio_controller.dart';
import 'config.dart';
import 'screens/explore_screen.dart';
import 'screens/home_screen.dart';
import 'screens/library_screen.dart';
import 'screens/listen_screen.dart';
import 'screens/splash_screen.dart';
import 'state/app_state.dart';
import 'theme/palette.dart';
import 'widgets/shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.mategenerous.audio',
    androidNotificationChannelName: 'Kesha la Usiku',
    androidNotificationOngoing: true,
  );
  final api = ApiClient(hasInternet: _hasInternet);
  final state = AppState(api);
  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: state),
      ChangeNotifierProvider(create: (_) => AudioController(api)),
    ],
    child: const MateGenerousApp(showSplash: true),
  ));
}

/// True when the phone can reach the internet at all (a name lookup works),
/// so a failed request to our server is not shown as "no internet".
Future<bool> _hasInternet() async {
  for (final host in ['google.com', 'cloudflare.com']) {
    try {
      final found = await InternetAddress.lookup(host).timeout(const Duration(seconds: 5));
      if (found.isNotEmpty) return true;
    } catch (_) {}
  }
  return false;
}

class MateGenerousApp extends StatelessWidget {
  const MateGenerousApp({super.key, this.showSplash = false});
  final bool showSplash;

  @override
  Widget build(BuildContext context) {
    final mode = context.select<AppState, ThemeMode>((a) => a.themeMode);
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.of(Palette.light, Brightness.light),
      darkTheme: AppTheme.of(Palette.dark, Brightness.dark),
      themeMode: mode,
      home: showSplash ? const SplashScreen(next: RootShell()) : const RootShell(),
    );
  }
}

class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _index = 0;
  final _scaffold = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    // Let the home screen appear first, then ask once for notification permission.
    // Back in the app (maybe after turning the internet on): fetch what is new or missing.
    _life = AppLifecycleListener(onResume: () {
      if (mounted) context.read<AppState>().syncInBackground();
    });
    _askLater = Timer(const Duration(seconds: 2), () {
      if (mounted) context.read<AppState>().askReminderPermissionOnce();
    });
  }

  Timer? _askLater;
  AppLifecycleListener? _life;

  @override
  void dispose() {
    _life?.dispose();
    _askLater?.cancel();
    super.dispose();
  }

  void _goToTab(int i) {
    if (_scaffold.currentState?.isDrawerOpen ?? false) Navigator.of(context).pop();
    setState(() => _index = i);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    final pages = [
      HomeScreen(onOpenExplore: () => setState(() => _index = 1)),
      const ExploreScreen(),
      const ListenTab(),
      const LibraryScreen(),
    ];
    final items = [
      (s.home, Icons.home_outlined, Icons.home_outlined),
      (s.explore, Icons.grid_view_outlined, Icons.grid_view_outlined),
      (s.listen, Icons.headphones_outlined, Icons.headphones_outlined),
      (s.library, Icons.bookmark_border_rounded, Icons.bookmark_border_rounded),
    ];
    return Scaffold(
      key: _scaffold,
      drawer: AppDrawer(currentTab: _index, onTab: _goToTab),
      body: ShellScope(
        openMenu: () => _scaffold.currentState?.openDrawer(),
        goToTab: _goToTab,
        child: IndexedStack(index: _index, children: pages),
      ),
      bottomNavigationBar: Column(mainAxisSize: MainAxisSize.min, children: [
        const Padding(padding: EdgeInsets.fromLTRB(12, 0, 12, 0), child: MiniPlayer()),
        // A flat bar, as in the client's sample: outline icons and short capital labels.
        DecoratedBox(
          decoration: BoxDecoration(color: p.nav, border: Border(top: BorderSide(color: p.border))),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 66,
              child: Semantics(
                label: s.mainMenu,
                child: Row(children: [
                  for (final (i, (label, icon, active)) in items.indexed)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: _index == i,
                        child: InkWell(
                          onTap: () => setState(() => _index = i),
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Icon(_index == i ? active : icon, color: _index == i ? p.text : p.faint, size: 26),
                            const SizedBox(height: 4),
                            Text(label.toUpperCase(),
                                maxLines: 1,
                                textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.15),
                                style: TextStyle(
                                  fontSize: 11,
                                  letterSpacing: 0.8,
                                  fontWeight: FontWeight.w700,
                                  color: _index == i ? p.text : p.faint,
                                )),
                          ]),
                        ),
                      ),
                    ),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}
