import 'dart:convert';

import 'package:appwrite/appwrite.dart';

class AppwriteService {
  static final Client client = Client()
      .setEndpoint('https://sgp.cloud.appwrite.io/v1')
      .setProject('6ae330cd0027f72cfbda');

  static final Functions functions = Functions(client);
  static final Account account = Account(client);

  static const String adminEmail = 'roshenartgalleries@gmail.com';

  static Future<void> createAdminAccount({
    required String email,
    required String password,
  }) async {
    if (email.toLowerCase() != adminEmail) {
      throw Exception('This email is not authorized for school administration.');
    }
    await account.create(
      userId: ID.unique(),
      email: email,
      password: password,
      name: 'School Administrator',
    );
    await account.createEmailPasswordSession(email: email, password: password);
  }

  static Future<void> loginAdmin({
    required String email,
    required String password,
  }) async {
    if (email.toLowerCase() != adminEmail) {
      throw Exception('This email is not authorized for school administration.');
    }
    await account.createEmailPasswordSession(email: email, password: password);
    final user = await account.get();
    if (user.email.toLowerCase() != adminEmail) {
      await account.deleteSession(sessionId: 'current');
      throw Exception('Administrator access denied.');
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
