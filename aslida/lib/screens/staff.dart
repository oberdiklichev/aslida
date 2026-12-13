// Xodim: X1 Topshiriqlar, X3 Joyda tekshiruv, X4 Xulosa, Tarix.
import 'package:flutter/material.dart';

import '../store.dart';
import '../ui.dart';
import 'camera.dart';
import 'guest.dart';

class StaffShell extends StatefulWidget {
  const StaffShell({super.key});
  @override
  State<StaffShell> createState() => _StaffShellState();
}

class _StaffShellState extends State<StaffShell> {
  int tab = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
    bottomNavigationBar: NavBar(
      const [('list', 'Topshiriqlar'), ('clock', 'Tarix'), ('user', 'Profil')],
      tab,
      (i) => setState(() => tab = i),
    ),
    body: SafeArea(
      bottom: false,
      child: switch (tab) {
        0 => const TasksTab(),
        1 => const DoneTab(),
        _ => const ProfileTab(),
      },
    ),
  );
}

class TasksTab extends StatefulWidget {
  const TasksTab({super.key});
  @override
  State<TasksTab> createState() => _TasksTabState();
}

class _TasksTabState extends State<TasksTab> {
  int seg = 0;
  @override
  Widget build(BuildContext context) => Live((context) {
    final me = store.staffName;
    final all = store.openTasks.where((t) => t.staff == me).toList()..sort((a, b) => a.due.compareTo(b.due));
    final late = all.where((t) => t.late).toList();
    final list = seg == 0 ? all : late;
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
                    const T('Topshiriqlar', 26, 800, C.navy, h: 32),
                    T('Xodim · $me · ${monthDay(DateTime.now())}', 13, 500, C.soft),
                  ],
                ),
              ),
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(color: C.navy, shape: BoxShape.circle),
                child: const Center(child: T('JT', 15, 800, Colors.white)),
              ),
            ],
          ),
          gap16,
          Segments(['Hammasi (${all.length})', 'Kechikkan (${late.length})'], seg, (i) => setState(() => seg = i), dark: false),
          gap16,
          if (list.isEmpty) const Empty('check', 'Topshiriq yo‘q', 'Nizo, shikoyat yoki apellyatsiya tushsa, shu yerda chiqadi.'),
          for (final t in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: TaskCard(t, onTap: () => go(context, OnSitePage(t))),
            ),
        ],
      ),
    );
  });
}

String kindText(Task t, Place p) => switch (t.kind) {
  Kind.clash => '7 kunda 1★ va 5★',
  Kind.appeal => 'Apellyatsiya${p.score == null ? '' : ' · AI ${p.score}'}',
  Kind.complaint => 'Shikoyat: ${t.detail.toLowerCase()}',
};

String dueText(Task t) {
  final rest = t.due.difference(DateTime.now());
  if (rest.isNegative) return '${leftText(-rest)} kechikdi';
  return isToday(t.due) ? 'Bugun ${hm(t.due)} gacha' : '${day(t.due)} ${hm(t.due)} gacha';
}

class TaskCard extends StatelessWidget {
  const TaskCard(this.t, {super.key, required this.onTap});
  final Task t;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final p = store.place(t.placeId);
    final scores = p.checks.take(3).map((c) => '${c.score}').toList().reversed.join(' → ');
    return Box(
      r: 18,
      border: t.late ? const Color(0xFFE7A897) : C.line,
      bw: t.late ? 1.5 : 1,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Align(alignment: Alignment.centerLeft, child: Pill(kindText(t, p), t.kind.bg, t.kind.fg)),
              ),
              gap8,
              const T('Ochish ›', 12, 800, C.tealDark),
            ],
          ),
          gap8,
          T(p.name, 17, 800, C.navy),
          const SizedBox(height: 6),
          Wrap(
            spacing: 14,
            runSpacing: 4,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Ic('pin', 15, C.soft),
                  const SizedBox(width: 4),
                  T(t.km > 0 ? '${t.km} km' : p.address.split(', ').last, 13, 600, C.soft),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Ic('clock', 15, t.late ? C.red : C.soft),
                  const SizedBox(width: 4),
                  T(dueText(t), 13, t.late ? 800 : 600, t.late ? C.red : C.soft),
                ],
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: C.line),
          ),
          T(t.kind == Kind.clash && scores.isNotEmpty ? 'AI ball: $scores' : t.detail, 12, 700, C.mute),
        ],
      ),
    );
  }
}

class _Item {
  _Item(this.title, this.desc, this.corner);
  final String title, desc, corner;
  bool? ok;
  final photos = <String>[];
}

class OnSitePage extends StatefulWidget {
  const OnSitePage(this.t, {super.key});
  final Task t;
  @override
  State<OnSitePage> createState() => _OnSitePageState();
}

class _OnSitePageState extends State<OnSitePage> {
  final items = [
    _Item('Tozalik', 'Xonalar, oshxona va hojatxona', 'Oshxona'),
    _Item('Rasmga moslik', 'Asl rasmlar bilan bir xil burchakdan solishtiring', 'Yotoqxona'),
    _Item('Xavfsizlik', 'Basseyn to‘sig‘i, elektr, gaz', 'Kirish'),
    _Item('Qulayliklar', 'E’londagi qulayliklar bormi', 'Hovli'),
  ];
  final note = TextEditingController();
  final arrived = DateTime.now();

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  void next(Place p) {
    final left = items.where((i) => i.ok == null).toList();
    if (left.isNotEmpty) return say(context, 'Belgilanmagan: ${left.map((i) => i.title.toLowerCase()).join(', ')}');
    final bare = items.where((i) => i.ok == false && i.photos.isEmpty).firstOrNull;
    if (bare != null) return say(context, '${bare.title}: muammo uchun kamida 1 ta rasm oling');
    go(context, VerdictPage(widget.t, items, note.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t, p = store.place(t.placeId);
    final ones = p.reviews.where((r) => r.stars == 1).firstOrNull, fives = p.reviews.where((r) => r.stars == 5).firstOrNull;
    final why = t.kind == Kind.clash
        ? '7 kun ichida 1★ (“${ones?.text ?? ''}”) va 5★ (“${fives?.text ?? ''}”) tushdi.'
        : (t.kind == Kind.complaint ? 'Mehmon shikoyati: ${t.detail.toLowerCase()}.' : t.detail);
    Widget choice(_Item i, bool v) {
      final on = i.ok == v;
      return Expanded(
        child: Btn(
          v ? 'Joyida' : 'Muammo',
          () => setState(() => i.ok = v),
          h: 44,
          size: 14,
          bg: !on ? Colors.white : (v ? C.tealSoft : C.redSoft),
          fg: !on ? C.ink : (v ? C.tealInk : const Color(0xFF8A2B14)),
          border: !on ? C.line2 : (v ? C.teal : C.redLine),
        ),
      );
    }

    return Sheet(
      bottom: SizedBox(width: double.infinity, child: Btn('Xulosaga o‘tish', () => next(p))),
      children: [
        Head('Joyda tekshiruv', sub: p.name),
        const SizedBox(height: 14),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            Pill('Boshlandi ${hm(arrived)}', C.tealSoft, C.tealDark, icon: 'clock'),
            InkWell(
              borderRadius: BorderRadius.circular(99),
              onTap: () => go(context, PlaceMapPage(p)),
              child: const Pill('Xaritada ko‘rish', C.seg, C.grey, icon: 'pin'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Box(
          color: C.purpleSoft,
          border: null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const T('Nega tekshiruv', 13, 800, C.purple),
              const SizedBox(height: 4),
              T('$why${p.score == null ? '' : ' Oxirgi AI ball: ${p.score}.'}', 13, 500, const Color(0xFF3B2463), h: 19),
            ],
          ),
        ),
        for (final i in items)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Box(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  T(i.title, 15, 800, C.navy),
                  T(i.desc, 13, 500, C.soft, h: 18),
                  const SizedBox(height: 10),
                  Row(children: [choice(i, true), gap8, choice(i, false)]),
                  if (i.photos.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(spacing: 6, runSpacing: 6, children: [for (final f in i.photos) Pic(f, w: 72, h: 54, r: 8)]),
                  ],
                  const SizedBox(height: 4),
                  Link(i.photos.isEmpty ? 'Rasm qo‘shish' : '${i.photos.length} ta rasm, yana qo‘shish', () async {
                    final r = await go<Map<String, String>>(
                      context,
                      CameraPage(angles: [i.corner], place: p, why: i.title.toLowerCase()),
                    );
                    if (r != null && mounted) setState(() => i.photos.addAll(r.values));
                  }, size: 13),
                ],
              ),
            ),
          ),
        const Label('Izoh', top: 14),
        TextField(
          controller: note,
          minLines: 3,
          maxLines: 6,
          style: ts(14, 500, C.ink, h: 20),
          decoration: field('Nima ko‘rdingiz?'),
        ),
      ],
    );
  }
}

class VerdictPage extends StatefulWidget {
  const VerdictPage(this.t, this.items, this.note, {super.key});
  final Task t;
  final List<dynamic> items;
  final String note;
  @override
  State<VerdictPage> createState() => _VerdictPageState();
}

class _VerdictPageState extends State<VerdictPage> {
  late String pick = widget.items.every((i) => (i as _Item).ok == true) ? 'ok' : 'fix';
  late final reason = TextEditingController(text: widget.note);

  static const options = [
    ('ok', 'Joyida, faol qolsin', 'Joy rasmlarga mos. Tekshiruv belgisi olib tashlanadi.', C.teal, C.tealSoft, C.tealInk),
    (
      'fix',
      'Tuzatish uchun 48 soat',
      'Joy egasi tuzatib, yangi rasm oladi. Shu vaqtda joy ogohlantirish bilan ko‘rinadi.',
      C.amber,
      Color(0xFFFFF7EA),
      C.amberInk,
    ),
    (
      'out',
      'Yaroqsiz, olib tashlansin',
      'Joy katalogdan olinadi. Joy egasi apellyatsiya bera oladi.',
      C.redLine,
      Color(0xFFFDF0EC),
      Color(0xFF8A2B14),
    ),
  ];

  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }

  Future<void> send() async {
    final why = reason.text.trim();
    if (pick != 'ok' && why.isEmpty) return say(context, 'Joy egasi uchun sababni yozing');
    if (pick == 'out' &&
        !await confirm(
          context,
          'Joy olib tashlansinmi?',
          'Joy katalogdan chiqadi. Joy egasi apellyatsiya bera oladi.',
          'Olib tashlash',
        )) {
      return;
    }
    if (!mounted) return;
    if (!await store.decide(widget.t, pick, why) || !mounted) return;
    say(context, 'Hisobot yuborildi');
    Navigator.popUntil(context, (r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final p = store.place(widget.t.placeId);
    return Sheet(
      bottom: SizedBox(width: double.infinity, child: Btn('Hisobotni yuborish', send)),
      children: [
        Head('Xulosa', sub: p.name),
        const SizedBox(height: 14),
        Box(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const T('Tekshiruv natijasi', 15, 800, C.navy, h: 20),
              for (final i in widget.items.cast<_Item>())
                Padding(
                  padding: const EdgeInsets.only(top: 7),
                  child: Row(
                    children: [
                      Expanded(child: T(i.title, 14, 500, C.ink)),
                      T(i.ok! ? 'Joyida' : 'Muammo · ${i.photos.length} rasm', 14, 800, i.ok! ? C.tealDark : C.red),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const T('Qaroringiz', 16, 800, C.navy, h: 22),
        const SizedBox(height: 10),
        for (final (id, title, desc, accent, tint, ink) in options)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Semantics(
              selected: pick == id,
              button: true,
              child: Box(
                bw: 2,
                border: pick == id ? accent : C.line,
                color: pick == id ? tint : Colors.white,
                onTap: () => setState(() => pick = id),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: pick == id ? accent : const Color(0xFF9FB2BE), width: pick == id ? 7 : 2),
                      ),
                    ),
                    gap12,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          T(title, 15, 800, pick == id ? ink : C.ink),
                          const SizedBox(height: 3),
                          T(desc, 13, 500, C.soft, h: 18),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        const Label('Joy egasiga sabab', top: 8),
        TextField(
          key: const Key('reason'),
          controller: reason,
          minLines: 3,
          maxLines: 5,
          style: ts(14, 500, C.ink, h: 20),
          decoration: field('Nimani tuzatishi kerak?'),
        ),
        const SizedBox(height: 6),
        const T('Joy egasi bu sababni ilovada ko‘radi.', 12, 500, C.mute),
      ],
    );
  }
}

class DoneTab extends StatelessWidget {
  const DoneTab({super.key});
  @override
  Widget build(BuildContext context) => Live((context) {
    final list = store.tasks.where((t) => !t.open).toList()..sort((a, b) => b.closed!.compareTo(a.closed!));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
      children: [
        const T('Tarix', 26, 800, C.navy, h: 32),
        gap16,
        if (list.isEmpty) const Empty('clock', 'Yopilgan ish yo‘q', 'Yuborgan hisobotlaringiz shu yerda turadi.'),
        for (final t in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Box(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  T(store.place(t.placeId).name, 15, 800, C.navy),
                  const SizedBox(height: 4),
                  T('${t.kind.label} · ${t.result}', 13, 600, C.ink),
                  T(when(t.closed!), 12, 600, C.mute),
                ],
              ),
            ),
          ),
      ],
    );
  });
}
