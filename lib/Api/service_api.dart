import 'dart:convert';
import 'package:http/http.dart' as http;

class ServiceApi {
  static const String baseUrl = "https://localhost:7246/api/Service";

  // --------------------------
  // Create Service
  // --------------------------
  static Future<Map<String, dynamic>?> createService(Map<String, dynamic> body) async {
    final url = Uri.parse("$baseUrl/CreateServices");

    try {
      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(body),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        print("Create Service Failed: ${response.body}");
        return null;
      }
    } catch (e) {
      print("API ERROR: $e");
      return null;
    }
  }
}
