import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/palette.dart';
import '../widgets/art.dart';

/// "Neno ni Taa": the pastor in a beam of light rising from an open Bible,
/// under a sky of twinkling stars. The artwork is one HD picture; the title,
/// verse and stars are drawn by the app so they stay sharp on every screen
/// and follow the chosen language.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.next});
  final Widget next;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late final _intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 2000))..forward();
  late final _loop = AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    precacheImage(const AssetImage(Img.splashArt), context);
  }

  @override
  void dispose() {
    _intro.dispose();
    _loop.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final app = context.read<AppState>();
    await Future.wait([
      app.load(),
      Future<void>.delayed(const Duration(milliseconds: 2400)),
    ]);
    app.syncInBackground();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 600),
      pageBuilder: (_, _, _) => widget.next,
      transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
    ));
  }

  Animation<double> _phase(double from, double to) =>
      CurvedAnimation(parent: _intro, curve: Interval(from, to, curve: Curves.easeOutCubic));

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final media = MediaQuery.of(context);
    final title = _phase(0.0, 0.55);
    final art = _phase(0.15, 0.8);
    final verse = _phase(0.5, 1.0);

    return Scaffold(
      backgroundColor: _Sky.top,
      body: MediaQuery.withNoTextScaling(
        child: LayoutBuilder(builder: (context, box) {
          final w = box.maxWidth, h = box.maxHeight;
          final top = media.padding.top + 22;
          final bottom = media.padding.bottom + 150;
          final titleW = math.min(math.min(w - 48, 340.0), h * 0.4);
          final titleEnd = top + titleW * 0.8;
          // The art is 2:3 and the pastor's head sits 19% down it: keep the
          // head below the title and the Bible above the verse.
          final artH = math.min(w * 1.5, (h - bottom - titleEnd - 6) / 0.81);
          final artW = artH / 1.5;

          return Stack(fit: StackFit.expand, children: [
            const DecoratedBox(decoration: BoxDecoration(gradient: _Sky.gradient)),
            RepaintBoundary(
              child: CustomPaint(painter: _Stars(_loop), size: Size.infinite),
            ),
            // Warm light behind the Bible, breathing slowly.
            Positioned(
              left: w / 2 - artW * 0.6,
              width: artW * 1.2,
              top: h - bottom - artH * 0.45,
              height: artH * 0.55,
              child: AnimatedBuilder(
                animation: _loop,
                builder: (_, _) {
                  final pulse = 0.75 + 0.25 * math.sin(_loop.value * 2 * math.pi);
                  return Opacity(
                    opacity: art.value * pulse,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(colors: [Color(0x66FFC46B), Color(0x00FFC46B)]),
                      ),
                    ),
                  );
                },
              ),
            ),
            Positioned(
              left: (w - artW) / 2,
              width: artW,
              top: h - bottom - artH,
              height: artH,
              child: FadeTransition(
                opacity: art,
                child: ScaleTransition(
                  scale: Tween(begin: 1.06, end: 1.0).animate(art),
                  alignment: Alignment.bottomCenter,
                  child: Image.asset(Img.splashArt, fit: BoxFit.contain, filterQuality: FilterQuality.high),
                ),
              ),
            ),
            Positioned(
              top: top,
              left: (w - titleW) / 2,
              width: titleW,
              child: FadeTransition(
                opacity: title,
                child: SlideTransition(
                  position: Tween(begin: const Offset(0, -0.08), end: Offset.zero).animate(title),
                  child: _Title(width: titleW, byline: s.byPastor),
                ),
              ),
            ),
            Positioned(
              left: 24,
              right: 24,
              bottom: media.padding.bottom + 22,
              child: FadeTransition(
                opacity: verse,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(s.splashVerse,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontFamily: AppTheme.serif,
                            fontStyle: FontStyle.italic,
                            color: Color(0xFFF7F1E3),
                            fontSize: 19,
                            height: 1.35,
                            shadows: [Shadow(color: Color(0xAA000000), blurRadius: 8)])),
                  ),
                  const SizedBox(height: 8),
                  Text(s.splashVerseRef,
                      style: const TextStyle(color: Palette.gold, fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 2.2)),
                  const SizedBox(height: 22),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: const SizedBox(
                      width: 120,
                      height: 2.5,
                      child: LinearProgressIndicator(color: Palette.gold, backgroundColor: Color(0x33FFC23D)),
                    ),
                  ),
                ]),
              ),
            ),
          ]);
        }),
      ),
    );
  }
}

class _Sky {
  static const top = Color(0xFF070A26);
  static const gradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [top, Color(0xFF0E1240), Color(0xFF1A1440), Color(0xFF0A0B24)],
    stops: [0.0, 0.4, 0.75, 1.0],
  );
}

/// KESHA in gold, LA between two fine rules, USIKU in silver, then the byline.
class _Title extends StatelessWidget {
  const _Title({required this.width, required this.byline});
  final double width;
  final String byline;

  static const _gold = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFF0B8), Color(0xFFFFC94D), Color(0xFFC8821E)],
    stops: [0.0, 0.5, 1.0],
  );
  static const _silver = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFFFFF), Color(0xFFE3E6F0), Color(0xFF9AA0B8)],
  );

  Widget _word(String text, double size, Gradient g, {double spacing = 2}) {
    final style = TextStyle(fontFamily: 'Cinzel', fontWeight: FontWeight.w700, fontSize: size, height: 1.0, letterSpacing: spacing);
    return Stack(children: [
      Text(text, style: style.copyWith(color: Colors.transparent, shadows: const [
        Shadow(color: Color(0xCC000000), offset: Offset(0, 3), blurRadius: 8),
        Shadow(color: Color(0x55FFB547), blurRadius: 24),
      ])),
      ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: g.createShader,
        child: Text(text, style: style.copyWith(color: Colors.white)),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final big = width * 0.25;
    final rule = Container(height: 1.4, decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0x00FFC94D), Color(0xFFFFC94D)])));
    return Column(mainAxisSize: MainAxisSize.min, children: [
      _word('KESHA', big, _gold),
      SizedBox(height: width * 0.025),
      Row(children: [
        Expanded(child: rule),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: _word('LA', big * 0.36, _silver, spacing: 3)),
        Expanded(child: Transform.flip(flipX: true, child: rule)),
      ]),
      SizedBox(height: width * 0.025),
      _word('USIKU', big, _silver),
      SizedBox(height: width * 0.045),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(byline,
            style: TextStyle(
                fontFamily: 'Cinzel', fontWeight: FontWeight.w700, fontSize: big * 0.22, letterSpacing: 4, color: Palette.gold)),
      ),
    ]);
  }
}

/// A star field that is thickest at the top of the screen. Each star breathes
/// at its own pace; the brightest have a soft four-point sparkle.
class _Stars extends CustomPainter {
  _Stars(this.t) : super(repaint: t);
  final Animation<double> t;

  static final _field = () {
    final r = math.Random(119105);
    return List.generate(170, (i) {
      // Squaring the height pulls most stars towards the top.
      final y = math.pow(r.nextDouble(), 1.8).toDouble() * 0.85;
      return (
        x: r.nextDouble(),
        y: y,
        size: i < 14 ? 1.6 + r.nextDouble() * 1.2 : 0.5 + r.nextDouble() * 1.1,
        speed: 1 + r.nextInt(3),
        phase: r.nextDouble() * 2 * math.pi,
        warm: r.nextDouble() < 0.35,
        sparkle: i < 14,
      );
    });
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    final glow = Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    for (final s in _field) {
      final a = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(t.value * 2 * math.pi * s.speed + s.phase));
      final fade = 1 - (s.y / 0.85) * 0.6;
      final base = s.warm ? const Color(0xFFFFE2A0) : const Color(0xFFFFFFFF);
      final c = Offset(s.x * size.width, s.y * size.height);
      paint.color = base.withValues(alpha: a * fade);
      canvas.drawCircle(c, s.size, paint);
      if (s.sparkle) {
        glow.color = base.withValues(alpha: 0.5 * a * fade);
        canvas.drawCircle(c, s.size * 2.6, glow);
        final len = s.size * 5 * a;
        paint
          ..strokeWidth = 0.8
          ..color = base.withValues(alpha: 0.7 * a * fade);
        canvas.drawLine(c.translate(-len, 0), c.translate(len, 0), paint);
        canvas.drawLine(c.translate(0, -len), c.translate(0, len), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_Stars old) => false;
}
