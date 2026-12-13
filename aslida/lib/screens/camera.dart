// O7 Kamera: asl rasm konturi ustida yangi rasm olish.
import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../ai.dart';
import '../store.dart';
import '../ui.dart';

const _bg = Color(0xFF0B1F2A), _btn = Color(0xFF1E3A4A), _soft = Color(0xFFB8CDD6), _mint = Color(0xFF7FE0D4);

/// Bir yoki bir nechta burchakni ketma-ket oladi.
/// Natija: burchak nomi -> rasm. [place] bo‘lsa asl rasm kontur bo‘lib chiqadi.
class CameraPage extends StatefulWidget {
  const CameraPage({super.key, required this.angles, this.place, required this.why});
  final List<String> angles;
  final Place? place;
  final String why;
  @override
  State<CameraPage> createState() => _CameraPageState();
}

class _CameraPageState extends State<CameraPage> with WidgetsBindingObserver {
  CameraController? cam;
  bool ready = false, busy = false, ghost = true, flash = false;
  String? problem, shot;
  Quality? quality;
  int? match;
  int index = 0;
  final result = <String, String>{};
  Timer? clock;

  String get angle => widget.angles[index];
  String? get base => widget.place?.base[angle];
  String get sampleArt => cornerArt[corners.indexOf(angle).clamp(0, 4)];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    clock = Timer.periodic(const Duration(seconds: 20), (_) => setState(() {}));
    open();
  }

  Future<void> open() async {
    setState(() => problem = null);
    try {
      final all = await availableCameras();
      if (all.isEmpty) throw CameraException('none', 'Kamera topilmadi');
      final c = CameraController(
        all.firstWhere((x) => x.lensDirection == CameraLensDirection.back, orElse: () => all.first),
        ResolutionPreset.high,
        enableAudio: false,
      );
      await c.initialize();
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() {
        cam = c;
        ready = true;
      });
    } on CameraException catch (e) {
      if (!mounted) return;
      setState(
        () => problem = e.code.contains('AccessDenied')
            ? 'Kameraga ruxsat berilmagan. Telefon sozlamalaridan ruxsat bering.'
            : 'Kamera ochilmadi.',
      );
    } catch (_) {
      if (mounted) setState(() => problem = 'Kamera ochilmadi.');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.paused && cam != null) {
      final old = cam;
      setState(() {
        cam = null;
        ready = false;
      });
      old?.dispose();
    } else if (s == AppLifecycleState.resumed && cam == null) {
      open();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    clock?.cancel();
    cam?.dispose();
    super.dispose();
  }

  Future<void> take() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      if (!ready) {
        if (!demo) return;
        setState(() => shot = sampleArt);
        return;
      }
      final path = await Store.keepPhoto((await cam!.takePicture()).path);
      final bytes = await File(path).readAsBytes();
      final q = await compute(measureQuality, bytes);
      int? m;
      if (base != null && !base!.startsWith('art:')) m = (await compareShots(await Store.refBytes(base!), bytes)).score;
      if (!mounted) return;
      setState(() {
        shot = path;
        quality = q;
        match = m;
      });
    } catch (e) {
      debugPrint('Rasm olinmadi: $e');
      if (mounted) say(context, 'Rasm olinmadi, yana bir marta bosing');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void retake() => setState(() {
    shot = null;
    quality = null;
    match = null;
  });

  void accept() {
    result[angle] = shot!;
    if (index == widget.angles.length - 1) {
      Navigator.pop(context, result);
    } else {
      setState(() => index++);
      retake();
    }
  }

  Future<void> toggleFlash() async {
    if (!ready) return;
    try {
      await cam!.setFlashMode(flash ? FlashMode.off : FlashMode.torch);
      setState(() => flash = !flash);
    } catch (_) {
      if (mounted) say(context, 'Bu telefonda chaqnoq ishlamadi');
    }
  }

  Widget chip(String text, bool ok) =>
      Pill(text, ok ? _bg : C.amber, ok ? _mint : const Color(0xFF3D2A00), icon: ok ? 'check' : 'warn');

  List<Widget> chips() {
    final q = quality;
    if (shot == null) {
      return [if (!ready && problem == null) const Pill('Kamera ochilmoqda', _bg, _soft)];
    }
    if (q == null) return [const Pill('Namuna rasm', C.amber, Color(0xFF3D2A00))];
    return [
      if (match != null) chip(match! >= 60 ? 'Burchak mos' : 'Burchak mos emas', match! >= 60),
      chip(q.dark ? 'Qorong‘i: chiroqni yoqing' : 'Yorug‘lik yaxshi', !q.dark),
      chip(q.blurry ? 'Xira: qo‘lni qimirlatmang' : 'Rasm aniq', !q.blurry),
    ];
  }

  Widget view() {
    if (shot != null) return Pic(shot!, h: double.infinity);
    if (!ready) return Art(ghost ? 'cam_room' : sampleArt.substring(4), fit: BoxFit.cover);
    final size = cam!.value.previewSize!;
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(width: size.height, height: size.width, child: CameraPreview(cam!)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final b = base, live = shot == null;
    return DarkBar(
      child: Scaffold(
        backgroundColor: _bg,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Row(
                  children: [
                    Round('close', 'Yopish', () => Navigator.pop(context), bg: _btn, fg: Colors.white),
                    Expanded(
                      child: Column(
                        children: [
                          T(angle, 16, 800, Colors.white),
                          T('${index + 1} / ${widget.angles.length} burchak · ${widget.why}', 12, 600, _soft, center: true),
                        ],
                      ),
                    ),
                    Round('flash', 'Chaqnoq', toggleFlash, bg: flash ? C.amber : _btn, fg: flash ? C.navy : Colors.white),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    for (var i = 0; i < widget.angles.length; i++)
                      Expanded(
                        child: Container(
                          height: 4,
                          margin: EdgeInsets.only(left: i == 0 ? 0 : 6),
                          decoration: BoxDecoration(
                            color: i < index ? C.teal : (i == index ? Colors.white : const Color(0xFF35505E)),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              gap12,
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    view(),
                    if (live && ready && ghost && b != null)
                      b.startsWith('art:') ? const Art('contour') : Opacity(opacity: .38, child: Pic(b, h: double.infinity)),
                    if (live && ready) const Art('cam_frame', fit: BoxFit.fill),
                    Positioned(
                      left: 16,
                      right: 16,
                      top: 24,
                      child: Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 6, children: chips()),
                    ),
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: 16,
                      child: Center(
                        child: Pill(
                          !live
                              ? 'Rasm yoqdimi?'
                              : b == null
                              ? 'Xonani to‘liq oling: keyin ham shu joydan olasiz'
                              : (b.startsWith('art:')
                                    ? 'Sariq konturni xonadagi narsalar ustiga moslang'
                                    : 'Xira asl rasmni xona ustiga moslang'),
                          _bg,
                          const Color(0xFFE6F1F4),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              gap12,
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Ic('clock', 14, _soft),
                    const SizedBox(width: 6),
                    Flexible(
                      child: T(
                        '${shortDay(DateTime.now())}, ${hm(DateTime.now())}${widget.place == null ? '' : ' · ${widget.place!.address.split(', ').last}'}',
                        12,
                        700,
                        _soft,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: T(
                  problem == null
                      ? 'Galereya yopiq: faqat jonli kamera'
                      : '$problem${demo ? ' Demo uchun namuna rasm ishlatiladi.' : ''}',
                  12,
                  600,
                  problem == null ? const Color(0xFF8FA9B5) : C.amber,
                  center: true,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 14, 24, 18),
                child: live
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          SizedBox(
                            width: 72,
                            child: b == null
                                ? null
                                : Column(
                                    children: [
                                      Container(
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(14),
                                          border: Border.all(color: C.amber, width: 2),
                                        ),
                                        child: Pic(b, w: 54, h: 54, r: 12),
                                      ),
                                      const SizedBox(height: 6),
                                      const T('Asl rasm', 12, 700, _soft),
                                    ],
                                  ),
                          ),
                          Semantics(
                            button: true,
                            label: 'Rasmga olish',
                            child: GestureDetector(
                              key: const Key('shutter'),
                              onTap: take,
                              child: Container(
                                width: 80,
                                height: 80,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 5),
                                ),
                                child: Center(
                                  child: busy
                                      ? const CircularProgressIndicator(color: C.teal)
                                      : Container(
                                          width: 60,
                                          height: 60,
                                          decoration: const BoxDecoration(color: C.teal, shape: BoxShape.circle),
                                        ),
                                ),
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 72,
                            child: b == null
                                ? null
                                : Column(
                                    children: [
                                      Round(
                                        'contour',
                                        'Kontur',
                                        () => setState(() => ghost = !ghost),
                                        bg: _btn,
                                        fg: ghost ? C.amber : _soft,
                                        size: 56,
                                      ),
                                      const SizedBox(height: 6),
                                      T('Kontur', 12, 700, ghost ? C.amber : _soft),
                                    ],
                                  ),
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          Expanded(
                            child: Btn('Qayta olish', retake, bg: _bg, border: Colors.white54),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Btn(index == widget.angles.length - 1 ? 'Tayyor' : 'Keyingi', accept, bg: C.teal, fg: C.navy),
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
