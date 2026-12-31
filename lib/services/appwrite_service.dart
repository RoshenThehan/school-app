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
    // Clear a session left active from an earlier login attempt.
    try {
      await account.deleteSession(sessionId: 'current');
    } catch (_) {}

    await account.createEmailPasswordSession(
      email: email.trim().toLowerCase(),
      password: password,
    );

    try {
      final result = await adminRequest(action: 'verify');
      if (result['authorized'] != true || result['role'] != 'admin') {
        throw Exception(result['message']?.toString() ?? 'Administrator access denied.');
      }
    } catch (_) {
      try {
        await account.deleteSession(sessionId: 'current');
      } catch (_) {}
      rethrow;
    }
  }

  static Future<void> loginTeacher({
    required String email,
    required String password,
  }) async {
    try {
      await account.deleteSession(sessionId: 'current');
    } catch (_) {}
    await account.createEmailPasswordSession(
      email: email.trim().toLowerCase(),
      password: password,
    );
    try {
      final result = await teacherRequest(action: 'verify');
      if (result['authorized'] != true || result['role'] != 'teacher') {
        throw Exception(result['message']?.toString() ?? 'Teacher access denied.');
      }
    } catch (_) {
      try { await account.deleteSession(sessionId: 'current'); } catch (_) {}
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> teacherRequest({
    required String action,
    Map<String, dynamic>? data,
    String? rowId,
    bool? isActive,
  }) => _request(action: action, data: data, rowId: rowId, isActive: isActive);

  static Future<Map<String, dynamic>> adminRequest({
    required String action,
    Map<String, dynamic>? data,
    String? rowId,
    String? email,
    bool? isActive,
  }) => _request(action: action, data: data, rowId: rowId, email: email, isActive: isActive);

  static Future<Map<String, dynamic>> _request({
    required String action,
    Map<String, dynamic>? data,
    String? rowId,
    String? email,
    bool? isActive,
  }) async {
    final body = <String, dynamic>{'action': action};
    if (data != null) body['data'] = data;
    if (rowId != null) body['rowId'] = rowId;
    if (email != null) body['email'] = email;
    if (isActive != null) body['isActive'] = isActive;

    final execution = await functions.createExecution(
      functionId: 'admin-role-check',
      body: jsonEncode(body),
      xasync: false,
    );
    if (execution.status.name != 'completed') {
      throw Exception(
        'Admin function status: ${execution.status.name}. Response: ${execution.responseBody}',
      );
    }

    final decoded = jsonDecode(execution.responseBody);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('The server returned an unexpected response.');
    }
    if (decoded['success'] != true) {
      throw Exception(decoded['message']?.toString() ?? 'The request was rejected.');
    }
    return decoded;
  }

  static Future<void> logout() async {
    await account.deleteSession(sessionId: 'current');
  }


  static Future<void> loginParent({
    required String email,
    required String password,
  }) async {
    try {
      await account.deleteSession(sessionId: 'current');
    } catch (_) {}
    await account.createEmailPasswordSession(
      email: email.trim().toLowerCase(),
      password: password,
    );
    try {
      final result = await parentRequest(action: 'parent.verify');
      if (result['authorized'] != true || result['role'] != 'parent') {
        throw Exception('This account has no active linked parent access.');
      }
    } catch (_) {
      try { await account.deleteSession(sessionId: 'current'); } catch (_) {}
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> parentRequest({
    required String action,
    String? studentId,
  }) async {
    final body = <String, dynamic>{'action': action};
    if (studentId != null) body['studentId'] = studentId;
    final execution = await functions.createExecution(
      functionId: 'admin-role-check',
      body: jsonEncode(body),
      xasync: false,
    );
    if (execution.status.name != 'completed') {
      throw Exception('Parent service status: ${execution.status.name}.');
    }
    final decoded = jsonDecode(execution.responseBody);
    if (decoded is! Map<String, dynamic> || decoded['success'] != true) {
      throw Exception(decoded is Map ? decoded['message']?.toString() ?? 'Parent request failed.' : 'Unexpected server response.');
    }
    return decoded;
  }

  static Future<Map<String, dynamic>> novaChat({
    required String message,
    required List<Map<String, String>> history,
  }) async {
    final execution = await functions.createExecution(
      functionId: 'admin-role-check',
      body: jsonEncode({
        'action': 'nova.chat',
        'message': message,
        'history': history,
      }),
      xasync: false,
    );

    if (execution.status.name != 'completed') {
      throw Exception('NOVA service status: ${execution.status.name}.');
    }

    final decoded = jsonDecode(execution.responseBody);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('NOVA returned an unexpected response.');
    }
    if (decoded['success'] != true || decoded['answer'] is! String) {
      throw Exception(
        decoded['message']?.toString() ?? 'NOVA is temporarily unavailable.',
      );
    }
    return decoded;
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
