# ASLIDA

Dacha va mehmon uylari ilovasi: rasmda qanday bo‘lsa, aslida ham shunday.

## Ishga tushirish

1. Android Studio → **Open** → shu `aslida` papkasini tanlang.
2. Yuqoridan telefon yoki emulyatorni tanlab, **Run** bosing.

Terminaldan: `flutter run`. Testlar: `flutter test`.

## Server

Ilova `https://berdiklichev.uz/aslida/api/` bilan ishlaydi. Kodi: `../server/aslida/`.

- Birinchi bo‘lib kirgan email **admin** bo‘ladi. Xodimlarni admin panel → Odamlar va jurnal bo‘limidan qo‘shadi.
- Baza va kalit saytdan tashqarida: serverdagi `/aslida-data/` (fayl menejerida eng yuqori papkada). O‘chirilsa, hamma ma’lumot yo‘qoladi.
- API sinovi (faqat kompyuterda): `python ../server/test_api.py`
- Ilovani boshqa serverga ulash: `flutter run --dart-define=API=http://.../aslida/api/`

| So‘rov | Vazifasi |
|---|---|
| `GET health`, `GET state` | Server holati; foydalanuvchi ko‘ra oladigan hamma ma’lumot |
| `POST auth/code`, `auth/verify`, `logout` | Email kod bilan kirish |
| `POST photos` | Rasm yuklash (`file`) |
| `POST places` | Yangi joy |
| `POST places/{id}/rate` | Yangi joyning 5 ta rasmiga AI bahosi |
| `POST places/{id}/checks` | 5 ta yangi rasm, javobda AI bali |
| `POST places/{id}/left · reply · appeal · resubmit` | Joy egasi amallari |
| `POST visit`, `places/{id}/review · complaint · save · score` | Mehmon amallari |
| `POST places/{id}/approve · return`, `tasks/{id}/assign`, `staff`, `samples/clear` | Admin |
| `POST tasks/{id}/decide` | Xodim yoki admin xulosasi: `ok`, `fix`, `out` |

## AI bahosi

Server rasmlarni Claude’ga (`claude-haiku-5-5`) yuboradi: yangi joyda 5 ta rasmni baholaydi, har tekshiruvda asl va yangi rasmni solishtiradi, mehmon rasmini hovli bilan solishtiradi.

1. `platform.claude.com` da hisob oching, balans qo‘ying va API kalit yarating.
2. Serverda `/aslida-data/` ichida `ai.key` faylini yarating va kalitni yozing. Kalitni boshqa joyga yozmang.
3. `https://berdiklichev.uz/aslida/api/health` da `"ai":true` chiqsa, tayyor.

Yangi joy: umumiy ball 70+ va har burchak 40+ bo‘lsa, AI joyni o‘zi katalogga chiqaradi. Aks holda sababi bilan qaytaradi, egasi 5 ta yangi rasm yuboradi. Admin AI qaytargan joyni qabul qila oladi.

Kalit bo‘lmasa yoki AI javob bermasa: yangi joy admin qarorini kutadi, tekshiruv esa oddiy solishtirish bilan baholanadi.
Chegara: bir odamga kuniga 40 ta, hammaga 500 ta AI so‘rovi. Model va chegaralar `../server/aslida/index.php` ichida (`AI_MODEL`, `ai_judge`).

## Demo rejim

Profil → **Demo rejim (serversiz)**. Kod ekranda chiqadi, rollar erkin almashadi, kamera va QR o‘rniga namuna ishlaydi.

## Hali yo‘q

- Rus tili
- Push bildirishnoma (hozir ilova ichida va emailda)
- Rasm olingan joyni GPS bilan tekshirish

## Fayllar

`lib/store.dart` ma’lumot va qoidalar · `lib/api.dart` server · `lib/ai.dart` rasm sifati · `lib/ui.dart` dizayn elementlari · `lib/screens/` oynalar
