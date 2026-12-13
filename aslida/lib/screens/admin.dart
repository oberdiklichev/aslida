// Admin: W1 Umumiy holat, W2 Yangi joylar, W3 Nizoli joylar, W4 Odamlar va jurnal.
// Planshetda yonma-yon, telefonda ustma-ust joylashadi.
import 'package:flutter/material.dart';

import '../store.dart';
import '../ui.dart';
import 'guest.dart';
import 'owner.dart';
import 'staff.dart';

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});
  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  int page = 2, filter = 0;
  String? selected;
  String query = '';

  @override
  Widget build(BuildContext context) => Live((context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final fresh = store.places.where((p) => p.status == Status.moderation).length;
    final items = [
      ('Umumiy holat', 0),
      ('Yangi joylar', fresh),
      ('Nizoli joylar', store.openTasks.length),
      ('Odamlar va jurnal', 0),
    ];
    Widget item(int i) {
      final on = i == page;
      return Material(
        color: on ? C.teal : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => setState(() => page = i),
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisSize: wide ? MainAxisSize.max : MainAxisSize.min,
              children: [
                T(items[i].$1, 14, on ? 800 : 700, on ? C.navy : C.onNavy),
                if (wide) const Spacer() else if (items[i].$2 > 0) gap8,
                if (items[i].$2 > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: on ? C.navy : const Color(0xFF1E4A5E),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: T('${items[i].$2}', 12, 800, Colors.white),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    final brand = Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [Logo(h: 28, white: true), SizedBox(height: 2), T('Admin panel', 12, 500, Color(0xFFB8CDD6))],
          ),
        ),
        Round(
          'user',
          'Profil',
          () => go(context, Scaffold(body: SafeArea(child: const ProfileTab()))),
          bg: const Color(0xFF1E4A5E),
          fg: Colors.white,
          size: 40,
        ),
      ],
    );
    final body = ListView(
      padding: EdgeInsets.all(wide ? 32 : 16),
      children: switch (page) {
        0 => overview(),
        1 => moderation(context),
        2 => disputes(context, wide),
        _ => people(),
      },
    );
    return DarkBar(
      child: Scaffold(
        backgroundColor: C.navy,
        body: SafeArea(
          bottom: false,
          child: wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: 240,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            brand,
                            const SizedBox(height: 24),
                            for (var i = 0; i < 4; i++) Padding(padding: const EdgeInsets.only(bottom: 4), child: item(i)),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: ColoredBox(color: C.bg, child: body),
                    ),
                  ],
                )
              : Column(
                  children: [
                    Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 10), child: brand),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                      child: Row(children: [for (var i = 0; i < 4; i++) item(i)]),
                    ),
                    Expanded(
                      child: ColoredBox(color: C.bg, child: body),
                    ),
                  ],
                ),
        ),
      ),
    );
  });

  Widget title(String t, String sub) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [T(t, 28, 800, C.navy, h: 34), const SizedBox(height: 4), T(sub, 14, 500, C.soft, h: 20)],
    ),
  );

  // ---- W1
  List<Widget> overview() {
    int n(Status s) => store.places.where((p) => p.status == s).length;
    return [
      title('Umumiy holat', 'Joylar holati va navbatlar'),
      Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final s in Status.values)
            Container(
              width: 156,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: s.bg, borderRadius: BorderRadius.circular(16)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [T('${n(s)}', 32, 800, s.fg, h: 38), T(s.label, 13, 700, s.fg)],
              ),
            ),
        ],
      ),
      const Label('Xodimlar bandligi', top: 24),
      for (final s in store.staff)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Box(
            child: Row(
              children: [
                Expanded(child: T(s, 15, 700, C.ink)),
                T('${store.openTasks.where((t) => t.staff == s).length} ta ochiq ish', 13, 700, C.soft),
              ],
            ),
          ),
        ),
    ];
  }

  // ---- W2
  List<Widget> moderation(BuildContext context) {
    final list = store.places.where((p) => p.status == Status.moderation || p.status == Status.returned).toList();
    return [
      title('Yangi joylar', 'AI o‘zi qabul qiladi yoki qaytaradi. Kerak bo‘lsa, qarorni o‘zgartiring'),
      if (list.isEmpty) const Empty('check', 'Navbat bo‘sh', 'Yangi joy yuborilsa, shu yerda chiqadi.'),
      for (final p in list)
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Box(
            r: 18,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                T(p.name, 17, 800, C.navy),
                T('${p.type} · ${p.address}', 13, 500, C.soft),
                const SizedBox(height: 6),
                T('${p.priceText} / kun · ${p.guests} kishi · ${p.rooms} yotoqxona', 13, 700, C.ink),
                if (p.phone.isNotEmpty) T(p.phone, 13, 700, C.ink),
                if (p.desc.isNotEmpty) ...[const SizedBox(height: 6), T(p.desc, 13, 500, C.ink, h: 19)],
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final c in corners)
                        if (p.base[c] != null)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Column(
                              children: [Pic(p.base[c]!, w: 112, h: 80, r: 10), const SizedBox(height: 4), T(c, 12, 700, C.soft)],
                            ),
                          ),
                    ],
                  ),
                ),
                Link('Xaritada ko‘rish', () => go(context, PlaceMapPage(p))),
                if (store.online) ...[AiRate(p, auto: true, key: ValueKey(p.id)), gap12],
                if (p.status == Status.returned)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: T('Qaytarilgan. ${p.reason ?? ''}', 13, 600, C.red, h: 18),
                  ),
                Row(
                  children: [
                    if (p.status == Status.moderation) ...[
                      Expanded(
                        child: Btn(
                          'Qaytarish',
                          () async {
                            final why = await askText(context, 'Nega qaytarilmoqda?', 'Masalan: oshxona rasmi xira', 'Qaytarish');
                            if (why != null) store.sendBack(p, why);
                          },
                          h: 46,
                          size: 14,
                          bg: Colors.white,
                          fg: const Color(0xFF8A2B14),
                          border: C.redLine,
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: Btn(
                        'Qabul qilish',
                        () async {
                          if (await store.approve(p) && mounted) say(this.context, '${p.name} katalogga chiqdi');
                        },
                        h: 46,
                        size: 14,
                        bg: C.teal,
                        fg: C.navy,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
    ];
  }

  // ---- W3
  List<Widget> disputes(BuildContext context, bool wide) {
    final open = store.openTasks;
    final groups = [
      ('Hammasi', open),
      ('Tayinlanmagan', open.where((t) => t.staff == null).toList()),
      ('Jarayonda', open.where((t) => t.staff != null && !t.late).toList()),
      ('Kechikkan', open.where((t) => t.late).toList()),
      ('Yopilgan', store.tasks.where((t) => !t.open).toList()),
    ];
    final q = Filter.plain(query.trim());
    final list = groups[filter].$2
        .where((t) => q.isEmpty || Filter.plain('${store.place(t.placeId).name} ${t.staff ?? ''}').contains(q))
        .toList();
    final sel = list.where((t) => t.id == selected).firstOrNull ?? (wide ? list.firstOrNull : null);
    final table = Column(
      children: [
        for (final t in list) Padding(padding: const EdgeInsets.only(bottom: 10), child: row(t, t == sel, wide, context)),
        if (list.isEmpty) const Empty('check', 'Bu bo‘limda joy yo‘q', 'Boshqa bo‘limni tanlang.'),
      ],
    );
    return [
      title('Nizoli joylar', '1★ va 5★ to‘qnashuvi, apellyatsiya va mehmon shikoyatlari'),
      TextField(
        onChanged: (v) => setState(() => query = v),
        style: ts(14, 600, C.ink),
        decoration: field(
          'Joy yoki xodim bo‘yicha qidirish',
          r: 12,
          prefix: const Padding(padding: EdgeInsets.all(14), child: Ic('search', 18, C.soft)),
        ),
      ),
      const SizedBox(height: 14),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (var i = 0; i < groups.length; i++)
            Choice('${groups[i].$1} · ${groups[i].$2.length}', filter == i, () => setState(() => filter = i), h: 36),
        ],
      ),
      const SizedBox(height: 18),
      if (wide)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 5, child: table),
            const SizedBox(width: 24),
            Expanded(flex: 3, child: sel == null ? const SizedBox() : DisputeCard(sel)),
          ],
        )
      else
        table,
    ];
  }

  Widget row(Task t, bool on, bool wide, BuildContext context) {
    final p = store.place(t.placeId);
    final (bg, fg) = switch (t.state) {
      'Tayinlanmagan' => (C.amberSoft, C.amberDark),
      'Kechikkan' => (C.redSoft, C.red),
      'Yopilgan' => (C.greySoft, C.grey),
      _ => (C.purpleSoft, C.purple),
    };
    return Box(
      color: on ? const Color(0xFFEAF7F5) : Colors.white,
      border: on ? C.teal : C.line,
      onTap: () {
        setState(() => selected = t.id);
        if (!wide) {
          go(context, Sheet(children: [const Head('Nizo tafsiloti'), gap16, Live((_) => DisputeCard(t))]));
        }
      },
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                T(p.name, 15, 800, C.navy),
                const SizedBox(height: 2),
                T(kindText(t, p), 13, 600, C.ink),
                T('Xodim: ${t.staff ?? '—'}', 12, 600, C.mute),
              ],
            ),
          ),
          gap8,
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              T('AI ${p.score ?? '—'}', 14, 800, p.score == null ? C.mute : scoreColor(p.score!)),
              const SizedBox(height: 6),
              Pill(t.state, bg, fg),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> addStaff() async {
    final mail = TextEditingController(), who = TextEditingController();
    final ok = await openSheet<bool>(
      context,
      (c) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const T('Xodim qo‘shish', 19, 800, C.navy),
          gap8,
          const T('Xodim shu email bilan kirsa, profilida “Xodim” bo‘limi ochiladi.', 14, 500, C.soft, h: 20),
          const Label('Ism va familiya'),
          TextField(controller: who, style: ts(15, 600, C.ink), decoration: field('Jasur T.')),
          const Label('Email'),
          TextField(
            controller: mail,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            style: ts(15, 600, C.ink),
            decoration: field('xodim@email.com'),
          ),
          const SizedBox(height: 16),
          SizedBox(width: double.infinity, child: Btn('Qo‘shish', () => Navigator.pop(c, true))),
        ],
      ),
    );
    if (ok != true) return;
    final name = who.text.trim();
    if (await store.addStaff(mail.text.trim(), name) && mounted) say(context, '$name xodim bo‘ldi');
  }

  // ---- W4
  List<Widget> people() {
    final log = [
      for (final t in store.tasks.where((t) => !t.open))
        (t.closed!, '${t.staff ?? 'Admin'}: ${store.place(t.placeId).name}. ${t.result}'),
      for (final p in store.places)
        for (final c in p.checks) (c.at, 'AI: ${p.name}, ${c.score} ball'),
    ]..sort((a, b) => b.$1.compareTo(a.$1));
    return [
      title('Odamlar va jurnal', 'Xodimlar va barcha qarorlar tarixi'),
      for (final s in store.staff)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Box(child: T('$s · xodim', 15, 700, C.ink)),
        ),
      if (store.online) ...[
        if (store.staff.isEmpty) const T('Hali xodim yo‘q. Nizolarni hozircha faqat admin hal qiladi.', 14, 500, C.soft, h: 20),
        Align(alignment: Alignment.centerLeft, child: Link('Xodim qo‘shish', addStaff)),
      ],
      const Label('Qarorlar jurnali', top: 18),
      for (final l in log.take(40))
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Box(
            pad: 12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [T(l.$2, 14, 600, C.ink, h: 20), T(when(l.$1), 12, 600, C.mute)],
            ),
          ),
        ),
    ];
  }
}

class DisputeCard extends StatelessWidget {
  const DisputeCard(this.t, {super.key});
  final Task t;

  Future<void> decide(BuildContext context, String r, String title) async {
    if (r == 'ok') {
      if (await confirm(context, title, 'Tekshiruv yopiladi va joy faol bo‘ladi.', 'Faol qoldirish')) store.decide(t, r, '');
      return;
    }
    final why = await askText(context, title, 'Joy egasiga sabab', 'Tasdiqlash');
    if (why != null) store.decide(t, r, why);
  }

  @override
  Widget build(BuildContext context) {
    final p = store.place(t.placeId);
    final one = p.reviews.where((r) => r.stars <= 2).firstOrNull, five = p.reviews.where((r) => r.stars == 5).firstOrNull;
    final hist = p.checks.take(4).toList().reversed.toList();
    Widget quote(Review r, Color bg, Color fg) => Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Box(
        color: bg,
        border: null,
        r: 12,
        pad: 12,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            T('${r.stars}★ · ${r.author} · ${shortDay(r.at)} · QR tashrif', 12, 800, fg),
            if (r.text.isNotEmpty) ...[const SizedBox(height: 4), T('“${r.text}”', 14, 500, C.ink, h: 20)],
          ],
        ),
      ),
    );
    return Box(
      pad: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          T(p.name, 18, 800, C.navy, h: 24),
          const SizedBox(height: 6),
          Pill(kindText(t, p), t.kind.bg, t.kind.fg),
          if (t.kind != Kind.clash) ...[const SizedBox(height: 10), T(t.detail, 14, 500, C.ink, h: 20)],
          if (one != null) quote(one, const Color(0xFFFDF0EC), const Color(0xFF8A2B14)),
          if (five != null) quote(five, const Color(0xFFEAF7F5), C.tealInk),
          if (hist.isNotEmpty) ...[
            const SizedBox(height: 14),
            const T('AI tarixi', 13, 800, C.navy),
            gap8,
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final c in hist)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Column(
                        children: [
                          T('${c.score}', 12, 800, scoreColor(c.score)),
                          const SizedBox(height: 4),
                          Container(
                            height: c.score * .6,
                            decoration: BoxDecoration(
                              color: c.score >= 75 ? C.teal : C.amber,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                            ),
                          ),
                          const SizedBox(height: 4),
                          T(shortDay(c.at), 11, 500, C.mute),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          if (!t.open)
            Note('check', 'Yopilgan: ${t.result}, ${when(t.closed!).toLowerCase()}', bg: C.greySoft, fg: C.grey, ic: C.grey)
          else ...[
            const T('Xodim', 13, 800, C.navy),
            gap8,
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final s in store.staff) Choice(s, t.staff == s, () => store.assign(t, s))],
            ),
            gap8,
            T(t.staff == null ? 'Xodimni tanlang, topshiriq unga boradi.' : dueText(t), 12, 600, C.soft),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: Btn(
                '48 soat muddat',
                () => decide(context, 'fix', '48 soat muddat'),
                h: 44,
                size: 14,
                bg: C.amber,
                fg: const Color(0xFF3D2A00),
              ),
            ),
            gap8,
            Row(
              children: [
                Expanded(
                  child: Btn(
                    'Faol qoldirish',
                    () => decide(context, 'ok', 'Joy faol qolsinmi?'),
                    h: 44,
                    size: 14,
                    bg: Colors.white,
                    fg: C.tealInk,
                    border: C.teal,
                  ),
                ),
                gap8,
                Expanded(
                  child: Btn(
                    'Olib tashlash',
                    () => decide(context, 'out', 'Joyni olib tashlash'),
                    h: 44,
                    size: 14,
                    bg: Colors.white,
                    fg: const Color(0xFF8A2B14),
                    border: C.redLine,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const T('Yakuniy qaror xodim hisobotidan keyin qabul qilinadi.', 12, 500, C.mute, h: 17),
          ],
        ],
      ),
    );
  }
}
