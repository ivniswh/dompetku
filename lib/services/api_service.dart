import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

/// Klien untuk Google Apps Script Web App.
class ApiService {
  final String baseUrl;
  final String token;
  static const _timeout = Duration(seconds: 30);

  ApiService(this.baseUrl, this.token);

  Uri _uri(Map<String, String> q) {
    final u = Uri.parse(baseUrl);
    return u.replace(queryParameters: {
      ...u.queryParameters,
      ...q,
      if (token.isNotEmpty) 'token': token,
    });
  }

  Future<Map<String, dynamic>> ping() => _get({'action': 'ping'});

  Future<Map<String, dynamic>> getDashboard(String month) =>
      _get({'action': 'dashboard', 'month': month});

  Future<Map<String, dynamic>> _get(Map<String, String> q) async {
    final res = await http.get(_uri(q)).timeout(_timeout);
    return _decode(res);
  }

  /// POST ke Apps Script: server membalas 302 -> kita ikuti manual dengan GET.
  Future<Map<String, dynamic>> post(Map<String, dynamic> body) async {
    final client = http.Client();
    try {
      final payload = {...body, if (token.isNotEmpty) 'token': token};
      final req = http.Request('POST', Uri.parse(baseUrl))
        ..followRedirects = false
        ..headers['Content-Type'] = 'text/plain;charset=utf-8'
        ..body = jsonEncode(payload);
      final streamed = await client.send(req).timeout(_timeout);
      var res = await http.Response.fromStream(streamed);
      if ({301, 302, 303, 307, 308}.contains(res.statusCode)) {
        final loc = res.headers['location'];
        if (loc == null) throw ApiException('Redirect tanpa lokasi dari server.');
        res = await client.get(Uri.parse(loc)).timeout(_timeout);
      }
      return _decode(res);
    } finally {
      client.close();
    }
  }

  Map<String, dynamic> _decode(http.Response res) {
    if (res.statusCode != 200) {
      throw ApiException('Server membalas status ${res.statusCode}.');
    }
    dynamic j;
    try {
      j = jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {
      throw ApiException(
          'Balasan bukan JSON. Pastikan URL Web App benar & akses diset "Anyone".');
    }
    if (j is! Map) throw ApiException('Format balasan tidak dikenal.');
    final m = Map<String, dynamic>.from(j);
    if (m['ok'] != true) {
      throw ApiException('${m['error'] ?? 'Terjadi kesalahan di server.'}');
    }
    return m;
  }
}
