import 'dart:convert';

import 'package:client/services/api_client.dart';
import 'package:client/services/common_auth_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class GuardAuthService {
  static const storage = FlutterSecureStorage();
  static const String _pendingOrganizationCodeKey =
      'guardPendingOrganizationCode';
  static const String _pendingOrganizationEmailKey =
      'guardPendingOrganizationEmail';
  static const String _approvedOrganizationCodeKey =
      'guardApprovedOrganizationCode';
  static const String _approvedOrganizationEmailKey =
      'guardApprovedOrganizationEmail';
  static const String _guardSummaryCachePrefix = 'guardHomeSummary:';

  static String _approvedCodeKeyFor(String email) =>
      'guardApprovedOrganizationCode:${email.trim().toLowerCase()}';
  static String _pendingCodesKeyFor(String email) =>
      'guardPendingOrganizationCodes:${email.trim().toLowerCase()}';
  static String _summaryCacheKeyFor(String email) =>
      '$_guardSummaryCachePrefix${email.trim().toLowerCase()}';

  static Future<String> updateOrganizationInfo({
    required String organizationCode,
    required String currentPassword,
  }) async {
    final token = await getToken();
    if (token == null || token.isEmpty) {
      throw const ApiException('Guard session expired. Please login again.');
    }

    final response = await ApiClient.put(
      '/security_guard/updateOrganizationInfo',
      token: token,
      body: {
        'organizationCode': organizationCode.trim().toUpperCase(),
        'currentPassword': currentPassword,
      },
    );

    final guard = response['guard'];
    if (guard is! Map) {
      throw const ApiException(
        'The server did not return the updated guard profile.',
      );
    }
    await saveProfile(Map<String, dynamic>.from(guard));
    await savePendingOrganizationCode(organizationCode);

    final message = response['message'];
    return message is String && message.trim().isNotEmpty
        ? message
        : 'Organization request submitted. Approval may be required.';
  }

  static Future<String> updateProfile({
    required Map<String, dynamic> updates,
  }) async {
    final token = await getToken();
    if (token == null || token.isEmpty) {
      throw const ApiException('Guard session expired. Please login again.');
    }

    final response = await ApiClient.put(
      '/security_guard/updateInfo',
      token: token,
      body: updates,
    );
    final guard = response['guard'];
    if (guard is! Map) {
      throw const ApiException(
        'The server did not return the updated guard profile.',
      );
    }
    await saveProfile(Map<String, dynamic>.from(guard));

    final message = response['message'];
    return message is String && message.trim().isNotEmpty
        ? message
        : 'Profile updated successfully.';
  }

  static Future<void> deleteAccount({required String currentPassword}) async {
    final profile = await getProfile();
    final email = profile?['email']?.toString().trim().toLowerCase();
    final token = await getToken();
    if (token == null || token.isEmpty) {
      throw const ApiException('Guard session expired. Please login again.');
    }

    await ApiClient.delete(
      '/security_guard/delete',
      token: token,
      body: {'currentPassword': currentPassword},
    );

    await CommonAuthService.logout();
    if (email != null && email.isNotEmpty) {
      await storage.delete(key: _pendingCodesKeyFor(email));
      await storage.delete(key: _approvedCodeKeyFor(email));
      await storage.delete(key: _summaryCacheKeyFor(email));
      final legacyPendingEmail = await storage.read(
        key: _pendingOrganizationEmailKey,
      );
      if (legacyPendingEmail == email) {
        await storage.delete(key: _pendingOrganizationCodeKey);
        await storage.delete(key: _pendingOrganizationEmailKey);
      }
      final legacyApprovedEmail = await storage.read(
        key: _approvedOrganizationEmailKey,
      );
      if (legacyApprovedEmail == email) {
        await storage.delete(key: _approvedOrganizationCodeKey);
        await storage.delete(key: _approvedOrganizationEmailKey);
      }
    }
  }

  //SINGUP
  static Future<Map<String, dynamic>> signup({
    required String name,
    required String email,
    required String password,
    required String phoneNumber,
    required String address,
    int? age,
    String? gender,
    String? employeeId,
    String? organizationCode,
  }) async {
    final data = await ApiClient.post(
      '/security_guard/signup',
      body: {
        'name': name,
        'email': email,
        'password': password,
        'phoneNumber': phoneNumber,
        'address': address,
        'age': ?age,
        'gender': ?gender,
        'employeeId': ?employeeId,
        'organizationCode': ?organizationCode,
      },
    );

    await _saveAuthData(data);

    return data;
  }

  //LOGIN
  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final data = await ApiClient.post(
      '/security_guard/signin',
      body: {'email': email, 'password': password},
    );

    await _saveAuthData(data);

    return data;
  }

  //SAVE TOKEN AND PROFILE
  static Future<void> _saveAuthData(Map<String, dynamic> data) async {
    final token = data['token'];
    final guard = data['guard'];

    if (token is! String || token.isEmpty || guard is! Map) {
      throw const ApiException('The server returned incomplete guard data.');
    }

    await storage.write(key: 'guardToken', value: token);

    await saveProfile(Map<String, dynamic>.from(guard));

    await CommonAuthService.setGuardSession();
  }

  //SAVE PROFILE
  static Future<void> saveProfile(Map<String, dynamic> guard) async {
    final email = guard['email']?.toString().trim().toLowerCase();
    final organizationCode = guard['organizationCode']?.toString().trim();
    final legacyApprovedEmail = await storage.read(
      key: _approvedOrganizationEmailKey,
    );
    final legacyApprovedCode = await storage.read(
      key: _approvedOrganizationCodeKey,
    );
    if (legacyApprovedEmail != null &&
        legacyApprovedEmail.isNotEmpty &&
        legacyApprovedCode != null &&
        legacyApprovedCode.isNotEmpty &&
        await storage.read(key: _approvedCodeKeyFor(legacyApprovedEmail)) ==
            null) {
      await storage.write(
        key: _approvedCodeKeyFor(legacyApprovedEmail),
        value: legacyApprovedCode,
      );
    }

    if ((organizationCode == null || organizationCode.isEmpty) &&
        email != null &&
        email.isNotEmpty) {
      var approvedCode = await storage.read(key: _approvedCodeKeyFor(email));
      if (approvedCode == null) {
        final approvedEmail = await storage.read(
          key: _approvedOrganizationEmailKey,
        );
        if (email == approvedEmail) {
          approvedCode = await storage.read(key: _approvedOrganizationCodeKey);
          if (approvedCode != null && approvedCode.isNotEmpty) {
            await storage.write(
              key: _approvedCodeKeyFor(email),
              value: approvedCode,
            );
          }
        }
      }
      if (approvedCode != null && approvedCode.isNotEmpty) {
        guard['organizationCode'] = approvedCode;
      }
    } else if (email != null &&
        email.isNotEmpty &&
        organizationCode != null &&
        organizationCode.isNotEmpty) {
      await storage.write(
        key: _approvedCodeKeyFor(email),
        value: organizationCode.toUpperCase(),
      );
    }

    await storage.write(key: 'guardProfile', value: jsonEncode(guard));

    final name = guard['name'];

    if (name != null) {
      await storage.write(key: 'guardName', value: name.toString());
    }
  }

  //GET PROFILE

  static Future<Map<String, dynamic>?> getProfile() async {
    final data = await storage.read(key: 'guardProfile');

    if (data == null) return null;

    try {
      return Map<String, dynamic>.from(
        (jsonDecode(data) as Map).cast<String, dynamic>(),
      );
    } on FormatException {
      throw const ApiException('Saved guard profile is invalid.');
    } on TypeError {
      throw const ApiException('Saved guard profile is invalid.');
    }
  }

  static Future<Map<String, dynamic>> refreshProfile() async {
    final token = await getToken();
    if (token == null || token.isEmpty) {
      throw const ApiException('Guard session expired. Please login again.');
    }

    final response = await ApiClient.get(
      '/security_guard/refreshProfile',
      token: token,
    );
    final guard = response['guard'];
    if (guard is! Map) {
      throw const ApiException(
        'The server did not return the refreshed guard profile.',
      );
    }

    await saveProfile(Map<String, dynamic>.from(guard));
    final profile = await getProfile();
    if (profile == null) {
      throw const ApiException('The refreshed guard profile was not saved.');
    }
    return profile;
  }

  static Future<Map<String, dynamic>?> getCachedGuardSummary() async {
    final profile = await getProfile();
    final email = profile?['email']?.toString().trim().toLowerCase();
    if (email == null || email.isEmpty) return null;

    final data = await storage.read(key: _summaryCacheKeyFor(email));
    if (data == null) return null;
    try {
      final decoded = jsonDecode(data);
      if (decoded is! Map) {
        throw const ApiException('Saved guard summary is invalid.');
      }
      return Map<String, dynamic>.from(decoded.cast<String, dynamic>());
    } on FormatException {
      throw const ApiException('Saved guard summary is invalid.');
    } on TypeError {
      throw const ApiException('Saved guard summary is invalid.');
    }
  }

  static Future<void> saveCachedGuardSummary(
    Map<String, dynamic> summary,
  ) async {
    final profile = await getProfile();
    final email = profile?['email']?.toString().trim().toLowerCase();
    if (email == null || email.isEmpty) {
      throw const ApiException(
        'Guard profile is missing an email address. Please sign in again.',
      );
    }
    await storage.write(
      key: _summaryCacheKeyFor(email),
      value: jsonEncode(summary),
    );
  }

  static Future<void> savePendingOrganizationCode(String code) async {
    final normalizedCode = code.trim().toUpperCase();
    if (normalizedCode.isEmpty) return;

    final profile = await getProfile();
    final email = profile?['email']?.toString().trim().toLowerCase();
    if (email == null || email.isEmpty) {
      throw const ApiException(
        'Guard profile is missing an email address. Please sign in again.',
      );
    }

    final codes = await getPendingOrganizationCodes();
    if (!codes.contains(normalizedCode)) {
      codes.add(normalizedCode);
    }

    await storage.write(
      key: _pendingCodesKeyFor(email),
      value: jsonEncode(codes),
    );
  }

  static Future<String?> getPendingOrganizationCode() async {
    final codes = await getPendingOrganizationCodes();
    return codes.isEmpty ? null : codes.last;
  }

  static Future<List<String>> getPendingOrganizationCodes() async {
    final profile = await getProfile();
    final email = profile?['email']?.toString().trim().toLowerCase();
    if (email == null || email.isEmpty) return [];

    var storedCodes = await storage.read(key: _pendingCodesKeyFor(email));
    if (storedCodes == null) {
      final legacyCodes = await storage.read(key: _pendingOrganizationCodeKey);
      final legacyEmail = await storage.read(key: _pendingOrganizationEmailKey);
      if (legacyCodes != null && legacyEmail == email) {
        storedCodes = legacyCodes;
        await storage.write(
          key: _pendingCodesKeyFor(email),
          value: jsonEncode(_decodeOrganizationCodes(legacyCodes)),
        );
        await storage.delete(key: _pendingOrganizationCodeKey);
        await storage.delete(key: _pendingOrganizationEmailKey);
      }
    }
    if (storedCodes == null || storedCodes.trim().isEmpty) return [];

    return _decodeOrganizationCodes(storedCodes);
  }

  static List<String> _decodeOrganizationCodes(String storedCodes) {
    Object? decodedCodes;
    try {
      decodedCodes = jsonDecode(storedCodes);
    } on FormatException {
      decodedCodes = null;
    }

    final values = decodedCodes is List ? decodedCodes : [storedCodes];
    final codes = <String>[];
    for (final value in values) {
      if (value is! String) continue;
      final normalizedCode = value.trim().toUpperCase();
      if (normalizedCode.isNotEmpty && !codes.contains(normalizedCode)) {
        codes.add(normalizedCode);
      }
    }
    return codes;
  }

  static Future<void> clearPendingOrganizationCode({String? guardEmail}) async {
    final profile = await getProfile();
    final email =
        guardEmail ?? profile?['email']?.toString().trim().toLowerCase();
    if (email == null || email.isEmpty) return;

    await storage.delete(key: _pendingCodesKeyFor(email));
    final legacyEmail = await storage.read(key: _pendingOrganizationEmailKey);
    if (legacyEmail == email) {
      await storage.delete(key: _pendingOrganizationCodeKey);
      await storage.delete(key: _pendingOrganizationEmailKey);
    }
  }

  static Future<void> saveApprovedOrganizationCode(String code) async {
    final profile = await getProfile() ?? <String, dynamic>{};
    final email = profile['email']?.toString().trim().toLowerCase();
    if (email == null || email.isEmpty) {
      throw const ApiException(
        'Guard profile is missing an email address. Please sign in again.',
      );
    }

    final normalizedCode = code.trim().toUpperCase();
    profile['organizationCode'] = normalizedCode;
    await saveProfile(profile);
    await storage.write(key: _approvedCodeKeyFor(email), value: normalizedCode);
    await storage.write(
      key: _approvedOrganizationCodeKey,
      value: normalizedCode,
    );
    await storage.write(key: _approvedOrganizationEmailKey, value: email);
    await clearPendingOrganizationCode(guardEmail: email);
  }

  //GET TOKEN

  static Future<String?> getToken() async {
    return await storage.read(key: 'guardToken');
  }

  //LOGOUT

  static Future<void> logout() async {
    await CommonAuthService.logout();
  }
}

class GuardOrganizationCodeMissingException implements Exception {
  const GuardOrganizationCodeMissingException();

  @override
  String toString() => 'Organization code is missing';
}
