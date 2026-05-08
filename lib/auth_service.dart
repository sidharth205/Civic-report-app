import 'package:flutter/foundation.dart';

class AuthService {
  // IMPORTANT: For a real app, you would implement a full login flow here.
  // This is a placeholder to demonstrate the API call with a token.
  // Replace this with a token obtained from your login endpoint.
  String getJwtToken() {
    debugPrint("Using a hardcoded JWT token for demonstration purposes.");
    return "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpZCI6NCwicm9sZSI6ImNpdGl6ZW4iLCJ0eXBlIjoidXNlciIsImlhdCI6MTc1NzY4MTg3NCwiZXhwIjoxNzU4Mjg2Njc0fQ.xyMLnpBk0ptUtEXBpH9mrLw2s4-f3L8Gw98fEwEK874";
  }
}
