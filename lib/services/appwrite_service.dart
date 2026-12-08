import 'dart:convert';

import 'package:appwrite/appwrite.dart';

class AppwriteService {
  static final Client client = Client()
      .setEndpoint('https://sgp.cloud.appwrite.io/v1')
      .setProject('6ae330cd0027f72cfbda');

  static final Functions functions = Functions(client);
  static final Account account = Account(client);

  static Future<void> loginAdmin({
    required String email,
    required String password,
  }) async {
    await account.createEmailPasswordSession(
      email: email.trim().toLowerCase(),
      password: password,
    );

    try {
      final jwt = await account.createJWT();
      final jwtClient = Client()
          .setEndpoint('https://sgp.cloud.appwrite.io/v1')
          .setProject('6ae330cd0027f72cfbda')
          .setJWT(jwt.jwt);

      final execution = await Functions(jwtClient).createExecution(
        functionId: 'admin-role-check',
        body: '{}',
        xasync: false,
      );

      if (execution.status.name != 'completed') {
        throw Exception('Administrator verification did not complete.');
      }

      final result = jsonDecode(execution.responseBody) as Map<String, dynamic>;
      if (result['authorized'] != true) {
        throw Exception(
          result['message']?.toString() ?? 'Administrator access denied.',
        );
      }
    } catch (_) {
      try {
        await account.deleteSession(sessionId: 'current');
      } catch (_) {}
      rethrow;
    }
  }

  static Future<void> logout() async {
    await account.deleteSession(sessionId: 'current');
  }

  static Future<Map<String, dynamic>> checkResults({
    required String admissionNumber,
    required String pin,
  }) async {
    final execution = await functions.createExecution(
      functionId: 'student-result-login',
      body: jsonEncode({'admissionNumber': admissionNumber, 'pin': pin}),
      xasync: false,
    );

    return {
      'status': execution.status.name,
      'response': execution.responseBody,
    };
  }
}
