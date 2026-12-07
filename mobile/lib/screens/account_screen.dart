import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../state/app_state.dart';
import '../theme/palette.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../widgets/live.dart';
import 'auth_screen.dart';
import 'membership_screen.dart';
import 'privacy_screen.dart';
import 'reader_screen.dart' show Segmented, ThemeSwitch;

/// Profile, plan status, language, appearance, text size and sign out.
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  Future<void> _editProfile(BuildContext context, AppUser user) async {
    final app = context.read<AppState>();
    final s = app.s;
    final name = TextEditingController(text: user.fullName);
    final phone = TextEditingController(text: user.phone == null ? '' : '0${user.phone!.substring(3)}');
    String? error;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.pal.bg,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(s.editProfile, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            WhiteField(controller: name, hint: s.fullName, icon: Icons.person_outline_rounded, capitalize: true),
            const SizedBox(height: 12),
            WhiteField(controller: phone, hint: s.phoneOptional, icon: Icons.phone_outlined, keyboard: TextInputType.phone),
            if (error != null) ...[
              const SizedBox(height: 10),
              Text(error!, style: const TextStyle(color: Color(0xFFFF8A8A), fontWeight: FontWeight.w700)),
            ],
            const SizedBox(height: 18),
            PrimaryButton(
              label: s.save,
              onPressed: () async {
                try {
                  await app.updateProfile(fullName: name.text.trim(), phone: phone.text.trim());
                  if (context.mounted) Navigator.pop(context);
                } on ApiException catch (e) {
                  setSheet(() => error = errorText(s, e));
                }
              },
            ),
          ]),
        ),
      ),
    );
  }

  Future<void> _deleteAccount(BuildContext context) async {
    final app = context.read<AppState>();
    final s = app.s;
    final password = TextEditingController();
    var hidden = true;
    var busy = false;
    String? error;
    final deleted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.pal.bg,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              const Icon(Icons.warning_amber_rounded, color: _danger),
              const SizedBox(width: 8),
              Expanded(child: Text(s.deleteAccount, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
            ]),
            const SizedBox(height: 10),
            Text(s.deleteAccountBody, style: TextStyle(color: context.pal.muted, height: 1.45)),
            const SizedBox(height: 16),
            Text(s.enterPasswordToConfirm, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            WhiteField(
              controller: password,
              hint: s.password,
              icon: Icons.lock_outline_rounded,
              obscure: hidden,
              onToggleObscure: () => setSheet(() => hidden = !hidden),
            ),
            if (error != null) ...[
              const SizedBox(height: 10),
              Text(error!, style: const TextStyle(color: Color(0xFFFF8A8A), fontWeight: FontWeight.w700)),
            ],
            const SizedBox(height: 18),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: _danger,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(52),
                shape: const StadiumBorder(),
              ),
              onPressed: busy
                  ? null
                  : () async {
                      if (password.text.isEmpty) return;
                      setSheet(() => busy = true);
                      try {
                        await app.deleteAccount(password.text);
                        if (context.mounted) Navigator.pop(context, true);
                      } on ApiException catch (e) {
                        setSheet(() {
                          busy = false;
                          error = errorText(s, e);
                        });
                      }
                    },
              child: busy
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                  : Text(s.deleteForever, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            ),
            const SizedBox(height: 6),
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(s.cancel)),
          ]),
        ),
      ),
    );
    if (deleted == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.accountDeleted)));
      Navigator.pop(context);
    }
  }

  Future<void> _pickReminderTime(BuildContext context) async {
    final app = context.read<AppState>();
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: app.reminderHour, minute: app.reminderMinute),
      builder: (context, child) =>
          MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true), child: child!),
    );
    if (picked != null) await app.setReminder(on: true, hour: picked.hour, minute: picked.minute);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.s;
    final p = context.pal;
    final user = app.user;

    Widget card(List<Widget> children) => Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: p.border)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
        );

    return Scaffold(
      body: NightBackground(
        child: SafeArea(
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 6, 16, 32), children: [
            Row(children: [
              RoundButton(icon: const Icon(Icons.arrow_back_rounded), label: s.back, bare: true, onTap: () => Navigator.pop(context)),
              const SizedBox(width: 4),
              Expanded(child: Text(s.account, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800))),
            ]),
            const SizedBox(height: 16),
            if (user == null)
              PrimaryButton(label: s.signInOrUp, onPressed: () => push(context, const AuthScreen()))
            else ...[
              InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => _editProfile(context, user),
                child: Row(children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: const BoxDecoration(gradient: Palette.goldGradient, shape: BoxShape.circle),
                    alignment: Alignment.center,
                    child: Text(user.initials, style: TextStyle(color: p.onAccent, fontWeight: FontWeight.w800, fontSize: 20)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(user.fullName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                      Text([user.email, if (user.phone != null) '+${user.phone}'].join(' · '),
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: p.muted)),
                    ]),
                  ),
                  Icon(Icons.edit_rounded, color: p.muted, semanticLabel: s.editProfile),
                ]),
              ),
              const SizedBox(height: 16),
              LiveData<Access>(
                load: () => app.api.access(),
                loading: const SizedBox.shrink(),
                builder: (context, a, _) {
                  final paid = a.tier != null;
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFF3A1A86), Color(0xFF1B2462)]),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: paid ? p.accent : p.border),
                    ),
                    child: Row(children: [
                      Image.asset(Img.premium, width: 56),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(paid ? '${a.planName ?? a.tier!} · ${s.active}' : s.freePlan,
                              style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: Colors.white)),
                          Text(paid && a.expiresAt != null ? s.planUntil(s.fullDate(a.expiresAt!)) : s.freePlanSub,
                              style: const TextStyle(fontSize: 12.5, color: Color(0xFFD5DAF5))),
                        ]),
                      ),
                      TextButton(
                        onPressed: () => push(context, const MembershipScreen()),
                        style: TextButton.styleFrom(foregroundColor: Palette.gold, minimumSize: const Size(44, 44)),
                        child: Text(paid ? s.manage : s.joinNow, style: const TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ]),
                  );
                },
              ),
            ],
            const SizedBox(height: 14),
            card([
              Row(children: [
                Icon(Icons.language_rounded, color: p.accentText, size: 20),
                const SizedBox(width: 10),
                Text(s.appLanguage, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
              ]),
              const SizedBox(height: 12),
              Segmented<String>(options: const {'sw': 'Kiswahili', 'en': 'English'}, value: app.lang, onChanged: app.setLang),
            ]),
            const SizedBox(height: 12),
            _ReminderCard(onPickTime: () => _pickReminderTime(context)),
            const SizedBox(height: 12),
            card([
              Text(s.appearance, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              ThemeSwitch(value: app.themeMode, onChanged: app.setThemeMode),
              const SizedBox(height: 16),
              Text(s.readerLook, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              Segmented<bool>(options: {true: s.light, false: s.dark}, value: app.readerLight, onChanged: app.setReaderLight),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(child: Text(s.textSize, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800))),
                Text('Aa', style: TextStyle(fontFamily: AppTheme.serif, fontSize: 15 * app.fontScale, color: p.accentText)),
              ]),
              Slider(min: AppState.minFont, max: AppState.maxFont, divisions: 7, value: app.fontScale, onChanged: app.setFontScale),
            ]),
            if (user != null) ...[
              const SizedBox(height: 12),
              Material(
                color: p.surface,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: p.border)),
                child: ListTile(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  leading: const Icon(Icons.logout_rounded, color: Color(0xFFFF8A8A)),
                  title: Text(s.signOut, style: const TextStyle(color: Color(0xFFFF8A8A), fontWeight: FontWeight.w800)),
                  onTap: () async {
                    await app.signOut();
                    if (context.mounted) Navigator.pop(context);
                  },
                ),
              ),
              const SizedBox(height: 6),
              Center(
                child: TextButton.icon(
                  onPressed: () => _deleteAccount(context),
                  style: TextButton.styleFrom(foregroundColor: p.muted, minimumSize: const Size(44, 44)),
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: Text(s.deleteAccount, style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
            const SizedBox(height: 10),
            Center(
              child: TextButton.icon(
                onPressed: () => push(context, const PrivacyScreen()),
                style: TextButton.styleFrom(foregroundColor: p.muted, minimumSize: const Size(44, 44)),
                icon: const Icon(Icons.privacy_tip_outlined, size: 18),
                label: Text(s.privacyPolicy, style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(height: 8),
            Text(s.openSourceFonts, textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: p.faint)),
          ]),
        ),
      ),
    );
  }
}

const _danger = Color(0xFFE5484D);

/// On/off switch and time for the nightly Kesha reminder.
class _ReminderCard extends StatefulWidget {
  const _ReminderCard({required this.onPickTime});
  final VoidCallback onPickTime;

  @override
  State<_ReminderCard> createState() => _ReminderCardState();
}

class _ReminderCardState extends State<_ReminderCard> {
  bool _blocked = false;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final app = context.read<AppState>();
    final ok = !app.reminderOn || await app.reminder.canNotify();
    if (mounted) setState(() => _blocked = !ok);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.s;
    final p = context.pal;
    final time = '${app.reminderHour.toString().padLeft(2, '0')}:${app.reminderMinute.toString().padLeft(2, '0')}';
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 12),
      decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: p.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.notifications_active_outlined, color: p.accentText, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.reminder, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
              Text(app.reminderOn ? s.reminderAt(time) : s.reminderOff, style: TextStyle(fontSize: 13, color: p.muted)),
            ]),
          ),
          Switch(
            value: app.reminderOn,
            activeThumbColor: Palette.gold,
            onChanged: (on) async {
              final ok = await app.setReminder(on: on);
              if (mounted) setState(() => _blocked = on && !ok);
            },
          ),
        ]),
        if (app.reminderOn)
          TextButton.icon(
            onPressed: widget.onPickTime,
            style: TextButton.styleFrom(foregroundColor: p.accentText, minimumSize: const Size(44, 44)),
            icon: const Icon(Icons.schedule_rounded, size: 18),
            label: Text('${s.changeTime} · $time', style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        if (_blocked)
          Padding(
            padding: const EdgeInsets.only(right: 8, top: 2),
            child: Text(s.notificationsBlocked, style: const TextStyle(fontSize: 12.5, color: Color(0xFFFF8A8A), height: 1.35)),
          ),
      ]),
    );
  }
}
