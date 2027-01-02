import 'package:client/services/api_client.dart';
import 'package:client/services/guard_auth_service.dart';

class GuardVisitService {
  static Future<Map<String, dynamic>> searchSuspiciousVisitors() async {
    final token = await _requireToken();
    return ApiClient.post(
      '/guardHomePage/suspicious_visitors',
      token: token,
      body: {'organizationCode': await _requireOrganizationCode()},
    );
  }

  static Future<Map<String, dynamic>> searchHistory({
    required String organizationCode,
    required String date,
  }) async {
    final token = await _requireToken();
    return ApiClient.post(
      '/guardHomePage/search_history',
      token: token,
      body: {
        'organizationCode': organizationCode.trim().toUpperCase(),
        'date': date,
      },
    );
  }

  static Future<Map<String, dynamic>> recordTemporaryEntry({
    required String identityNumber,
    required String name,
    String? email,
    String? phoneNumber,
    String? address,
    int? age,
    String? gender,
    String? purpose,
    String? vehicleNumber,
    bool resolvePreviousVisit = false,
    String? previousVisitId,
    DateTime? previousExitTime,
  }) async {
    final token = await _requireToken();
    final previousExitTimeValue = previousExitTime?.toUtc().toIso8601String();
    final emailValue = email?.trim();
    final phoneNumberValue = phoneNumber?.trim();
    final addressValue = address?.trim();
    final genderValue = gender?.trim();
    final purposeValue = purpose?.trim();
    final vehicleNumberValue = vehicleNumber?.trim().toUpperCase();
    return ApiClient.post(
      '/scan_nonAppVisitor/visitorEntry',
      token: token,
      allowConflictResponse: true,
      body: {
        'organizationCode': await _requireOrganizationCode(),
        'identityNumber': identityNumber.trim(),
        'name': name.trim(),
        'email': ?emailValue,
        'phoneNumber': ?phoneNumberValue,
        'address': ?addressValue,
        'age': ?age,
        'gender': ?genderValue,
        'purpose': ?purposeValue,
        'vehicleNumber': ?vehicleNumberValue,
        'resolvePreviousVisit': resolvePreviousVisit,
        'previousVisitId': ?previousVisitId,
        'previousExitTime': ?previousExitTimeValue,
      },
    );
  }

  static Future<Map<String, dynamic>> recordTemporaryExit({
    required String identityNumber,
    bool resolveExitConflict = false,
    String? conflictType,
    String? previousVisitId,
    String? name,
    String? email,
    String? phoneNumber,
    String? address,
    int? age,
    String? gender,
    String? purpose,
    String? vehicleNumber,
    DateTime? lastEntryTime,
  }) async {
    final token = await _requireToken();
    final lastEntryTimeValue = lastEntryTime?.toUtc().toIso8601String();
    final emailValue = email?.trim();
    final phoneNumberValue = phoneNumber?.trim();
    final addressValue = address?.trim();
    final genderValue = gender?.trim();
    final purposeValue = purpose?.trim();
    final vehicleNumberValue = vehicleNumber?.trim().toUpperCase();
    return ApiClient.post(
      '/scan_nonAppVisitor/visitorExit',
      token: token,
      allowConflictResponse: true,
      body: {
        'organizationCode': await _requireOrganizationCode(),
        'identityNumber': identityNumber.trim(),
        'resolveExitConflict': resolveExitConflict,
        'conflictType': ?conflictType,
        'previousVisitId': ?previousVisitId,
        'name': ?name?.trim(),
        'email': ?emailValue,
        'phoneNumber': ?phoneNumberValue,
        'address': ?addressValue,
        'age': ?age,
        'gender': ?genderValue,
        'purpose': ?purposeValue,
        'vehicleNumber': ?vehicleNumberValue,
        'lastEntryTime': ?lastEntryTimeValue,
      },
    );
  }

  static Future<Map<String, dynamic>> scanQr({
    required String visitorId,
    required String activity,
    required String organizationCode,
    required int timestamp,
  }) async {
    final token = await _requireToken();
    return ApiClient.post(
      '/scan_appVisitor/scanVisitor',
      token: token,
      body: {
        'visitorId': visitorId,
        'activity': activity,
        'organizationCode': organizationCode.trim().toUpperCase(),
        'timestamp': timestamp,
      },
    );
  }

  static Future<Map<String, dynamic>> scanAadhaar({
    required String aadhaarNumber,
    required String activity,
    required String organizationCode,
  }) async {
    final token = await _requireToken();
    return ApiClient.post(
      '/scan_appVisitor/scanVisitor',
      token: token,
      body: {
        'IdentityNumber': aadhaarNumber,
        'activity': activity,
        'organizationCode': organizationCode.trim().toUpperCase(),
      },
    );
  }

  static Future<Map<String, dynamic>> completeScan({
    required String visitorId,
    required String activity,
    required String action,
    required String organizationCode,
    String? purpose,
    String? vehicleNumber,
    String? lastEntryTime,
    String? lastExitTime,
  }) async {
    final token = await _requireToken();
    return ApiClient.post(
      '/scan_appVisitor/completeScan',
      token: token,
      body: {
        'visitorId': visitorId,
        'activity': activity,
        'action': action,
        'organizationCode': organizationCode.trim().toUpperCase(),
        'purpose': ?purpose,
        'vehicleNumber': ?vehicleNumber,
        'lastEntryTime': ?lastEntryTime,
        'lastExitTime': ?lastExitTime,
      },
    );
  }

  static Future<String> _requireToken() async {
    final token = await GuardAuthService.getToken();
    if (token == null || token.isEmpty) {
      throw const ApiException('Guard session expired. Please login again.');
    }
    return token;
  }

  static Future<String> _requireOrganizationCode() async {
    final profile = await GuardAuthService.getProfile();
    final code = profile?['organizationCode']?.toString().trim() ?? '';
    if (code.isEmpty) {
      throw const GuardOrganizationCodeMissingException();
    }
    return code.toUpperCase();
  }
}
