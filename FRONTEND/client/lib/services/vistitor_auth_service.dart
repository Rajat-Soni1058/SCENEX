import 'dart:convert';

import 'package:client/services/common_auth_service.dart';
import 'package:client/services/api_client.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthService {
  static const storage = FlutterSecureStorage();

  //LOGIN
  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final data = await ApiClient.post(
      '/permanent_visitor/signin',
      body: {'email': email, 'password': password},
    );
    final token = data['token'];
    final visitor = data['visitor'];
    if (token is! String || token.isEmpty || visitor is! Map) {
      throw const ApiException('The server returned incomplete login data.');
    }

    await storage.write(key: 'token', value: token);
    await storage.write(
      key: 'visitorName',
      value: visitor['name']?.toString() ?? 'Visitor',
    );
    await saveProfile(Map<String, dynamic>.from(visitor));
    await CommonAuthService.setVisitorSession();

    return data;
  }

  //SIGNUP
  static Future<Map<String, dynamic>> signup({
    required String name,
    required String email,
    required String password,
    required String identityNumber,
    required int age,
    required String gender,
    required String phoneNumber,
    required String purpose,
    required String address,
  }) async {
    final data = await ApiClient.post(
      '/permanent_visitor/signup',
      body: {
        'name': name,
        'email': email,
        'password': password,
        'identityNumber': identityNumber,
        'age': age,
        'gender': gender,
        'phoneNumber': phoneNumber,
        'purpose': purpose,
        'address': address,
      },
    );
    final token = data['token'];
    final visitor = data['visitor'];
    if (token is! String || token.isEmpty || visitor is! Map) {
      throw const ApiException('The server returned incomplete signup data.');
    }

    await storage.write(key: 'token', value: token);
    await storage.write(
      key: 'visitorName',
      value: visitor['name']?.toString() ?? 'Visitor',
    );
    await saveProfile(Map<String, dynamic>.from(visitor));
    await CommonAuthService.setVisitorSession();
    return data;
  }

  //SAVE PROFILE in local storage
  static Future<void> saveProfile(Map<String, dynamic> visitor) async {
    await storage.write(key: 'visitorProfile', value: jsonEncode(visitor));
    final name = visitor['name'];
    if (name != null && name.toString().trim().isNotEmpty) {
      await storage.write(key: 'visitorName', value: name.toString());
    }
  }

  //FETCH THE PROFILE from local storage
  static Future<Map<String, dynamic>?> getProfile() async {
    final data = await storage.read(key: 'visitorProfile');
    if (data == null) return null;
    try {
      return Map<String, dynamic>.from(
        (jsonDecode(data) as Map).cast<String, dynamic>(),
      );
    } on FormatException {
      throw const ApiException('Saved visitor profile is invalid.');
    } on TypeError {
      throw const ApiException('Saved visitor profile is invalid.');
    }
  }

  static Future<String?> getToken() async {
    return await storage.read(key: 'token');
  }

  //CLEAR THE DATA from local storage
  static Future<void> clearAll() async {
    await CommonAuthService.logout();
  }

  //UPDATE PROFILE
  static Future<Map<String, dynamic>> updateInfo({
    required String address,
    required String name,
    required String email,
    required String phoneNumber,
    required int age,
    required String gender,
    required String purpose,
  }) async {
    final token = await storage.read(key: 'token');

    if (token == null || token.isEmpty) {
      throw const ApiException('Please login again.');
    }

    final data = await ApiClient.put(
      '/permanent_visitor/updateinfo',
      token: token,
      body: {
        'name': name,
        'email': email,
        'address': address,
        'phoneNumber': phoneNumber,
        'age': age,
        'gender': gender,
        'purpose': purpose,
      },
    );

    final visitor = data['visitor'];

    if (visitor is Map) {
      final updatedVisitor = Map<String, dynamic>.from(visitor);
      await saveProfile(updatedVisitor);
      return updatedVisitor;
    }
    throw const ApiException('Updated profile data was not returned.');
  }

  //DELETE ACCOUNT
  static Future<void> deleteAccount({required String password}) async {
    final token = await storage.read(key: 'token');

    if (token == null || token.isEmpty) {
      throw const ApiException('Please login again.');
    }

    await ApiClient.delete(
      '/permanent_visitor/delete',
      token: token,
      body: {'password': password},
    );

    await storage.delete(key: 'token');
    await storage.delete(key: 'visitorProfile');
    await storage.delete(key: 'visitorName');
  }

  //RESET PASSWORD

  static Future<void> resetPassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    final token = await storage.read(key: 'token');

    if (token == null || token.isEmpty) {
      throw const ApiException('Please login again.');
    }

    await ApiClient.put(
      '/permanent_visitor/updateinfo',
      token: token,
      body: {'oldPassword': oldPassword, 'newPassword': newPassword},
    );
  }
}
