// Joy egasi: O1 Joylarim, O2–O5 Joy qo‘shish, O6 Moderatsiya, O8 AI natijasi, O10 Sharhlar, O11 QR.
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../api.dart';
import '../store.dart';
import '../ui.dart';
import 'camera.dart';
import 'guest.dart';

class OwnerShell extends StatefulWidget {
  const OwnerShell({super.key});
  @override
  State<OwnerShell> createState() => _OwnerShellState();
}

class _OwnerShellState extends State<OwnerShell> {
  int tab = 0;

  void tap(int i) {
    if (i != 1) return setState(() => tab = i);
    final list = store.mine.where(canShoot).toList();
    if (list.isEmpty) {
      say(context, 'Rasm olish uchun avval joyingiz qabul qilinishi kerak');
    } else if (list.length == 1) {
      shootPlace(context, list.first);
    } else {
      openSheet<void>(
        context,
        (c) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const T('Qaysi joyni rasmga olasiz?', 19, 800, C.navy),
            gap12,
            for (final p in list)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Box(
                  onTap: () {
                    Navigator.pop(c);
                    shootPlace(context, p);
                  },
                  child: T(p.name, 15, 700, C.ink),
                ),
              ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    bottomNavigationBar: NavBar(
      const [('home', 'Joylarim'), ('camera', 'Rasm'), ('chat', 'Sharhlar'), ('user', 'Profil')],
      tab,
      tap,
    ),
    body: SafeArea(
      bottom: false,
      child: switch (tab) {
        0 => const MyPlacesTab(),
        2 => const OwnerReviewsTab(),
        _ => const ProfileTab(),
      },
    ),
  );
}

bool canShoot(Place p) => const [Status.active, Status.warning, Status.checking, Status.hidden].contains(p.status);

/// 5 ta burchakni oladi, AI baholaydi va natijani ochadi.
Future<void> shootPlace(BuildContext context, Place p) async {
  final shots = await go<Map<String, String>>(
    context,
    CameraPage(angles: corners, place: p, why: p.leftAt != null ? 'mehmon ketgach' : '3 kunlik tekshiruv'),
  );
  if (shots == null || !context.mounted) return;
  await go(context, AiResultPage(p, [for (final c in corners) shots[c]!]));
}

/// Qaytarilgan joy: 5 ta yangi rasm olib, AI tekshiruviga qayta yuboradi.
Future<void> reshootPlace(BuildContext context, Place p, {bool replace = false}) async {
  final shots = await go<Map<String, String>>(context, const CameraPage(angles: corners, why: 'yangi asl rasmlar'));
  if (shots == null || !context.mounted) return;
  say(context, 'Rasmlar yuborilmoqda…');
  if (!await store.resubmit(p, shots) || !context.mounted) return;
  final page = MaterialPageRoute<void>(builder: (_) => ModerationPage(p));
  unawaited(replace ? Navigator.pushReplacement(context, page) : Navigator.push(context, page));
}

// ---------------------------------------------------------------- O1

class MyPlacesTab extends StatelessWidget {
  const MyPlacesTab({super.key});

  @override
  Widget build(BuildContext context) => Live((context) {
    final list = store.mine, left = list.where((p) => p.leftAt != null && canShoot(p)).toList();
    return RefreshIndicator(
      color: C.tealDark,
      onRefresh: store.refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const T('Joylarim', 26, 800, C.navy, h: 32),
                    T('${store.userName} · ${list.length} ta joy', 13, 500, C.soft),
                  ],
                ),
              ),
              Round('plus', 'Joy qo‘shish', () => go(context, const AddPlacePage()), bg: C.navy, fg: Colors.white, size: 48),
            ],
          ),
          for (final p in left) ...[gap16, _left(context, p)],
          const SizedBox(height: 20),
          const T('Joylar', 17, 800, C.navy, h: 22),
          gap12,
          if (list.isEmpty)
            Empty(
              'home',
              'Hali joyingiz yo‘q',
              'Birinchi joyingizni qo‘shing, 5 daqiqa yetadi.',
              action: 'Joy qo‘shish',
              onTap: () => go(context, const AddPlacePage()),
            ),
          for (final p in list) Padding(padding: const EdgeInsets.only(bottom: 16), child: _card(context, p)),
          Box(
            color: const Color(0xFFE4ECF2),
            border: null,
            r: 18,
            pad: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const T('Rasm qoidasi', 15, 800, C.navy, h: 20),
                for (final (i, t) in const [
                  'Har mehmon ketgach: shu burchaklardan rasm',
                  'Mehmon bo‘lmasa: 3 kunda bir marta',
                  'AI ball 70+ bo‘lsa faol, 40–69 bo‘lsa 48 soatda tuzatish, 40 dan past bo‘lsa joy yashiriladi',
                ].indexed)
                  Padding(
                    padding: const EdgeInsets.only(top: 9),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 22,
                          height: 22,
                          decoration: const BoxDecoration(color: C.navy, shape: BoxShape.circle),
                          child: Center(child: T('${i + 1}', 12, 800, Colors.white)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: T(t, 13, 500, C.ink, h: 18)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  });

  Widget _left(BuildContext context, Place p) {
    final rest = p.leftAt!.add(const Duration(hours: 2)).difference(DateTime.now());
    return Box(
      pad: 16,
      r: 18,
      color: C.amberSoft,
      border: C.amber,
      bw: 1.5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(color: C.amber, shape: BoxShape.circle),
                child: const Center(child: Ic('camera', 22, C.navy)),
              ),
              gap12,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [const T('Mehmon ketdi', 16, 800, C.navy), T('${p.name} · ${hm(p.leftAt!)} da', 13, 500, C.amberInk)],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const T('Yangi mehmon kelishidan oldin 5 ta burchakni rasmga oling.', 14, 500, Color(0xFF3D2A00), h: 20),
          gap12,
          Row(
            children: [
              const Ic('clock', 18, C.amberDark),
              const SizedBox(width: 6),
              Expanded(child: T(rest.isNegative ? 'Kechikdi, hoziroq oling' : 'Qoldi: ${leftText(rest)}', 13, 800, C.amberDark)),
              gap8,
              Btn('Rasm olish', () => shootPlace(context, p), h: 44, size: 15),
            ],
          ),
        ],
      ),
    );
  }

  Widget _card(BuildContext context, Place p) {
    if (p.status == Status.moderation) {
      return Box(
        r: 18,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _title(p),
            const SizedBox(height: 6),
            const T('AI rasmlarni tekshiradi. Javob bermasa, admin ko‘rib chiqadi.', 13, 500, C.soft, h: 18),
            Link('Holatni ko‘rish', () => go(context, ModerationPage(p)), icon: 'next'),
          ],
        ),
      );
    }
    if (p.status == Status.returned || p.status == Status.removed) {
      return Box(
        r: 18,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _title(p),
            const SizedBox(height: 6),
            if (p.reason != null) T(p.reason!, 13, 500, C.soft, h: 18),
            if (p.status == Status.returned)
              Link('Yangi rasm olib, qayta yuborish', () => reshootPlace(context, p), icon: 'next')
            else
              _appeal(context, p),
          ],
        ),
      );
    }
    final due = p.nextDue ?? DateTime.now(), rest = due.difference(DateTime.now());
    final total = p.status == Status.active ? 72 : 48;
    final warn = p.status != Status.active;
    return Box(
      r: 18,
      onTap: () => go(context, PlacePage(p.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Pic(p.seed ? p.thumb : p.cover, w: 76, h: 76, r: 14),
              gap12,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    T(p.name, 15, 800, C.navy),
                    const SizedBox(height: 4),
                    Pill(p.status.label, p.status.bg, p.status.fg, icon: p.status == Status.active ? 'check' : 'warn'),
                    const SizedBox(height: 6),
                    T('★ ${p.ratingText} · ${p.count} sharh${p.score == null ? '' : ' · AI ${p.score}'}', 13, 700, C.soft),
                  ],
                ),
              ),
            ],
          ),
          if (warn && p.reason != null) ...[
            const SizedBox(height: 10),
            Box(color: C.amberSoft, border: null, r: 10, pad: 10, child: T(p.reason!, 13, 600, C.amberInk, h: 18)),
          ],
          gap12,
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            children: [
              T(
                p.status == Status.hidden
                    ? 'Qaytish uchun yangi rasm'
                    : (warn ? 'Tuzatish muddati' : 'Keyingi rasm: mehmon ketgach'),
                12,
                700,
                C.soft,
              ),
              T(rest.isNegative ? 'muddat o‘tdi' : (warn ? leftText(rest) : 'yoki ${leftText(rest)}da'), 12, 700, C.soft),
            ],
          ),
          const SizedBox(height: 6),
          Meter(1 - rest.inMinutes / (total * 60), color: rest.inHours < 12 || warn ? C.amber : C.teal),
          gap8,
          Wrap(
            spacing: 18,
            children: [
              if (p.leftAt == null && p.status == Status.active)
                Link('Mehmon ketdi', () async {
                  if (await store.guestLeft(p) && context.mounted) say(context, 'Endi 5 ta burchakni rasmga oling');
                }),
              if (warn) Link('Rasm olish', () => shootPlace(context, p)),
              Link('QR kod', () => go(context, QrPage(p))),
              if (p.status == Status.hidden) _appeal(context, p),
            ],
          ),
        ],
      ),
    );
  }

  Widget _title(Place p) => Row(
    children: [
      Expanded(child: T(p.name, 15, 800, C.navy)),
      gap8,
      Pill(p.status.label, p.status.bg, p.status.fg),
    ],
  );

  Widget _appeal(BuildContext context, Place p) => store.hasTask(p)
      ? const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: T('Xodim ko‘rib chiqmoqda', 14, 800, C.blue))
      : Link('Ko‘rib chiqishni so‘rash', () => askAppeal(context, p));
}

Future<String?> askText(BuildContext context, String title, String hint, String ok) {
  final ctrl = TextEditingController();
  return openSheet<String>(
    context,
    (c) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        T(title, 19, 800, C.navy),
        gap12,
        TextField(
          controller: ctrl,
          autofocus: true,
          minLines: 3,
          maxLines: 5,
          maxLength: 400,
          style: ts(15, 500, C.ink, h: 22),
          decoration: field(hint).copyWith(counterText: ''),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: Btn(ok, () {
            final t = ctrl.text.trim();
            if (t.isNotEmpty) Navigator.pop(c, t);
          }),
        ),
      ],
    ),
  );
}

Future<void> askAppeal(BuildContext context, Place p) async {
  final t = await askText(context, 'Nega AI xato qildi?', 'Masalan: devor bo‘yalgan, rasm kechqurun olingan', 'Yuborish');
  if (t == null || !context.mounted) return;
  if (await store.appeal(p, t) && context.mounted) say(context, 'So‘rov yuborildi. Xodim joyga borib ko‘radi');
}

// ---------------------------------------------------------------- O2–O5

class AddPlacePage extends StatefulWidget {
  const AddPlacePage({super.key});
  @override
  State<AddPlacePage> createState() => _AddPlacePageState();
}

class _AddPlacePageState extends State<AddPlacePage> {
  int step = 0;
  String type = placeTypes.first;
  int guests = 6, rooms = 2;
  final name = TextEditingController(), price = TextEditingController(), desc = TextEditingController();
  final address = TextEditingController(), phone = TextEditingController(text: '+998 ');
  LatLng? at;
  final base = <String, String>{}, blurry = <String>{}, amenities = <String>{};
  String? error;
  bool busy = false;
  final scroll = ScrollController();

  int get priceValue => int.tryParse(price.text.replaceAll(' ', '')) ?? 0;

  @override
  void dispose() {
    for (final c in [name, price, desc, address, phone]) {
      c.dispose();
    }
    scroll.dispose();
    super.dispose();
  }

  String? missing() => switch (step) {
    0 when name.text.trim().length < 3 => 'Joy nomini yozing',
    0 when priceValue < 10000 => 'Bir kunlik narxni yozing',
    1 when at == null => 'Xaritada joyni belgilang',
    1 when address.text.trim().length < 3 => 'Manzil va mo‘ljalni yozing',
    2 when base.length < 5 =>
      'Yana ${5 - base.length} ta rasm kerak: ${corners.where((c) => !base.containsKey(c)).join(', ').toLowerCase()}',
    3 when phone.text.replaceAll(RegExp(r'\D'), '').length != 12 => 'Telefonni to‘liq yozing: +998 va 9 ta raqam',
    _ => null,
  };

  Future<void> next() async {
    if (busy) return;
    final m = missing();
    if (m != null) return setState(() => error = m);
    FocusScope.of(context).unfocus();
    if (step < 3) {
      setState(() {
        step++;
        error = null;
      });
      if (scroll.hasClients) scroll.jumpTo(0);
      return;
    }
    final p = Place(
      id: 'j${DateTime.now().millisecondsSinceEpoch}',
      name: name.text.trim(),
      type: type,
      address: address.text.trim(),
      price: priceValue,
      guests: guests,
      rooms: rooms,
      desc: desc.text.trim(),
      amenities: amenities.toList(),
      status: Status.moderation,
      art: 'art:house',
      lat: at!.latitude,
      lng: at!.longitude,
      phone: phone.text.trim(),
      mine: true,
      base: Map.of(base),
      created: DateTime.now(),
    );
    setState(() => busy = true);
    final sent = await store.addPlace(p);
    if (!mounted) return;
    setState(() => busy = false);
    if (sent != null) unawaited(Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ModerationPage(sent))));
  }

  Future<void> back() async {
    if (step > 0) {
      setState(() {
        step--;
        error = null;
      });
      return;
    }
    final empty = name.text.isEmpty && price.text.isEmpty && base.isEmpty;
    if (empty || await confirm(context, 'Joy qo‘shish to‘xtatilsinmi?', 'Yozganlaringiz saqlanmaydi.', 'To‘xtatish')) {
      if (mounted) Navigator.pop(context);
    }
  }

  Future<void> shoot(String corner) async {
    final r = await go<Map<String, String>>(context, CameraPage(angles: [corner], why: 'asl rasm'));
    if (r != null && mounted) {
      setState(() {
        base.addAll(r);
        error = null;
      });
    }
  }

  Widget counter(String label, int v, ValueChanged<int> set, int max) {
    Widget b(String t, String sem, VoidCallback f) => Semantics(
      button: true,
      label: sem,
      child: Material(
        color: C.chip,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => setState(f),
          child: SizedBox(width: 44, height: 44, child: Center(child: T(t, 20, 800, C.navy))),
        ),
      ),
    );
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Label(label),
          Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: C.line2),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                b('−', 'Kamaytirish', () => set(v > 1 ? v - 1 : 1)),
                T('$v', 17, 800, C.navy),
                b('+', 'Ko‘paytirish', () => set(v < max ? v + 1 : max)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> info() => [
    const Label('Joy turi', top: 22),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [for (final t in placeTypes) Choice(t, t == type, () => setState(() => type = t), h: 40)],
    ),
    const Label('Nomi', top: 18),
    TextField(
      key: const Key('name'),
      controller: name,
      textCapitalization: TextCapitalization.sentences,
      style: ts(15, 600, C.ink),
      decoration: field('Masalan: Chorvoq bo‘yidagi dacha'),
    ),
    const Label('Narxi, 1 kun'),
    TextField(
      key: const Key('price'),
      controller: price,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(9), _Money()],
      style: ts(15, 600, C.ink),
      decoration: field('1 500 000', suffix: 'so‘m'),
    ),
    Row(
      children: [
        counter('Necha kishi', guests, (v) => guests = v, 60),
        const SizedBox(width: 10),
        counter('Yotoqxonalar', rooms, (v) => rooms = v, 30),
      ],
    ),
    const Label('Tavsif'),
    TextField(
      controller: desc,
      minLines: 3,
      maxLines: 6,
      maxLength: 600,
      style: ts(15, 500, C.ink, h: 22),
      decoration: field('Nimasi yaxshi, atrofda nima bor').copyWith(counterText: ''),
    ),
  ];

  List<Widget> place() => [
    const SizedBox(height: 20),
    const T('Xaritada joyingizni bosing', 16, 800, C.navy, h: 22),
    const SizedBox(height: 10),
    ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: 320,
        child: AslidaMap(
          places: const [],
          pick: at,
          onTap: (v) => setState(() {
            at = v;
            error = null;
          }),
        ),
      ),
    ),
    gap8,
    T(
      at == null ? 'Belgi qo‘yilmagan' : 'Belgilandi: ${at!.latitude.toStringAsFixed(4)}, ${at!.longitude.toStringAsFixed(4)}',
      13,
      600,
      at == null ? C.mute : C.tealDark,
    ),
    const Label('Manzil va mo‘ljal'),
    TextField(
      key: const Key('address'),
      controller: address,
      style: ts(15, 600, C.ink),
      decoration: field('Bo‘stonliq tumani, Chorvoq'),
    ),
  ];

  List<Widget> photos() => [
    gap16,
    const Note(
      'frame',
      'Bu rasmlar asl nusxa bo‘ladi. Keyin har safar shu joydan, shu burchakdan rasm olasiz va AI ularni solishtiradi.',
      bg: C.navy,
      fg: Color(0xFFE6F1F4),
      ic: C.teal,
    ),
    const SizedBox(height: 18),
    Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [const T('Majburiy burchaklar', 16, 800, C.navy, h: 22), T('${base.length} / 5 tayyor', 13, 800, C.soft)],
    ),
    const SizedBox(height: 10),
    LayoutBuilder(
      builder: (c, b) => Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [for (final k in corners) SizedBox(width: (b.maxWidth - 10) / 2, height: 132, child: tile(k))],
      ),
    ),
    const SizedBox(height: 14),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (i, t) in const [('sun', 'Kunduzi'), ('bulb', 'Chiroq yoqilgan'), ('wide', 'Uzoqroqdan')])
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: C.line),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [Ic(i, 14, C.soft), const SizedBox(width: 5), T(t, 12, 700, C.soft)],
            ),
          ),
      ],
    ),
  ];

  Widget tile(String k) {
    final pic = base[k];
    if (pic == null) {
      return Box(
        r: 14,
        border: const Color(0xFF9FB2BE),
        bw: 1.5,
        onTap: () => shoot(k),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Ic('camera', 28, C.navy),
            const SizedBox(height: 6),
            T(k, 13, 800, C.navy),
            const T('Rasmga olish', 12, 600, C.soft),
          ],
        ),
      );
    }
    return Box(
      r: 14,
      pad: 0,
      onTap: () => shoot(k),
      child: Column(
        children: [
          Expanded(child: Pic(pic, h: double.infinity)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                Expanded(child: T(k, 13, 800, C.ink)),
                Container(
                  width: 22,
                  height: 22,
                  decoration: const BoxDecoration(color: C.teal, shape: BoxShape.circle),
                  child: const Center(child: Ic('check', 13, C.navy)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> extras() => [
    const Label('Nimalar bor?', top: 22),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final a in allAmenities)
          Choice(
            a,
            amenities.contains(a),
            () => setState(() => amenities.contains(a) ? amenities.remove(a) : amenities.add(a)),
            soft: true,
            h: 40,
          ),
      ],
    ),
    const Label('Mehmonlar uchun telefon', top: 20),
    TextField(
      key: const Key('phone'),
      controller: phone,
      keyboardType: TextInputType.phone,
      style: ts(15, 600, C.ink),
      decoration: field('+998 00 000 00 00'),
    ),
    gap16,
    const Note('info', 'AI 5 ta rasmni tekshirib, yarim daqiqacha ichida javob beradi. Hammasi joyida bo‘lsa, joy darhol katalogga chiqadi.'),
  ];

  @override
  Widget build(BuildContext context) {
    const names = ['Ma’lumot', 'Manzil', 'Rasmlar', 'Qulayliklar'];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (did, _) => did ? null : back(),
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  controller: scroll,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  children: [
                    Head(step == 2 ? 'Asosiy rasmlar' : 'Joy qo‘shish', trailing: '${step + 1} / 4', onBack: back),
                    gap16,
                    Row(
                      children: [
                        for (var i = 0; i < 4; i++) ...[
                          if (i > 0) const SizedBox(width: 6),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  height: 5,
                                  decoration: BoxDecoration(
                                    color: i <= step ? C.teal : const Color(0xFFD3DEE5),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                T(names[i], 11, i == step ? 800 : 700, i == step ? C.tealDark : C.mute, max: 1),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    ...switch (step) {
                      0 => info(),
                      1 => place(),
                      2 => photos(),
                      _ => extras(),
                    },
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  children: [
                    if (error != null || (step == 2 && base.length < 5)) ...[
                      T(error ?? missing()!, 13, 600, C.amberDark, center: true),
                      gap8,
                    ],
                    SizedBox(
                      width: double.infinity,
                      child: Btn(
                        step == 3 ? 'Tekshiruvga yuborish' : 'Keyingi',
                        step == 2 && base.length < 5 ? null : next,
                        busy: busy,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Money extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue a, TextEditingValue b) {
    final t = b.text.isEmpty ? '' : money(int.parse(b.text));
    return TextEditingValue(
      text: t,
      selection: TextSelection.collapsed(offset: t.length),
    );
  }
}

// ---------------------------------------------------------------- O6

class ModerationPage extends StatelessWidget {
  const ModerationPage(this.p, {super.key});
  final Place p;
  @override
  Widget build(BuildContext context) => Live((context) {
    final ok = p.status == Status.active, back = p.status == Status.returned;
    Widget step(String title, String sub, int state) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: state == 2 ? C.teal : Colors.white,
              shape: BoxShape.circle,
              border: state == 2 ? null : Border.all(color: state == 1 ? C.amber : C.line2, width: state == 1 ? 4 : 2),
            ),
            child: state == 2 ? const Center(child: Ic('check', 15, C.navy)) : null,
          ),
          gap12,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [T(title, 15, 800, state == 0 ? C.mute : C.navy), T(sub, 13, 500, state == 0 ? C.mute : C.soft, h: 18)],
            ),
          ),
        ],
      ),
    );
    return Sheet(
      bottom: SizedBox(
        width: double.infinity,
        child: ok
            ? Btn('QR kodni ko‘rish', () => go(context, QrPage(p)), icon: 'qr')
            : back
            ? Btn('Yangi rasm olish', () => reshootPlace(context, p, replace: true))
            : Btn('Joylarimga qaytish', () => Navigator.pop(context), bg: C.bg, fg: C.navy, border: C.navy),
      ),
      children: [
        const Head('Joy yuborildi', close: true),
        const SizedBox(height: 18),
        const Center(child: Art('doc', w: 96, h: 88, fit: BoxFit.contain)),
        gap16,
        T(ok ? 'Joyingiz faol' : (back ? 'Tuzatish kerak' : 'Ko‘rib chiqilmoqda'), 26, 800, C.navy, h: 32, center: true),
        gap8,
        T(
          ok
              ? 'Joy katalogda chiqdi. QR kodni kirish eshigiga qo‘ying.'
              : (back ? p.reason ?? '' : 'AI rasmlarni tekshirib, o‘zi qaror beradi. Javob bermasa, admin ko‘rib chiqadi.'),
          15,
          500,
          C.soft,
          h: 22,
          center: true,
        ),
        const SizedBox(height: 20),
        Box(
          r: 18,
          child: Column(
            children: [
              step('Yuborildi', when(p.created ?? DateTime.now()), 2),
              step('Tekshirilmoqda', 'AI 5 ta asosiy rasmni ko‘radi', ok ? 2 : 1),
              step('Faol', 'Joy katalogda chiqadi, QR kod beriladi', ok ? 2 : 0),
            ],
          ),
        ),
        gap12,
        Box(
          pad: 12,
          child: Row(
            children: [
              Pic(p.seed ? p.thumb : p.cover, w: 52, h: 52, r: 12),
              gap12,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    T(p.name, 15, 800, C.navy),
                    T('${p.type} · ${p.guests} kishi · ${p.base.length} rasm', 13, 500, C.soft),
                  ],
                ),
              ),
            ],
          ),
        ),
        gap12,
        if (store.online) ...[AiRate(p, auto: true), gap12],
        const Note(
          'qr',
          'Qabul qilingach, QR kodni chop eting va kirish eshigiga yopishtiring. Mehmonlar faqat shu kod orqali baho qo‘ya oladi.',
        ),
      ],
    );
  });
}

/// Yangi joy rasmlariga AI bahosi, oyna ochilishi bilan o‘zi boshlanadi.
class AiRate extends StatefulWidget {
  const AiRate(this.p, {this.auto = false, super.key});
  final Place p;
  final bool auto;
  @override
  State<AiRate> createState() => _AiRateState();
}

class _AiRateState extends State<AiRate> {
  bool busy = false;
  String? error;

  @override
  void initState() {
    super.initState();
    if (widget.auto && widget.p.ai == null && widget.p.status == Status.moderation) run();
  }

  Future<void> run() async {
    setState(() {
      busy = true;
      error = null;
    });
    final e = await store.rate(widget.p);
    if (!mounted) return;
    setState(() {
      busy = false;
      error = e;
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.p.ai;
    if (r == null && widget.p.status != Status.moderation) return const SizedBox();
    return Box(
      r: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(child: T('AI bahosi', 15, 800, C.navy)),
              if (r != null) T('${r.score} / 100', 17, 800, scoreColor(r.score)),
              if (busy) const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 3, color: C.teal)),
            ],
          ),
          gap8,
          if (r == null) ...[
            T(busy ? 'AI 5 ta rasmni ko‘rmoqda, yarim daqiqacha kuting' : error ?? 'Rasmlar hali baholanmagan', 14, 500, C.soft, h: 20),
            if (!busy) Link('AI bahosini olish', run),
          ] else ...[
            if ((r.note ?? '').isNotEmpty) T(r.note!, 14, 500, C.ink, h: 20),
            const SizedBox(height: 10),
            AiCorners(r.byCorner),
            for (final i in r.issues) AiLine('bang', const Color(0xFFB87514), i),
          ],
        ],
      ),
    );
  }
}

class AiCorners extends StatelessWidget {
  const AiCorners(this.by, {super.key});
  final List<int> by;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < corners.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: [
              SizedBox(width: 88, child: T(corners[i], 13, 700, C.ink)),
              Expanded(child: Meter(by[i] / 100, color: by[i] >= 70 ? C.teal : (by[i] >= 40 ? C.amber : C.redLine))),
              SizedBox(
                width: 36,
                child: Align(alignment: Alignment.centerRight, child: T('${by[i]}', 13, 800, C.ink)),
              ),
            ],
          ),
        ),
    ],
  );
}

class AiLine extends StatelessWidget {
  const AiLine(this.icon, this.color, this.text, {super.key});
  final String icon, text;
  final Color color;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Ic(icon, 18, color),
        gap8,
        Expanded(child: T(text, 14, 500, C.ink, h: 20)),
      ],
    ),
  );
}

// ---------------------------------------------------------------- O8

class AiResultPage extends StatefulWidget {
  const AiResultPage(this.p, this.shots, {super.key});
  final Place p;
  final List<String> shots;
  @override
  State<AiResultPage> createState() => _AiResultPageState();
}

class _AiResultPageState extends State<AiResultPage> {
  AiReport? r;
  String? failed;

  @override
  void initState() {
    super.initState();
    run();
  }

  Future<void> run() async {
    setState(() => failed = null);
    try {
      // Juda tez tugasa ham “tahlil ketmoqda” ko‘rinib ulgursin.
      final out =
          (await Future.wait<Object?>([store.analyse(widget.p, widget.shots), Future.delayed(const Duration(milliseconds: 900))]))
                  .first
              as AiReport;
      if (!mounted) return;
      store.applyReport(widget.p, out);
      setState(() => r = out);
    } catch (e) {
      debugPrint('AI tahlil xatosi: $e');
      if (mounted) setState(() => failed = e is ApiError ? e.message : 'Rasm fayli ochilmadi. Yana urinib ko‘ring.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = this.r, p = widget.p;
    if (r == null) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: failed != null
                ? Empty('warn', 'Rasmlar solishtirilmadi', failed!, action: 'Qayta urinish', onTap: run)
                : const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(width: 56, height: 56, child: CircularProgressIndicator(strokeWidth: 6, color: C.teal)),
                      SizedBox(height: 20),
                      T('AI rasmlarni solishtirmoqda', 18, 800, C.navy),
                      SizedBox(height: 6),
                      T('5 ta burchak, yarim daqiqacha kuting', 14, 500, C.soft),
                    ],
                  ),
          ),
        ),
      );
    }
    final good = r.score >= 70, mid = !good && r.score >= 40;
    final color = good ? C.teal : (mid ? C.amber : C.redLine);
    final worst = r.byCorner.indexOf(r.byCorner.reduce(min));
    final checking = p.status == Status.checking;
    Widget section(String title, List<Widget> kids) => Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Box(
        r: 20,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [T(title, 15, 800, C.navy, h: 22), const SizedBox(height: 10), ...kids],
        ),
      ),
    );
    return Sheet(
      bottom: Column(
        children: [
          T(
            good ? 'Keyingi rasm: keyingi mehmon ketgach yoki 3 kun ichida' : 'Tuzatib, 48 soat ichida qayta rasm oling',
            13,
            500,
            C.soft,
            h: 18,
            center: true,
          ),
          const SizedBox(height: 10),
          if (!good) ...[
            SizedBox(
              width: double.infinity,
              child: Btn('Qayta rasm olish', () {
                Navigator.pop(context);
                shootPlace(context, p);
              }),
            ),
            const SizedBox(height: 10),
          ],
          SizedBox(
            width: double.infinity,
            child: Btn(
              'Tayyor',
              () => Navigator.pop(context),
              bg: good ? C.navy : C.bg,
              fg: good ? Colors.white : C.navy,
              border: good ? null : C.navy,
            ),
          ),
        ],
      ),
      children: [
        Head('AI natijasi', sub: '${p.name} · 5 burchak', close: true),
        gap16,
        Box(
          r: 20,
          pad: 20,
          child: Column(
            children: [
              SizedBox(
                width: 150,
                height: 150,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(7),
                      child: CircularProgressIndicator(
                        value: r.score / 100,
                        strokeWidth: 14,
                        color: color,
                        backgroundColor: C.line,
                        strokeCap: StrokeCap.round,
                      ),
                    ),
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [T('${r.score}', 48, 800, C.navy, h: 52), const T('/ 100', 13, 700, C.mute)],
                      ),
                    ),
                  ],
                ),
              ),
              gap12,
              Pill(
                good ? 'Holat yaxshi' : (mid ? 'Tuzatish kerak' : 'Joy yashirildi'),
                good ? C.tealSoft : (mid ? C.amberSoft : C.redSoft),
                good ? C.tealDark : (mid ? C.amberDark : C.red),
                icon: good ? 'check' : 'warn',
                size: 13,
              ),
              const SizedBox(height: 10),
              T(
                checking
                    ? 'Ball saqlandi. Joy xodim tekshiruvida, yakuniy qarorni xodim beradi.'
                    : (good
                          ? 'Joyingiz faol qoladi. Mehmonlar “bugun tasdiqlangan” belgisini ko‘radi.'
                          : (mid
                                ? 'Joy ogohlantirish bilan ko‘rinadi. 48 soatda tuzatilmasa, yashiriladi.'
                                : 'Mehmonlar joyni ko‘rmaydi. Tuzatib qayta rasm oling yoki Joylarim oynasidan ko‘rib chiqishni so‘rang.')),
                14,
                500,
                C.soft,
                h: 20,
                center: true,
              ),
            ],
          ),
        ),
        if (r.sample) ...[
          const SizedBox(height: 14),
          const Note(
            'info',
            'Demo: asl yoki yangi rasm chizma bo‘lgani uchun ball namunaviy. O‘zingiz qo‘shgan joyda rasmlar haqiqatan solishtiriladi.',
            bg: C.blueSoft,
            fg: C.blue,
            ic: C.blue,
          ),
        ],
        if (!r.ai) ...[
          const SizedBox(height: 14),
          const Note('info', 'AI hozir javob bermadi. Ball oddiy solishtirish bilan hisoblandi.', bg: C.blueSoft, fg: C.blue, ic: C.blue),
        ],
        section('Avval va hozir · ${corners[worst]}', [
          Row(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Pic(p.base[corners[worst]] ?? cornerArt[worst], h: 110, r: 12),
                    Positioned(left: 6, top: 6, child: Pill('Asl', C.navy, Colors.white, size: 11)),
                  ],
                ),
              ),
              gap8,
              Expanded(
                child: Stack(
                  children: [
                    Pic(r.sample && r.shots[worst] == 'art:yard' ? 'art:yard_now' : r.shots[worst], h: 110, r: 12),
                    Positioned(left: 6, top: 6, child: Pill('Bugun · ${hm(DateTime.now())}', C.teal, C.navy, size: 11)),
                  ],
                ),
              ),
            ],
          ),
        ]),
        section('Burchaklar bo‘yicha', [
          AiCorners(r.byCorner),
        ]),
        section('Nimani ko‘rdi', [
          if ((r.note ?? '').isNotEmpty)
            AiLine(good ? 'check' : 'info', good ? C.tealDark : C.blue, r.note!)
          else if (r.issues.length <= 1)
            const AiLine('check', C.tealDark, 'Umumiy ko‘rinish asl rasmga mos'),
          for (final i in r.issues) AiLine('bang', const Color(0xFFB87514), i),
        ]),
      ],
    );
  }
}

// ---------------------------------------------------------------- O10, O11

class OwnerReviewsTab extends StatelessWidget {
  const OwnerReviewsTab({super.key});
  @override
  Widget build(BuildContext context) => Live((context) {
    final withReviews = store.mine.where((p) => p.reviews.isNotEmpty);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
      children: [
        const T('Sharhlar', 26, 800, C.navy, h: 32),
        const T('Bahoni o‘chirib bo‘lmaydi, lekin javob yozsa bo‘ladi.', 13, 500, C.soft),
        if (withReviews.isEmpty)
          const Empty('chat', 'Hali sharh yo‘q', 'QR kodni eshikka qo‘ying: mehmonlar shu kod orqali baho qoldiradi.'),
        for (final p in withReviews) ...[
          Label(p.name, top: 20),
          if (p.status == Status.checking)
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Note(
                'search',
                '7 kun ichida 1★ va 5★ tushdi: joy xodim tekshiruvida.',
                bg: C.purpleSoft,
                fg: C.purple,
                ic: C.purple,
              ),
            ),
          for (final r in p.reviews)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ReviewCard(
                r,
                onReply: () async {
                  final t = await askText(context, 'Mehmonga javob', 'Rahmat! …', 'Javobni yuborish');
                  if (t != null) await store.reply(p, r, t);
                },
              ),
            ),
        ],
      ],
    );
  });
}

class QrPage extends StatelessWidget {
  const QrPage(this.p, {super.key});
  final Place p;
  @override
  Widget build(BuildContext context) => Sheet(
    children: [
      Head('Joyning QR kodi', sub: p.name),
      const SizedBox(height: 24),
      Box(
        r: 24,
        pad: 24,
        child: Column(
          children: [
            const Logo(h: 40),
            gap16,
            QrImageView(
              data: p.qr ?? qrText(p),
              size: 230,
              eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: C.navy),
              dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: C.navy),
            ),
            gap16,
            T(p.name, 18, 800, C.navy, center: true),
            const SizedBox(height: 4),
            const T('Skanerlang va joyga baho bering', 14, 600, C.soft, center: true),
          ],
        ),
      ),
      gap16,
      const Note('qr', 'Ekranni rasmga oling, chop eting va kirish eshigiga yopishtiring. Mehmon shu kodsiz baho qo‘ya olmaydi.'),
    ],
  );
}
