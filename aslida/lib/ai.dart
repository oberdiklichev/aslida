// Telefonning o‘zidagi oddiy solishtirish: kamera yordamchisi va demo uchun.
// Haqiqiy AI bahosi serverda (server/aslida/index.php, ai_judge).
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

class ShotReport {
  const ShotReport(this.score, this.issues, {this.sample = false});
  final int score;
  final List<String> issues;

  /// Chizma namuna bilan ishlangan, haqiqiy o‘lchov emas.
  final bool sample;
}

class Quality {
  const Quality(this.light, this.sharp);
  final double light, sharp;
  bool get dark => light < 45;
  bool get blurry => sharp < 18;
  bool get ok => !dark && !blurry;
}

List<double> _gray(img.Image i) => [for (final p in i) 0.299 * p.r + 0.587 * p.g + 0.114 * p.b];

Quality _quality(img.Image src) {
  final s = img.copyResize(src, width: 320);
  final g = _gray(s), w = s.width;
  var sum = 0.0, sum2 = 0.0, n = 0;
  for (var y = 1; y < s.height - 1; y++) {
    for (var x = 1; x < w - 1; x++) {
      final i = y * w + x;
      final l = 4 * g[i] - g[i - 1] - g[i + 1] - g[i - w] - g[i + w];
      sum += l;
      sum2 += l * l;
      n++;
    }
  }
  final m = sum / n;
  return Quality(g.reduce((a, b) => a + b) / g.length, sum2 / n - m * m);
}

img.Image _read(Uint8List b) {
  final i = img.decodeImage(b);
  if (i == null) throw const FormatException('Rasm ochilmadi');
  return img.bakeOrientation(i).convert(numChannels: 3);
}

Quality measureQuality(Uint8List bytes) => _quality(_read(bytes));

ShotReport compareBytes((Uint8List, Uint8List) pair) {
  final a = _read(pair.$1), b = _read(pair.$2);
  List<double> small(img.Image i) => _gray(img.copyResize(i, width: 32, height: 24, interpolation: img.Interpolation.average));
  final x = small(a), y = small(b);
  final mx = x.reduce((p, q) => p + q) / x.length, my = y.reduce((p, q) => p + q) / y.length;
  var xy = 0.0, xx = 0.0, yy = 0.0;
  for (var i = 0; i < x.length; i++) {
    xy += (x[i] - mx) * (y[i] - my);
    xx += pow(x[i] - mx, 2);
    yy += pow(y[i] - my, 2);
  }
  final layout = xx * yy == 0 ? 0.0 : max(0.0, xy / sqrt(xx * yy));

  List<double> hist(img.Image i) {
    final h = List.filled(64, 0.0);
    final s = img.copyResize(i, width: 64, height: 48, interpolation: img.Interpolation.average);
    for (final p in s) {
      h[(p.r ~/ 64) * 16 + (p.g ~/ 64) * 4 + p.b ~/ 64] += 1 / (64 * 48);
    }
    return h;
  }

  final ha = hist(a), hb = hist(b);
  var color = 0.0;
  for (var i = 0; i < 64; i++) {
    color += min(ha[i], hb[i]);
  }
  final qa = _quality(a), qb = _quality(b);
  final sharp = (qb.sharp / max(qa.sharp, 1)).clamp(0.0, 1.0);
  final score = (100 * (0.5 * layout + 0.35 * color + 0.15 * sharp)).round().clamp(0, 100);
  return ShotReport(score, [
    if (layout < 0.6) 'burchak yoki jihozlar joyi asl rasmdan farq qiladi',
    if (color < 0.55) 'ranglar asl rasmga mos emas',
    if (qb.dark) 'rasm qorong‘i',
    if (qb.blurry || sharp < 0.3) 'rasm xira',
  ]);
}

Future<ShotReport> compareShots(Uint8List base, Uint8List now) => compute(compareBytes, (base, now));
