import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../api/models.dart';
import '../state/app_state.dart';
import '../theme/palette.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../widgets/live.dart';
import 'auth_screen.dart';

/// What membership opens, and the reader's own membership status.
///
/// Deliberately no prices and no way to pay here: memberships are bought
/// outside the app, and Google Play does not allow other payment methods (or
/// directions to them) inside an app that sells digital content.
class MembershipScreen extends StatelessWidget {
  const MembershipScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final app = context.watch<AppState>();
    return Theme(
      data: AppTheme.of(Palette.dark, Brightness.dark),
      child: Builder(builder: (context) {
        final p = context.pal;
        return Scaffold(
          body: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF21406A), Color(0xFF1C3A60), Color(0xFF183252)],
              ),
            ),
            child: SafeArea(
              child: ListView(padding: const EdgeInsets.fromLTRB(16, 6, 16, 28), children: [
                Row(children: [
                  RoundButton(icon: const Icon(Icons.close_rounded), label: s.close, bare: true, onTap: () => Navigator.pop(context)),
                ]),
                Center(child: Image.asset(Img.premium, height: 104)),
                const SizedBox(height: 10),
                Text(s.membershipTitle, textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800, height: 1.15)),
                const SizedBox(height: 6),
                Text(s.membershipSub, textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 15.5, color: p.muted, fontWeight: FontWeight.w600, height: 1.4)),
                const SizedBox(height: 18),
                Center(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    for (final perk in [s.perkAllMessages, s.perkAudio, s.perkShare, s.perkPremium])
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Container(
                            width: 24,
                            height: 24,
                            decoration: const BoxDecoration(gradient: Palette.goldGradient, shape: BoxShape.circle),
                            child: Icon(Icons.check_rounded, size: 16, color: p.onAccent),
                          ),
                          const SizedBox(width: 10),
                          Flexible(child: Text(perk, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
                        ]),
                      ),
                  ]),
                ),
                const SizedBox(height: 22),
                if (!app.isSignedIn)
                  _StatusCard(
                    icon: Icons.person_rounded,
                    title: s.membershipSignInTitle,
                    body: '${s.trialOnSignUp} ${s.membershipSignInBody}',
                    action: PrimaryButton(
                      label: s.signInOrUp,
                      trailing: const Icon(Icons.arrow_forward_rounded),
                      onPressed: () => push(context, const AuthScreen()),
                    ),
                  )
                else
                  LiveData<Access>(
                    load: () => app.api.access(),
                    builder: (context, a, reload) => a.isTrial
                        ? _StatusCard(icon: Icons.card_giftcard_rounded, gold: true, title: s.freeTrial, body: s.trialDaysLeft(a.daysLeft))
                        : a.tier != null
                        ? _StatusCard(
                            icon: Icons.verified_rounded,
                            gold: true,
                            title: '${a.planName ?? a.tier!} · ${s.active}',
                            body: a.expiresAt != null ? s.planUntil(s.fullDate(a.expiresAt!)) : s.membershipActive,
                          )
                        : _StatusCard(
                            icon: Icons.lock_outline_rounded,
                            title: s.membershipNone,
                            body: s.membershipNoneBody,
                            action: OutlinedButton.icon(
                              onPressed: reload,
                              icon: const Icon(Icons.refresh_rounded),
                              label: Text(s.checkAgain),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                minimumSize: const Size.fromHeight(48),
                                side: BorderSide(color: p.border),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                            ),
                          ),
                  ),
              ]),
            ),
          ),
        );
      }),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.icon, required this.title, required this.body, this.action, this.gold = false});
  final IconData icon;
  final String title;
  final String body;
  final Widget? action;
  final bool gold;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF21406A), Color(0xFF183252)]),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: gold ? Palette.gold.withValues(alpha: 0.8) : p.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, color: gold ? Palette.gold : p.muted),
          const SizedBox(width: 10),
          Expanded(child: Text(title, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: Colors.white))),
        ]),
        const SizedBox(height: 8),
        Text(body, style: const TextStyle(color: Color(0xFFD3DEEA), height: 1.5)),
        if (action != null) ...[const SizedBox(height: 16), SizedBox(width: double.infinity, child: action)],
      ]),
    );
  }
}
