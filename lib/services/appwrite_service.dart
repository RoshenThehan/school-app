import 'dart:convert';

import 'package:appwrite/appwrite.dart';

class AppwriteService {
  static final Client client = Client()
      .setEndpoint('https://sgp.cloud.appwrite.io/v1')
      .setProject('6ae330cd0027f72cfbda');

  static final Functions functions = Functions(client);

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
