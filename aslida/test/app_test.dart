import 'dart:convert';
import 'dart:io';

import 'package:aslida/ai.dart';
import 'package:aslida/main.dart';
import 'package:aslida/screens/admin.dart';
import 'package:aslida/screens/entry.dart';
import 'package:aslida/screens/guest.dart';
import 'package:aslida/screens/owner.dart';
import 'package:aslida/screens/staff.dart';
import 'package:aslida/store.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

/// Oddiy “xona”: devor, deraza, karavot. [dx] kamerani suradi, [bed] karavot rangi.
Uint8List room({int dx = 0, bool bed = true, bool dark = false}) {
  final i = img.Image(width: 640, height: 480);
  img.fill(i, color: img.ColorRgb8(225, 220, 210));
  img.fillRect(i, x1: 0, y1: 340, x2: 640, y2: 480, color: img.ColorRgb8(120, 85, 60));
  img.fillRect(i, x1: 380 + dx, y1: 60, x2: 540 + dx, y2: 200, color: img.ColorRgb8(90, 150, 210));
  if (bed) img.fillRect(i, x1: 60 + dx, y1: 250, x2: 330 + dx, y2: 400, color: img.ColorRgb8(30, 110, 100));
  for (var x = 0; x < 640; x += 16) {
    img.drawLine(i, x1: x, y1: 340, x2: x, y2: 480, color: img.ColorRgb8(70, 45, 30));
  }
  if (dark) img.adjustColor(i, brightness: 0.12);
  return img.encodeJpg(i);
}

Uint8List other() {
  final i = img.Image(width: 640, height: 480);
  img.fill(i, color: img.ColorRgb8(40, 120, 50));
  img.fillCircle(i, x: 320, y: 240, radius: 150, color: img.ColorRgb8(240, 230, 60));
  return img.encodeJpg(i);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final f = FontLoader('Manrope');
    for (final w in ['400Regular', '500Medium', '600SemiBold', '700Bold', '800ExtraBold']) {
      f.addFont(Future.value(ByteData.sublistView(File('assets/fonts/Manrope_$w.ttf').readAsBytesSync())));
    }
    await f.load();
  });
  setUp(() async {
    store = Store(persist: false);
    await store.load();
  });

  group('Rasm solishtirish', () {
    test('bir xil burchak 70 dan yuqori', () {
      expect(compareBytes((room(), room())).score, greaterThanOrEqualTo(95));
      expect(compareBytes((room(), room(dx: 14))).score, greaterThanOrEqualTo(70));
    });
    test('boshqa joy 40 dan past', () => expect(compareBytes((room(), other())).score, lessThan(40)));
    test('karavot yo‘qolsa ball tushadi', () {
      expect(compareBytes((room(), room(bed: false))).score, lessThan(compareBytes((room(), room())).score - 10));
    });
    test('qorong‘i rasm aniqlanadi', () {
      expect(measureQuality(room(dark: true)).dark, isTrue);
      expect(measureQuality(room()).ok, isTrue);
    });
  });

  group('Qoidalar', () {
    test('ball chegaralari', () {
      final p = store.place('chorvoq'), now = DateTime.now();
      for (final (s, st) in [(70, Status.active), (69, Status.warning), (40, Status.warning), (39, Status.hidden)]) {
        p.status = Status.active;
        Store.applyScore(p, s, now);
        expect(p.status, st, reason: '$s ball');
      }
    });

    test('7 kunda 1 va 5 yulduz tekshiruvga yuboradi', () {
      final p = store.place('chorvoq');
      store.addReview(p, Review('A', 4, '', DateTime.now()));
      expect(p.status, Status.active);
      store.addReview(p, Review('B', 1, '', DateTime.now()));
      expect(p.status, Status.checking);
      expect(store.openTasks.where((t) => t.placeId == p.id).length, 1);
    });

    test('7 kundan eski baho hisobga olinmaydi', () {
      final p = store.place('chorvoq');
      p.reviews
        ..clear()
        ..add(Review('A', 5, '', DateTime.now().subtract(const Duration(days: 8))));
      store.addReview(p, Review('B', 1, '', DateTime.now()));
      expect(p.status, Status.active);
    });

    test('bir tashrifga bitta baho', () {
      store.visit('chorvoq', '');
      expect(store.canRate('chorvoq'), isTrue);
      store.addReview(store.place('chorvoq'), Review('A', 5, '', DateTime.now()));
      expect(store.canRate('chorvoq'), isFalse);
    });

    test('rasm 72 + 24 soat kechiksa joy yashiriladi', () {
      Place mk(int late) => Place(
        id: 'x$late',
        name: 'X',
        type: 'Dacha',
        address: '',
        price: 1,
        guests: 1,
        status: Status.active,
        art: 'art:house',
        lat: 0,
        lng: 0,
        mine: true,
        nextDue: DateTime.now().subtract(Duration(hours: late)),
      );
      final ok = mk(23), old = mk(25);
      store.places.addAll([ok, old]);
      store.applyDeadlines(DateTime.now());
      expect(ok.status, Status.active);
      expect(old.status, Status.hidden);
    });

    test('xodim qarori joy holatini o‘zgartiradi', () {
      final t = store.openTasks.firstWhere((t) => t.placeId == 'chimyon');
      store.decide(t, 'out', 'eski');
      expect(store.place('chimyon').status, Status.removed);
      expect(store.catalog.any((p) => p.id == 'chimyon'), isFalse);
      expect(t.open, isFalse);
    });

    test('saqlash va qayta o‘qish ma’lumotni yo‘qotmaydi', () {
      final j = jsonDecode(jsonEncode(store.toJson())) as Map;
      final back = [for (final p in j['places']) Place.of(p).toJson()];
      expect(jsonEncode(back), jsonEncode(j['places']));
      expect(jsonEncode([for (final t in j['tasks']) Task.of(t).toJson()]), jsonEncode(j['tasks']));
    });
  });

  test('server javobi ochiq oynadagi joyni o‘sha obyektda yangilaydi', () {
    final s = jsonDecode(jsonEncode(store.toJson())) as Map<String, dynamic>;
    final p = s['places'][0] as Map<String, dynamic>;
    final old = Place.of(p), fresh = Place.of({...p, 'st': 'hidden', 'lat': 41, 'qr': 'x'});
    old.copy(fresh);
    expect(jsonEncode(old.toJson()), jsonEncode(fresh.toJson()));
    expect(Task.of({...s['tasks'][0] as Map, 'due': '2026-12-13T10:00:00Z'}).due.isUtc, isFalse);
  });

  Future<void> show(WidgetTester t, Widget w, Size size) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(AslidaApp(key: UniqueKey(), home: w));
    await t.pump(const Duration(milliseconds: 300));
  }

  // Sig‘may qolgan (overflow) oyna testni yiqitadi.
  testWidgets('barcha oynalar kichik va oddiy telefonda sig‘adi', (t) async {
    store.email = 'dilnoza.k@example.com';
    final p = store.place('chorvoq');
    final task = store.openTasks.first;
    final screens = <String, Widget Function()>{
      'splash': () => const SplashPage(),
      'rol': () => const RolePage(),
      'email': () => const EmailPage(role: Role.owner),
      'kod': () => const CodePage(email: 'dilnoza.k@example.com', role: Role.owner),
      'asosiy': () => const GuestShell(),
      'saqlangan': () => const Scaffold(body: SavedTab()),
      'profil': () => const Scaffold(body: ProfileTab()),
      'joy': () => PlacePage(p.id),
      'tarix': () => HistoryPage(p),
      'baho': () => RatePage(p),
      'sharhlar': () => ReviewsPage(store.place('chimyon')),
      'yangiliklar': () => const NewsPage(Role.owner),
      'joylarim': () => const OwnerShell(),
      'joy qo‘shish': () => const AddPlacePage(),
      'moderatsiya': () => ModerationPage(store.place('yusufxona')),
      'ai bahosi': () => Scaffold(
        body: ListView(
          key: const Key('ai'),
          children: [
            AiRate(
              store.place('yusufxona')
                ..ai = AiReport(
                  72,
                  [91, 84, 63, 38, 86],
                  ['Oshxona: Stol ustida yig‘ilmagan idishlar bor', 'Hojatxona: Rasm qorong‘i, jihozlar ko‘rinmaydi'],
                  const [],
                  sample: false,
                  note: 'Joy umuman toza va ozoda. Hojatxonani chiroqni yoqib qayta rasmga oling.',
                ),
            ),
          ],
        ),
      ),
      'egasi sharhlari': () => const Scaffold(body: OwnerReviewsTab()),
      'qr': () => QrPage(p),
      'topshiriqlar': () => const StaffShell(),
      'tekshiruv': () => OnSitePage(task),
      'tarix xodim': () => const Scaffold(body: DoneTab()),
      'admin': () => const AdminPage(),
      'nizo': () => Scaffold(body: ListView(children: [DisputeCard(task)])),
    };
    final bad = <String>[];
    void note(String where) {
      final e = t.takeException();
      if (e != null) bad.add('$where: ${'$e'.split('\n').first}');
    }

    for (final size in const [Size(360, 640), Size(390, 844), Size(1280, 800)]) {
      for (final e in screens.entries) {
        await show(t, e.value(), size);
        note('${e.key} ${size.width}');
        final list = find.byType(Scrollable).hitTestable();
        if (list.evaluate().isNotEmpty) {
          await t.drag(list.first, const Offset(0, -2500), warnIfMissed: false);
          await t.pump(const Duration(milliseconds: 400));
          note('${e.key} pasti ${size.width}');
        }
      }
    }
    expect(bad, isEmpty);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('email va kod bilan joy egasi bo‘lib kiradi', (t) async {
    await show(t, const RolePage(), const Size(390, 844));
    await t.tap(find.text('Joyim bor'));
    await t.pumpAndSettle();
    await t.tap(find.text('Kodni olish'));
    await t.pump();
    expect(find.text('Emailni yozing'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'ali@example.com');
    await t.tap(find.text('Kodni olish'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    final note = t.widget<Text>(find.textContaining('Kodingiz:')).data!;
    final code = RegExp(r'\d{6}').firstMatch(note)![0]!;
    await t.enterText(find.byKey(const Key('code')), code == '111111' ? '222222' : '111111');
    await t.pump();
    expect(find.textContaining('Qolgan urinish: 4'), findsOneWidget);
    await t.enterText(find.byKey(const Key('code')), code);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(store.role, Role.owner);
    expect(find.text('Joylarim'), findsWidgets);
  });

  testWidgets('kamera bo‘lmasa namuna bilan AI natijasigacha boradi', (t) async {
    store.email = 'ali@example.com';
    await show(t, const OwnerShell(), const Size(390, 844));
    await t.tap(find.text('Rasm olish').first);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    for (var i = 0; i < 5; i++) {
      await t.tap(find.byKey(const Key('shutter')));
      await t.pump(const Duration(milliseconds: 200));
      await t.tap(find.text(i == 4 ? 'Tayyor' : 'Keyingi'));
      await t.pump(const Duration(milliseconds: 200));
    }
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 300));
    }
    expect(find.text('86'), findsOneWidget);
    expect(find.text('Holat yaxshi'), findsOneWidget);
    expect(store.place('chorvoq').score, 86);
    expect(store.place('chorvoq').leftAt, isNull);
  });
}
