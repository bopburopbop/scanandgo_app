import 'package:googleapis_auth/googleapis_auth.dart' as auth;
import 'package:http/http.dart' as http;

class AuthService {
  static http.Client createClient(String accessToken) {
    return auth.authenticatedClient(
      http.Client(),
      auth.AccessCredentials(
        auth.AccessToken('Bearer', accessToken, DateTime.now().toUtc().add(Duration(hours: 1))), // Convert to UTC
        null,
        [],
      ),
    );
  }
}