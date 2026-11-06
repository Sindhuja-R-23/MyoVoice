
import 'dart:convert';
import 'package:http/http.dart' as http;

class MyoVoiceApi {
  static const String baseUrl = 'http://127.0.0.1:8000';

  Future<Map<String, dynamic>> checkHealth() async {
    final response = await http.get(
      Uri.parse('$baseUrl/health'),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }

    throw Exception('Backend connection failed: ${response.statusCode}');
  }

  Future<Map<String, dynamic>> getLatestSignal() async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/v1/signal/latest'),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }

    throw Exception('Could not retrieve sensor data');
  }

  Future<Map<String, dynamic>> getHistory() async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/v1/history'),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }

    throw Exception('Could not retrieve signal history');
  }
}
