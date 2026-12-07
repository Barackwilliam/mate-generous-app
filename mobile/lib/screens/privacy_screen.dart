import 'package:flutter/services.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/palette.dart';
import '../widgets/live.dart';

/// The privacy policy, fetched from the server (the same text as the web page)
/// and kept for offline reading like everything else.
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final app = context.read<AppState>();
    final p = context.pal;
    return Scaffold(
      appBar: AppBar(title: Text(s.privacyPolicy)),
      body: LiveData<Map<String, dynamic>>(
        watchKey: s.lang,
        load: () => app.api.privacy(s.lang),
        builder: (context, data, _) => ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
          HtmlWidget(
            data['html'] as String? ?? '',
            textStyle: TextStyle(fontSize: 15.5, height: 1.6, color: p.text),
            customStylesBuilder: (el) => switch (el.localName) {
              'h2' => {'font-size': '1.15em', 'font-weight': '800', 'margin': '20px 0 6px'},
              _ => null,
            },
          ),
          if (data['url'] != null) ...[
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: data['url'] as String));
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.linkCopied)));
              },
              icon: const Icon(Icons.link_rounded),
              label: Text(data['url'] as String, overflow: TextOverflow.ellipsis),
            ),
          ],
        ]),
      ),
    );
  }
}
