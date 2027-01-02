import 'package:client/features/guard/flow/guard_aadhaar_entry_screen.dart';
import 'package:client/features/guard/flow/guard_non_app_visitor_screen.dart';
import 'package:client/features/guard/home/guard_bottom_nav.dart';
import 'package:client/features/guard/home/guard_history_screen.dart';
import 'package:client/features/guard/home/guard_organization_setup_screen.dart';
import 'package:client/features/guard/home/guard_profile_screen.dart';
import 'package:client/features/guard/home/guard_suspicious_visitors_screen.dart';
import 'package:client/features/guard/flow/qr_scan_screen.dart';
import 'package:client/services/api_client.dart';
import 'package:client/services/guard_auth_service.dart';
import 'package:client/services/guard_visit_service.dart';
import 'package:flutter/material.dart';

class GuardhomeScreen extends StatefulWidget {
  const GuardhomeScreen({super.key});

  @override
  State<GuardhomeScreen> createState() => _GuardhomeScreenState();
}

class _GuardhomeScreenState extends State<GuardhomeScreen> {
  static const Color primary = Color(0xFF5125D5);
  static const Color bg = Color(0xFFF6F5FD);
  final _organizationCodeController = TextEditingController();
  late Future<Map<String, dynamic>?> _profileFuture;
  late Future<Map<String, dynamic>> _summaryFuture;
  bool _isSubmittingOrganization = false;
  String _organizationCode = '';

  @override
  void initState() {
    super.initState();
    _profileFuture = _loadProfile();
    _summaryFuture = _loadCachedTodaySummary();
  }

  @override
  void dispose() {
    _organizationCodeController.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>?> _loadProfile() async {
    final profile = await GuardAuthService.getProfile();
    final organizationCode =
        profile?['organizationCode']?.toString().trim() ?? '';
    if (mounted && organizationCode != _organizationCode) {
      setState(() => _organizationCode = organizationCode);
    }
    return profile;
  }

  Future<Map<String, dynamic>> _loadCachedTodaySummary() async {
    final summary = await GuardAuthService.getCachedGuardSummary();
    if (summary == null) {
      throw const _GuardSummaryCacheMissingException();
    }
    final totals = summary['summary'];
    if (summary['date'] is! String ||
        totals is! Map ||
        totals['totalVisitors'] is! num ||
        totals['totalEntries'] is! num ||
        totals['totalExits'] is! num) {
      throw const ApiException('Saved guard summary is invalid.');
    }
    return summary;
  }

  Future<Map<String, dynamic>> _fetchTodaySummary(String code) async {
    if (code.trim().isEmpty) {
      throw const GuardOrganizationCodeMissingException();
    }

    final response = await GuardVisitService.searchHistory(
      organizationCode: code,
      date: _dateKey(_indiaToday()),
    );
    final summary = response['summary'];
    if (summary is! Map ||
        summary['totalVisitors'] is! num ||
        summary['totalEntries'] is! num ||
        summary['totalExits'] is! num ||
        response['date'] is! String) {
      throw const FormatException(
        'Today’s summary is missing from the response.',
      );
    }
    final cachedSummary = <String, dynamic>{
      'date': response['date'],
      'summary': Map<String, dynamic>.from(summary),
    };
    await GuardAuthService.saveCachedGuardSummary(cachedSummary);
    return cachedSummary;
  }

  Future<void> _openOrganizationSetup() async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const GuardOrganizationSetupScreen()),
    );
    if (updated != true || !mounted) return;

    setState(() {
      _profileFuture = _loadProfile();
      _summaryFuture = _loadCachedTodaySummary();
    });
  }

  Future<void> _submitOrganizationCode() async {
    final code = _organizationCodeController.text.trim();
    if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter your organization code')),
      );
      return;
    }

    setState(() => _isSubmittingOrganization = true);
    try {
      final result = await showDialog<_OrganizationRequestResult>(
        context: context,
        builder: (_) => _OrganizationPasswordDialog(organizationCode: code),
      );
      if (result == null || !mounted) return;
      _organizationCodeController.clear();
      final approvedSummary = result.approvedSummary;
      if (approvedSummary != null) {
        final normalizedCode = code.toUpperCase();
        setState(() {
          _organizationCode = normalizedCode;
          _profileFuture = GuardAuthService.getProfile();
          _summaryFuture = Future.value(approvedSummary);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result.cacheError ??
                  'You are already approved for this organization.',
            ),
          ),
        );
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You have applied to that organization.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _isSubmittingOrganization = false);
    }
  }

  Future<void> _refreshOnPull() async {
    Map<String, dynamic>? profile;
    try {
      profile = await GuardAuthService.getProfile();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
      return;
    }

    final employeeId = profile?['employeeId']?.toString().trim() ?? '';
    if (employeeId.isEmpty) {
      try {
        profile = await GuardAuthService.refreshProfile();
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
        return;
      }
      if (!mounted) return;
      setState(() => _profileFuture = Future.value(profile));
    }
    if (!mounted) return;

    final profileCode = profile?['organizationCode']?.toString().trim() ?? '';
    final activeCode = profileCode.isNotEmpty ? profileCode : _organizationCode;
    if (activeCode.isNotEmpty) {
      try {
        final summary = await _fetchTodaySummary(activeCode);
        if (!mounted) return;
        setState(() {
          _organizationCode = activeCode;
          _summaryFuture = Future.value(summary);
        });
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
      return;
    }

    List<String> pendingCodes;
    try {
      pendingCodes = await GuardAuthService.getPendingOrganizationCodes();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
      return;
    }
    if (pendingCodes.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No organization request to refresh.')),
        );
      }
      return;
    }

    for (final code in pendingCodes) {
      try {
        final summary = await _fetchTodaySummary(code);
        String? cacheError;
        try {
          await GuardAuthService.saveApprovedOrganizationCode(code);
        } catch (error) {
          cacheError = error.toString();
        }
        if (!mounted) return;
        final approvedProfile = await GuardAuthService.getProfile() ?? profile!;
        setState(() {
          _organizationCode = code;
          _profileFuture = Future.value(approvedProfile);
          _summaryFuture = Future.value(summary);
        });
        if (cacheError != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Access verified, but the organization could not be saved: $cacheError',
              ),
            ),
          );
        }
        return;
      } on ApiException catch (error) {
        if (error.statusCode == 403 || error.statusCode == 404) continue;
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
        return;
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
        return;
      }
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No organization request has been approved yet.'),
        ),
      );
    }
  }

  void _openHistory({
    DateTime? date,
    bool currentlyInsideOnly = false,
    bool todayOnly = false,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GuardHistoryScreen(
          initialDate: date ?? _indiaToday(),
          currentlyInsideOnly: currentlyInsideOnly,
          todayOnly: todayOnly,
        ),
      ),
    );
  }

  Future<void> _openScan() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const QrScanScreen()),
    );
    if (mounted) _refreshDashboard();
  }

  Future<void> _openAppVisitor() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const GuardAadhaarEntryScreen()),
    );
    if (mounted) _refreshDashboard();
  }

  Future<void> _openNonAppVisitor() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const GuardNonAppVisitorScreen()),
    );
    if (mounted) _refreshDashboard();
  }

  void _openSuspiciousVisitors() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const GuardSuspiciousVisitorsScreen()),
    );
  }

  Future<void> _openProfile() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const GuardProfileScreen()),
    );
    if (mounted) _refreshDashboard();
  }

  void _refreshDashboard() {
    setState(() {
      _profileFuture = _loadProfile();
      _summaryFuture = _loadCachedTodaySummary();
    });
  }

  static DateTime _indiaToday() {
    final now = DateTime.now().toUtc().add(
      const Duration(hours: 5, minutes: 30),
    );
    return DateTime(now.year, now.month, now.day);
  }

  static String _dateKey(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,

      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refreshOnPull,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // HEADER
                Row(
                  children: [
                    const CircleAvatar(
                      radius: 29,
                      backgroundColor: Color(0xFFEAE4FF),
                      child: Icon(Icons.security, size: 34, color: primary),
                    ),
                    const SizedBox(width: 14),

                    Expanded(
                      child: FutureBuilder<Map<String, dynamic>?>(
                        future: _profileFuture,
                        builder: (context, snapshot) {
                          final name = snapshot.data?['name']?.toString();
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _greeting(),
                                style: const TextStyle(
                                  fontSize: 17,
                                  color: Colors.black54,
                                ),
                              ),
                              if (snapshot.hasError)
                                const Text(
                                  'Unable to load guard profile',
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: Colors.black54,
                                  ),
                                )
                              else if (name != null && name.trim().isNotEmpty)
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 23,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                )
                              else
                                const Text(
                                  'Security Guard',
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: Colors.black54,
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'SCENEX',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 4,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // ORGANIZATION CARD
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9F5FF),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x18000000),
                        blurRadius: 12,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEDE7FF),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.business,
                          size: 32,
                          color: primary,
                        ),
                      ),

                      const SizedBox(width: 14),

                      Expanded(
                        child: FutureBuilder<Map<String, dynamic>?>(
                          future: _profileFuture,
                          builder: (context, snapshot) {
                            final profileOrganizationCode =
                                snapshot.data?['organizationCode']
                                    ?.toString()
                                    .trim() ??
                                '';
                            final organizationCode =
                                profileOrganizationCode.isEmpty
                                ? _organizationCode
                                : profileOrganizationCode;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  "Organization",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (organizationCode.isEmpty)
                                  Container(
                                    margin: const EdgeInsets.only(top: 5),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFE4C2),
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: const Text(
                                      'Not Connected',
                                      style: TextStyle(
                                        color: Color(0xFFB44A12),
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  )
                                else ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    organizationCode,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      color: Colors.black54,
                                    ),
                                  ),
                                  if (snapshot.data?['employeeId'] != null)
                                    Text(
                                      'Employee ID: ${snapshot.data!['employeeId']}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: Colors.black54,
                                      ),
                                    ),
                                ],
                              ],
                            );
                          },
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: Colors.black54),
                    ],
                  ),
                ),

                if (_organizationCode.isEmpty) ...[
                  const SizedBox(height: 20),
                  _joinOrganizationContent(),
                ] else ...[
                  const SizedBox(height: 18),

                  // SCAN VISITOR QR CARD
                  GestureDetector(
                    onTap: _openScan,
                    child: Container(
                      height: 235,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEDE9FC),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            height: 140,
                            width: 140,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: primary,
                              border: Border.all(
                                color: const Color(0xFFD5C9FF),
                                width: 9,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: primary.withValues(alpha: 0.15),
                                  blurRadius: 15,
                                  spreadRadius: 5,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.qr_code_scanner,
                              color: Colors.white,
                              size: 60,
                            ),
                          ),

                          const SizedBox(height: 8),

                          const Text(
                            "Scan Visitor QR",
                            style: TextStyle(
                              fontSize: 23,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 3),

                          const Text(
                            "Record visitor entry or exit",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // TODAY'S SUMMARY HEADER
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Today's Summary",
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      _summaryDate(),
                    ],
                  ),

                  const SizedBox(height: 12),

                  _buildSummaryCards(),

                  const SizedBox(height: 20),

                  _todayVisitorsAction(),

                  const SizedBox(height: 20),

                  // QUICK ACTIONS HEADER
                  const Text(
                    "Quick Actions",
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 12),

                  // QUICK ACTIONS GRID
                  LayoutBuilder(
                    builder: (context, constraints) {
                      const spacing = 12.0;
                      final columns = constraints.maxWidth < 340 ? 1 : 2;
                      final itemWidth =
                          (constraints.maxWidth - spacing * (columns - 1)) /
                          columns;
                      return Wrap(
                        spacing: spacing,
                        runSpacing: spacing,
                        children: [
                          SizedBox(
                            width: itemWidth,
                            child: quickAction(
                              context,
                              Icons.search,
                              'Search History',
                              primary,
                              const Color(0xFFEDE7FF),
                              () => _openHistory(),
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: quickAction(
                              context,
                              Icons.gpp_bad_outlined,
                              'Suspicious Visitors',
                              Colors.red,
                              const Color(0xFFFFE8E8),
                              _openSuspiciousVisitors,
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: quickAction(
                              context,
                              Icons.badge_outlined,
                              'App Visitor',
                              primary,
                              const Color(0xFFEDE7FF),
                              _openAppVisitor,
                              subtitle: 'Manual Entry / Exit',
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: quickAction(
                              context,
                              Icons.people_outline,
                              'Non App Visitor',
                              Colors.green,
                              const Color(0xFFE6F6E9),
                              _openNonAppVisitor,
                              subtitle: 'Manual Entry / Exit',
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ),

      bottomNavigationBar: GuardBottomNavigationBar(
        selectedTab: 0,
        onHome: () {},
        onScan: _openScan,
        onProfile: _openProfile,
        scanEnabled: _organizationCode.isNotEmpty,
      ),
    );
  }

  Widget _joinOrganizationContent() {
    return Column(
      children: [
        SizedBox(
          height: 245,
          width: double.infinity,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                left: 18,
                bottom: 30,
                child: Icon(
                  Icons.cloud,
                  size: 78,
                  color: primary.withValues(alpha: 0.12),
                ),
              ),
              Positioned(
                right: 12,
                bottom: 38,
                child: Icon(
                  Icons.cloud,
                  size: 92,
                  color: primary.withValues(alpha: 0.12),
                ),
              ),
              // Container(
              //   width: double.infinity,
              //   height: 158,
              //   decoration: BoxDecoration(
              //     color: const Color(0xFFEDE5FF),
              //     borderRadius: BorderRadius.circular(100),
              //   ),
              // ),
              Icon(
                Icons.account_balance,
                size: 164,
                color: primary.withValues(alpha: 0.82),
              ),
              Positioned(
                top: 16,
                child: Icon(
                  Icons.flag,
                  size: 34,
                  color: primary.withValues(alpha: 0.72),
                ),
              ),
              Positioned(
                right: 72,
                bottom: 22,
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: bg, width: 5),
                    boxShadow: [
                      BoxShadow(
                        color: primary.withValues(alpha: 0.22),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.add, color: Colors.white, size: 44),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Join an Organization',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Color(0xFF171044),
            fontSize: 28,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Enter the organization code provided by your administrator.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.black54, fontSize: 16),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _organizationCodeController,
          textCapitalization: TextCapitalization.characters,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            hintText: 'Organization code',
            prefixIcon: const Icon(Icons.business_outlined, color: primary),
            filled: true,
            fillColor: const Color(0xFFF9F5FF),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                color: Color(0xFFC9B4F4),
                width: 1.5,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: primary, width: 1.5),
            ),
          ),
          onSubmitted: (_) {
            if (!_isSubmittingOrganization) _submitOrganizationCode();
          },
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: _isSubmittingOrganization
                ? null
                : _submitOrganizationCode,
            style: ElevatedButton.styleFrom(
              backgroundColor: primary,
              foregroundColor: Colors.white,
              disabledBackgroundColor: const Color(0xFFD8D0EA),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: _isSubmittingOrganization
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Text(
                    'Send Join Request',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
          ),
        ),
        const SizedBox(height: 22),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock_outline, color: Colors.black54, size: 27),
              SizedBox(width: 14),
              Flexible(
                child: Text(
                  'QR scanning and visitor management will be available after approval.',
                  style: TextStyle(color: Colors.black54, fontSize: 15),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _todayVisitorsAction() {
    return FutureBuilder<Map<String, dynamic>>(
      future: _summaryFuture,
      builder: (context, snapshot) {
        final summary = snapshot.data?['summary'];
        final visitors = summary is Map ? summary['totalVisitors'] : null;
        return Card(
          child: ListTile(
            onTap: () => _openHistory(todayOnly: true),
            leading: const CircleAvatar(
              backgroundColor: Color(0xFFEDE7FF),
              child: Icon(Icons.people, color: primary),
            ),
            title: const Text(
              "Today's Visitors",
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (visitors is num)
                  Text(
                    visitors.toInt().toString(),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _summaryDate() {
    return FutureBuilder<Map<String, dynamic>>(
      future: _summaryFuture,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox.shrink();
        return Text(
          snapshot.data!['date'].toString(),
          style: const TextStyle(fontSize: 13, color: Colors.black54),
        );
      },
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning,';
    if (hour < 17) return 'Good afternoon,';
    return 'Good evening,';
  }

  Widget _buildSummaryCards() {
    return FutureBuilder<Map<String, dynamic>>(
      future: _summaryFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 100,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Text(
                    snapshot.error is _GuardSummaryCacheMissingException
                        ? 'Pull down to load today’s summary.'
                        : snapshot.error.toString(),
                    textAlign: TextAlign.center,
                  ),
                  if (snapshot.error is GuardOrganizationCodeMissingException)
                    TextButton.icon(
                      onPressed: _openOrganizationSetup,
                      icon: const Icon(Icons.business_outlined),
                      label: const Text('Add organization code'),
                    ),
                ],
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: Text('Today’s summary is unavailable.'));
        }

        final summary = snapshot.data?['summary'] as Map;
        return Row(
          children: [
            Expanded(
              child: summaryCard(
                Icons.people,
                summary['totalVisitors'].toString(),
                'Visitors',
                const Color(0xFFE5F5EC),
                Colors.green,
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: summaryCard(
                Icons.login,
                summary['totalEntries'].toString(),
                'Entries',
                const Color(0xFFE6F0FF),
                Colors.blue,
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: summaryCard(
                Icons.logout,
                summary['totalExits'].toString(),
                'Exits',
                const Color(0xFFFFEBEB),
                Colors.red,
              ),
            ),
          ],
        );
      },
    );
  }

  // SUMMARY CARD WIDGET
  Widget summaryCard(
    IconData icon,
    String count,
    String title,
    Color background,
    Color iconColor,
  ) {
    return Container(
      height: 112,
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: iconColor, size: 25),
          const SizedBox(height: 5),
          Text(
            count,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          Text(
            title,
            style: const TextStyle(fontSize: 13, color: Colors.black54),
          ),
        ],
      ),
    );
  }

  // QUICK ACTION WIDGET
  Widget quickAction(
    BuildContext context,
    IconData icon,
    String title,
    Color iconColor,
    Color background,
    VoidCallback onTap, {
    String? subtitle,
    bool enabled = true,
  }) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(17),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: Colors.grey.withValues(alpha: 0.08)),
        ),
        child: Opacity(
          opacity: enabled ? 1 : 0.45,
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: iconColor, size: 25),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.black54,
                        ),
                      ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios,
                size: 15,
                color: Colors.black54,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuardSummaryCacheMissingException implements Exception {
  const _GuardSummaryCacheMissingException();
}

class _OrganizationRequestResult {
  final Map<String, dynamic>? approvedSummary;
  final String? cacheError;

  const _OrganizationRequestResult.submitted()
    : approvedSummary = null,
      cacheError = null;

  const _OrganizationRequestResult.approved(
    this.approvedSummary, {
    this.cacheError,
  });
}

class _OrganizationPasswordDialog extends StatefulWidget {
  final String organizationCode;

  const _OrganizationPasswordDialog({required this.organizationCode});

  @override
  State<_OrganizationPasswordDialog> createState() =>
      _OrganizationPasswordDialogState();
}

class _OrganizationPasswordDialogState
    extends State<_OrganizationPasswordDialog> {
  static const Color _primary = Color(0xFF5125D5);

  final _passwordController = TextEditingController();
  bool _isChecking = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _confirmPassword() async {
    final password = _passwordController.text;
    if (password.isEmpty) {
      setState(() => _errorMessage = 'Enter your current password.');
      return;
    }

    setState(() {
      _isChecking = true;
      _errorMessage = null;
    });

    try {
      await GuardAuthService.updateOrganizationInfo(
        organizationCode: widget.organizationCode,
        currentPassword: password,
      );
      if (mounted) {
        Navigator.pop(context, const _OrganizationRequestResult.submitted());
      }
    } catch (error) {
      if (!mounted) return;
      if (error is ApiException &&
          error.statusCode == 409 &&
          error.message.toLowerCase().contains('already approved')) {
        try {
          final response = await GuardVisitService.searchHistory(
            organizationCode: widget.organizationCode,
            date: _GuardhomeScreenState._dateKey(
              _GuardhomeScreenState._indiaToday(),
            ),
          );
          final summary = response['summary'];
          if (summary is! Map ||
              summary['totalVisitors'] is! num ||
              summary['totalEntries'] is! num ||
              summary['totalExits'] is! num ||
              response['date'] is! String) {
            throw const FormatException(
              'The server did not return a valid organization summary.',
            );
          }

          final cachedSummary = <String, dynamic>{
            'date': response['date'],
            'summary': Map<String, dynamic>.from(summary),
          };
          String? cacheError;
          try {
            await GuardAuthService.saveApprovedOrganizationCode(
              widget.organizationCode,
            );
          } catch (error) {
            cacheError = error.toString();
          }
          try {
            await GuardAuthService.saveCachedGuardSummary(cachedSummary);
          } catch (error) {
            cacheError ??= error.toString();
          }
          if (mounted) {
            Navigator.pop(
              context,
              _OrganizationRequestResult.approved(
                cachedSummary,
                cacheError: cacheError == null
                    ? null
                    : 'Access verified, but the organization could not be saved: $cacheError',
              ),
            );
          }
          return;
        } on ApiException catch (verificationError) {
          if (!mounted) return;
          setState(() {
            _errorMessage = verificationError.statusCode == 403
                ? 'This code is not the organization approved for this account.'
                : verificationError.toString();
          });
          return;
        } catch (verificationError) {
          if (!mounted) return;
          setState(() => _errorMessage = verificationError.toString());
          return;
        }
      }

      final message = error.toString();
      final isWrongPassword =
          message.toLowerCase().contains('password') &&
          (message.toLowerCase().contains('incorrect') ||
              message.toLowerCase().contains('invalid'));
      setState(() {
        _errorMessage = isWrongPassword
            ? 'Wrong password. Please try again.'
            : message;
        if (isWrongPassword) _passwordController.clear();
      });
    } finally {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFFF9F7FF),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 4),
      actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      title: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: _primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.lock_outline, color: _primary, size: 30),
          ),
          const SizedBox(height: 14),
          const Text(
            'Confirm your password',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF20164A),
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Enter your guard account password to send the organization request.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54, fontSize: 14),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            autofocus: true,
            enabled: !_isChecking,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) {
              if (!_isChecking) _confirmPassword();
            },
            decoration: InputDecoration(
              labelText: 'Current password',
              prefixIcon: const Icon(Icons.lock_outline, color: _primary),
              suffixIcon: IconButton(
                tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                onPressed: () {
                  setState(() => _obscurePassword = !_obscurePassword);
                },
                icon: Icon(
                  _obscurePassword ? Icons.visibility_off : Icons.visibility,
                ),
              ),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFFD8CFF0)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFFD8CFF0)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: _primary, width: 1.5),
              ),
            ),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 10),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFFB3261E),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
      actions: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _isChecking ? null : () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _primary,
                  minimumSize: const Size.fromHeight(48),
                  side: const BorderSide(color: Color(0xFFC9B4F4)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('Cancel'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton(
                onPressed: _isChecking ? null : _confirmPassword,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _isChecking
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text('Continue'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
