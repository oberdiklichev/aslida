// ASLIDA dizayn tizimi: ranglar, matn va takrorlanuvchi bo‘laklar.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

abstract final class C {
  static const navy = Color(0xFF123B50);
  static const teal = Color(0xFF16B8A6);
  static const tealDark = Color(0xFF0B6E64);
  static const tealInk = Color(0xFF0B4F48);
  static const tealSoft = Color(0xFFDFF5F1);
  static const amber = Color(0xFFFFB547);
  static const amberDark = Color(0xFF7A4A00);
  static const amberInk = Color(0xFF5C3A00);
  static const amberSoft = Color(0xFFFFF1DA);
  static const ink = Color(0xFF263746);
  static const soft = Color(0xFF4E6170);
  static const mute = Color(0xFF5B6B78);
  static const bg = Color(0xFFF5F8FA);
  static const line = Color(0xFFE2EAEE);
  static const line2 = Color(0xFFC9D6DE);
  static const chip = Color(0xFFEEF3F6);
  static const seg = Color(0xFFE6EEF2);
  static const purple = Color(0xFF5B3591);
  static const purpleSoft = Color(0xFFEEE8F7);
  static const blue = Color(0xFF24508A);
  static const blueSoft = Color(0xFFE3ECF7);
  static const red = Color(0xFFA3341A);
  static const redLine = Color(0xFFD9765C);
  static const redSoft = Color(0xFFFBE4DE);
  static const grey = Color(0xFF3F4D59);
  static const greySoft = Color(0xFFE8ECEF);
  static const onNavy = Color(0xFFCFE3EA);
}

TextStyle ts(double size, int w, Color c, {double? h, double? ls}) => TextStyle(
  fontFamily: 'Manrope',
  fontSize: size,
  fontWeight: FontWeight.values[w ~/ 100 - 1],
  color: c,
  height: h == null ? null : h / size,
  letterSpacing: ls,
);

class T extends StatelessWidget {
  const T(this.text, this.size, this.w, this.color, {super.key, this.h, this.ls, this.center = false, this.max});
  final String text;
  final double size;
  final int w;
  final Color color;
  final double? h, ls;
  final bool center;
  final int? max;
  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: center ? TextAlign.center : null,
    maxLines: max,
    overflow: max == null ? null : TextOverflow.ellipsis,
    style: ts(size, w, color, h: h, ls: ls),
  );
}

class Ic extends StatelessWidget {
  const Ic(this.name, this.size, this.color, {super.key});
  final String name;
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/svg/ic_$name.svg',
    width: size,
    height: size,
    colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
  );
}

class Art extends StatelessWidget {
  const Art(this.name, {super.key, this.w, this.h, this.fit = BoxFit.cover});
  final String name;
  final double? w, h;
  final BoxFit fit;
  @override
  Widget build(BuildContext context) => SvgPicture.asset('assets/svg/$name.svg', width: w, height: h, fit: fit);
}

/// Rasm: 'art:yard' bo‘lsa chizma, aks holda telefondagi fayl.
/// Yozuvli logo. To‘q fonda harflari oq.
class Logo extends StatelessWidget {
  const Logo({super.key, this.h = 28, this.white = false});
  final double h;
  final bool white;
  @override
  Widget build(BuildContext context) => Image.asset(
    white ? 'assets/img/logo_white.png' : 'assets/img/logo.png',
    height: h,
    filterQuality: FilterQuality.medium,
    semanticLabel: 'aslida',
  );
}

class Pic extends StatelessWidget {
  const Pic(this.ref, {super.key, this.w = double.infinity, this.h = 88, this.r = 0});
  final String ref;
  final double w, h, r;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(r),
    child: SizedBox(
      width: w,
      height: h,
      child: ref.startsWith('art:')
          ? Art(ref.substring(4), w: w, h: h)
          : ref.startsWith('http')
          ? Image.network(
              ref,
              fit: BoxFit.cover,
              cacheWidth: 900,
              frameBuilder: (_, child, n, sync) => sync || n != null ? child : const ColoredBox(color: C.line),
              errorBuilder: (_, _, _) => const ColoredBox(color: C.line2),
            )
          : Image.file(
              File(ref),
              fit: BoxFit.cover,
              cacheWidth: 900,
              errorBuilder: (_, _, _) => const ColoredBox(color: C.line2),
            ),
    ),
  );
}

class Pill extends StatelessWidget {
  const Pill(this.text, this.bg, this.fg, {super.key, this.icon, this.size = 12});
  final String text;
  final Color bg, fg;
  final String? icon;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[Ic(icon!, size + 2, fg), const SizedBox(width: 5)],
        Flexible(child: T(text, size, 800, fg, h: size + 4)),
      ],
    ),
  );
}

class Box extends StatelessWidget {
  const Box({
    super.key,
    required this.child,
    this.pad = 14,
    this.r = 16,
    this.color = Colors.white,
    this.border = C.line,
    this.bw = 1,
    this.onTap,
  });
  final Widget child;
  final double pad, r, bw;
  final Color color;
  final Color? border;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: color,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(r),
      side: border == null ? BorderSide.none : BorderSide(color: border!, width: bw),
    ),
    child: InkWell(
      onTap: onTap,
      child: SizedBox(
        width: double.infinity,
        child: Padding(padding: EdgeInsets.all(pad), child: child),
      ),
    ),
  );
}

/// Asosiy tugma (56 px).
class Btn extends StatelessWidget {
  const Btn(
    this.text,
    this.onTap, {
    super.key,
    this.bg = C.navy,
    this.fg = Colors.white,
    this.border,
    this.h = 56,
    this.size = 16,
    this.icon,
    this.busy = false,
  });
  final String text;
  final VoidCallback? onTap;
  final Color bg, fg;
  final Color? border;
  final double h, size;
  final String? icon;
  final bool busy;
  @override
  Widget build(BuildContext context) {
    final off = onTap == null;
    final c = off ? C.grey : fg;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(h > 50 ? 16 : 13),
      side: border == null || off ? BorderSide.none : BorderSide(color: border!, width: 2),
    );
    return Semantics(
      button: true,
      child: Material(
        color: off ? C.line2 : bg,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: busy ? null : onTap,
          child: Container(
            constraints: BoxConstraints(minHeight: h),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: busy
                  ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 3, color: c))
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[Ic(icon!, 20, c), const SizedBox(width: 8)],
                        Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: T(text, size, 800, c, max: 1))),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class Link extends StatelessWidget {
  const Link(this.text, this.onTap, {super.key, this.color = C.tealDark, this.size = 14, this.icon});
  final String text;
  final VoidCallback? onTap;
  final Color color;
  final double size;
  final String? icon;
  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(8),
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: T(text, size, 800, color)),
          if (icon != null) ...[const SizedBox(width: 4), Ic(icon!, size + 2, color)],
        ],
      ),
    ),
  );
}

class Round extends StatelessWidget {
  const Round(
    this.icon,
    this.label,
    this.onTap, {
    super.key,
    this.bg = Colors.white,
    this.fg = C.navy,
    this.border,
    this.size = 44,
    this.dot = false,
  });
  final String icon, label;
  final VoidCallback onTap;
  final Color bg, fg;
  final Color? border;
  final double size;
  final bool dot;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: Material(
      color: bg,
      shape: CircleBorder(side: border == null ? BorderSide.none : BorderSide(color: border!)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Ic(icon, 21, fg),
              if (dot)
                Positioned(
                  top: 9,
                  right: 10,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: C.amber,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

class Choice extends StatelessWidget {
  const Choice(this.text, this.on, this.onTap, {super.key, this.soft = false, this.h = 38});
  final String text;
  final bool on, soft;
  final VoidCallback onTap;
  final double h;
  @override
  Widget build(BuildContext context) {
    final bg = !on ? Colors.white : (soft ? C.tealSoft : C.navy);
    final fg = !on ? C.ink : (soft ? C.tealInk : Colors.white);
    final side = !on ? C.line2 : (soft ? C.teal : C.navy);
    final shape = StadiumBorder(side: BorderSide(color: side, width: 1.5));
    return Semantics(
      button: true,
      selected: on,
      child: Material(
        color: bg,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: SizedBox(
            height: h,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              child: Center(widthFactor: 1, child: T(text, 14, 700, fg)),
            ),
          ),
        ),
      ),
    );
  }
}

class Segments extends StatelessWidget {
  const Segments(this.items, this.index, this.onTap, {super.key, this.dark = true});
  final List<String> items;
  final int index;
  final ValueChanged<int> onTap;
  final bool dark;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(color: dark ? C.chip : C.seg, borderRadius: BorderRadius.circular(14)),
    child: Row(
      children: [
        for (var i = 0; i < items.length; i++)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(left: i == 0 ? 0 : 6),
              child: Material(
                color: i != index ? Colors.transparent : (dark ? C.navy : Colors.white),
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => onTap(i),
                  child: SizedBox(
                    height: 42,
                    child: Center(child: T(items[i], 14, 800, i == index ? (dark ? Colors.white : C.navy) : C.soft)),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class Head extends StatelessWidget {
  const Head(this.title, {super.key, this.sub, this.close = false, this.trailing, this.onBack});
  final String title;
  final String? sub, trailing;
  final bool close;
  final VoidCallback? onBack;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Round(
        close ? 'close' : 'back',
        close ? 'Yopish' : 'Orqaga',
        onBack ?? () => Navigator.maybePop(context),
        border: const Color(0xFFDCE5EA),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [T(title, 20, 800, C.navy, h: 26), if (sub != null) T(sub!, 13, 500, C.soft)],
        ),
      ),
      if (trailing != null) T(trailing!, 14, 800, C.soft),
    ],
  );
}

InputDecoration field(String hint, {Widget? prefix, String? suffix, double r = 14}) {
  OutlineInputBorder b(Color c, double w) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(r),
    borderSide: BorderSide(color: c, width: w),
  );
  return InputDecoration(
    hintText: hint,
    hintStyle: ts(15, 500, const Color(0xFF6C7B87)),
    filled: true,
    fillColor: Colors.white,
    prefixIcon: prefix,
    suffixText: suffix,
    suffixStyle: ts(14, 700, C.mute),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
    enabledBorder: b(C.line2, 1),
    focusedBorder: b(C.teal, 2),
    errorBorder: b(C.redLine, 1.5),
    focusedErrorBorder: b(C.redLine, 2),
    errorStyle: ts(13, 600, C.red),
  );
}

class Label extends StatelessWidget {
  const Label(this.text, {super.key, this.top = 16});
  final String text;
  final double top;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: top, bottom: 8),
    child: T(text, 13, 700, C.ink),
  );
}

/// Aylanadigan oyna, pastida qotib turadigan tugma bilan.
class Sheet extends StatelessWidget {
  const Sheet({super.key, required this.children, this.bottom, this.pad = 16, this.nav, this.bg = C.bg});
  final List<Widget> children;
  final Widget? bottom, nav;
  final double pad;
  final Color bg;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: bg,
    bottomNavigationBar: nav,
    body: SafeArea(
      bottom: nav == null,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(pad, 14, pad, 20),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: children,
            ),
          ),
          if (bottom != null) Padding(padding: EdgeInsets.fromLTRB(pad, 8, pad, 16), child: bottom),
        ],
      ),
    ),
  );
}

class NavBar extends StatelessWidget {
  const NavBar(this.items, this.index, this.onTap, {super.key});
  final List<(String, String)> items;
  final int index;
  final ValueChanged<int> onTap;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: C.line)),
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: i == index,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => onTap(i),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 52,
                          height: 30,
                          decoration: BoxDecoration(
                            color: i == index ? C.tealSoft : null,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Center(child: Ic(items[i].$1, 22, i == index ? C.tealDark : C.soft)),
                        ),
                        const SizedBox(height: 4),
                        T(items[i].$2, 12, i == index ? 800 : 700, i == index ? C.tealDark : C.soft, max: 1),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class Empty extends StatelessWidget {
  const Empty(this.icon, this.title, this.text, {super.key, this.action, this.onTap});
  final String icon, title, text;
  final String? action;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 44, horizontal: 16),
    child: Column(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(color: C.tealSoft, borderRadius: BorderRadius.circular(20)),
          child: Center(child: Ic(icon, 30, C.tealDark)),
        ),
        const SizedBox(height: 14),
        T(title, 17, 800, C.navy, center: true),
        const SizedBox(height: 6),
        T(text, 14, 500, C.soft, h: 20, center: true),
        if (action != null) ...[const SizedBox(height: 16), Btn(action!, onTap, h: 46, size: 15)],
      ],
    ),
  );
}

class Note extends StatelessWidget {
  const Note(this.icon, this.text, {super.key, this.bg = C.amberSoft, this.fg = C.amberInk, this.ic = C.amberDark, this.border});
  final String icon, text;
  final Color bg, fg, ic;
  final Color? border;
  @override
  Widget build(BuildContext context) => Box(
    color: bg,
    border: border,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Ic(icon, 22, ic),
        const SizedBox(width: 12),
        Expanded(child: T(text, 13, 500, fg, h: 19)),
      ],
    ),
  );
}

class Meter extends StatelessWidget {
  const Meter(this.value, {super.key, this.color = C.teal});
  final double value;
  final Color color;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(4),
    child: LinearProgressIndicator(value: value.clamp(0, 1), minHeight: 8, color: color, backgroundColor: C.line),
  );
}

/// To‘q fonli oynalarda status bar yozuvi oq bo‘ladi.
class DarkBar extends StatelessWidget {
  const DarkBar({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => AnnotatedRegion(
    value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
    child: child,
  );
}

const gap8 = SizedBox(height: 8, width: 8);
const gap12 = SizedBox(height: 12, width: 12);
const gap16 = SizedBox(height: 16, width: 16);

Future<R?> go<R>(BuildContext c, Widget w) => Navigator.push<R>(c, MaterialPageRoute(builder: (_) => w));
void reset(BuildContext c, Widget w) => Navigator.pushAndRemoveUntil(c, MaterialPageRoute(builder: (_) => w), (_) => false);
final messenger = GlobalKey<ScaffoldMessengerState>();

/// Oynasi yopilib ketgan bo‘lsa ham xato ko‘rinadi.
void alertUser(String text) => messenger.currentState
  ?..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(behavior: SnackBarBehavior.floating, backgroundColor: C.red, content: T(text, 14, 600, Colors.white)));

void say(BuildContext c, String text) => ScaffoldMessenger.of(c)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(behavior: SnackBarBehavior.floating, backgroundColor: C.navy, content: T(text, 14, 600, Colors.white)));

Future<R?> openSheet<R>(BuildContext c, Widget Function(BuildContext) b) => showModalBottomSheet<R>(
  context: c,
  isScrollControlled: true,
  backgroundColor: Colors.white,
  showDragHandle: true,
  builder: (c) => SafeArea(
    child: SingleChildScrollView(padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(c).bottom), child: b(c)),
  ),
);
