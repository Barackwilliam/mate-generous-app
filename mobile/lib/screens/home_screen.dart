import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../api/models.dart';
import '../audio/audio_controller.dart';
import '../state/app_state.dart';
import '../theme/palette.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../widgets/live.dart';
import 'about_screen.dart';
import 'category_screen.dart';
import 'listen_screen.dart';
import '../widgets/shell.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, this.onOpenExplore});
  final VoidCallback? onOpenExplore;

  Future<(HomeData, List<Category>)> _load(BuildContext context) async {
    final api = context.read<AppState>().api;
    final r = await Future.wait([api.home(), api.categories()]);
    return (r[0] as HomeData, r[1] as List<Category>);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    final header = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const AppTopBar(),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
        child: Text(s.wordOfToday, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -0.2)),
      ),
    ]);
    return Scaffold(
      body: NightBackground(
        child: SafeArea(
          bottom: false,
          child: LiveData<(HomeData, List<Category>)>(
            load: () => _load(context),
            loading: Column(children: [header, const Expanded(child: Loading())]),
            builder: (context, value, reload) {
              final (data, categories) = value;
              return RefreshIndicator(
                color: p.accent,
                onRefresh: reload,
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 120),
                  children: [
                    header,
                    if (data.tonight != null)
                      TonightCard(item: data.tonight!)
                    else
                      EmptyState(message: s.emptyHome),
                    for (final section in data.sections.where((x) => x.kind == 'continue_reading')) _ContinueCard(section: section),
                    for (final section in data.sections.where((x) => x.kind != 'continue_reading')) _Section(section: section),
                    if (categories.isNotEmpty) ...[
                      SectionHeader(title: s.explore, action: s.seeAll, onAction: onOpenExplore),
                      _DeptGrid(categories: categories.take(6).toList()),
                    ],
                    const _PastorCard(),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Tonight's message, laid out like the client's sample: the date, the verse
/// set on a quiet night sky, then a light card with the title.
class TonightCard extends StatelessWidget {
  const TonightCard({super.key, required this.item});
  final ContentDetail item;

  static const _paper = Color(0xFFDFE7F0);
  static const _ink = Color(0xFF16304F);

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    final canListen = item.hasAudio && !item.isLocked;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Row(children: [
              const Icon(Icons.calendar_today_outlined, size: 19),
              const SizedBox(width: 10),
              Expanded(
                child: Text(s.dayAndDate(DateTime.now()),
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700)),
              ),
            ]),
          ),
          GestureDetector(
            onTap: () => openReader(context, item.slug),
            child: AspectRatio(aspectRatio: 1.15, child: VerseArt(item: item)),
          ),
          Container(
            margin: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: _paper, borderRadius: BorderRadius.circular(10)),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => openReader(context, item.slug),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
                  child: Row(children: [
                    const SizedBox(width: 34),
                    Expanded(
                      child: Column(children: [
                        Text(item.category.label(s.en).toUpperCase(),
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, letterSpacing: 1.3, color: Color(0xFF5B6F88))),
                        const SizedBox(height: 3),
                        Text(item.title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, height: 1.2, color: _ink)),
                        const SizedBox(height: 4),
                        Text('${s.readMessage} →', style: const TextStyle(fontSize: 15.5, color: Color(0xFF24456E))),
                      ]),
                    ),
                    SizedBox(
                      width: 40,
                      child: canListen
                          ? IconButton(
                              tooltip: s.listen,
                              icon: const Icon(Icons.headphones_outlined, color: _ink),
                              onPressed: () {
                                context.read<AudioController>().play(item);
                                push(context, const ListenScreen());
                              },
                            )
                          : null,
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// The verse of the night on a calm night sky (or the message's own picture).
class VerseArt extends StatelessWidget {
  const VerseArt({super.key, required this.item});
  final ContentDetail item;

  @override
  Widget build(BuildContext context) {
    final verse = item.scriptureText.isNotEmpty ? item.scriptureText : item.title;
    return Stack(fit: StackFit.expand, children: [
      if (item.coverImage != null && item.coverImage!.isNotEmpty) ...[
        AppImage(url: item.coverImage, fallback: Img.heroHome),
        const ColoredBox(color: Color(0x8C0F2038)),
      ] else
        const CustomPaint(painter: _NightSky()),
      Padding(
        padding: const EdgeInsets.fromLTRB(24, 26, 60, 34),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Flexible(
            child: Text(verse,
                maxLines: 7,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontFamily: AppTheme.serif, fontSize: 19, height: 1.45, color: Color(0xFFF3F1EA))),
          ),
          if (item.scriptureReference.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(item.scriptureReference, style: const TextStyle(fontFamily: AppTheme.serif, fontSize: 14, color: Color(0xFFD7DCE4))),
          ],
        ]),
      ),
      const Positioned(
        left: 0,
        right: 0,
        bottom: 14,
        child: Text('KESHA LA USIKU',
            textAlign: TextAlign.center,
            style: TextStyle(fontFamily: 'Cinzel', fontSize: 11.5, letterSpacing: 2.2, color: Color(0xFFE9E4D6))),
      ),
    ]);
  }
}

class _NightSky extends CustomPainter {
  const _NightSky();

  @override
  void paint(Canvas canvas, Size s) {
    final rect = Offset.zero & s;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0D1A33), Color(0xFF1C2F55), Color(0xFF3B4A6E)],
          stops: [0, 0.55, 1],
        ).createShader(rect),
    );
    final dot = Paint()..color = const Color(0x99FFFFFF);
    for (final (x, y) in const [(0.06, 0.08), (0.3, 0.22), (0.62, 0.11), (0.92, 0.4), (0.18, 0.6), (0.48, 0.5), (0.85, 0.7)]) {
      canvas.drawCircle(Offset(s.width * x, s.height * y), 0.9, dot);
    }
    // One star with a thin beam of light, as in the sample.
    final star = Offset(s.width * 0.82, s.height * 0.2);
    canvas.drawLine(
      star,
      star + Offset(0, s.height * 0.45),
      Paint()
        ..strokeWidth = 1.2
        ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFE6A8), Color(0x00FFE6A8)])
            .createShader(Rect.fromLTWH(star.dx, star.dy, 1, s.height * 0.45)),
    );
    canvas.drawCircle(star, 9, Paint()..color = const Color(0x33FFE2A0));
    canvas.drawCircle(star, 2.4, Paint()..color = const Color(0xFFFFF6DE));
  }

  @override
  bool shouldRepaint(_NightSky old) => false;
}

/// Departments as simple tiles: icon and name.
class _DeptGrid extends StatelessWidget {
  const _DeptGrid({required this.categories});
  final List<Category> categories;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: LayoutBuilder(builder: (context, box) {
        final w = (box.maxWidth - 10) / 2;
        return Wrap(spacing: 10, runSpacing: 10, children: [
          for (final c in categories)
            SizedBox(
              width: w,
              child: Material(
                color: p.surface,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: p.border)),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => push(context, CategoryScreen.forCategory(c)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                    child: Row(children: [
                      CategoryStyle.of(c).icon(size: 20, color: p.text),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(c.label(s.en),
                            maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
        ]);
      }),
    );
  }
}

/// A real photo of the pastor, opening "Kuhusu Sisi".
class _PastorCard extends StatelessWidget {
  const _PastorCard();

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionHeader(title: s.fromThePastor),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Material(
          color: p.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: p.border)),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => push(context, const AboutScreen()),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                ClipOval(child: Image.asset(Img.pastor, width: 56, height: 56, fit: BoxFit.cover)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(s.aboutUs, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(s.meetThePastor, style: TextStyle(fontSize: 13, color: p.muted)),
                  ]),
                ),
                Icon(Icons.chevron_right_rounded, color: p.muted),
              ]),
            ),
          ),
        ),
      ),
    ]);
  }
}

class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.section});
  final HomeSection section;

  @override
  Widget build(BuildContext context) {
    if (section.items.isEmpty) return const SizedBox.shrink();
    final item = section.items.first;
    final p = context.pal;
    final s = context.s;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Material(
        color: p.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: p.border)),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => openReader(context, item.slug),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              ItemArt(category: item.category, imageUrl: item.coverImage, size: 56, width: 64, radius: 12),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${s.continueReading} · ${item.category.label(s.en).toUpperCase()}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: p.accentText, letterSpacing: 0.8)),
                  const SizedBox(height: 5),
                  Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                ]),
              ),
              Icon(Icons.play_circle_fill_rounded, color: p.accent, size: 34),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.section});
  final HomeSection section;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final isSeries = section.kind == 'series_list';
    if (isSeries ? section.series.isEmpty : section.items.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionHeader(
        title: s.section(section.kind, section.title),
        action: section.categorySlug != null ? s.seeAll : null,
        onAction: section.categorySlug == null
            ? null
            : () => push(context, CategoryScreen(slug: section.categorySlug!, title: section.title)),
      ),
      if (isSeries)
        SizedBox(
          height: 200,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            scrollDirection: Axis.horizontal,
            itemCount: section.series.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, i) {
              final x = section.series[i];
              return BookCover(series: x, onTap: () => push(context, CategoryScreen.forSeries(x)));
            },
          ),
        )
      else
        for (final item in section.items.take(4)) ContentRow(item: item),
    ]);
  }
}

/// A series shown as a book cover with its title in gold, as in My Library.
class BookCover extends StatelessWidget {
  const BookCover({super.key, required this.series, required this.onTap, this.width = 128, this.height = 190});
  final SeriesInfo series;
  final VoidCallback onTap;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: series.title,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.horizontal(left: Radius.circular(6), right: Radius.circular(12)),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.4), blurRadius: 10, offset: const Offset(3, 5))],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(fit: StackFit.expand, children: [
            AppImage(url: series.coverImage, fallback: DeptLook.of(series.category).cover),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00000000), Color(0xCC000000)],
                  stops: [0.5, 1],
                ),
              ),
            ),
            const Positioned(left: 0, top: 0, bottom: 0, width: 5, child: ColoredBox(color: Color(0x55000000))),
            Positioned(
              left: 10,
              right: 8,
              bottom: 10,
              child: Text(series.title,
                  maxLines: 3,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: AppTheme.serif,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    height: 1.1,
                    color: Color(0xFFFFE08A),
                    shadows: [Shadow(color: Colors.black, blurRadius: 6)],
                  )),
            ),
          ]),
        ),
      ),
    );
  }
}
