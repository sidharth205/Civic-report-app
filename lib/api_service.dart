import 'dart:io';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:flutter/material.dart';

// IMPORTANT: Replace this with your actual ngrok URL (without /api at the end)
// Get this URL from running: ngrok http 5000
const String kBackendUrl = "https://1a6fef2d87dc.ngrok-free.app";
class ApiService {
  final String? _jwtToken;

  ApiService([this._jwtToken]);

  /// Sends a report to the backend server
  Future<void> sendReport({
    required String category,
    required String title,
    required String description,
    required double latitude,
    required double longitude,
  }) async {
    try {
      final url = Uri.parse('$kBackendUrl/api/issues');
      
      debugPrint('Sending report to: $url');
      debugPrint('Report data: ${json.encode({
        'category': category,
        'title': title,
        'description': description,
        'latitude': latitude,
        'longitude': longitude,
      })}');

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': 'true',
          // If you re-enable authentication, add the token here
          // 'Authorization': 'Bearer $_jwtToken',
        },
        body: json.encode({
          'category': category,
          'title': title,
          'description': description,
          'latitude': latitude,
          'longitude': longitude,
        }),
      );

      debugPrint('Response status: ${response.statusCode}');
      debugPrint('Response body: ${response.body}');

      if (response.statusCode == 201) {
        debugPrint('Report sent successfully!');
        final responseData = json.decode(response.body);
        debugPrint('Server response: $responseData');
      } else {
        debugPrint('Failed to send report. Status code: ${response.statusCode}');
        throw Exception('API call failed with status: ${response.statusCode}\nResponse: ${response.body}');
      }
    } catch (e) {
      debugPrint('Error sending report: $e');
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getAllIssues() async {
  try {
    final url = Uri.parse('$kBackendUrl/api/issues');
    print('Getting issues from: $url');
    
    final response = await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'ngrok-skip-browser-warning': 'true',
      },
    );
    
    print('Response status: ${response.statusCode}');
    print('Response body: ${response.body}');
    
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final List<dynamic> issues = data['issues'];
      return issues.cast<Map<String, dynamic>>();
    } else {
      throw Exception('Failed to get issues: ${response.statusCode} - ${response.body}');
    }
  } catch (e) {
    print('Error getting issues: $e');
    rethrow;
  }
}

  /// Tests the connection to the backend server
  Future<bool> testConnection() async {
    try {
      final url = Uri.parse('$kBackendUrl/api/health');
      
      debugPrint('Testing connection to: $url');

      final response = await http.get(
        url,
        headers: {
          'ngrok-skip-browser-warning': 'true',
        },
      ).timeout(const Duration(seconds: 10));

      debugPrint('Health check response: ${response.statusCode}');
      debugPrint('Health check body: ${response.body}');

      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Connection test failed: $e');
      return false;
    }
  }
}
