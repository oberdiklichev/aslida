// Ma’lumotlar va qoidalar. Odatda hammasi serverdan keladi (api.dart);
// demo rejimda o‘sha qoidalar telefonning o‘zida ishlaydi.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ai.dart';
import 'api.dart';
import 'ui.dart';

/// Demo rejim: serversiz ishlaydi, kod ekranda ko‘rinadi, kamera yoki QR
/// bo‘lmasa namuna ishlaydi, profilda rolni almashtirsa bo‘ladi.
bool get demo => !store.online;

const corners = ['Kirish', 'Yotoqxona', 'Oshxona', 'Hojatxona', 'Hovli'];
const cornerArt = ['art:entrance', 'art:bedroom', 'art:kitchen', 'art:bathroom', 'art:yard'];
const placeTypes = ['Dacha', 'Mehmon uyi', 'Mehmonxona', 'Boshqa'];
const allAmenities = ['Basseyn', 'Mangal', 'Wi-Fi', 'Avtoturargoh', 'Sauna', 'Bolalar maydonchasi', 'Tog‘da', 'Oshxona'];
const _demoStaff = ['Jasur T.', 'Kamola R.'];

enum Status {
  active('Faol', C.tealSoft, C.tealDark),
  moderation('Moderatsiyada', C.blueSoft, C.blue),
  warning('Ogohlantirish', C.amberSoft, C.amberDark),
  checking('Tekshiruvda', C.purpleSoft, C.purple),
  hidden('Yashirilgan', C.greySoft, C.grey),
  returned('Qaytarildi', C.amberSoft, C.amberDark),
  removed('Olib tashlangan', C.redSoft, C.red);

  const Status(this.label, this.bg, this.fg);
  final String label;
  final Color bg, fg;
}

enum Role { guest, owner, staff, admin }

DateTime _time(Object? s) => DateTime.parse(s as String).toLocal();
DateTime? _date(Object? s) => s == null ? null : _time(s);

class Check {
  Check(this.at, this.by, this.who, this.score, {this.before, this.after, this.note});
  final DateTime at;

  /// owner: mehmon ketgach, guest: mehmon rasmi, periodic: 3 kunlik.
  final String by;
  final String who;
  final int score;
  final String? before, after, note;
  Map<String, dynamic> toJson() => {
    'at': at.toIso8601String(),
    'by': by,
    'who': who,
    's': score,
    'b': before,
    'a': after,
    'n': note,
  };
  static Check of(Map j) => Check(_time(j['at']), j['by'], j['who'], j['s'], before: j['b'], after: j['a'], note: j['n']);
}

class Review {
  Review(
    this.author,
    this.stars,
    this.text,
    this.at, {
    this.tags = const [],
    this.match = 'Ha',
    this.photo,
    this.reply,
    this.id = '',
  });
  final String id, author, text, match;
  final int stars;
  final DateTime at;
  final List<String> tags;
  final String? photo;
  String? reply;
  Map<String, dynamic> toJson() => {
    'id': id,
    'u': author,
    's': stars,
    't': text,
    'at': at.toIso8601String(),
    'g': tags,
    'm': match,
    'p': photo,
    'r': reply,
  };
  static Review of(Map j) => Review(
    j['u'],
    j['s'],
    j['t'],
    _time(j['at']),
    id: j['id'] ?? '',
    tags: List<String>.from(j['g']),
    match: j['m'],
    photo: j['p'],
    reply: j['r'],
  );
}

class Place {
  Place({
    required this.id,
    required this.name,
    required this.type,
    required this.address,
    required this.price,
    required this.guests,
    this.rooms = 1,
    this.desc = '',
    this.amenities = const [],
    required this.status,
    this.score,
    required this.art,
    this.thumb = 'art:thumb_lake',
    required this.lat,
    required this.lng,
    this.phone = '',
    this.mine = false,
    this.seed = false,
    this.baseCount = 0,
    this.baseSum = 0,
    List<Check>? checks,
    List<Review>? reviews,
    Map<String, String>? base,
    this.nextDue,
    this.leftAt,
    this.reason,
    this.created,
    this.qr,
    this.ai,
  }) : checks = checks ?? [],
       reviews = reviews ?? [],
       base = base ?? {};
  final String id;
  String name, type, address, desc, art, thumb, phone;
  int price, guests, rooms;
  List<String> amenities;
  Status status;
  int? score;
  double lat, lng;
  bool mine, seed;

  /// Serverda imzolangan QR matni, faqat joy egasiga keladi.
  String? qr;

  /// Yangi joy rasmlariga AI bahosi, faqat joy egasi va adminga keladi.
  AiReport? ai;

  /// Namuna joylarda ro‘yxatda yozilmagan eski sharhlar soni va yulduzlar yig‘indisi.
  int baseCount, baseSum;
  List<Check> checks;
  List<Review> reviews;

  /// Burchak nomi -> asl rasm.
  Map<String, String> base;
  DateTime? nextDue, leftAt, created;
  String? reason;

  int get count => baseCount + reviews.length;
  double get rating => count == 0 ? 0 : reviews.fold<int>(baseSum, (a, r) => a + r.stars) / count;
  String get ratingText => count == 0 ? 'Yangi' : rating.toStringAsFixed(1).replaceAll('.', ',');
  bool get visible => const [Status.active, Status.warning, Status.checking].contains(status);
  String get cover => seed ? art : (base['Hovli'] ?? art);
  String get priceText => '${money(price)} so‘m';

  /// Ochiq oynalar eski nusxada qolib ketmasligi uchun shu obyektning o‘zi yangilanadi.
  void copy(Place o) {
    name = o.name;
    type = o.type;
    address = o.address;
    desc = o.desc;
    art = o.art;
    thumb = o.thumb;
    phone = o.phone;
    price = o.price;
    guests = o.guests;
    rooms = o.rooms;
    amenities = o.amenities;
    status = o.status;
    score = o.score;
    lat = o.lat;
    lng = o.lng;
    mine = o.mine;
    seed = o.seed;
    qr = o.qr;
    ai = o.ai;
    baseCount = o.baseCount;
    baseSum = o.baseSum;
    checks = o.checks;
    reviews = o.reviews;
    base = o.base;
    nextDue = o.nextDue;
    leftAt = o.leftAt;
    created = o.created;
    reason = o.reason;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type,
    'addr': address,
    'price': price,
    'guests': guests,
    'rooms': rooms,
    'desc': desc,
    'am': amenities,
    'st': status.name,
    'score': score,
    'art': art,
    'thumb': thumb,
    'lat': lat,
    'lng': lng,
    'phone': phone,
    'mine': mine,
    'seed': seed,
    'bc': baseCount,
    'bs': baseSum,
    'checks': [for (final c in checks) c.toJson()],
    'rev': [for (final r in reviews) r.toJson()],
    'base': base,
    'due': nextDue?.toIso8601String(),
    'left': leftAt?.toIso8601String(),
    'why': reason,
    'cr': created?.toIso8601String(),
    'qr': qr,
    if (ai != null) 'ai': {'s': ai!.score, 'by': ai!.byCorner, 'i': ai!.issues, 'n': ai!.note},
  };

  static Place of(Map j) => Place(
    id: j['id'],
    name: j['name'],
    type: j['type'],
    address: j['addr'],
    price: j['price'],
    guests: j['guests'],
    rooms: j['rooms'],
    desc: j['desc'],
    amenities: List<String>.from(j['am']),
    status: Status.values.byName(j['st']),
    score: j['score'],
    art: j['art'],
    thumb: j['thumb'],
    lat: (j['lat'] as num).toDouble(),
    lng: (j['lng'] as num).toDouble(),
    phone: j['phone'],
    mine: j['mine'],
    seed: j['seed'],
    baseCount: j['bc'],
    baseSum: j['bs'],
    checks: [for (final c in j['checks']) Check.of(c)],
    reviews: [for (final r in j['rev']) Review.of(r)],
    base: Map<String, String>.from(j['base']),
    nextDue: _date(j['due']),
    leftAt: _date(j['left']),
    reason: j['why'],
    created: _date(j['cr']),
    qr: j['qr'],
    ai: j['ai'] == null
        ? null
        : AiReport(
            j['ai']['s'],
            List<int>.from(j['ai']['by']),
            List<String>.from(j['ai']['i']),
            const [],
            sample: false,
            note: j['ai']['n'],
          ),
  );
}

enum Kind {
  clash('1★ va 5★ to‘qnashuvi', C.purpleSoft, C.purple),
  appeal('Apellyatsiya', C.blueSoft, C.blue),
  complaint('Shikoyat', C.redSoft, C.red);

  const Kind(this.label, this.bg, this.fg);
  final String label;
  final Color bg, fg;
}

class Task {
  Task(this.id, this.placeId, this.kind, this.detail, this.due, {this.staff, this.km = 0, this.result, this.closed});
  final String id, placeId, detail;
  final Kind kind;
  final DateTime due;
  final int km;
  String? staff, result;
  DateTime? closed;
  bool get open => closed == null;
  bool get late => open && staff != null && DateTime.now().isAfter(due);
  String get state => !open ? 'Yopilgan' : (staff == null ? 'Tayinlanmagan' : (late ? 'Kechikkan' : 'Jarayonda'));
  Map<String, dynamic> toJson() => {
    'id': id,
    'p': placeId,
    'k': kind.name,
    'd': detail,
    'due': due.toIso8601String(),
    'km': km,
    'st': staff,
    'r': result,
    'c': closed?.toIso8601String(),
  };
  static Task of(Map j) => Task(
    j['id'],
    j['p'],
    Kind.values.byName(j['k']),
    j['d'],
    _time(j['due']),
    km: j['km'],
    staff: j['st'],
    result: j['r'],
    closed: _date(j['c']),
  );
}

class AiReport {
  AiReport(this.score, this.byCorner, this.issues, this.shots, {required this.sample, this.ai = true, this.note});
  final int score;
  final List<int> byCorner;
  final List<String> issues;
  final List<String> shots;

  /// AI xulosasi. [ai] false bo‘lsa, server oddiy solishtirish bilan baholagan.
  final String? note;
  final bool ai;

  /// Kamida bitta burchak chizma namuna bilan baholangan.
  final bool sample;
}

class Store extends ChangeNotifier {
  /// Testlar va demo serversiz ishlaydi.
  Store({this.persist = true, bool? online}) : online = online ?? persist;
  final bool persist;
  bool online;

  /// Serverdan kelgan ma’lumot: ism, ruxsat etilgan rollar, xodimlar.
  String? name, me;
  Set<String> roles = {'guest', 'owner'};
  List<String> staff = _demoStaff;

  /// Oxirgi yangilash xatosi, masalan internet yo‘qligi.
  String? problem;
  bool loaded = false;

  /// Katalogdan chiqib ketgan joy ham ochiq oynada ko‘rinib tursin.
  final Map<String, Place> _seen = {};
  List<Place> places = [];
  List<Task> tasks = [];
  String? email;
  Role? role;
  Set<String> saved = {};
  Map<String, DateTime> visits = {};
  List<(DateTime, Role, String)> news = [];
  SharedPreferences? _prefs;

  bool get signedIn => email != null;
  String get staffName => me ?? staff.firstOrNull ?? '';
  String get userName {
    if (name != null) return name!;
    final n = (email ?? 'Mehmon').split('@').first.split(RegExp(r'[._\d]')).first;
    return n.isEmpty ? 'Mehmon' : n[0].toUpperCase() + n.substring(1);
  }

  Place place(String id) => places.where((p) => p.id == id).firstOrNull ?? _seen[id]!;
  List<Place> get mine => places.where((p) => p.mine).toList();
  List<Place> get catalog => places.where((p) => p.visible).toList();
  List<Task> get openTasks => tasks.where((t) => t.open).toList();
  bool hasTask(Place p) => openTasks.any((t) => t.placeId == p.id);

  Future<void> load() async {
    if (persist) {
      _prefs = await SharedPreferences.getInstance();
      online = _prefs!.getBool('aslida.online') ?? true;
      Api.token = online ? _prefs!.getString('aslida.token') : null;
      final raw = _prefs!.getString(_key);
      if (raw != null) {
        try {
          _read(jsonDecode(raw));
        } catch (e) {
          debugPrint('Saqlangan ma’lumot o‘qilmadi: $e');
          places = [];
        }
      }
    }
    if (online) {
      notifyListeners();
      unawaited(refresh());
      return;
    }
    if (places.isEmpty) seed();
    applyDeadlines(DateTime.now());
    notifyListeners();
  }

  String get _key => online ? 'aslida.server' : 'aslida.v1';

  /// Haqiqiy server va demo orasida almashish. Ikkalasining ma’lumoti alohida saqlanadi.
  Future<void> setOnline(bool v) async {
    await _prefs?.setBool('aslida.online', v);
    online = v;
    places = [];
    tasks = [];
    news = [];
    saved = {};
    visits = {};
    email = name = me = problem = null;
    role = null;
    roles = {'guest', 'owner'};
    staff = v ? [] : _demoStaff;
    loaded = false;
    _seen.clear();
    await load();
  }

  // ---- Server ----
  Future<void> refresh() async {
    if (!online) return;
    final was = Api.token;
    try {
      final j = await Api.get('state');
      // So‘rov ketayotganda kirilgan, chiqilgan yoki demoga o‘tilgan bo‘lsa, javob eskirgan.
      if (!online || was != Api.token) return;
      problem = null;
      _apply(j['state']);
    } on ApiError catch (e) {
      problem = e.message;
      notifyListeners();
    }
  }

  void _apply(Map j) {
    places = [
      for (final x in j['places'])
        if (Place.of(x) case final p) _seen.putIfAbsent(p.id, () => p)..copy(p),
    ];
    tasks = [for (final t in j['tasks']) Task.of(t)];
    for (final t in tasks) {
      _seen.putIfAbsent(
        t.placeId,
        () => Place(
          id: t.placeId,
          name: 'Joy',
          type: '',
          address: '',
          price: 0,
          guests: 0,
          status: Status.removed,
          art: 'art:house',
          lat: 0,
          lng: 0,
        ),
      );
    }
    email = j['email'];
    name = j['name'];
    me = j['me'];
    roles = Set<String>.from(j['roles']);
    staff = List<String>.from(j['staff']);
    saved = Set<String>.from(j['saved']);
    visits = {for (final e in (j['visits'] as Map).entries) e.key: _time(e.value)};
    news = [for (final n in j['news']) (_time(n[0]), Role.values.byName(n[1]), n[2] as String)];
    if (email == null && Api.token != null) _forget(); // token eskirgan
    if (role != null && !roles.contains(role!.name)) role = Role.guest;
    loaded = true;
    changed();
  }

  void _forget() {
    Api.token = null;
    _prefs?.remove('aslida.token');
  }

  /// O‘zgarishni serverga yozadi. Xato bo‘lsa ekranga chiqaradi va false qaytaradi.
  Future<bool> _send(String path, [Map<String, Object?> body = const {}]) async {
    try {
      _apply((await Api.post(path, body))['state']);
      return true;
    } on ApiError catch (e) {
      alertUser(e.message);
      if (e.code == 401) _forget();
      unawaited(refresh());
      return false;
    }
  }

  Future<void> sendCode(String mail) => Api.post('auth/code', {'email': mail});

  Future<void> verify(String mail, String code, Role r) async {
    final j = await Api.post('auth/verify', {'email': mail, 'code': code});
    Api.token = j['token'];
    await _prefs?.setString('aslida.token', j['token']);
    role = r;
    _apply(j['state']);
  }

  Future<bool> addStaff(String mail, String who) => _send('staff', {'email': mail, 'name': who});
  Future<bool> clearSamples() => _send('samples/clear');

  void _read(Map j) {
    places = [for (final p in j['places']) Place.of(p)];
    tasks = [for (final t in j['tasks']) Task.of(t)];
    email = j['email'];
    role = j['role'] == null ? null : Role.values.byName(j['role']);
    saved = Set<String>.from(j['saved']);
    visits = {for (final e in (j['visits'] as Map).entries) e.key: DateTime.parse(e.value)};
    news = [for (final n in j['news']) (DateTime.parse(n[0]), Role.values.byName(n[1]), n[2] as String)];
    name = j['name'];
    me = j['me'];
    roles = Set<String>.from(j['roles'] ?? roles);
    staff = List<String>.from(j['staff'] ?? staff);
    _seen.addAll({for (final p in places) p.id: p});
    loaded = online;
  }

  Map<String, dynamic> toJson() => {
    'places': [for (final p in places) p.toJson()],
    'tasks': [for (final t in tasks) t.toJson()],
    'email': email,
    'name': name,
    'me': me,
    'roles': roles.toList(),
    'staff': staff,
    'role': role?.name,
    'saved': saved.toList(),
    'visits': {for (final e in visits.entries) e.key: e.value.toIso8601String()},
    'news': [
      for (final n in news) [n.$1.toIso8601String(), n.$2.name, n.$3],
    ],
  };

  void changed() {
    notifyListeners();
    _prefs?.setString(_key, jsonEncode(toJson()));
  }

  void _tell(Role r, String text) => news.insert(0, (DateTime.now(), r, text));

  /// Muddatlar: rasm 72 + 24 soat, tuzatish 48 soat, javobsiz qolgani 14 kun.
  void applyDeadlines(DateTime now) {
    for (final p in places.where((p) => !p.seed && p.nextDue != null)) {
      final late = now.difference(p.nextDue!);
      if (p.status == Status.active && late > const Duration(hours: 24)) {
        p.status = Status.hidden;
        p.reason = 'Rasm muddati o‘tdi';
        _tell(Role.owner, '${p.name} yashirildi: rasm muddati o‘tdi');
      } else if (p.status == Status.warning && late > Duration.zero) {
        p.status = Status.hidden;
        p.reason = '48 soatda tuzatilmadi';
        _tell(Role.owner, '${p.name} yashirildi: 48 soatda tuzatilmadi');
      } else if (p.status == Status.hidden && late > const Duration(days: 14) && !hasTask(p)) {
        p.status = Status.removed;
      }
    }
  }

  // ---- Kirish ----
  void signIn(String mail, Role r) {
    email = mail;
    role = r;
    changed();
  }

  void setRole(Role r) {
    role = r;
    changed();
  }

  void signOut() {
    if (online) {
      // Server javob bermasa ham telefondan chiqiladi.
      unawaited(Api.post('logout').then((_) {}, onError: (_) {}).whenComplete(refresh));
      _forget();
      saved = {};
      visits = {};
      tasks = [];
      news = [];
      places.removeWhere((p) => !p.visible);
      for (final p in places) {
        p.mine = false;
        p.qr = null;
      }
      name = me = null;
      roles = {'guest', 'owner'};
    }
    email = null;
    role = null;
    changed();
  }

  void toggleSave(String id) {
    saved.contains(id) ? saved.remove(id) : saved.add(id);
    changed();
    if (online) _send('places/$id/save', {'on': saved.contains(id)});
  }

  // ---- Mehmon ----
  Future<bool> visit(String id, String qr) async {
    if (online) return _send('visit', {'place': id, 'qr': qr});
    visits[id] = DateTime.now();
    changed();
    return true;
  }

  /// Bir tashrifga bitta baho, 14 kun ichida.
  bool canRate(String id) => visits[id] != null && DateTime.now().difference(visits[id]!) < const Duration(days: 14);

  /// [photoName]: rasmning serverdagi nomi, ballni server o‘zi hisoblaydi.
  Future<bool> addReview(Place p, Review r, {int? photoScore, String? photoName}) async {
    if (online) {
      return _send('places/${p.id}/review', {
        'stars': r.stars,
        'text': r.text,
        'tags': r.tags,
        'match': r.match,
        'photo': photoName,
      });
    }
    p.reviews.insert(0, r);
    visits.remove(p.id);
    if (r.photo != null && photoScore != null) {
      p.checks.insert(0, Check(r.at, 'guest', r.author, photoScore, before: p.base['Hovli'] ?? 'art:h_yard', after: r.photo));
    }
    _tell(Role.owner, '${p.name}: yangi baho, ${r.stars} yulduz');
    clashCheck(p);
    changed();
    return true;
  }

  /// 7 kun ichida ham 1, ham 5 yulduz tushsa, joy tekshiruvga ketadi.
  bool clashCheck(Place p) {
    final week = DateTime.now().subtract(const Duration(days: 7));
    final recent = p.reviews.where((r) => r.at.isAfter(week)).map((r) => r.stars).toSet();
    if (!recent.containsAll([1, 5]) || hasTask(p) || !p.visible) return false;
    p.status = Status.checking;
    _addTask(p, Kind.clash, '7 kunda 1★ va 5★ tushdi');
    _tell(Role.owner, '${p.name} xodim tekshiruviga yuborildi');
    return true;
  }

  void _addTask(Place p, Kind k, String detail) => tasks.insert(
    0,
    Task(
      't${DateTime.now().microsecondsSinceEpoch}',
      p.id,
      k,
      detail,
      DateTime.now().add(const Duration(days: 1)),
      staff: _demoStaff.first,
    ),
  );

  Future<bool> complain(Place p, String why) async {
    if (online) return _send('places/${p.id}/complaint', {'why': why});
    if (!hasTask(p)) _addTask(p, Kind.complaint, why);
    changed();
    return true;
  }

  // ---- Joy egasi ----
  /// Joyni yuboradi. Serverda boshqa id oladi, shuning uchun yangi joyni qaytaradi.
  Future<Place?> addPlace(Place p) async {
    if (online) {
      try {
        final names = await Future.wait([for (final c in corners) Api.upload(p.base[c]!)]);
        final had = mine.map((e) => e.id).toSet();
        final ok = await _send('places', {
          'name': p.name,
          'type': p.type,
          'addr': p.address,
          'price': p.price,
          'guests': p.guests,
          'rooms': p.rooms,
          'desc': p.desc,
          'am': p.amenities,
          'lat': p.lat,
          'lng': p.lng,
          'phone': p.phone,
          'base': {for (var i = 0; i < corners.length; i++) corners[i]: names[i]},
        });
        return ok ? mine.where((e) => !had.contains(e.id)).firstOrNull : null;
      } on ApiError catch (e) {
        alertUser(e.message);
        return null;
      }
    }
    places.insert(0, p);
    _tell(Role.owner, '${p.name} moderatsiyaga yuborildi');
    changed();
    return p;
  }

  /// Yangi joy rasmlarini AI baholaydi. Xato matnini qaytaradi.
  Future<String?> rate(Place p) async {
    if (!online) return 'Demoda AI ishlamaydi';
    try {
      _apply((await Api.post('places/${p.id}/rate'))['state']);
      return null;
    } on ApiError catch (e) {
      return e.message;
    }
  }

  Future<bool> guestLeft(Place p) async {
    if (online) return _send('places/${p.id}/left');
    p.leftAt = DateTime.now();
    changed();
    return true;
  }

  Future<bool> reply(Place p, Review r, String text) async {
    if (online) return _send('places/${p.id}/reply', {'review': r.id, 'text': text});
    r.reply = text;
    changed();
    return true;
  }

  Future<bool> appeal(Place p, String text) async {
    if (online) return _send('places/${p.id}/appeal', {'text': text});
    if (!hasTask(p)) _addTask(p, Kind.appeal, 'Joy egasi: “$text”');
    changed();
    return true;
  }

  /// Beshta yangi rasmni asl rasmlar bilan solishtiradi.
  Future<AiReport> analyse(Place p, List<String> shots) async {
    if (online) {
      final names = await Future.wait(shots.map(Api.upload));
      final j = await Api.post('places/${p.id}/checks', {
        'shots': {for (var i = 0; i < corners.length; i++) corners[i]: names[i]},
      });
      _apply(j['state']);
      final r = j['report'];
      return AiReport(r['score'], List<int>.from(r['by']), List<String>.from(r['issues']), shots, sample: r['sample'], ai: r['ai'] ?? false, note: r['note']);
    }
    const samples = [94, 90, 88, 82, 76];
    final scores = <int>[], issues = <String>[];
    var sample = false;
    for (var i = 0; i < corners.length; i++) {
      final r = await scoreShot(p.base[corners[i]] ?? cornerArt[i], shots[i], samples[i]);
      sample |= r.sample;
      scores.add(r.score);
      issues.addAll(r.issues.map((e) => '${corners[i]}: $e'));
    }
    if (sample && issues.isEmpty) issues.add('Hovlida 1 ta stul yo‘q');
    final total = (scores.reduce((a, b) => a + b) / scores.length).round();
    return AiReport(total, scores, issues, shots, sample: sample);
  }

  Future<ShotReport> scoreShot(String base, String shot, int sampleScore) async {
    if (base.startsWith('art:') || shot.startsWith('art:')) return ShotReport(sampleScore, const [], sample: true);
    return compareShots(await refBytes(base), await refBytes(shot));
  }

  /// Mehmon rasmi: (ball, serverdagi nomi).
  Future<(int, String?)> guestShot(Place p, String shot) async {
    if (!online) return ((await scoreShot(p.base['Hovli'] ?? 'art:yard', shot, 90)).score, null);
    final n = await Api.upload(shot);
    return ((await Api.post('places/${p.id}/score', {'photo': n}))['score'] as int, n);
  }

  static Future<Uint8List> refBytes(String ref) async => ref.startsWith('http')
      ? (await http.get(Uri.parse(ref)).timeout(const Duration(seconds: 20))).bodyBytes
      : await File(ref).readAsBytes();

  void applyReport(Place p, AiReport r) {
    if (online) return; // server allaqachon yozib qo‘ygan
    final now = DateTime.now();
    final worst = r.byCorner.indexOf(r.byCorner.reduce(min));
    p.checks.insert(
      0,
      Check(
        now,
        p.leftAt != null ? 'owner' : 'periodic',
        'joy egasi',
        r.score,
        before: p.base[corners[worst]] ?? cornerArt[worst],
        after: r.shots[worst],
        note: r.score < 70 && r.issues.isNotEmpty ? '${r.issues.join('. ')}.' : null,
      ),
    );
    p.score = r.score;
    p.leftAt = null;
    applyScore(p, r.score, now);
    changed();
  }

  /// 70+ faol, 40–69 ogohlantirish va 48 soat, 40 dan past yashiriladi.
  /// Xodim tekshiruvidagi joyni yaxshi ball o‘zi faol qilmaydi.
  static void applyScore(Place p, int score, DateTime now) {
    p.nextDue = now.add(Duration(hours: score >= 70 ? 72 : 48));
    if (score < 40) {
      p.status = Status.hidden;
      p.reason = 'AI ball $score';
    } else if (p.status != Status.checking) {
      p.status = score >= 70 ? Status.active : Status.warning;
      p.reason = score >= 70 ? null : 'AI ball $score';
    }
  }

  // ---- Xodim va admin ----
  Future<bool> approve(Place p) async {
    if (online) return _send('places/${p.id}/approve');
    p.status = Status.active;
    p.nextDue = DateTime.now().add(const Duration(hours: 72));
    p.reason = null;
    _tell(Role.owner, '${p.name} qabul qilindi. QR kodni chop eting');
    changed();
    return true;
  }

  Future<bool> sendBack(Place p, String why) async {
    if (online) return _send('places/${p.id}/return', {'why': why});
    p.status = Status.returned;
    p.reason = why;
    _tell(Role.owner, '${p.name} qaytarildi: $why');
    changed();
    return true;
  }

  /// Qaytarilgan joyga 5 ta yangi asl rasm qo‘yib, qayta tekshiruvga yuboradi.
  Future<bool> resubmit(Place p, Map<String, String> shots) async {
    if (online) {
      try {
        final names = await Future.wait([for (final c in corners) Api.upload(shots[c]!)]);
        return await _send('places/${p.id}/resubmit', {
          'base': {for (var i = 0; i < corners.length; i++) corners[i]: names[i]},
        });
      } on ApiError catch (e) {
        alertUser(e.message);
        return false;
      }
    }
    p.base = Map.of(shots);
    p.status = Status.moderation;
    p.reason = null;
    changed();
    return true;
  }

  Future<bool> assign(Task t, String who) async {
    if (online) return _send('tasks/${t.id}/assign', {'staff': who});
    t.staff = who;
    changed();
    return true;
  }

  /// result: ok | fix | out
  Future<bool> decide(Task t, String result, String why) async {
    if (online) return _send('tasks/${t.id}/decide', {'result': result, 'why': why});
    final p = place(t.placeId), now = DateTime.now();
    switch (result) {
      case 'ok':
        p.status = Status.active;
        p.reason = null;
        p.nextDue = now.add(const Duration(hours: 72));
      case 'fix':
        p.status = Status.warning;
        p.reason = why;
        p.nextDue = now.add(const Duration(hours: 48));
      case 'out':
        p.status = Status.removed;
        p.reason = why;
    }
    t.closed = now;
    t.result = const {'ok': 'Faol qoldi', 'fix': '48 soat muddat', 'out': 'Olib tashlandi'}[result];
    _tell(Role.owner, '${p.name}: ${t.result}${why.isEmpty ? '' : '. $why'}');
    changed();
    return true;
  }

  /// Kameradan kelgan vaqtinchalik faylni ilova papkasiga ko‘chiradi.
  static Future<String> keepPhoto(String path) async {
    if (path.startsWith('art:')) return path;
    final dir = await getApplicationDocumentsDirectory();
    final to = '${dir.path}/rasm_${DateTime.now().microsecondsSinceEpoch}.jpg';
    await File(path).copy(to);
    return to;
  }

  void resetDemo() {
    seed();
    changed();
  }

  // ---- Namuna ma’lumot ----
  void seed() {
    final n = DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    DateTime ago(int d, int h, int m) {
      final t = today.subtract(Duration(days: d)).add(Duration(hours: h, minutes: m));
      return t.isAfter(n) ? n.subtract(const Duration(minutes: 20)) : t;
    }

    places = [
      Place(
        id: 'chorvoq',
        name: 'Chorvoq bo‘yidagi dacha',
        type: 'Dacha',
        address: 'Bo‘stonliq tumani, Chorvoq',
        price: 1500000,
        guests: 12,
        rooms: 4,
        desc: '4 yotoqxona, basseyn va mangal. Chorvoq suvidan 300 metr.',
        amenities: ['Basseyn', 'Mangal', 'Wi-Fi', 'Avtoturargoh', 'Sauna', 'Bolalar maydonchasi'],
        status: Status.active,
        score: 92,
        art: 'art:house',
        lat: 41.5980,
        lng: 69.9720,
        mine: true,
        seed: true,
        baseCount: 35,
        baseSum: 168,
        leftAt: n.subtract(const Duration(minutes: 20)),
        nextDue: n.add(const Duration(hours: 54)),
        created: ago(220, 10, 0),
        checks: [
          Check(ago(0, 9, 40), 'owner', 'joy egasi', 92, before: 'art:bedroom', after: 'art:h_bedroom'),
          Check(ago(2, 18, 5), 'guest', 'Madina R.', 88, before: 'art:h_yard', after: 'art:h_yard_guest'),
          Check(
            ago(5, 11, 20),
            'periodic',
            'joy egasi',
            64,
            before: 'art:h_yard',
            after: 'art:h_yard_dirty',
            note: 'Hovli tozalanmagan edi. Ertasiga tuzatildi, yangi ball: 85.',
          ),
          Check(ago(8, 10, 2), 'owner', 'joy egasi', 90),
        ],
        reviews: [
          Review(
            'Madina R.',
            5,
            'Hammasi rasmlardagidek: xonalar toza, basseyn ishlayapti. O‘zim ham hovli rasmini qo‘shdim.',
            ago(2, 18, 10),
            tags: ['Toza', 'Basseyn ishlaydi'],
            reply: 'Rahmat, Madina! Yana kutib qolamiz.',
          ),
        ],
      ),
      Place(
        id: 'chimyon',
        name: 'Chimyon tog‘ uyi',
        type: 'Mehmon uyi',
        address: 'Bo‘stonliq tumani, Chimyon',
        price: 1100000,
        guests: 6,
        rooms: 2,
        desc: 'Tog‘ etagidagi yog‘och uy, qishda kamin yonadi.',
        amenities: ['Wi-Fi', 'Sauna', 'Tog‘da'],
        status: Status.checking,
        score: 71,
        art: 'art:mountain',
        lat: 41.5480,
        lng: 70.0120,
        seed: true,
        baseCount: 22,
        baseSum: 97,
        checks: [
          Check(ago(2, 12, 0), 'owner', 'joy egasi', 71),
          Check(ago(5, 12, 0), 'periodic', 'joy egasi', 79),
          Check(ago(8, 12, 0), 'periodic', 'joy egasi', 84),
          Check(ago(11, 12, 0), 'owner', 'joy egasi', 88),
        ],
        reviews: [
          Review('Sevara T.', 5, 'Hammasi a’lo, rasmdagidek.', ago(1, 14, 0)),
          Review('Aziz M.', 1, 'Xona rasmdagidan ancha eski, karavot boshqa.', ago(3, 19, 0), match: 'Yo‘q'),
        ],
      ),
      Place(
        id: 'yusufxona',
        name: 'Yusufxona bog‘ uyi',
        type: 'Dacha',
        address: 'Bo‘stonliq tumani, Yusufxona',
        price: 900000,
        guests: 8,
        rooms: 3,
        desc: 'Bog‘ ichidagi tinch uy, hovlida so‘ri va mangal.',
        amenities: ['Mangal', 'Avtoturargoh'],
        status: Status.moderation,
        art: 'art:house',
        thumb: 'art:thumb_garden',
        lat: 41.5800,
        lng: 69.9890,
        mine: true,
        seed: true,
        created: ago(0, 8, 42),
      ),
      Place(
        id: 'burchmulla',
        name: 'Burchmulla dachasi',
        type: 'Dacha',
        address: 'Bo‘stonliq tumani, Burchmulla',
        price: 1300000,
        guests: 10,
        rooms: 4,
        desc: 'Katta hovli, basseyn va tog‘ manzarasi.',
        amenities: ['Basseyn', 'Mangal', 'Tog‘da', 'Wi-Fi'],
        status: Status.checking,
        score: 80,
        art: 'art:house',
        lat: 41.5990,
        lng: 70.1060,
        seed: true,
        baseCount: 12,
        baseSum: 54,
        checks: [Check(ago(1, 9, 15), 'owner', 'joy egasi', 80)],
        reviews: [
          Review('Umid S.', 5, 'Basseyn toza, manzara zo‘r.', ago(2, 17, 0)),
          Review('Nargiza A.', 1, 'Va’da qilingan sauna yo‘q ekan.', ago(4, 20, 0), match: 'Yo‘q'),
        ],
      ),
      Place(
        id: 'sijjak',
        name: 'Sijjak mehmon uyi',
        type: 'Mehmon uyi',
        address: 'Bo‘stonliq tumani, Sijjak',
        price: 650000,
        guests: 5,
        rooms: 2,
        desc: 'Suv bo‘yidagi oilaviy mehmon uyi.',
        amenities: ['Oshxona', 'Avtoturargoh'],
        status: Status.warning,
        score: 58,
        reason: 'AI ball 58',
        art: 'art:mountain',
        lat: 41.6680,
        lng: 70.0420,
        seed: true,
        baseCount: 9,
        baseSum: 33,
        checks: [Check(ago(1, 16, 30), 'periodic', 'joy egasi', 58, before: 'art:h_yard', after: 'art:h_yard_dirty')],
      ),
      Place(
        id: 'yashil',
        name: 'Chorvoq yashil uy',
        type: 'Dacha',
        address: 'Bo‘stonliq tumani, Chorvoq',
        price: 800000,
        guests: 7,
        rooms: 2,
        status: Status.hidden,
        score: 39,
        art: 'art:house',
        thumb: 'art:thumb_garden',
        lat: 41.6050,
        lng: 69.9560,
        seed: true,
        baseCount: 4,
        baseSum: 13,
        reason: 'AI ball 39',
      ),
      Place(
        id: 'xumson',
        name: 'Xumson mehmon uyi',
        type: 'Mehmon uyi',
        address: 'Bo‘stonliq tumani, Xumson',
        price: 500000,
        guests: 4,
        status: Status.hidden,
        art: 'art:mountain',
        lat: 41.6790,
        lng: 69.9370,
        seed: true,
        baseCount: 1,
        baseSum: 1,
        reason: 'Joy mavjud emas degan shikoyat',
      ),
    ];
    for (final p in places) {
      for (var i = 0; i < corners.length; i++) {
        p.base[corners[i]] = cornerArt[i];
      }
    }
    tasks = [
      Task('s1', 'chimyon', Kind.clash, '7 kunda 1★ va 5★ tushdi', n.add(const Duration(hours: 5)), staff: 'Jasur T.', km: 38),
      Task(
        's2',
        'yashil',
        Kind.appeal,
        'Joy egasi: “AI xato qildi, devor bo‘yalgan”',
        n.add(const Duration(days: 1)),
        staff: 'Jasur T.',
        km: 41,
      ),
      Task('s3', 'sijjak', Kind.complaint, 'Rasmdagidek emas', n.subtract(const Duration(hours: 3)), staff: 'Jasur T.', km: 52),
      Task('s4', 'burchmulla', Kind.clash, '7 kunda 1★ va 5★ tushdi', n.add(const Duration(days: 1)), km: 46),
      Task('s5', 'xumson', Kind.complaint, 'Joy mavjud emas', n.add(const Duration(days: 1)), km: 33),
    ];
    news = [
      (n.subtract(const Duration(minutes: 20)), Role.owner, 'Mehmon ketdi: Chorvoq bo‘yidagi dacha. 5 ta burchakni rasmga oling'),
      (ago(0, 9, 45), Role.guest, 'Chorvoq bo‘yidagi dacha bugun tasdiqlandi, AI 92'),
      (ago(1, 12, 0), Role.guest, 'Chimyon tog‘ uyi xodim tekshiruvida'),
    ];
    saved = {};
    visits = {};
  }
}

Store store = Store();

/// Oynani store o‘zgarganda yangilaydi.
class Live extends StatelessWidget {
  const Live(this.builder, {super.key});
  final WidgetBuilder builder;
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: store, builder: (c, _) => builder(c));
}

const _months = [
  'yanvar', 'fevral', 'mart', 'aprel', 'may', 'iyun', 'iyul', 'avgust', 'sentabr', 'oktabr', 'noyabr', 'dekabr', //
];
String hm(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
bool isToday(DateTime d) {
  final n = DateTime.now();
  return d.year == n.year && d.month == n.month && d.day == n.day;
}

String day(DateTime d) => isToday(d) ? 'Bugun' : '${d.day}-${_months[d.month - 1]}';
String monthDay(DateTime d) => '${d.day}-${_months[d.month - 1]}';
String shortDay(DateTime d) => isToday(d) ? 'Bugun' : '${d.day}-${_months[d.month - 1].substring(0, 3)}';
String when(DateTime d) => '${day(d)}, ${hm(d)}';
String agoText(DateTime d) {
  final x = DateTime.now().difference(d);
  if (x.inMinutes < 60) return '${max(1, x.inMinutes)} daqiqa oldin';
  if (x.inHours < 24) return '${x.inHours} soat oldin';
  return '${x.inDays} kun oldin';
}

String leftText(Duration d) {
  if (d.isNegative) return 'muddat o‘tdi';
  if (d.inHours >= 24) return '${d.inDays} kun ${d.inHours % 24} soat';
  return d.inHours > 0 ? '${d.inHours} soat ${d.inMinutes % 60} daq' : '${d.inMinutes} daq';
}

String money(int v) => v.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]} ');

/// 1 500 000 -> 1,5 mln so‘m
String shortMoney(int v) {
  if (v < 1000000 || v % 100000 != 0) return '${money(v)} so‘m';
  return '${(v / 1000000).toStringAsFixed(1).replaceAll('.0', '').replaceAll('.', ',')} mln so‘m';
}
