import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/event_item.dart';

/// Servicio que habla con el motor Python en local (FastAPI)
class EngineApi {
  /// Base URL del motor local
  static const String _baseUrl = 'http://127.0.0.1:8000';

  /// Comprueba que el motor está vivo
  static Future<void> ping() async {
    final uri = Uri.parse('$_baseUrl/ping');
    final res = await http.get(uri);
    if (res.statusCode != 200) {
      throw Exception('Ping falló: HTTP ${res.statusCode} - ${res.body}');
    }
  }

  /// Pide análisis al motor y devuelve lista de eventos
  static Future<List<EventItem>> analyze({String source = 'demo'}) async {
    final uri = Uri.parse('$_baseUrl/analyze');

    final res = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'source': source}),
    );

    if (res.statusCode != 200) {
      throw Exception('Analyze falló: HTTP ${res.statusCode} - ${res.body}');
    }

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final rawEvents = (data['events'] as List<dynamic>).cast<Map<String, dynamic>>();

    return rawEvents.map((e) {
      final tSec = e['t_sec'] as int;
      return EventItem(
        time: Duration(seconds: tSec),
        title: e['title'] as String,
        detail: e['detail'] as String,
        confidence: (e['confidence'] as num).toDouble(),
      );
    }).toList();
  }
}
