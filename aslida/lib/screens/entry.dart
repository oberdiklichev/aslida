// S0 Splash, A4 Rol, A2 Email, A3 Kod.
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../main.dart';
import '../api.dart';
import '../store.dart';
import '../ui.dart';
import 'guest.dart';
import 'owner.dart';

const _backLine = Color(0xFFDCE5EA);

class SplashPage extends StatelessWidget {
  const SplashPage({super.key});
  @override
  Widget build(BuildContext context) => DarkBar(
    child: Scaffold(
      backgroundColor: C.navy,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => reset(context, homeFor(store.role)),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: AspectRatio(aspectRatio: 390 / 270, child: Art('splash')),
            ),
            const Align(
              alignment: Alignment(0, -0.22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Logo(h: 82, white: true),
                  SizedBox(height: 26),
                  SizedBox(
                    width: 260,
                    child: T('Rasmda qanday bo‘lsa, aslida ham shunday', 16, 400, C.onNavy, h: 24, center: true),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 48,
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (final o in [1.0, .55, .25])
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: C.amber.withValues(alpha: o),
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const T('Davom etish uchun bosing', 13, 600, C.onNavy),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class RolePage extends StatelessWidget {
  const RolePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: C.bg,
    body: Column(
      children: [
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 4),
            child: Row(
              children: [
                const Logo(h: 34),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(color: C.seg, borderRadius: BorderRadius.circular(99)),
                  child: Row(
                    children: [
                      Container(
                        height: 32,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(99)),
                        child: const Center(child: T('O‘z', 13, 700, C.navy)),
                      ),
                      InkWell(
                        onTap: () => say(context, 'Rus tili keyingi versiyada qo‘shiladi'),
                        child: const SizedBox(
                          height: 32,
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 12),
                            child: Center(child: T('Ру', 13, 700, C.soft)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: Stack(
            children: [
              Column(
                children: [
                  Expanded(
                    child: _Half(
                      dark: false,
                      art: 'role_guest',
                      tag: 'MEHMON',
                      title: 'Joy qidiryapman',
                      text: 'Dacha va mehmon uylarini yangi, haqiqiy rasmlariga qarab tanlang.',
                      cta: 'Joylarni ko‘rish',
                      hint: 'Ro‘yxatdan o‘tmasdan ko‘rish mumkin',
                      onTap: () {
                        store.setRole(Role.guest);
                        reset(context, const GuestShell());
                      },
                    ),
                  ),
                  Expanded(
                    child: _Half(
                      dark: true,
                      art: 'role_owner',
                      tag: 'JOY EGASI',
                      title: 'Joyim bor',
                      text: 'Joyingizni qo‘shing va holatini rasm bilan isbotlab, mehmon ishonchini qozoning.',
                      cta: 'Joy qo‘shish',
                      hint: 'Email bilan kirasiz, parol kerak emas',
                      onTap: () async {
                        if (await ensureLogin(context, Role.owner) && context.mounted) {
                          store.setRole(Role.owner);
                          reset(context, const OwnerShell());
                        }
                      },
                    ),
                  ),
                ],
              ),
              Center(
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: C.navy, width: 3),
                  ),
                  child: const Center(child: T('yoki', 12, 800, C.navy)),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Half extends StatelessWidget {
  const _Half({
    required this.dark,
    required this.art,
    required this.tag,
    required this.title,
    required this.text,
    required this.cta,
    required this.hint,
    required this.onTap,
  });
  final bool dark;
  final String art, tag, title, text, cta, hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Material(
      color: dark ? C.navy : C.bg,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.fromLTRB(24, dark ? 30 : 8, 24, dark ? 16 : 28),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: MediaQuery.sizeOf(context).width - 48,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Art(art, w: 132, h: 84, fit: BoxFit.contain),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: dark ? C.amber : C.tealSoft, borderRadius: BorderRadius.circular(99)),
                    child: T(tag, 12, 800, dark ? C.navy : C.tealDark, ls: 1),
                  ),
                  gap8,
                  T(title, 30, 800, dark ? Colors.white : C.navy, h: 36),
                  gap8,
                  T(text, 15, 500, dark ? C.onNavy : C.soft, h: 22),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        height: 46,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        decoration: BoxDecoration(color: dark ? C.amber : C.teal, borderRadius: BorderRadius.circular(23)),
                        child: Row(children: [T(cta, 15, 800, C.navy), gap8, const Ic('arrow', 18, C.navy)]),
                      ),
                      gap12,
                      Expanded(child: T(hint, 12, 500, dark ? C.onNavy : C.mute, h: 16)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Kirgan bo‘lsa darrov true, aks holda email va kod so‘raydi.
Future<bool> ensureLogin(BuildContext context, Role role) async =>
    store.signedIn || (await go<bool>(context, EmailPage(role: role)) ?? false);

class EmailPage extends StatefulWidget {
  const EmailPage({super.key, required this.role});
  final Role role;
  @override
  State<EmailPage> createState() => _EmailPageState();
}

class _EmailPageState extends State<EmailPage> {
  final ctrl = TextEditingController();
  String? error;
  bool busy = false;

  Future<void> send() async {
    if (busy) return;
    final m = ctrl.text.trim().toLowerCase();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[a-z]{2,}$').hasMatch(m)) {
      setState(() => error = m.isEmpty ? 'Emailni yozing' : 'Email noto‘g‘ri yozilgan. Namuna: ism@email.com');
      return;
    }
    if (store.online) {
      setState(() => busy = true);
      try {
        await store.sendCode(m);
      } on ApiError catch (e) {
        if (mounted) setState(() => error = e.message);
        return;
      } finally {
        if (mounted) setState(() => busy = false);
      }
      if (!mounted) return;
    }
    final ok = await go<bool>(context, CodePage(email: m, role: widget.role));
    if (ok == true && mounted) Navigator.pop(context, true);
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final owner = widget.role == Role.owner;
    return Sheet(
      pad: 24,
      bottom: Column(
        children: [
          const T(
            'Davom etib, foydalanish shartlari va maxfiylik siyosatiga rozilik bildirasiz.',
            12,
            500,
            C.mute,
            h: 18,
            center: true,
          ),
          gap12,
          SizedBox(
            width: double.infinity,
            child: Btn('Kodni olish', send, busy: busy),
          ),
        ],
      ),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Round('back', 'Orqaga', () => Navigator.pop(context), border: _backLine),
            owner ? const Pill('JOY EGASI', C.amberSoft, C.amberDark) : const Pill('MEHMON', C.tealSoft, C.tealDark),
          ],
        ),
        const SizedBox(height: 36),
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(color: C.tealSoft, borderRadius: BorderRadius.circular(20)),
            child: const Center(child: Ic('mail', 30, C.tealDark)),
          ),
        ),
        const SizedBox(height: 20),
        const T('Emailingizni kiriting', 28, 800, C.navy, h: 34),
        const SizedBox(height: 10),
        const T('Parol kerak emas. Har safar emailingizga 6 xonali kod yuboramiz.', 15, 500, C.soft, h: 22),
        const Label('Email', top: 28),
        TextField(
          controller: ctrl,
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          autofillHints: const [AutofillHints.email],
          textInputAction: TextInputAction.done,
          style: ts(16, 600, C.ink),
          onChanged: (_) => error == null ? null : setState(() => error = null),
          onSubmitted: (_) => send(),
          decoration: field('ism@email.com').copyWith(errorText: error, errorMaxLines: 3),
        ),
        const SizedBox(height: 20),
        Note(
          'bell',
          owner
              ? 'Rasm olish eslatmalari va mehmon sharhlari shu emailga keladi.'
              : 'Email faqat baho qo‘yish va joylarni saqlash uchun kerak.',
          bg: Colors.white,
          fg: C.soft,
          ic: C.tealDark,
          border: _backLine,
        ),
      ],
    );
  }
}

class CodePage extends StatefulWidget {
  const CodePage({super.key, required this.email, required this.role});
  final String email;
  final Role role;
  @override
  State<CodePage> createState() => _CodePageState();
}

class _CodePageState extends State<CodePage> {
  static const life = Duration(minutes: 5), lock = Duration(minutes: 15);
  static final Map<String, DateTime> _locked = {};
  static final Map<String, int> _tries = {};
  final ctrl = TextEditingController();
  String code = '';
  late DateTime sentAt;
  String? error;
  bool busy = false;
  Timer? timer;

  DateTime? get lockedUntil {
    final t = _locked[widget.email];
    return t != null && t.isAfter(DateTime.now()) ? t : null;
  }

  @override
  void initState() {
    super.initState();
    store.online ? sentAt = DateTime.now() : issue();
    timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  Future<void> resend() async {
    if (!store.online) return setState(issue);
    try {
      await store.sendCode(widget.email);
      if (mounted) {
        setState(() {
          sentAt = DateTime.now();
          error = null;
          ctrl.clear();
        });
      }
    } on ApiError catch (e) {
      if (mounted) setState(() => error = e.message);
    }
  }

  Future<void> checkOnline() async {
    if (busy) return;
    if (ctrl.text.length < 6) return setState(() => error = '6 ta raqamni to‘liq kiriting');
    setState(() => busy = true);
    try {
      await store.verify(widget.email, ctrl.text, widget.role);
      if (mounted) Navigator.pop(context, true);
    } on ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        busy = false;
        error = e.message;
        ctrl.clear();
      });
    }
  }

  /// Faqat demo: kodni telefonning o‘zi yaratadi va tekshiradi.
  void issue() {
    code = (100000 + Random.secure().nextInt(900000)).toString();
    sentAt = DateTime.now();
    error = null;
    ctrl.clear();
  }

  void check() {
    if (store.online) {
      checkOnline();
      return;
    }
    if (lockedUntil != null) return;
    if (ctrl.text.length < 6) {
      setState(() => error = '6 ta raqamni to‘liq kiriting');
    } else if (DateTime.now().difference(sentAt) > life) {
      setState(() => error = 'Kod muddati o‘tdi. Yangi kod oling');
    } else if (ctrl.text != code) {
      setState(() {
        final n = (_tries[widget.email] ?? 0) + 1;
        ctrl.clear();
        if (n >= 5) {
          _locked[widget.email] = DateTime.now().add(lock);
          _tries.remove(widget.email);
        } else {
          _tries[widget.email] = n;
        }
        error = 'Kod noto‘g‘ri. Qolgan urinish: ${5 - n}';
      });
    } else {
      _tries.remove(widget.email);
      store.signIn(widget.email, widget.role);
      Navigator.pop(context, true);
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wait = 60 - DateTime.now().difference(sentAt).inSeconds;
    final until = lockedUntil;
    final text = ctrl.text;
    return Sheet(
      pad: 24,
      bottom: SizedBox(
        width: double.infinity,
        child: Btn('Tasdiqlash', until == null ? check : null, busy: busy),
      ),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Round('back', 'Orqaga', () => Navigator.pop(context), border: _backLine),
        ),
        const SizedBox(height: 36),
        const T('Emailga kod yubordik', 28, 800, C.navy, h: 34),
        const SizedBox(height: 10),
        Text.rich(
          TextSpan(
            style: ts(15, 500, C.soft, h: 22),
            children: [
              TextSpan(text: widget.email, style: ts(15, 800, C.ink)),
              const TextSpan(text: ' manziliga 6 xonali kod yubordik. Kod 5 daqiqa amal qiladi.'),
            ],
          ),
        ),
        const SizedBox(height: 30),
        Stack(
          children: [
            ExcludeSemantics(
              child: Row(
                children: [
                  for (var i = 0; i < 6; i++)
                    Expanded(
                      child: Container(
                        height: 60,
                        margin: EdgeInsets.only(left: i == 0 ? 0 : 9),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: i == text.length ? C.teal : const Color(0xFFB9C8D1),
                            width: i == text.length ? 2.5 : 1.5,
                          ),
                        ),
                        child: Center(child: T(i < text.length ? text[i] : '', 24, 800, C.navy)),
                      ),
                    ),
                ],
              ),
            ),
            Positioned.fill(
              child: Opacity(
                opacity: 0.01,
                child: TextField(
                  key: const Key('code'),
                  controller: ctrl,
                  autofocus: true,
                  enabled: until == null,
                  showCursor: false,
                  keyboardType: TextInputType.number,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  decoration: const InputDecoration(border: InputBorder.none, hintText: '6 xonali kod'),
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                  onChanged: (v) {
                    setState(() => error = null);
                    if (v.length == 6) check();
                  },
                ),
              ),
            ),
          ],
        ),
        if (error != null && until == null) ...[gap8, T(error!, 13, 700, C.red)],
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          children: [
            wait > 0
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Ic('clock', 18, C.soft),
                      const SizedBox(width: 6),
                      T('Qayta yuborish: 0:${min(wait, 59).toString().padLeft(2, '0')}', 14, 700, C.soft),
                    ],
                  )
                : Link('Kodni qayta yuborish', until == null ? resend : null),
            Link('Emailni o‘zgartirish', () => Navigator.pop(context)),
          ],
        ),
        const SizedBox(height: 18),
        if (until != null)
          Note(
            'warn',
            '5 marta xato kiritildi. Yana ${until.difference(DateTime.now()).inMinutes + 1} daqiqadan keyin urinib ko‘ring.',
            bg: C.redSoft,
            fg: C.red,
            ic: C.red,
          )
        else
          const Note('info', 'Xat kelmadimi? Spam papkasini ko‘ring. 5 marta xato kiritilsa, 15 daqiqaga bloklanadi.'),
        if (demo && until == null) ...[
          gap12,
          Note('info', 'Demo: xat yuborilmaydi. Kodingiz: $code', bg: C.blueSoft, fg: C.blue, ic: C.blue),
        ],
      ],
    );
  }
}
