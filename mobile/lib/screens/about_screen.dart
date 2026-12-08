import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../links/links.dart';
import '../state/app_state.dart';
import '../theme/palette.dart';
import '../widgets/art.dart';
import '../widgets/live.dart';

/// "Kuhusu Sisi": the pastor, the story, the vision and how to reach them.
/// Every word and the photo come from the dashboard (GET /api/about/); the
/// photo bundled in the app shows until one is uploaded, and offline.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key, this.links = const Links()});
  final Links links;

  static const _icons = <String, IconData>{
    'book': Icons.auto_stories_rounded,
    'mic': Icons.mic_rounded,
    'family': Icons.family_restroom_rounded,
    'prayer': Icons.volunteer_activism_rounded,
    'church': Icons.church_rounded,
    'headphones': Icons.headphones_rounded,
    'school': Icons.school_rounded,
    'heart': Icons.favorite_rounded,
    'groups': Icons.groups_rounded,
    'eye': Icons.visibility_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final app = context.read<AppState>();
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(s.aboutUs),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: Palette.nightGradient),
        child: LiveData<Map<String, dynamic>>(
          watchKey: s.lang,
          load: () => app.api.about(s.lang),
          builder: (context, data, _) => _AboutBody(data: data, links: links),
        ),
      ),
    );
  }
}

class _AboutBody extends StatelessWidget {
  const _AboutBody({required this.data, required this.links});
  final Map<String, dynamic> data;
  final Links links;

  String? _t(String key) {
    final v = data[key];
    return v is String && v.trim().isNotEmpty ? v.trim() : null;
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    const p = Palette.dark;
    final services = (data['services'] as List? ?? []).cast<Map>();
    final contacts = <Widget>[
      if (_t('email') case final v?) _Contact(Icons.mail_outline_rounded, s.email, v, () => _open(context, Links.email(v), v)),
      if (_t('phone') case final v?) _Contact(Icons.phone_rounded, s.phone, v, () => _open(context, Links.phone(v), v)),
      if (_t('whatsapp') case final v?) _Contact(Icons.chat_rounded, s.whatsapp, v, () => _open(context, Links.whatsapp(v), v)),
      if (_t('location') case final v?) _Contact(Icons.location_on_outlined, s.location, v, null),
    ];

    return ListView(padding: EdgeInsets.zero, children: [
      _Hero(photo: _t('photo'), name: _t('name') ?? 'Pastor Makore', role: _t('role'), badge: s.pastorBadge),
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 40),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (_t('verse_text') case final verse?) ...[
            _Verse(text: verse, reference: _t('verse_ref')),
            const SizedBox(height: 26),
          ],
          if (_t('story') case final story?) ...[
            _Title(s.ourStory),
            _Card(child: Text(story, style: _body)),
            const SizedBox(height: 24),
          ],
          if (_t('vision') case final vision?) ...[
            _Title(s.ourVision),
            _Card(child: Text(vision, style: _body)),
            const SizedBox(height: 24),
          ],
          if (services.isNotEmpty) ...[
            _Title(s.whatWeDo),
            LayoutBuilder(builder: (context, box) {
              final w = (box.maxWidth - 10) / 2;
              return Wrap(spacing: 10, runSpacing: 10, children: [
                for (final item in services)
                  SizedBox(
                    width: w,
                    child: _Service(AboutScreen._icons[item['icon']] ?? Icons.auto_stories_rounded, '${item['title'] ?? ''}'),
                  ),
              ]);
            }),
            const SizedBox(height: 24),
          ],
          if (contacts.isNotEmpty) ...[
            _Title(s.contactUs),
            _Card(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Column(children: [
                for (var i = 0; i < contacts.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: p.border.withValues(alpha: 0.5)),
                  contacts[i],
                ],
              ]),
            ),
            const SizedBox(height: 26),
          ],
          Center(child: Image.asset(Img.logo, width: 74, filterQuality: FilterQuality.high)),
          const SizedBox(height: 8),
          Center(child: Text('Kesha la Usiku', style: TextStyle(color: p.faint, fontSize: 12.5))),
        ]),
      ),
    ]);
  }

  Future<void> _open(BuildContext context, String url, String text) async {
    final copied = context.read<AppState>().s.copied;
    final messenger = ScaffoldMessenger.of(context);
    if (await links.open(url)) return;
    await Clipboard.setData(ClipboardData(text: text));
    messenger.showSnackBar(SnackBar(content: Text('$copied: $text')));
  }
}

const _body = TextStyle(fontFamily: 'Lora', fontSize: 15.5, height: 1.6, color: Color(0xFFE4E8FA));

class _Hero extends StatelessWidget {
  const _Hero({required this.photo, required this.name, required this.role, required this.badge});
  final String? photo;
  final String name;
  final String? role;
  final String badge;

  static const _stars = [
    [0.10, 0.19, 2.0], [0.85, 0.15, 2.5], [0.77, 0.38, 1.5], [0.18, 0.49, 1.8],
    [0.90, 0.64, 2.0], [0.06, 0.70, 1.4], [0.51, 0.13, 1.6], [0.31, 0.26, 1.2],
  ];

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top + kToolbarHeight;
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, -0.15),
          radius: 0.9,
          colors: [Color(0xFF3A2A86), Color(0xFF15124A), Color(0xFF0B1033)],
        ),
      ),
      child: Stack(alignment: Alignment.topCenter, children: [
        for (final st in _stars)
          Positioned.fill(
            child: Align(
              alignment: Alignment(st[0] * 2 - 1, st[1] * 2 - 1),
              child: Container(
                width: st[2] * 2,
                height: st[2] * 2,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.8),
                  boxShadow: [BoxShadow(color: Colors.white.withValues(alpha: 0.6), blurRadius: 6)],
                ),
              ),
            ),
          ),
        Padding(
          padding: EdgeInsets.fromLTRB(20, top + 20, 20, 44),
          child: Column(children: [
            Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
              Container(
                width: 232,
                height: 232,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: Palette.gold.withValues(alpha: 0.35), blurRadius: 50, spreadRadius: 4)],
                ),
              ),
              Container(
                width: 224,
                height: 224,
                padding: const EdgeInsets.all(5),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFFFE6A0), Color(0xFFF5A623), Color(0xFFB8740F)],
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(shape: BoxShape.circle, color: Palette.night),
                  child: ClipOval(
                    child: AppImage(url: photo, fallback: Img.pastor, alignment: const Alignment(0, -0.6)),
                  ),
                ),
              ),
              Positioned(
                bottom: -6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    gradient: Palette.goldGradient,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 10)],
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.church_rounded, size: 15, color: Color(0xFF1A1033)),
                    const SizedBox(width: 6),
                    Text(badge, style: const TextStyle(color: Color(0xFF1A1033), fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: 1.2)),
                  ]),
                ),
              ),
            ]),
            const SizedBox(height: 26),
            Text(
              name.toUpperCase(),
              textAlign: TextAlign.center,
              style: const TextStyle(fontFamily: 'Cinzel', fontSize: 27, fontWeight: FontWeight.w700, color: Palette.gold, letterSpacing: 1.5),
            ),
            if (role != null) ...[
              const SizedBox(height: 4),
              Text(role!, textAlign: TextAlign.center, style: TextStyle(color: Palette.dark.muted, fontSize: 15, fontWeight: FontWeight.w600)),
            ],
          ]),
        ),
      ]),
    );
  }
}

class _Verse extends StatelessWidget {
  const _Verse({required this.text, this.reference});
  final String text;
  final String? reference;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(colors: [Palette.gold.withValues(alpha: 0.16), Palette.gold.withValues(alpha: 0.04)]),
          border: Border.all(color: Palette.gold.withValues(alpha: 0.45)),
        ),
        child: Column(children: [
          const Icon(Icons.format_quote_rounded, color: Palette.gold, size: 30),
          Text(text,
              textAlign: TextAlign.center,
              style: const TextStyle(fontFamily: 'Lora', fontStyle: FontStyle.italic, fontSize: 18, height: 1.5, color: Colors.white)),
          if (reference != null) ...[
            const SizedBox(height: 8),
            Text(reference!.toUpperCase(),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Palette.gold, fontWeight: FontWeight.w800, letterSpacing: 1.5, fontSize: 12.5)),
          ],
        ]),
      );
}

class _Title extends StatelessWidget {
  const _Title(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          Container(width: 4, height: 18, decoration: BoxDecoration(gradient: Palette.goldGradient, borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: const TextStyle(fontFamily: 'Cinzel', fontSize: 17, fontWeight: FontWeight.w700, color: Palette.gold, letterSpacing: 0.6)),
          ),
        ]),
      );
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.padding = const EdgeInsets.all(18)});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: Palette.dark.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Palette.dark.border.withValues(alpha: 0.6)),
        ),
        child: child,
      );
}

class _Service extends StatelessWidget {
  const _Service(this.icon, this.title);
  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minHeight: 120),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
        decoration: BoxDecoration(color: Palette.dark.surfaceHi, borderRadius: BorderRadius.circular(16)),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(shape: BoxShape.circle, color: Palette.gold.withValues(alpha: 0.14)),
            child: Icon(icon, color: Palette.gold, size: 22),
          ),
          const SizedBox(height: 8),
          Text(title,
              textAlign: TextAlign.center,
              style: TextStyle(color: Palette.dark.text, fontWeight: FontWeight.w700, fontSize: 13.5, height: 1.25)),
        ]),
      );
}

class _Contact extends StatelessWidget {
  const _Contact(this.icon, this.label, this.value, this.onTap);
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    const p = Palette.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: p.surfaceHi, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: Palette.gold, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: TextStyle(color: p.faint, fontSize: 12.5, fontWeight: FontWeight.w600)),
              Text(value, style: TextStyle(color: p.text, fontSize: 15, fontWeight: FontWeight.w700)),
            ]),
          ),
          if (onTap != null) Icon(Icons.chevron_right_rounded, color: p.faint),
        ]),
      ),
    );
  }
}
