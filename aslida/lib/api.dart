// Server bilan aloqa: https://berdiklichev.uz/aslida/api/
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

const apiUrl = String.fromEnvironment('API', defaultValue: 'https://berdiklichev.uz/aslida/api/');

/// [message] foydalanuvchiga ko‘rsatiladi.
class ApiError implements Exception {
  ApiError(this.message, [this.code = 0]);
  final String message;
  final int code;
  @override
  String toString() => message;
}

class Api {
  static String? token;
  static Map<String, String> get _auth => {if (token != null) 'Authorization': 'Bearer $token'};

  static Future<Map<String, dynamic>> get(String path) =>
      _read(() => http.get(Uri.parse('$apiUrl$path'), headers: _auth).timeout(const Duration(seconds: 20)));

  static Future<Map<String, dynamic>> post(String path, [Map<String, Object?> body = const {}]) => _read(
    () => http
        .post(Uri.parse('$apiUrl$path'), headers: {..._auth, 'Content-Type': 'application/json'}, body: jsonEncode(body))
        .timeout(const Duration(seconds: 75)),
  );

  /// Rasmni yuklaydi va serverdagi nomini qaytaradi.
  static Future<String> upload(String path) async {
    final j = await _read(() async {
      final r = http.MultipartRequest('POST', Uri.parse('${apiUrl}photos'))
        ..headers.addAll(_auth)
        ..files.add(await http.MultipartFile.fromPath('file', path));
      return http.Response.fromStream(await r.send().timeout(const Duration(seconds: 60)));
    });
    return j['photo'] as String;
  }

  static Future<Map<String, dynamic>> _read(Future<http.Response> Function() send) async {
    final http.Response r;
    try {
      r = await send();
    } on TimeoutException {
      throw ApiError('Server javob bermadi. Qayta urinib ko‘ring');
    } on IOException {
      throw ApiError('Internet yo‘q. Ulanishni tekshiring');
    } on http.ClientException {
      throw ApiError('Internet yo‘q. Ulanishni tekshiring');
    }
    Object? j;
    try {
      j = jsonDecode(utf8.decode(r.bodyBytes));
    } on FormatException {
      j = null;
    }
    if (j is! Map<String, dynamic>) {
      throw ApiError('Serverda xato (${r.statusCode}). Birozdan keyin urinib ko‘ring', r.statusCode);
    }
    if (r.statusCode != 200) throw ApiError('${j['error'] ?? 'Serverda xato'}', r.statusCode);
    return j;
  }
}
