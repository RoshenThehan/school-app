import 'dart:convert';

import 'package:appwrite/appwrite.dart';

class AppwriteService {
  static final Client client = Client()
      .setEndpoint('https://sgp.cloud.appwrite.io/v1')
      .setProject('6ae330cd0027f72cfbda');

  static final Functions functions = Functions(client);\n  static final Account account = Account(client);\n\n  static const String adminEmail = 'roshenartgalleries@gmail.com';\n\n  static Future<void> createAdminAccount({\n    required String email,\n    required String password,\n  }) async {\n    if (email.toLowerCase() != adminEmail) {\n      throw Exception('This email is not authorized for school administration.');\n    }\n    await account.create(\n      userId: ID.unique(),\n      email: email,\n      password: password,\n      name: 'School Administrator',\n    );\n    await account.createEmailPasswordSession(email: email, password: password);\n  }\n\n  static Future<void> loginAdmin({\n    required String email,\n    required String password,\n  }) async {\n    if (email.toLowerCase() != adminEmail) {\n      throw Exception('This email is not authorized for school administration.');\n    }\n    await account.createEmailPasswordSession(email: email, password: password);\n    final user = await account.get();\n    if (user.email.toLowerCase() != adminEmail) {\n      await account.deleteSession(sessionId: 'current');\n      throw Exception('Administrator access denied.');\n    }\n  }\n\n  static Future<void> logout() async {\n    await account.deleteSession(sessionId: 'current');\n  }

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
