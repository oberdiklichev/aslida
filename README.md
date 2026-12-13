# ASLIDA

Dacha va mehmon uylari ilovasi: rasmda qanday bo‘lsa, aslida ham shunday. Joy egasi har mehmondan keyin yoki 3 kunda bir yangi rasm bilan holatni isbotlaydi, AI uni asl rasm bilan solishtiradi, mehmon QR orqali tashrifdan keyin baho qo‘yadi, shubhali joyni xodim borib tekshiradi.

Lumora IT Case, Toshkent 2026, Case C: Trusted Recreation Information.

| Papka | Nima |
|---|---|
| [aslida/](aslida/README.md) | Flutter ilova, ishga tushirish tartibi |
| [server/](server/) | PHP + SQLite API va uning sinovi (`test_api.py`) |
| [app-map.html](app-map.html) | Hamma oynalar xaritasi, brauzerda oching |

Server: https://berdiklichev.uz/aslida/

Quyida dastlabki loyiha hujjati.

## Rollar

| Rol | Nima qiladi |
|---|---|
| Mehmon | Joy qidiradi, boradi, baho va rasmli sharh qoldiradi |
| Owner | Joy qo‘shadi, har 3 kunda rasm yuboradi, sharhlarga javob yozadi |
| Xodim | Shubhali joyga borib tekshiradi, hisobot yozadi |
| Admin | Yangi joylarni qabul qiladi, xodim tayinlaydi, nizolarni yopadi |

## Ro‘yxatdan o‘tish

Parol yo‘q, kirish va ro‘yxatdan o‘tish bitta oqim:

1. Email yoziladi.
2. Emailga 6 xonali kod keladi (5 daqiqa amal qiladi, 60 soniyadan keyin qayta yuboriladi).
3. Kod kiritiladi (5 ta xatodan keyin 15 daqiqa blok).
4. Yangi hisob rol tanlaydi: “Joy qidiryapman” yoki “Joyim bor”.
5. Owner telefon va egalik hujjatini qo‘shadi. Xodimni faqat admin qo‘shadi.

## Joy holatlari

```mermaid
flowchart LR
  Q[Qoralama] -->|yubordi| M[Moderatsiya]
  M -->|qaytarildi| Q
  M -->|qabul| F[Faol]
  F -->|har 3 kunda AI 70+| F
  F -->|AI 40-69| O[Ogohlantirish]
  O -->|48 soatda tuzatdi| F
  O -->|tuzatmadi| Y[Yashirilgan]
  F -->|AI 40 dan past yoki rasm yo‘q| Y
  Y -->|yangi rasm 70+| F
  Y -->|14 kun jim| X[Olib tashlangan]
  F -->|7 kunda 1★ va 5★| T[Tekshiruvda]
  T -->|xodim: joyida| F
  T -->|xodim: yaroqsiz| X
```

## Asosiy qoidalar

- Har 72 soatda yangi rasm. Yana 24 soat kechiksa, joy yashiriladi.
- Rasm faqat ilova kamerasidan, vaqt va joylashuv bilan.
- AI yangi rasmni asosiy rasm bilan solishtirib 0–100 ball beradi.
- 7 kun ichida ham 1★, ham 5★ tushsa, joyga xodim yuboriladi.
- Baho faqat joydagi QR kod skanerlangandan keyin, bir tashrifga bitta.

Ball chegaralari, muddatlar va QR kod boshlang‘ich taklif, sinovda sozlanadi.

## Oynalar

Jami 36 ta, shundan 17 tasi demo uchun.

### Kirish

Hamma uchun umumiy. Maqsad: bir daqiqadan kam vaqtda ichkariga kirish.

| ID | Oyna | Demo | Nima bor | Holatlar | O‘tadi |
|---|---|---|---|---|---|
| A1 | Tanishuv |  | Til tanlash va ilova nima qilishini aytadigan 3 ta slayd. | oxirgi slayd, o‘tkazib yuborish | A2, U1 |
| A2 | Email | ✓ | Email maydoni, shartlarga havola. | bo‘sh, noto‘g‘ri format, yuborilmoqda | A3 |
| A3 | Kodni kiritish | ✓ | 6 katak, taymer, qayta yuborish. | xato kod, muddati o‘tgan, 15 daqiqalik blok | A4, U1, O1 |
| A4 | Rol tanlash | ✓ | Ikki katta karta. Faqat yangi hisobda chiqadi. | tanlanmagan, tanlangan | A5 |
| A5 | Ism va rasm |  | Ism majburiy, rasm ixtiyoriy. Ownerdan telefon so‘raladi. | mehmon varianti, owner varianti | U1, O2 |

### Mehmon

Joyni topadi, boradi, baho qo‘yadi.

| ID | Oyna | Demo | Nima bor | Holatlar | O‘tadi |
|---|---|---|---|---|---|
| U1 | Asosiy oyna | ✓ | Ownerlar qo‘shgan joylar lentasi. Kartada oxirgi rasm sanasi ko‘rinadi. | yuklanmoqda, joy yo‘q, tizimga kirmagan | U2, U3, U4 |
| U2 | Qidiruv va filtr |  | Joy turi, narx, odam soni, qulaylik, yulduz. | natija yo‘q, filtrni tozalash | U1, U4 |
| U3 | Xarita |  | Joylar nuqtada, bosilganda pastda karta. | joylashuvga ruxsat yo‘q | U4 |
| U4 | Joy sahifasi | ✓ | Rasm, narx, qulaylik, manzil, sharhlar, holat belgisi. | ogohlantirishda, tekshiruvda, yashirilgan | U5, U6, U8, U12 |
| U5 | Holat tarixi |  | Sana va AI bali bilan rasmlar lentasi. | yangi joy, bitta rasm | U4 |
| U6 | QR bilan tashrif | ✓ | Baho qo‘yish huquqini ochadi. | kod noto‘g‘ri, kamera yopiq, muvaffaqiyatli | U7 |
| U7 | Baho qoldirish | ✓ | 1–5 yulduz, teglar, matn, rasm. | yulduz tanlanmagan, yuborildi, allaqachon baholangan | U8 |
| U8 | Barcha sharhlar |  | Yulduz bo‘yicha taqsimot va filtr. | sharh yo‘q | U4 |
| U9 | Saqlanganlar |  | Yurakcha bosilgan joylar. | bo‘sh, joy yashirilgan | U4 |
| U10 | Bildirishnomalar |  | Baho eslatmasi, javob, saqlangan joy yangiligi. | bo‘sh, o‘qilmagan | U7, U8 |
| U11 | Profil |  | Sozlama, rol almashtirish, chiqish, hisobni o‘chirish. | mehmon, owner | O1 |
| U12 | Shikoyat |  | Sabab, izoh va rasm. Adminga tushadi. | yuborildi | U4 |

### Owner

Joyini qo‘shadi va har 3 kunda holatini isbotlaydi.

| ID | Oyna | Demo | Nima bor | Holatlar | O‘tadi |
|---|---|---|---|---|---|
| O1 | Joylarim | ✓ | Har joyning holati, yulduzi va rasm taymeri. | joy yo‘q, muddat o‘tgan | O2, O7, O10 |
| O2 | Joy: ma’lumot | ✓ | Tur, nom, narx, sig‘im, tavsif. Qoralama o‘zi saqlanadi. | to‘ldirilmagan maydon | O3 |
| O3 | Joy: manzil |  | Xaritada nuqta. Keyingi rasmlar shu nuqta bilan solishtiriladi. | joylashuv topilmadi | O4 |
| O4 | Joy: asosiy rasmlar | ✓ | Majburiy burchaklar. AI keyin shu rasmlar bilan solishtiradi. | rasm yetishmaydi, xira rasm | O5 |
| O5 | Joy: qulayliklar |  | Qulaylik, qoida, hujjat. | hujjat qabul qilinmadi | O6 |
| O6 | Moderatsiya holati | ✓ | Uch qadamli holat. | qabul qilindi, sababi bilan qaytarildi | O1, O11 |
| O7 | 3 kunlik kamera | ✓ | Oldingi rasm konturi ustida yangi rasm. Galereya yo‘q. | qorong‘i, uzoqda, internet yo‘q | O8 |
| O8 | AI natijasi | ✓ | Ball, avval va hozir, aniq sabablar. | tahlil ketmoqda, 70+, 40–69, 40 dan past | O1, O9 |
| O9 | Joy yashirildi |  | Sabab va ikki yo‘l: tuzatish yoki apellyatsiya. | muddat o‘tgan, so‘rov yuborilgan | O7 |
| O10 | Sharhlar va javob |  | Baholar, javob, tekshiruv xabari. | sharh yo‘q | O1 |
| O11 | Joyning QR kodi |  | Chop etish uchun varaq ham chiziladi (A5). | eski kod bekor qilindi | O1 |

### Xodim

Shubhali joyga borib tekshiradi. Shu ilovaning o‘zida, alohida rejim.

| ID | Oyna | Demo | Nima bor | Holatlar | O‘tadi |
|---|---|---|---|---|---|
| X1 | Topshiriqlar | ✓ | Sabab, masofa, muddat. | topshiriq yo‘q, kechikkan | X2 |
| X2 | Topshiriq tafsiloti |  | Borishdan oldin kerakli hamma dalil. | qabul qilinmagan, yo‘lda | X3 |
| X3 | Joyda tekshiruv | ✓ | Har band: joyida yoki muammo, rasm bilan. | oflayn saqlash, rasm yetishmaydi | X4 |
| X4 | Xulosa | ✓ | Uchta qaror. Owner sababini ko‘radi. | tasdiqlash, yuborildi | X1 |

### Admin panel

Web, katta ekran. Moderatsiya, nizolar, odamlar.

| ID | Oyna | Demo | Nima bor | Holatlar | O‘tadi |
|---|---|---|---|---|---|
| W1 | Umumiy holat |  | Navbatlar soni va kechikayotgan ishlar. | ma’lumot yo‘q | W2, W3 |
| W2 | Yangi joylar navbati |  | Ro‘yxat va joy ma’lumotlari yonma-yon. | navbat bo‘sh | W1 |
| W3 | Nizoli joylar | ✓ | Sabab, dalil, xodim va yakuniy qaror. | tayinlanmagan, jarayonda, yopilgan | X1, W1 |
| W4 | Odamlar va qaror jurnali |  | Rol berish, bloklash, AI va xodim qarorlari tarixi. | bloklangan hisob | W1 |

## Yo‘l xaritasi

1. **Tayyorgarlik:** qarorlar, nom, logotip, demo oynalar dizayni
2. **Demo:** email kod, joy qo‘shish, AI bali, QR va baho, xodim topshirig‘i
3. **Yopiq sinov:** bitta shahar, 20–30 ta joy, AI chegaralarini sozlash
4. **Ommaviy chiqish:** App Store, Google Play, o‘zbek va rus tillari
5. **O‘sish:** bron, to‘lov, chat, yangi shaharlar

## Tasdiqlanishi kerak

- [ ] Birinchi versiyada bron yo‘q, mehmon qo‘ng‘iroq qiladi
- [ ] Tashrif QR kod bilan isbotlanadi
- [ ] AI joyni darrov yashiradi, butunlay o‘chirishni xodim tasdiqlaydi
- [ ] Tekshiruvga bitta 1★ va bitta 5★ yetadi
- [ ] Bir odam ham mehmon, ham owner bo‘la oladi
