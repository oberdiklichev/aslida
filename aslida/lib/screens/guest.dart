// Mehmon: U1 Asosiy, Xarita, Saqlangan, Profil, U4 Joy, U5 Tarix, U6 QR, U7 Baho.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:url_launcher/url_launcher.dart';

import '../main.dart';
import '../api.dart';
import '../store.dart';
import '../ui.dart';
import 'camera.dart';
import 'entry.dart';

class GuestShell extends StatefulWidget {
  const GuestShell({super.key});
  @override
  State<GuestShell> createState() => _GuestShellState();
}

class _GuestShellState extends State<GuestShell> {
  int tab = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
    bottomNavigationBar: NavBar(
      const [('home', 'Asosiy'), ('map', 'Xarita'), ('heart', 'Saqlangan'), ('user', 'Profil')],
      tab,
      (i) => setState(() => tab = i),
    ),
    body: SafeArea(
      bottom: false,
      child: switch (tab) {
        0 => const HomeTab(),
        1 => const MapTab(),
        2 => const SavedTab(),
        _ => const ProfileTab(),
      },
    ),
  );
}

class Filter {
  String type = 'Hammasi', text = '';
  int? maxPrice, minGuests;
  double minStars = 0;
  Set<String> amenities = {};
  bool get extra => maxPrice != null || minGuests != null || minStars > 0 || amenities.isNotEmpty;

  bool ok(Place p) =>
      switch (type) {
        'Hammasi' => true,
        'Basseynli' => p.amenities.contains('Basseyn'),
        'Tog‘da' => p.amenities.contains('Tog‘da'),
        _ => p.type == type,
      } &&
      (plain('${p.name} ${p.address}').contains(plain(text.trim()))) &&
      (maxPrice == null || p.price <= maxPrice!) &&
      (minGuests == null || p.guests >= minGuests!) &&
      p.rating >= minStars &&
      amenities.every(p.amenities.contains);

  /// Tutuq belgisi har xil yozilsa ham topilsin: tog‘, tog', tog.
  static String plain(String s) => s.toLowerCase().replaceAll(RegExp("[‘’'`ʻ]"), '');
}

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});
  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  final f = Filter();

  Future<void> openFilter() async {
    await openSheet<void>(
      context,
      (_) => StatefulBuilder(
        builder: (c, set) {
          void ch(VoidCallback x) {
            set(x);
            setState(() {});
          }

          Widget group(String title, List<Widget> items) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Label(title),
              Wrap(spacing: 8, runSpacing: 8, children: items),
            ],
          );
          final n = store.catalog.where(f.ok).length;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const T('Filtr', 20, 800, C.navy),
              group('Narxi, 1 kun', [
                for (final v in [700000, 1000000, 1500000])
                  Choice('${money(v)} gacha', f.maxPrice == v, () => ch(() => f.maxPrice = f.maxPrice == v ? null : v)),
              ]),
              group('Necha kishi', [
                for (final v in [4, 6, 8, 12])
                  Choice('$v+', f.minGuests == v, () => ch(() => f.minGuests = f.minGuests == v ? null : v)),
              ]),
              group('Baho', [
                for (final v in [3.0, 4.0, 4.5])
                  Choice(
                    '★ ${v.toString().replaceAll('.', ',')} dan',
                    f.minStars == v,
                    () => ch(() => f.minStars = f.minStars == v ? 0 : v),
                  ),
              ]),
              group('Qulayliklar', [
                for (final a in allAmenities)
                  Choice(
                    a,
                    f.amenities.contains(a),
                    () => ch(() => f.amenities.contains(a) ? f.amenities.remove(a) : f.amenities.add(a)),
                    soft: true,
                  ),
              ]),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: Btn(
                      'Tozalash',
                      () => ch(() {
                        f.maxPrice = f.minGuests = null;
                        f.minStars = 0;
                        f.amenities = {};
                      }),
                      bg: Colors.white,
                      fg: C.navy,
                      border: C.navy,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Btn('$n ta joyni ko‘rish', () => Navigator.pop(c))),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Live((context) {
    final list = store.catalog.where(f.ok).toList();
    return RefreshIndicator(
      color: C.tealDark,
      onRefresh: store.refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      onTap: () => say(context, 'Hozircha faqat Toshkent viloyati. Boshqa viloyatlar keyin ochiladi'),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Ic('pin', 16, C.tealDark),
                          SizedBox(width: 4),
                          T('Toshkent viloyati', 13, 700, C.tealDark),
                          SizedBox(width: 4),
                          Ic('down', 14, C.tealDark),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    const T('Dam olish joyini toping', 24, 800, C.navy, h: 30),
                  ],
                ),
              ),
              Round(
                'bell',
                'Bildirishnomalar',
                () => go(context, const NewsPage(Role.guest)),
                border: const Color(0xFFDCE5EA),
                dot: store.news.any((n) => n.$2 == Role.guest),
              ),
            ],
          ),
          gap16,
          Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: (v) => setState(() => f.text = v),
                  style: ts(15, 600, C.ink),
                  decoration: field(
                    'Qayerga boramiz?',
                    r: 16,
                    prefix: const Padding(padding: EdgeInsets.all(14), child: Ic('search', 20, C.soft)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Material(
                color: f.extra ? C.teal : C.navy,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: openFilter,
                  child: Semantics(
                    label: 'Filtr',
                    button: true,
                    child: SizedBox(
                      width: 52,
                      height: 52,
                      child: Center(child: Ic('filter', 22, f.extra ? C.navy : Colors.white)),
                    ),
                  ),
                ),
              ),
            ],
          ),
          gap16,
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final t in ['Hammasi', 'Dacha', 'Mehmon uyi', 'Basseynli', 'Tog‘da'])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Choice(t, f.type == t, () => setState(() => f.type = t)),
                  ),
              ],
            ),
          ),
          gap16,
          Box(
            color: C.navy,
            border: null,
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: C.teal, borderRadius: BorderRadius.circular(12)),
                  child: const Center(child: Ic('shield', 22, C.navy)),
                ),
                gap12,
                const Expanded(
                  child: T(
                    'Har joy mehmon ketgach yoki 3 kunda bir rasmga olinadi. AI rasmni asl nusxa bilan solishtiradi.',
                    13,
                    500,
                    Color(0xFFE6F1F4),
                    h: 18,
                  ),
                ),
              ],
            ),
          ),
          gap16,
          const T('Yaqinda tasdiqlangan', 18, 800, C.navy, h: 24),
          gap12,
          if (store.online && !store.loaded)
            store.problem == null
                ? const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: CircularProgressIndicator(color: C.teal)),
                  )
                : Empty('warn', 'Joylar yuklanmadi', store.problem!, action: 'Qayta urinish', onTap: store.refresh)
          else if (list.isEmpty)
            Empty(
              'search',
              'Bunday joy topilmadi',
              'Qidiruv so‘zini qisqartiring yoki filtrni tozalang.',
              action: 'Filtrni tozalash',
              onTap: () => setState(() {
                f
                  ..type = 'Hammasi'
                  ..maxPrice = null
                  ..minGuests = null
                  ..minStars = 0
                  ..amenities = {};
              }),
            ),
          for (final p in list) Padding(padding: const EdgeInsets.only(bottom: 16), child: PlaceCard(p)),
        ],
      ),
    );
  });
}

Future<void> toggleSaved(BuildContext context, Place p) async {
  if (await ensureLogin(context, Role.guest)) store.toggleSave(p.id);
}

Widget statusPill(Place p) {
  final last = p.checks.firstOrNull;
  return switch (p.status) {
    Status.active => Pill(
      last == null ? 'Tasdiqlangan' : 'Tasdiqlangan · ${agoText(last.at)}',
      Colors.white,
      C.tealDark,
      icon: 'check',
    ),
    Status.checking => const Pill('Xodim tekshiruvida', C.purpleSoft, C.purple, icon: 'search'),
    Status.warning => const Pill('Egasi holatni tuzatmoqda', C.amberSoft, C.amberDark, icon: 'warn'),
    _ => Pill(p.status.label, p.status.bg, p.status.fg),
  };
}

class PlaceCard extends StatelessWidget {
  const PlaceCard(this.p, {super.key});
  final Place p;
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Box(
        pad: 0,
        r: 20,
        onTap: () => go(context, PlacePage(p.id)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 168,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Pic(p.cover, h: 168),
                  Positioned(
                    top: 12,
                    left: 12,
                    right: 56,
                    child: Align(alignment: Alignment.topLeft, child: statusPill(p)),
                  ),
                  if (p.score != null) Positioned(left: 12, bottom: 12, child: Pill('AI ${p.score} / 100', C.navy, Colors.white)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: T(p.name, 16, 800, C.navy)),
                      gap8,
                      const Ic('star', 15, C.amber),
                      const SizedBox(width: 3),
                      T(p.ratingText, 13, 800, C.ink),
                      if (p.count > 0) T(' (${p.count})', 13, 600, C.mute),
                    ],
                  ),
                  const SizedBox(height: 4),
                  T(p.address, 13, 500, C.mute),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text.rich(
                        TextSpan(
                          text: p.priceText,
                          style: ts(15, 800, C.ink),
                          children: [TextSpan(text: ' / kun', style: ts(15, 600, C.mute))],
                        ),
                      ),
                      Pill('${p.guests} kishi', C.chip, C.soft),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      Positioned(top: 6, right: 6, child: HeartButton(p)),
    ],
  );
}

class HeartButton extends StatelessWidget {
  const HeartButton(this.p, {super.key});
  final Place p;
  @override
  Widget build(BuildContext context) {
    final on = store.saved.contains(p.id);
    return Round(
      'heart',
      on ? 'Saqlangandan olish' : 'Saqlash',
      () => toggleSaved(context, p),
      bg: on ? C.navy : Colors.white,
      fg: on ? C.amber : C.navy,
    );
  }
}

const _tiles = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

/// OpenStreetMap xaritasi. [onTap] berilsa nuqta tanlash mumkin.
class AslidaMap extends StatelessWidget {
  const AslidaMap({
    super.key,
    required this.places,
    this.pick,
    this.onTap,
    this.onPlace,
    this.selected,
    this.zoom = 10.5,
    this.center,
  });
  final List<Place> places;
  final LatLng? pick, center;
  final ValueChanged<LatLng>? onTap;
  final ValueChanged<Place>? onPlace;
  final String? selected;
  final double zoom;

  Marker _pin(LatLng at, Color c, {VoidCallback? tap, double size = 40, String? label}) => Marker(
    point: at,
    width: size + 8,
    height: size + 8,
    alignment: Alignment.topCenter,
    child: Semantics(
      button: tap != null,
      label: label,
      child: GestureDetector(
        onTap: tap,
        child: Icon(Icons.location_on, color: c, size: size),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => FlutterMap(
    options: MapOptions(
      initialCenter: center ?? const LatLng(41.615, 70.02),
      initialZoom: zoom,
      interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
      onTap: (_, at) => onTap?.call(at),
    ),
    children: [
      TileLayer(urlTemplate: _tiles, userAgentPackageName: 'uz.aslida.aslida'),
      MarkerLayer(
        markers: [
          for (final p in places)
            _pin(
              LatLng(p.lat, p.lng),
              p.id == selected ? const Color(0xFFD9822B) : C.tealDark,
              tap: () => onPlace?.call(p),
              size: p.id == selected ? 50 : 40,
              label: p.name,
            ),
          if (pick != null) _pin(pick!, const Color(0xFFD9822B), size: 48),
        ],
      ),
      SimpleAttributionLayer.singleLink(text: '© OpenStreetMap'),
    ],
  );
}

class MapTab extends StatefulWidget {
  const MapTab({super.key});
  @override
  State<MapTab> createState() => _MapTabState();
}

class _MapTabState extends State<MapTab> {
  String? id;
  @override
  Widget build(BuildContext context) => Live((context) {
    final p = store.catalog.where((x) => x.id == id).firstOrNull;
    return Stack(
      children: [
        AslidaMap(places: store.catalog, selected: id, onPlace: (x) => setState(() => id = x.id)),
        Positioned(
          left: 16,
          right: 16,
          bottom: 28,
          child: p == null
              ? const Center(child: Pill('Joyni ko‘rish uchun belgini bosing', C.navy, Colors.white, size: 13))
              : MiniPlace(p),
        ),
      ],
    );
  });
}

class MiniPlace extends StatelessWidget {
  const MiniPlace(this.p, {super.key});
  final Place p;
  @override
  Widget build(BuildContext context) => Box(
    pad: 12,
    r: 18,
    onTap: () => go(context, PlacePage(p.id)),
    child: Row(
      children: [
        Pic(p.cover, w: 72, h: 72, r: 12),
        gap12,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              T(p.name, 15, 800, C.navy),
              const SizedBox(height: 3),
              T('★ ${p.ratingText}${p.score == null ? '' : ' · AI ${p.score}'}', 13, 700, C.soft),
              const SizedBox(height: 3),
              T('${p.priceText} / kun', 13, 700, C.ink),
            ],
          ),
        ),
        const Ic('next', 20, C.soft),
      ],
    ),
  );
}

class SavedTab extends StatelessWidget {
  const SavedTab({super.key});
  @override
  Widget build(BuildContext context) => Live((context) {
    final list = store.places.where((p) => store.saved.contains(p.id)).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
      children: [
        const T('Saqlangan', 26, 800, C.navy, h: 32),
        gap16,
        if (list.isEmpty) const Empty('heart', 'Hali hech narsa yo‘q', 'Joy kartasidagi yurakchani bosing, u shu yerda turadi.'),
        for (final p in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: p.visible
                ? MiniPlace(p)
                : Note(
                    'info',
                    '${p.name} hozir katalogda yo‘q. Qaytsa, shu yerda ko‘rinadi.',
                    bg: C.greySoft,
                    fg: C.grey,
                    ic: C.grey,
                  ),
          ),
      ],
    );
  });
}

class NewsPage extends StatelessWidget {
  const NewsPage(this.role, {super.key});
  final Role role;
  @override
  Widget build(BuildContext context) {
    final list = store.news.where((n) => n.$2 == role).toList();
    return Sheet(
      children: [
        const Head('Bildirishnomalar'),
        gap16,
        if (list.isEmpty) const Empty('bell', 'Yangilik yo‘q', 'Muhim xabarlar shu yerda chiqadi.'),
        for (final n in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Box(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Ic('bell', 20, C.tealDark),
                  gap12,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [T(n.$3, 14, 700, C.ink, h: 20), const SizedBox(height: 4), T(when(n.$1), 12, 600, C.mute)],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Profil hamma rol uchun bir xil.
class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});
  @override
  Widget build(BuildContext context) => Live((context) {
    Widget row(String icon, String text, VoidCallback onTap) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Box(
        onTap: onTap,
        child: Row(
          children: [
            Ic(icon, 22, C.navy),
            gap12,
            Expanded(child: T(text, 15, 700, C.ink)),
            const Ic('next', 18, C.mute),
          ],
        ),
      ),
    );
    final mine = store.places.expand((p) => p.reviews).where((r) => store.signedIn && r.author == store.userName).length;
    Future<void> become(Role r) async {
      if (!await ensureLogin(context, r) || !context.mounted) return;
      store.setRole(r);
      reset(context, homeFor(r));
    }

    Future<void> switchMode(bool online) async {
      await store.setOnline(online);
      if (context.mounted) reset(context, const RolePage());
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
      children: [
        const T('Profil', 26, 800, C.navy, h: 32),
        gap16,
        Box(
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(color: C.tealSoft, shape: BoxShape.circle),
                child: Center(child: T(store.userName[0], 20, 800, C.tealDark)),
              ),
              gap12,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    T(store.signedIn ? store.userName : 'Siz hali kirmagansiz', 16, 800, C.navy),
                    T(store.signedIn ? '${store.email} · $mine ta baho' : 'Baho qo‘yish uchun email kerak', 13, 500, C.soft),
                  ],
                ),
              ),
            ],
          ),
        ),
        gap16,
        if (!store.signedIn) ...[Btn('Email bilan kirish', () => ensureLogin(context, store.role ?? Role.guest)), gap16],
        row('bell', 'Bildirishnomalar', () => go(context, NewsPage(store.role ?? Role.guest))),
        if (store.role == Role.owner)
          row('search', 'Mehmon rejimiga o‘tish', () => become(Role.guest))
        else if (store.role == Role.guest)
          row('home', 'Joy egasi rejimiga o‘tish', () => become(Role.owner)),
        if (store.online) ...[
          if (store.roles.contains('staff') && store.role != Role.staff) row('list', 'Xodim bo‘limi', () => become(Role.staff)),
          if (store.roles.contains('admin') && store.role != Role.admin) row('shield', 'Admin panel', () => become(Role.admin)),
          if (store.role == Role.staff || store.role == Role.admin) ...[
            row('search', 'Mehmon rejimi', () => become(Role.guest)),
            row('home', 'Joy egasi rejimi', () => become(Role.owner)),
          ],
          if (store.roles.contains('admin') && store.places.any((p) => p.seed))
            row('close', 'Namuna joylarni o‘chirish', () async {
              final yes = await confirm(
                context,
                'Namuna joylar o‘chirilsinmi?',
                'Serverdagi chizma rasmli namuna joylar hamma uchun o‘chadi va qaytmaydi.',
                'O‘chirish',
              );
              if (yes && await store.clearSamples() && context.mounted) say(context, 'Namunalar o‘chirildi');
            }),
          row('flash', 'Demo rejim (serversiz)', () => switchMode(false)),
        ],
        if (demo) ...[
          row('flash', 'Demodan chiqish', () => switchMode(true)),
          const Label('Demo uchun', top: 14),
          const T(
            'Xodim va adminni aslida faqat admin qo‘shadi. Sinab ko‘rish uchun shu yerdan o‘tsa bo‘ladi.',
            13,
            500,
            C.soft,
            h: 19,
          ),
          const SizedBox(height: 10),
          if (store.role != Role.guest) row('user', 'Mehmon', () => become(Role.guest)),
          if (store.role != Role.owner) row('home', 'Joy egasi', () => become(Role.owner)),
          if (store.role != Role.staff) row('list', 'Xodim', () => become(Role.staff)),
          if (store.role != Role.admin) row('shield', 'Admin panel', () => become(Role.admin)),
          row('clock', 'Namuna ma’lumotni qaytarish', () async {
            final yes = await confirm(
              context,
              'Ma’lumotlar boshidan boshlansinmi?',
              'Siz qo‘shgan joylar, baholar va xulosalar o‘chadi.',
              'Boshidan boshlash',
            );
            if (yes) {
              store.resetDemo();
              if (context.mounted) say(context, 'Namuna ma’lumot qaytdi');
            }
          }),
        ],
        if (store.signedIn) ...[
          gap8,
          Btn(
            'Chiqish',
            () {
              store.signOut();
              reset(context, const RolePage());
            },
            bg: Colors.white,
            fg: C.red,
            border: C.redLine,
          ),
        ],
      ],
    );
  });
}

Future<bool> confirm(BuildContext context, String title, String text, String yes) async =>
    await openSheet<bool>(
      context,
      (c) => Column(
        children: [
          T(title, 19, 800, C.navy, center: true),
          gap8,
          T(text, 14, 500, C.soft, h: 20, center: true),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Btn('Bekor qilish', () => Navigator.pop(c, false), bg: Colors.white, fg: C.navy, border: C.navy),
              ),
              const SizedBox(width: 10),
              Expanded(child: Btn(yes, () => Navigator.pop(c, true))),
            ],
          ),
        ],
      ),
    ) ??
    false;

// ---------------------------------------------------------------- U4 Joy

class PlacePage extends StatefulWidget {
  const PlacePage(this.id, {super.key});
  final String id;
  @override
  State<PlacePage> createState() => _PlacePageState();
}

class _PlacePageState extends State<PlacePage> {
  int shot = 0;

  Future<void> visit(Place p) async {
    if (p.mine) return say(context, 'O‘z joyingizga baho qo‘ya olmaysiz');
    if (!await ensureLogin(context, Role.guest) || !mounted) return;
    if (!store.canRate(p.id)) {
      final raw = await go<String>(context, VisitPage(p));
      if (raw == null || !mounted) return;
      if (!await store.visit(p.id, raw) || !mounted) return;
    }
    await go(context, RatePage(p));
  }

  void call(Place p) => openSheet<void>(
    context,
    (c) => Column(
      children: [
        const T('Joy egasiga qo‘ng‘iroq', 19, 800, C.navy),
        gap8,
        T(p.phone.isEmpty ? 'Bu namuna joy, telefon raqami yo‘q.' : p.phone, 16, 700, C.ink, center: true),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: p.phone.isEmpty
              ? Btn('Yopish', () => Navigator.pop(c))
              : Btn('Qo‘ng‘iroq qilish', () async {
                  final ok = await launchUrl(Uri(scheme: 'tel', path: p.phone.replaceAll(RegExp(r'[^\d+]'), '')))
                      .catchError((_) => false);
                  if (!ok && c.mounted) say(c, 'Bu qurilmada qo‘ng‘iroq ilovasi yo‘q');
                }, icon: 'phone'),
        ),
      ],
    ),
  );

  void complain(Place p) {
    openSheet<void>(
      context,
      (c) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const T('Nima noto‘g‘ri?', 19, 800, C.navy),
          gap12,
          for (final w in ['Rasmdagidek emas', 'Joy mavjud emas', 'Firibgarlik', 'Boshqa sabab'])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Box(
                onTap: () async {
                  Navigator.pop(c);
                  if (store.online && !await ensureLogin(context, Role.guest)) return;
                  if (await store.complain(p, w) && mounted) say(context, 'Shikoyat qabul qilindi, xodim ko‘rib chiqadi');
                },
                child: T(w, 15, 700, C.ink),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Live((context) {
    final p = store.place(widget.id), last = p.checks.firstOrNull;
    final shots = {p.cover, for (final c in corners.skip(p.seed ? 1 : 0)) ?p.base[c]}.toList();
    Widget fact(String k, String v, [String? tail]) => Expanded(
      child: Container(
        constraints: const BoxConstraints(minHeight: 74),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: C.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            T(k, 12, 700, C.mute),
            const SizedBox(height: 4),
            T(v, 14, 800, C.ink, h: 19),
            if (tail != null) T(tail, 14, 600, C.mute, h: 19),
          ],
        ),
      ),
    );
    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: C.line)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(
              children: [
                Expanded(
                  flex: 10,
                  child: Btn(
                    store.canRate(p.id) ? 'Baho qo‘yish' : 'QR tashrif',
                    () => visit(p),
                    icon: store.canRate(p.id) ? 'star' : 'qr',
                    bg: Colors.white,
                    fg: C.navy,
                    border: C.navy,
                    h: 54,
                    size: 15,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(flex: 13, child: Btn('Qo‘ng‘iroq qilish', () => call(p), icon: 'phone', h: 54, size: 15)),
              ],
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            SizedBox(
              height: 300,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  PageView(
                    onPageChanged: (i) => setState(() => shot = i),
                    children: [for (final s in shots) Pic(s == 'art:house' ? 'art:hero' : s, h: 300)],
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    top: 14,
                    child: Row(
                      children: [
                        Round('back', 'Orqaga', () => Navigator.pop(context)),
                        const Spacer(),
                        Round('share', 'Ulashish', () {
                          Clipboard.setData(
                            ClipboardData(text: '${p.name}, ${p.address}. ${p.priceText} / kun, AI ${p.score ?? '—'}. ASLIDA'),
                          );
                          say(context, 'Joy ma’lumoti nusxalandi, xohlagan joyga yuboring');
                        }),
                        const SizedBox(width: 10),
                        HeartButton(p),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 34,
                    child: Row(
                      children: [
                        if (last != null)
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Pill(
                                '${last.by == 'guest' ? 'Mehmon rasmi' : (last.by == 'owner' ? 'Mehmon ketgach olingan' : '3 kunlik tekshiruv')} · ${when(last.at).toLowerCase()}',
                                C.navy,
                                Colors.white,
                              ),
                            ),
                          )
                        else
                          const Spacer(),
                        gap8,
                        Pill('${shot + 1} / ${shots.length}', Colors.white, C.ink),
                      ],
                    ),
                  ),
                  const Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: SizedBox(
                      height: 20,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      p.status == Status.active
                          ? const Pill('Holati tasdiqlangan', C.tealSoft, C.tealDark, icon: 'check')
                          : statusPill(p),
                      if (p.score != null) Pill('AI ${p.score} / 100', C.navy, Colors.white),
                    ],
                  ),
                  gap12,
                  T(p.name, 24, 800, C.navy, h: 30),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [T('${p.address} · ', 14, 500, C.soft), Link('Xaritada', () => go(context, PlaceMapPage(p)))],
                  ),
                  Row(
                    children: [
                      const Ic('star', 16, C.amber),
                      const SizedBox(width: 4),
                      T(p.ratingText, 14, 800, C.ink),
                      Flexible(
                        child: T(
                          p.count == 0 ? ' · hali baho yo‘q' : ' · ${p.count} ta sharh, hammasi QR bilan tasdiqlangan',
                          14,
                          500,
                          C.soft,
                          h: 20,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  StateBox(p),
                  const SizedBox(height: 20),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        fact('Narx', shortMoney(p.price), '/ kun'),
                        gap8,
                        fact('Sig‘im', '${p.guests} kishi'),
                        gap8,
                        fact('Yotoqxona', '${p.rooms} ta'),
                      ],
                    ),
                  ),
                  if (p.desc.isNotEmpty) ...[gap16, T(p.desc, 14, 500, C.ink, h: 21)],
                  if (p.amenities.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    const T('Qulayliklar', 17, 800, C.navy, h: 22),
                    const SizedBox(height: 10),
                    Wrap(spacing: 8, runSpacing: 8, children: [for (final a in p.amenities) Pill(a, C.chip, C.ink, size: 13)]),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const T('Sharhlar', 17, 800, C.navy, h: 22),
                      if (p.reviews.length > 1) Link('Hammasi (${p.reviews.length})', () => go(context, ReviewsPage(p))),
                    ],
                  ),
                  gap8,
                  if (p.reviews.isEmpty) const T('Yozma sharh hali yo‘q.', 14, 500, C.soft) else ReviewCard(p.reviews.first),
                  gap16,
                  Box(
                    color: C.amberSoft,
                    border: null,
                    r: 14,
                    onTap: () => complain(p),
                    child: const Row(
                      children: [
                        Ic('warn', 20, C.amberDark),
                        SizedBox(width: 10),
                        Expanded(child: T('Joy rasmdagidek emasmi?', 13, 600, C.amberInk)),
                        T('Shikoyat qilish', 13, 800, C.amberDark),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  });
}

class StateBox extends StatelessWidget {
  const StateBox(this.p, {super.key});
  final Place p;
  @override
  Widget build(BuildContext context) {
    final withPics = p.checks.where((c) => c.after != null).take(3).toList(), last = p.checks.firstOrNull;
    return Box(
      color: C.bg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Ic('clock', 20, C.tealDark),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    T(
                      last == null ? 'Asl rasmlar tasdiqlangan' : 'Oxirgi rasm: ${when(last.at).toLowerCase()}',
                      14,
                      800,
                      C.navy,
                      h: 20,
                    ),
                    T(
                      last == null
                          ? 'Birinchi tekshiruv hali bo‘lmagan'
                          : (last.by == 'guest'
                                ? 'Mehmon olgan: ${last.who}'
                                : (last.by == 'owner'
                                      ? 'Mehmon ketgandan keyin joy egasi olgan · 5 burchak'
                                      : '3 kunlik tekshiruv, joy egasi olgan · 5 burchak')),
                      13,
                      500,
                      C.soft,
                      h: 18,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (withPics.isNotEmpty) ...[
            gap12,
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0) gap8,
                  Expanded(
                    child: i >= withPics.length
                        ? const SizedBox()
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Pic(withPics[i].after!, h: 70, r: 10),
                              const SizedBox(height: 5),
                              Text.rich(
                                TextSpan(
                                  text: '${shortDay(withPics[i].at)} · ',
                                  style: ts(12, 700, C.ink),
                                  children: [
                                    TextSpan(text: '${withPics[i].score}', style: ts(12, 800, scoreColor(withPics[i].score))),
                                    if (withPics[i].by == 'guest') const TextSpan(text: ' mehmon'),
                                  ],
                                ),
                              ),
                            ],
                          ),
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: 4),
          Link('Holat tarixini ko‘rish', () => go(context, HistoryPage(p)), icon: 'next'),
          const T('Keyingi tekshiruv: keyingi mehmon ketgach yoki 3 kun ichida.', 12, 500, C.mute, h: 17),
        ],
      ),
    );
  }
}

Color scoreColor(int s) => s >= 70 ? C.tealDark : (s >= 40 ? C.amberDark : C.red);

class ReviewCard extends StatelessWidget {
  const ReviewCard(this.r, {super.key, this.onReply});
  final Review r;
  final VoidCallback? onReply;
  @override
  Widget build(BuildContext context) => Box(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(color: C.tealSoft, shape: BoxShape.circle),
              child: Center(child: T(r.author[0], 16, 800, C.tealDark)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  T(r.author, 14, 800, C.ink),
                  Row(
                    children: [
                      const Ic('qr', 13, C.tealDark),
                      const SizedBox(width: 4),
                      Flexible(child: T('Tashrif QR bilan tasdiqlangan · ${day(r.at).toLowerCase()}', 12, 600, C.tealDark)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Stars(r.stars),
        if (r.text.isNotEmpty) ...[const SizedBox(height: 6), T(r.text, 14, 500, C.ink, h: 20)],
        if (r.match != 'Ha') ...[gap8, Pill('Rasmdagidek: ${r.match.toLowerCase()}', C.amberSoft, C.amberDark)],
        if (r.tags.isNotEmpty) ...[
          gap8,
          Wrap(spacing: 6, runSpacing: 6, children: [for (final t in r.tags) Pill(t, C.chip, C.soft)]),
        ],
        if (r.photo != null) ...[const SizedBox(height: 10), Pic(r.photo!, h: 130, r: 12)],
        if (r.reply != null) ...[
          const SizedBox(height: 10),
          Box(
            color: C.bg,
            border: null,
            r: 12,
            pad: 11,
            child: Text.rich(
              TextSpan(
                text: 'Joy egasi: ',
                style: ts(13, 800, C.ink, h: 18),
                children: [TextSpan(text: r.reply, style: ts(13, 500, C.soft, h: 18))],
              ),
            ),
          ),
        ] else if (onReply != null)
          Link('Javob yozish', onReply),
      ],
    ),
  );
}

class Stars extends StatelessWidget {
  const Stars(this.n, {super.key});
  final int n;
  @override
  Widget build(BuildContext context) => Semantics(
    label: '$n yulduz',
    child: Row(
      children: [
        for (var i = 1; i <= 5; i++)
          Padding(padding: const EdgeInsets.only(right: 2), child: Ic('star', 17, i <= n ? const Color(0xFFE09A2C) : C.line2)),
      ],
    ),
  );
}

class ReviewsPage extends StatefulWidget {
  const ReviewsPage(this.p, {super.key});
  final Place p;
  @override
  State<ReviewsPage> createState() => _ReviewsPageState();
}

class _ReviewsPageState extends State<ReviewsPage> {
  int star = 0;
  @override
  Widget build(BuildContext context) {
    final all = widget.p.reviews, list = all.where((r) => star == 0 || r.stars == star).toList();
    return Sheet(
      children: [
        Head('Sharhlar', sub: widget.p.name),
        gap16,
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            Choice('Hammasi', star == 0, () => setState(() => star = 0)),
            for (final s in [5, 4, 3, 2, 1]) Choice('$s ★', star == s, () => setState(() => star = s)),
          ],
        ),
        gap16,
        if (list.isEmpty) const Empty('chat', 'Bunday baho yo‘q', 'Boshqa yulduzni tanlang.'),
        for (final r in list) Padding(padding: const EdgeInsets.only(bottom: 12), child: ReviewCard(r)),
      ],
    );
  }
}

class PlaceMapPage extends StatelessWidget {
  const PlaceMapPage(this.p, {super.key});
  final Place p;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Head(p.name, sub: p.address),
          ),
          Expanded(
            child: AslidaMap(places: [p], selected: p.id, center: LatLng(p.lat, p.lng), zoom: 13),
          ),
        ],
      ),
    ),
  );
}

// ------------------------------------------------------------ U5 Holat tarixi

class HistoryPage extends StatelessWidget {
  const HistoryPage(this.p, {super.key});
  final Place p;
  @override
  Widget build(BuildContext context) => Sheet(
    children: [
      Head('Holat tarixi', sub: p.name),
      gap16,
      Box(
        color: C.navy,
        border: null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const T('Asl rasmlar', 15, 800, Colors.white),
                T(p.created == null ? 'tasdiqlangan' : '${day(p.created!)} · tasdiqlangan', 12, 600, C.onNavy),
              ],
            ),
            const SizedBox(height: 4),
            const T('Har bir yangi rasm shu 5 ta burchak bilan solishtiriladi.', 13, 500, C.onNavy, h: 18),
            const SizedBox(height: 10),
            Row(
              children: [
                for (var i = 0; i < 5; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(child: Pic(p.base[corners[i]] ?? cornerArt[i], h: 44, r: 8)),
                ],
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      const Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          Pill('70+ faol', C.tealSoft, C.tealDark),
          Pill('40–69 ogohlantirish', C.amberSoft, C.amberDark),
          Pill('40 dan past yashiriladi', C.greySoft, C.grey),
        ],
      ),
      const SizedBox(height: 18),
      if (p.checks.isEmpty) const Empty('clock', 'Tarix hali bo‘sh', 'Birinchi tekshiruvdan keyin rasmlar shu yerda chiqadi.'),
      for (var i = 0; i < p.checks.length; i++) _row(p.checks[i], i == p.checks.length - 1),
    ],
  );

  Widget _row(Check c, bool last) {
    final guest = c.by == 'guest', warn = c.score < 70;
    final dot = warn ? C.amber : (guest ? C.navy : C.teal);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 14,
            child: Column(
              children: [
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: dot,
                    shape: BoxShape.circle,
                    border: Border.all(color: warn ? C.amberSoft : (guest ? const Color(0xFFE4ECF2) : C.tealSoft), width: 3),
                  ),
                ),
                if (!last) Expanded(child: Container(width: 2, color: C.line2)),
              ],
            ),
          ),
          gap12,
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Box(
                pad: 12,
                r: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              T(when(c.at), 14, 800, C.ink),
                              T(
                                guest
                                    ? 'Mehmon rasmi · ${c.who}, QR tashrif'
                                    : (c.by == 'owner' ? 'Mehmon ketgach · joy egasi' : '3 kunlik tekshiruv · mehmon yo‘q edi'),
                                12,
                                700,
                                guest ? C.navy : (c.by == 'owner' ? C.tealDark : C.soft),
                              ),
                            ],
                          ),
                        ),
                        gap8,
                        Pill('AI ${c.score}', warn ? C.amberSoft : C.tealSoft, warn ? C.amberDark : C.tealDark, size: 13),
                      ],
                    ),
                    if (c.before != null && c.after != null) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(child: Pic(c.before!, h: 76, r: 8)),
                          const Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Ic('arrow', 18, C.mute)),
                          Expanded(child: Pic(c.after!, h: 76, r: 8)),
                        ],
                      ),
                    ],
                    if (c.note != null) ...[
                      const SizedBox(height: 10),
                      Box(color: C.amberSoft, border: null, r: 10, pad: 10, child: T(c.note!, 12, 500, C.amberInk, h: 17)),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- U6 QR

const _dark = Color(0xFF0D2633), _darkBtn = Color(0xFF1E4A5E);

class VisitPage extends StatefulWidget {
  const VisitPage(this.p, {super.key});
  final Place p;
  @override
  State<VisitPage> createState() => _VisitPageState();
}

class _VisitPageState extends State<VisitPage> {
  final scan = MobileScannerController(formats: const [BarcodeFormat.qrCode]);
  bool done = false;

  void found(String? raw) {
    if (done || raw == null) return;
    if (store.online ? raw.startsWith('${qrText(widget.p)}:') : raw == qrText(widget.p)) {
      finish(raw);
    } else {
      say(context, 'Bu kod shu joyniki emas. Kirish eshigidagi ASLIDA kodini skanerlang');
    }
  }

  void finish(String raw) {
    if (done) return;
    done = true;
    Navigator.pop(context, raw);
  }

  @override
  void dispose() {
    scan.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const placeholder = Padding(
      padding: EdgeInsets.all(8),
      child: Art('qr_frame', fit: BoxFit.contain),
    );
    final side = MediaQuery.sizeOf(context).height < 720 ? 210.0 : 270.0;
    return DarkBar(
      child: Scaffold(
        backgroundColor: _dark,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
            children: [
              Row(
                children: [
                  Round('close', 'Yopish', () => Navigator.pop(context), bg: _darkBtn, fg: Colors.white),
                  const Expanded(child: T('Tashrifni tasdiqlang', 16, 800, Colors.white, center: true)),
                  Round('flash', 'Fonar', () => scan.toggleTorch().catchError((_) {}), bg: _darkBtn, fg: Colors.white),
                ],
              ),
              const SizedBox(height: 36),
              Center(
                child: SizedBox(
                  width: side,
                  height: side,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: MobileScanner(
                          controller: scan,
                          onDetect: (c) => found(c.barcodes.firstOrNull?.rawValue),
                          placeholderBuilder: (_) => placeholder,
                          errorBuilder: (_, _) => placeholder,
                        ),
                      ),
                      const IgnorePointer(child: Art('qr_corners')),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 30),
              const T('Kirish eshigidagi QR kodni ramkaga oling', 20, 800, Colors.white, h: 27, center: true),
              gap8,
              const T(
                'Kod siz shu joyda bo‘lganingizni tasdiqlaydi. Shundan keyin baho va rasm qoldira olasiz.',
                14,
                500,
                C.onNavy,
                h: 21,
                center: true,
              ),
              const SizedBox(height: 18),
              const Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  Pill('Bir tashrif, bitta baho', _darkBtn, Color(0xFFE6F1F4), icon: 'check', size: 13),
                  Pill('14 kun ichida', _darkBtn, Color(0xFFE6F1F4), icon: 'clock', size: 13),
                ],
              ),
              const SizedBox(height: 28),
              if (demo) ...[
                Btn('Demo: kodsiz tasdiqlash', () => finish(qrText(widget.p)), bg: C.teal, fg: C.navy, h: 50, size: 15),
                gap8,
              ],
              Center(
                child: Link('Kod ishlamayaptimi? Yordam', () {
                  say(context, 'Kodni tozalang, chiroqni yoqing va 20–30 sm masofadan ushlang. Bo‘lmasa, joy egasiga ayting');
                }, color: C.teal),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String qrText(Place p) => 'aslida:joy:${p.id}';

// ---------------------------------------------------------------- U7 Baho

class RatePage extends StatefulWidget {
  const RatePage(this.p, {super.key});
  final Place p;
  @override
  State<RatePage> createState() => _RatePageState();
}

class _RatePageState extends State<RatePage> {
  static const words = ['Bahoni tanlang', 'Yomon', 'Qoniqarsiz', 'O‘rtacha', 'Yaxshi', 'A’lo'];
  static const matches = ['Ha', 'Qisman', 'Yo‘q'];
  int stars = 0, match = 0;
  final tags = <String>{}, text = TextEditingController();
  String? photo;
  int? photoScore;
  String? photoName;
  bool busy = false;

  Future<void> shoot() async {
    final r = await go<Map<String, String>>(context, CameraPage(angles: const ['Hovli'], place: widget.p, why: 'mehmon rasmi'));
    if (r == null || !mounted) return;
    setState(() => busy = true);
    try {
      final (score, name) = await store.guestShot(widget.p, r['Hovli']!);
      if (mounted) {
        setState(() {
          photo = r['Hovli'];
          photoScore = score;
          photoName = name;
        });
      }
    } on ApiError catch (e) {
      alertUser(e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> send() async {
    if (busy) return;
    if (stars == 0) return say(context, 'Avval yulduzni tanlang');
    setState(() => busy = true);
    final ok = await store.addReview(
      widget.p,
      Review(store.userName, stars, text.text.trim(), DateTime.now(), tags: tags.toList(), match: matches[match], photo: photo),
      photoScore: photoScore,
      photoName: photoName,
    );
    if (!mounted) return;
    setState(() => busy = false);
    if (!ok) return;
    say(
      context,
      widget.p.status == Status.checking
          ? 'Rahmat! Baholar keskin farq qildi, xodim joyni tekshiradi'
          : 'Rahmat, bahoingiz qo‘shildi',
    );
    Navigator.pop(context);
  }

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Sheet(
    bottom: Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: Btn('Yuborish', send, busy: busy),
        ),
        gap8,
        const T('Joy egasi bahoni o‘chira olmaydi, faqat javob yozadi.', 12, 500, C.mute, h: 17, center: true),
      ],
    ),
    children: [
      const Head('Baho qoldirish'),
      gap16,
      Box(
        color: C.tealSoft,
        border: null,
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(color: C.teal, shape: BoxShape.circle),
              child: const Center(child: Ic('check', 22, C.navy)),
            ),
            gap12,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const T('Tashrif tasdiqlandi', 15, 800, C.tealInk),
                  T(
                    '${widget.p.name} · ${when(store.visits[widget.p.id] ?? DateTime.now()).toLowerCase()}',
                    13,
                    500,
                    const Color(0xFF24544F),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      Box(
        pad: 16,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const T('Joy qanday edi?', 16, 800, C.navy, h: 22),
            gap8,
            Row(
              children: [
                for (var i = 1; i <= 5; i++)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: i <= stars,
                      label: '$i yulduz',
                      child: InkResponse(
                        key: Key('star$i'),
                        onTap: () => setState(() => stars = i),
                        child: SizedBox(
                          height: 52,
                          child: Center(
                            child: Icon(
                              i <= stars ? Icons.star_rounded : Icons.star_outline_rounded,
                              size: 44,
                              color: i <= stars ? C.amber : const Color(0xFF9FB2BE),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Center(child: T(words[stars], 14, 800, C.soft)),
          ],
        ),
      ),
      const SizedBox(height: 14),
      Box(
        pad: 16,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const T('Joy rasmdagidek edimi?', 16, 800, C.navy, h: 22),
            const SizedBox(height: 10),
            Segments(matches, match, (i) => setState(() => match = i)),
          ],
        ),
      ),
      const SizedBox(height: 14),
      Box(
        pad: 16,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const T('Nimasi esda qoldi?', 16, 800, C.navy, h: 22),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in ['Toza', 'Jim', 'Basseyn ishlaydi', 'Rasmdan farqli', 'Shovqinli'])
                  Choice(t, tags.contains(t), () => setState(() => tags.contains(t) ? tags.remove(t) : tags.add(t)), soft: true),
              ],
            ),
          ],
        ),
      ),
      const Label('Sharh', top: 14),
      TextField(
        controller: text,
        minLines: 3,
        maxLines: 6,
        maxLength: 600,
        style: ts(15, 500, C.ink, h: 22),
        decoration: field('Tajribangiz haqida yozing (ixtiyoriy)').copyWith(counterText: ''),
      ),
      const SizedBox(height: 14),
      Box(
        pad: 16,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const T('Joy rasmini qo‘shing', 16, 800, C.navy, h: 22),
            const SizedBox(height: 4),
            const T('Rasmingiz ham AI tekshiruviga tushadi. Joy egasining rasmidagi burchakdan oling.', 13, 500, C.soft, h: 18),
            gap12,
            Row(
              children: [
                if (photo != null) ...[
                  Expanded(
                    child: Stack(
                      children: [
                        Pic(photo!, h: 118, r: 12),
                        Positioned(left: 8, bottom: 8, child: Pill('Hovli · AI mos $photoScore', C.navy, Colors.white, size: 11)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Box(
                    color: C.bg,
                    border: const Color(0xFF9FB2BE),
                    bw: 1.5,
                    r: 12,
                    pad: 0,
                    onTap: busy ? null : shoot,
                    child: SizedBox(
                      height: 115,
                      child: busy
                          ? const Center(child: CircularProgressIndicator(color: C.teal))
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Ic('camera', 26, C.navy),
                                const SizedBox(height: 6),
                                T(photo == null ? 'Hovli' : 'Qayta olish', 14, 800, C.navy),
                                const T('Kontur bilan olish', 12, 600, C.soft),
                              ],
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ],
  );
}
