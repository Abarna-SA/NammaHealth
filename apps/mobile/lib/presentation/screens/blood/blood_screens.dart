import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:dio/dio.dart';
import '../../providers/providers.dart';
import '../../../core/providers/language_provider.dart';
import '../../../data/repositories/repositories.dart';
import '../../../data/models/models.dart';
import '../../../core/constants/app_theme.dart';

// ═══════════════════════════════════════════════════════════
// SHARED HELPERS
// ═══════════════════════════════════════════════════════════

Color _urgencyColor(String urgency) {
  switch (urgency) {
    case 'critical': return AppColors.urgencyCritical;
    case 'urgent':   return AppColors.urgencyUrgent;
    default:         return AppColors.urgencyRoutine;
  }
}

Color _badgeColor(String badge) {
  switch (badge) {
    case 'legend':   return AppColors.badgeLegend;
    case 'platinum': return AppColors.badgePlatinum;
    case 'gold':     return AppColors.badgeGold;
    case 'silver':   return AppColors.badgeSilver;
    default:         return AppColors.badgeBronze;
  }
}

IconData _badgeIcon(String badge) {
  switch (badge) {
    case 'legend':   return Icons.auto_awesome;
    case 'platinum': return Icons.diamond_outlined;
    case 'gold':     return Icons.emoji_events_outlined;
    case 'silver':   return Icons.military_tech_outlined;
    default:         return Icons.shield_outlined;
  }
}

String _statusLabel(String status) {
  switch (status) {
    case 'searching':   return 'Searching';
    case 'notified':    return 'Donors Notified';
    case 'donor_found': return 'Donor Found';
    case 'fulfilled':   return 'Fulfilled';
    case 'cancelled':   return 'Cancelled';
    case 'expired':     return 'Expired';
    default:            return status;
  }
}

Color _statusColor(BuildContext context, String status) {
  switch (status) {
    case 'donor_found':
    case 'fulfilled':   return AppColors.urgencyRoutine;
    case 'searching':
    case 'notified':    return AppColors.urgencyUrgent;
    case 'cancelled':
    case 'expired':     return context.textTertiary;
    default:            return context.textSecondary;
  }
}

Widget _glassCard(BuildContext context, {required Widget child, EdgeInsets? padding, Color? color}) {
  return Container(
    padding: padding ?? const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: color ?? context.overlayLight,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: context.overlayMedium),
    ),
    child: child,
  );
}

Widget _statTile(BuildContext context, String label, String value, {IconData? icon, Color? valueColor}) {
  return Column(
    children: [
      if (icon != null) Icon(icon, color: valueColor ?? AppColors.bloodPrimary, size: 20),
      if (icon != null) const SizedBox(height: 4),
      Text(value,
        style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: valueColor ?? context.textPrimary),
      ),
      const SizedBox(height: 2),
      Text(label,
        style: TextStyle(fontSize: 11, color: context.textSecondary),
        textAlign: TextAlign.center,
      ),
    ],
  );
}

Future<Position?> _getLocation() async {
  try {
    final permission = await Geolocator.checkPermission();
    debugPrint('[GEO] Permission: $permission');
    if (permission == LocationPermission.denied) {
      final requested = await Geolocator.requestPermission();
      debugPrint('[GEO] Requested permission: $requested');
      if (requested == LocationPermission.denied || requested == LocationPermission.deniedForever) {
        debugPrint('[GEO] Permission denied, returning null');
        return null;
      }
    }
    if (permission == LocationPermission.deniedForever) {
      debugPrint('[GEO] Permission denied forever, returning null');
      return null;
    }
    final pos = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.medium,
    );
    debugPrint('[GEO] Got position: ${pos.latitude}, ${pos.longitude}');
    return pos;
  } catch (e) {
    debugPrint('[GEO] _getLocation error: $e');
    return null;
  }
}

/// Reverse geocode lat/lng → {address, district}
Future<Map<String, String>> _reverseGeocode(double lat, double lng) async {
  try {
    final placemarks = await placemarkFromCoordinates(lat, lng);
    debugPrint('[GEO] Placemarks count: ${placemarks.length}');
    if (placemarks.isNotEmpty) {
      final p = placemarks.first;
      debugPrint('[GEO] street=${p.street} subLocality=${p.subLocality} locality=${p.locality} admin=${p.administrativeArea} subAdmin=${p.subAdministrativeArea} postal=${p.postalCode}');
      final parts = <String>[
        if (p.street != null && p.street!.isNotEmpty) p.street!,
        if (p.subLocality != null && p.subLocality!.isNotEmpty) p.subLocality!,
        if (p.locality != null && p.locality!.isNotEmpty) p.locality!,
        if (p.administrativeArea != null && p.administrativeArea!.isNotEmpty) p.administrativeArea!,
        if (p.postalCode != null && p.postalCode!.isNotEmpty) p.postalCode!,
      ];
      final addr = parts.join(', ');
      if (addr.isNotEmpty) {
        return {
          'address': addr,
          'district': p.subAdministrativeArea ?? p.locality ?? '',
        };
      }
    }
  } catch (e) {
    debugPrint('[GEO] Reverse geocode error: $e');
  }
  // Fallback: show coordinates
  return {
    'address': '${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}',
    'district': '',
  };
}


// ═══════════════════════════════════════════════════════════
// 1. BLOOD DASHBOARD HOME
// ═══════════════════════════════════════════════════════════

class BloodHomeScreen extends ConsumerStatefulWidget {
  const BloodHomeScreen({super.key});
  @override
  ConsumerState<BloodHomeScreen> createState() => _BloodHomeScreenState();
}

class _BloodHomeScreenState extends ConsumerState<BloodHomeScreen> with TickerProviderStateMixin {
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this, duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final l = L(lang);
    final stats = ref.watch(bloodDashboardStatsProvider);
    final recent = ref.watch(recentTransactionsProvider);

    return Scaffold(
      backgroundColor: context.bgPrimary,
      body: CustomScrollView(
        slivers: [
          // ── Compact Sticky Header ─────────────────────────
          SliverAppBar(
            expandedHeight: 0,
            toolbarHeight: 56,
            pinned: true,
            backgroundColor: context.bgPrimary,
            surfaceTintColor: Colors.transparent,
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: context.textPrimary, size: 22),
              onPressed: () => context.go('/home'),
            ),
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.bloodtype_rounded, color: AppColors.bloodPrimary, size: 20),
                const SizedBox(width: 8),
                Text(l.t('Blood Network', 'இரத்த வலையமைப்பு'),
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: context.textPrimary, letterSpacing: -0.3),
                ),
                const SizedBox(width: 8),
                AnimatedBuilder(
                  animation: _pulseController,
                  builder: (_, __) => Container(
                    width: 8, height: 8,
                    decoration: BoxDecoration(
                      color: AppColors.urgencyRoutine.withOpacity((0.4 + _pulseController.value * 0.6).clamp(0.0, 1.0)),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
            centerTitle: true,
          ),

          // ── Stats Grid ───────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: stats.when(
                loading: () => _statsGridSkeleton(),
                error: (_, __) => _glassCard(context, child: Center(child: Text('Failed to load stats', style: TextStyle(color: context.textSecondary)))),
                data: (s) => _buildStatsGrid(s),
              ),
            ),
          ),

          // ── Quick Actions ────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.t('Quick Actions', 'விரைவு செயல்கள்'),
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: context.textPrimary)),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: _actionCard(
                      icon: Icons.emergency_outlined,
                      label: l.t('SOS Request', 'SOS கோரிக்கை'),
                      color: AppColors.urgencyCritical,
                      onTap: () => context.go('/blood/request'),
                    )),
                    const SizedBox(width: 12),
                    Expanded(child: _actionCard(
                      icon: Icons.volunteer_activism_outlined,
                      label: l.t('Register Donor', 'தானியாளர் பதிவு'),
                      color: AppColors.urgencyRoutine,
                      onTap: () => context.go('/blood/register'),
                    )),
                  ]),
                ],
              ),
            ),
          ),

          // ── Blood Group Distribution ─────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: stats.when(
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
                data: (s) => _buildBloodGroupChart(s, l),
              ),
            ),
          ),

          // ── Recent Transactions ──────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Text(l.t('Recent Activity', 'சமீபத்திய செயல்பாடு'),
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: context.textPrimary)),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: recent.when(
                loading: () => _recentSkeleton(),
                error: (_, __) => _glassCard(context, child: Center(child: Text('No activity yet', style: TextStyle(color: context.textSecondary)))),
                data: (txns) => txns.isEmpty
                  ? _glassCard(context, child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(children: [
                        Icon(Icons.history, size: 40, color: context.textHint),
                        const SizedBox(height: 8),
                        Text(l.t('No requests yet', 'இன்னும் கோரிக்கைகள் இல்லை'),
                          style: TextStyle(color: context.textTertiary)),
                      ]),
                    ))
                  : Column(children: txns.take(5).map((t) => _recentTxnCard(t)).toList()),
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 80)),
        ],
      ),
    );
  }

  Widget _buildStatsGrid(BloodDashboardStats s) {
    return _glassCard(context, 
      padding: const EdgeInsets.all(20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _statTile(context, 'Donors', '${s.totalDonors}', icon: Icons.people_outline),
          _statTile(context, 'Lives Saved', '${s.totalLivesSaved}', icon: Icons.favorite_outline, valueColor: AppColors.urgencyCritical),
          _statTile(context, 'Active', '${s.activeRequests}', icon: Icons.emergency_outlined, valueColor: AppColors.urgencyUrgent),
          _statTile(context, 'Avg Time', '${s.avgResponseMins}m', icon: Icons.timer_outlined, valueColor: AppColors.urgencyRoutine),
        ],
      ),
    );
  }

  Widget _statsGridSkeleton() {
    return _glassCard(context, 
      padding: const EdgeInsets.all(20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(4, (_) =>
          Column(children: [
            Container(width: 20, height: 20, decoration: BoxDecoration(color: context.borderSubtle, borderRadius: BorderRadius.circular(4))),
            const SizedBox(height: 8),
            Container(width: 30, height: 22, decoration: BoxDecoration(color: context.borderSubtle, borderRadius: BorderRadius.circular(4))),
            const SizedBox(height: 4),
            Container(width: 50, height: 11, decoration: BoxDecoration(color: context.overlayMedium, borderRadius: BorderRadius.circular(2))),
          ]),
        ),
      ),
    );
  }

  Widget _recentSkeleton() {
    return Column(children: List.generate(3, (_) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: _glassCard(context, 
          child: Row(children: [
            Container(width: 40, height: 40, decoration: BoxDecoration(color: context.borderSubtle, borderRadius: BorderRadius.circular(8))),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(width: 100, height: 14, decoration: BoxDecoration(color: context.borderSubtle, borderRadius: BorderRadius.circular(3))),
              const SizedBox(height: 6),
              Container(width: 150, height: 11, decoration: BoxDecoration(color: context.overlayMedium, borderRadius: BorderRadius.circular(2))),
            ])),
          ]),
        ),
      ),
    ));
  }

  Widget _actionCard({required IconData icon, required String label, required Color color, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.25)),
        ),
        child: Column(children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: color.withOpacity(0.2), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 12),
          Text(label,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color),
            textAlign: TextAlign.center,
          ),
        ]),
      ),
    );
  }

  Widget _buildBloodGroupChart(BloodDashboardStats s, L l) {
    if (s.bloodGroupDistribution.isEmpty) return const SizedBox.shrink();

    final groups = ['O+', 'O-', 'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-'];
    final maxCount = s.bloodGroupDistribution.values.fold(0, (a, b) => a > b ? a : b);

    return _glassCard(context, 
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.t('Donor Distribution', 'தானியாளர் விநியோகம்'),
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: context.textPrimary)),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: groups.map((g) {
              final count = s.bloodGroupDistribution[g] ?? 0;
              final fraction = maxCount > 0 ? count / maxCount : 0.0;
              return Column(
                children: [
                  SizedBox(
                    height: 60,
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        width: 22,
                        height: 60 * fraction + 4,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter, end: Alignment.topCenter,
                            colors: [AppColors.bloodPrimary, AppColors.bloodPrimary.withOpacity(0.4)],
                          ),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(g, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: context.textSecondary)),
                  Text('$count', style: TextStyle(fontSize: 9, color: context.textTertiary)),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _recentTxnCard(Map<String, dynamic> t) {
    final id = t['id'] as String? ?? '';
    final bg = t['blood_group'] as String? ?? '';
    final urgency = t['urgency'] as String? ?? '';
    final status = t['status'] as String? ?? '';
    final hospital = t['hospital_name'] as String? ?? 'Unknown';
    final matched = t['donors_matched'] as int? ?? 0;
    final isActive = status == 'searching' || status == 'notified';

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GestureDetector(
        onTap: id.isNotEmpty ? () => context.go('/blood/track?request_id=$id') : null,
        child: _glassCard(context, 
          child: Row(children: [
            Container(
              width: 42, height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _urgencyColor(urgency).withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(bg, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _urgencyColor(urgency))),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(hospital, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.textPrimary), overflow: TextOverflow.ellipsis),
                const SizedBox(height: 3),
                Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: _statusColor(context, status).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      if (isActive) ...[
                        Container(width: 6, height: 6, decoration: BoxDecoration(
                          color: _statusColor(context, status), shape: BoxShape.circle)),
                        const SizedBox(width: 4),
                      ],
                      Text(_statusLabel(status), style: TextStyle(fontSize: 10, color: _statusColor(context, status), fontWeight: FontWeight.w600)),
                    ]),
                  ),
                  const SizedBox(width: 8),
                  Text('$matched donors', style: TextStyle(fontSize: 11, color: context.textTertiary)),
                ]),
              ],
            )),
            Icon(Icons.chevron_right, color: context.textHint, size: 20),
          ]),
        ),
      ),
    );
  }
}


// ═══════════════════════════════════════════════════════════
// 2. SOS BLOOD REQUEST
// ═══════════════════════════════════════════════════════════

class BloodRequestScreen extends ConsumerStatefulWidget {
  const BloodRequestScreen({super.key});
  @override
  ConsumerState<BloodRequestScreen> createState() => _BloodRequestScreenState();
}

class _BloodRequestScreenState extends ConsumerState<BloodRequestScreen> {
  String _selectedGroup = 'O+';
  String _urgency = 'critical';
  int _units = 1;
  final _hospitalCtrl = TextEditingController();
  final _patientCtrl = TextEditingController();
  bool _isLoading = false;
  String _address = '';
  String _district = '';
  bool _fetchingAddress = true;
  Position? _cachedPosition;
  int _nearbyDonorCount = 0;
  bool _fetchingDonors = false;

  final _bloodGroups = ['A+', 'A-', 'B+', 'B-', 'O+', 'O-', 'AB+', 'AB-'];

  bool get _isFormValid =>
    _hospitalCtrl.text.trim().isNotEmpty &&
    _patientCtrl.text.trim().isNotEmpty &&
    _cachedPosition != null;

  @override
  void initState() {
    super.initState();
    _hospitalCtrl.addListener(() => setState(() {}));
    _patientCtrl.addListener(() => setState(() {}));
    _fetchAddress();
  }

  Future<void> _fetchAddress() async {
    final pos = await _getLocation();
    if (pos != null && mounted) {
      _cachedPosition = pos;
      final geo = await _reverseGeocode(pos.latitude, pos.longitude);
      if (mounted) {
        setState(() {
          _address = geo['address'] ?? '';
          _district = geo['district'] ?? '';
          _fetchingAddress = false;
        });
      }
      _fetchNearbyDonors();
    } else if (mounted) {
      setState(() => _fetchingAddress = false);
    }
  }

  Future<void> _fetchNearbyDonors() async {
    if (_cachedPosition == null) return;
    setState(() => _fetchingDonors = true);
    try {
      final count = await ref.read(bloodRepositoryProvider).getNearbyDonorCount(
        lat: _cachedPosition!.latitude,
        lng: _cachedPosition!.longitude,
        bloodGroup: _selectedGroup,
      );
      if (mounted) setState(() { _nearbyDonorCount = count; _fetchingDonors = false; });
    } catch (_) {
      if (mounted) setState(() => _fetchingDonors = false);
    }
  }

  @override
  void dispose() {
    _hospitalCtrl.dispose();
    _patientCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitRequest() async {
    debugPrint('[SOS] Starting SOS request...');
    setState(() => _isLoading = true);
    HapticFeedback.heavyImpact();

    final pos = _cachedPosition ?? await _getLocation();
    if (pos == null) {
      debugPrint('[SOS] No position available');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location access required for matching')),
        );
        setState(() => _isLoading = false);
      }
      return;
    }
    debugPrint('[SOS] Position: ${pos.latitude}, ${pos.longitude}');
    debugPrint('[SOS] Blood: $_selectedGroup, Units: $_units, Urgency: $_urgency');

    await ref.read(bloodNotifierProvider.notifier).createRequest(
      bloodGroup: _selectedGroup,
      units: _units, lat: pos.latitude, lng: pos.longitude,
      urgency: _urgency,
      hospitalName: _hospitalCtrl.text.trim(),
      patientName: _patientCtrl.text.trim(),
      district: _district.isNotEmpty ? _district : null,
      address: _address.isNotEmpty ? _address : null,
    );

    if (mounted) {
      setState(() => _isLoading = false);
      final result = ref.read(bloodNotifierProvider);
      result.when(
        data: (r) {
          if (r != null) {
            debugPrint('[SOS] ✅ Navigating to track: ${r.requestId}');
            context.go('/blood/track?request_id=${r.requestId}');
          } else {
            debugPrint('[SOS] ✅ Broadcast sent');
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('✅ SOS broadcast sent!'), backgroundColor: Colors.green),
            );
            context.pop();
          }
        },
        error: (e, st) {
          String errMsg = 'SOS failed';
          if (e is DioException && e.response?.data != null) {
            final d = e.response!.data;
            if (d is Map && d['error'] != null) errMsg = d['error'].toString();
          }
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(errMsg), backgroundColor: Colors.red.withOpacity(0.9), duration: const Duration(seconds: 5)),
          );
        },
        loading: () {},
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final l = L(lang);

    return Scaffold(
      backgroundColor: context.bgPrimary,
      appBar: AppBar(
        backgroundColor: context.bgPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        toolbarHeight: 48,
        leading: IconButton(icon: Icon(Icons.close, color: context.textPrimary, size: 22), onPressed: () => context.pop()),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.emergency_rounded, color: AppColors.urgencyCritical, size: 18),
            const SizedBox(width: 8),
            Text(l.t('Emergency Blood Request', 'அவசர இரத்த கோரிக்கை'), style: TextStyle(color: context.textPrimary, fontSize: 15, fontWeight: FontWeight.w700, letterSpacing: -0.3),
              maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Icon(Icons.emergency, color: AppColors.urgencyCritical.withOpacity(0.6), size: 20),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── 1. Patient Blood Group ─────────────────
            _glassCard(context, 
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Icon(Icons.water_drop, color: AppColors.bloodPrimary, size: 18),
                    const SizedBox(width: 8),
                    Text(l.t('Patient Blood Group', 'நோயாளி இரத்த வகை'),
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: context.textPrimary)),
                  ]),
                  const SizedBox(height: 12),
                  GridView.count(
                    crossAxisCount: 4,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 6, crossAxisSpacing: 6,
                    childAspectRatio: 2.8,
                    children: _bloodGroups.map((g) {
                      final selected = _selectedGroup == g;
                      return GestureDetector(
                        onTap: () { setState(() => _selectedGroup = g); _fetchNearbyDonors(); },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: selected ? AppColors.bloodPrimary.withOpacity(0.2) : context.overlayLight,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: selected ? AppColors.bloodPrimary : context.borderSubtle,
                              width: selected ? 2 : 1,
                            ),
                          ),
                          child: Text(g,
                            style: TextStyle(
                              fontSize: 14, fontWeight: FontWeight.bold,
                              color: selected ? AppColors.bloodPrimary : context.textSecondary,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // ── 2. Urgency Level ───────────────────────
            _glassCard(context, 
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.t('Urgency Level', 'அவசர நிலை'),
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: context.textPrimary)),
                  const SizedBox(height: 12),
                  Row(children: [
                    _urgencyCard('critical', '🔴', l.t('Critical', 'மிக அவசரம்'), l.t('< 30 min', '< 30 நிமி')),
                    const SizedBox(width: 8),
                    _urgencyCard('urgent', '🟡', l.t('Urgent', 'அவசரம்'), l.t('< 2 hrs', '< 2 மணி')),
                    const SizedBox(width: 8),
                    _urgencyCard('routine', '🟢', l.t('Routine', 'வழக்கம்'), l.t('< 24 hrs', '< 24 மணி')),
                  ]),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // ── 3. Units Required ──────────────────────
            _glassCard(context, 
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.t('Units Required', 'தேவையான யூனிட்கள்'),
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: context.textPrimary)),
                  const SizedBox(height: 12),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    _unitButton(Icons.remove, () { if (_units > 1) setState(() => _units--); }),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: Column(children: [
                        Text('$_units', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: context.textPrimary)),
                        Text(l.t('units', 'யூனிட்கள்'), style: TextStyle(fontSize: 11, color: context.textTertiary)),
                      ]),
                    ),
                    _unitButton(Icons.add, () { if (_units < 10) setState(() => _units++); }),
                  ]),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // ── 4. Hospital Name (Required) ────────────
            _glassCard(context, 
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(Icons.local_hospital_outlined, color: context.textSecondary, size: 18),
                  const SizedBox(width: 8),
                  Text(l.t('Hospital Name', 'மருத்துவமனை பெயர்'),
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.textPrimary)),
                  const SizedBox(width: 4),
                  Text('*', style: TextStyle(fontSize: 14, color: AppColors.urgencyCritical, fontWeight: FontWeight.bold)),
                ]),
                const SizedBox(height: 8),
                TextField(
                  controller: _hospitalCtrl,
                  style: TextStyle(color: context.textPrimary, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: l.t('Govt General Hospital', 'அரசு பொது மருத்துவமனை'),
                    hintStyle: TextStyle(color: context.textHint, fontSize: 13),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                    filled: true,
                    fillColor: context.overlayLight,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: context.borderSubtle)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: context.borderSubtle)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.bloodPrimary)),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 10),

            // ── 5. Patient Name (Required) ─────────────
            _glassCard(context, 
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(Icons.person_outline, color: context.textSecondary, size: 18),
                  const SizedBox(width: 8),
                  Text(l.t('Patient Name', 'நோயாளி பெயர்'),
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.textPrimary)),
                  const SizedBox(width: 4),
                  Text('*', style: TextStyle(fontSize: 14, color: AppColors.urgencyCritical, fontWeight: FontWeight.bold)),
                ]),
                const SizedBox(height: 8),
                TextField(
                  controller: _patientCtrl,
                  style: TextStyle(color: context.textPrimary, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: l.t('Enter patient name', 'நோயாளி பெயரை உள்ளிடவும்'),
                    hintStyle: TextStyle(color: context.textHint, fontSize: 13),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                    filled: true,
                    fillColor: context.overlayLight,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: context.borderSubtle)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: context.borderSubtle)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.bloodPrimary)),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 10),

            // ── 6. Location Card with Coordinates ──────
            _glassCard(context, 
              color: _cachedPosition != null && !_fetchingAddress
                ? Colors.green.withOpacity(0.08)
                : Colors.blue.withOpacity(0.08),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: (_cachedPosition != null && !_fetchingAddress ? Colors.green : Colors.blue).withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: _fetchingAddress
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.blue))
                    : Icon(_cachedPosition != null ? Icons.check_circle : Icons.location_on,
                        color: _cachedPosition != null ? Colors.green : Colors.blue, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Icon(_cachedPosition != null && !_fetchingAddress ? Icons.check_circle : Icons.location_searching,
                        color: _cachedPosition != null && !_fetchingAddress ? Colors.green : Colors.blue, size: 14),
                      const SizedBox(width: 6),
                      Text(
                        _fetchingAddress ? l.t('Detecting...', 'கண்டறிகிறது...')
                          : _cachedPosition != null ? l.t('Location Acquired', 'இருப்பிடம் பெறப்பட்டது')
                          : l.t('Location unavailable', 'இருப்பிடம் கிடைக்கவில்லை'),
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                          color: _cachedPosition != null && !_fetchingAddress ? Colors.green : context.textSecondary),
                      ),
                    ]),
                    if (_cachedPosition != null && !_fetchingAddress) ...[
                      const SizedBox(height: 4),
                      Text('${_cachedPosition!.latitude.toStringAsFixed(4)}°N, ${_cachedPosition!.longitude.toStringAsFixed(4)}°E',
                        style: TextStyle(fontSize: 11, color: context.textTertiary, fontFamily: 'monospace')),
                      if (_address.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(_address, style: TextStyle(fontSize: 12, color: context.textSecondary),
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                      ],
                    ],
                  ]),
                ),
                if (!_fetchingAddress)
                  IconButton(
                    icon: Icon(Icons.refresh, color: context.textTertiary, size: 20),
                    onPressed: () { setState(() => _fetchingAddress = true); _fetchAddress(); },
                  ),
              ]),
            ),
            const SizedBox(height: 10),

            // ── 7. Estimated Donors Card (DB-driven) ──
            _glassCard(context, 
              color: Colors.purple.withOpacity(0.06),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.purple.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: _fetchingDonors
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.purpleAccent))
                    : Icon(Icons.search, color: Colors.purpleAccent, size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    _fetchingDonors
                      ? l.t('Searching for donors...', 'தானியாளர்களைத் தேடுகிறது...')
                      : l.t('Estimated: ~$_nearbyDonorCount donors nearby', 'மதிப்பீடு: ~$_nearbyDonorCount தானியாளர்கள் அருகில்'),
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: context.textSecondary)),
                  Text(l.t('within 15km radius', '15கிமீ சுற்றளவில்'),
                    style: TextStyle(fontSize: 11, color: context.textTertiary)),
                ])),
              ]),
            ),

            const SizedBox(height: 24),

            // ── 8. Broadcast SOS Button ────────────────
            SizedBox(
              width: double.infinity, height: 56,
              child: ElevatedButton(
                onPressed: (_isLoading || !_isFormValid) ? null : _submitRequest,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.urgencyCritical,
                  disabledBackgroundColor: AppColors.urgencyCritical.withOpacity(0.4),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 4,
                  shadowColor: AppColors.urgencyCritical.withOpacity(0.4),
                ),
                child: _isLoading
                  ? SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, color: context.textPrimary))
                  : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.emergency, color: context.textPrimary, size: 22),
                      const SizedBox(width: 10),
                      Text(l.t('BROADCAST SOS TO ALL DONORS', 'அனைத்து தானியாளர்களுக்கும் SOS'),
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                    ]),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _urgencyCard(String value, String emoji, String label, String timeLabel) {
    final selected = _urgency == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _urgency = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? _urgencyColor(value).withOpacity(0.2) : context.overlayLight,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? _urgencyColor(value) : context.borderSubtle,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(children: [
            Text(emoji, style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 4),
            Text(label,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700,
                color: selected ? _urgencyColor(value) : context.textTertiary)),
            const SizedBox(height: 2),
            Text(timeLabel,
              style: TextStyle(fontSize: 10, color: selected ? _urgencyColor(value).withOpacity(0.7) : context.textHint)),
          ]),
        ),
      ),
    );
  }

  Widget _unitButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48, height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: context.overlayMedium,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: context.borderSubtle),
        ),
        child: Icon(icon, color: context.textSecondary),
      ),
    );
  }
}


// ═══════════════════════════════════════════════════════════
// 3. DONOR REGISTRATION
// ═══════════════════════════════════════════════════════════

class DonorRegisterScreen extends ConsumerStatefulWidget {
  const DonorRegisterScreen({super.key});
  @override
  ConsumerState<DonorRegisterScreen> createState() => _DonorRegisterScreenState();
}

class _DonorRegisterScreenState extends ConsumerState<DonorRegisterScreen> {
  // ── State ──────────────────────────────────────────────────
  String _selectedGroup = 'O+';
  double _travelDistance = 15;
  bool _isLoading = false;
  bool _isAvailable = true;
  DateTime? _lastDonationDate;
  final _phoneCtrl = TextEditingController();
  final _bloodGroups = ['A+', 'A-', 'B+', 'B-', 'O+', 'O-', 'AB+', 'AB-'];
  String _address = '';
  String _district = '';
  bool _fetchingAddress = true;
  Position? _cachedPosition;

  // ── Profile state (post-registration) ─────────────────────
  bool _checkingProfile = true;
  DonorProfile? _profile;
  bool _isEditMode = false;
  List<RequestHistoryItem> _requestHistory = [];

  bool get _formValid => _phoneCtrl.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _phoneCtrl.addListener(() => setState(() {}));
    _checkDonorStatus();
    _fetchAddress();
  }

  Future<void> _checkDonorStatus() async {
    try {
      final profile = await ref.read(bloodRepositoryProvider).getDonorProfile();
      if (mounted) {
        setState(() {
          _profile = profile;
          _checkingProfile = false;
          // Pre-fill form if editing
          _selectedGroup = profile.bloodGroup;
          _travelDistance = profile.maxTravelKm;
          _isAvailable = profile.isAvailable;
          if (profile.contactPhone != null) _phoneCtrl.text = profile.contactPhone!;
        });
      }
      // Fetch request history from DB
      try {
        final history = await ref.read(bloodRepositoryProvider).getRequestHistory(limit: 10);
        if (mounted) setState(() => _requestHistory = history);
      } catch (_) {}
    } catch (_) {
      // 404 = not registered yet
      if (mounted) setState(() => _checkingProfile = false);
    }
  }

  Future<void> _fetchAddress() async {
    final pos = await _getLocation();
    if (pos != null && mounted) {
      _cachedPosition = pos;
      final geo = await _reverseGeocode(pos.latitude, pos.longitude);
      if (mounted) {
        setState(() {
          _address = geo['address'] ?? '';
          _district = geo['district'] ?? '';
          _fetchingAddress = false;
        });
      }
    } else if (mounted) {
      setState(() => _fetchingAddress = false);
    }
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    debugPrint('[REGISTER] Starting registration...');
    setState(() => _isLoading = true);
    final pos = _cachedPosition ?? await _getLocation();
    if (pos == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location access required for donor matching')),
        );
        setState(() => _isLoading = false);
      }
      return;
    }

    try {
      await ref.read(bloodRepositoryProvider).registerDonor(
        bloodGroup: _selectedGroup,
        lat: pos.latitude, lng: pos.longitude,
        contactPhone: _phoneCtrl.text.trim().isNotEmpty ? _phoneCtrl.text.trim() : null,
        maxTravelKm: _travelDistance,
        district: _district.isNotEmpty ? _district : null,
        address: _address.isNotEmpty ? _address : null,
        lastDonationDate: _lastDonationDate != null
          ? '${_lastDonationDate!.year}-${_lastDonationDate!.month.toString().padLeft(2, '0')}-${_lastDonationDate!.day.toString().padLeft(2, '0')}'
          : null,
      );
      debugPrint('[REGISTER] ✅ Success!');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_profile != null ? '✅ Profile updated!' : '✅ Registered as donor!'),
            backgroundColor: AppColors.urgencyRoutine.withOpacity(0.9),
          ),
        );
        // Refresh profile
        _isEditMode = false;
        await _checkDonorStatus();
      }
    } catch (e) {
      String errMsg = 'Registration failed';
      if (e is DioException && e.response?.data != null) {
        final d = e.response!.data;
        if (d is Map && d['error'] != null) errMsg = d['error'].toString();
      }
      debugPrint('[REGISTER] ❌ Error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errMsg),
            backgroundColor: Colors.red.withOpacity(0.9),
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final l = L(lang);

    if (_checkingProfile) {
      return Scaffold(
        backgroundColor: context.bgPrimary,
        appBar: AppBar(backgroundColor: context.bgPrimary, surfaceTintColor: Colors.transparent, elevation: 0, toolbarHeight: 48,
          leading: IconButton(icon: Icon(Icons.close, color: context.textPrimary, size: 22), onPressed: () => context.pop())),
        body: const Center(child: CircularProgressIndicator(color: AppColors.bloodPrimary)),
      );
    }

    // If registered and NOT editing → show profile view
    if (_profile != null && !_isEditMode) {
      return _buildProfileView(l);
    }

    return _buildRegistrationForm(l);
  }

  // ═══════════════════════════════════════════════════════════
  // REGISTRATION FORM
  // ═══════════════════════════════════════════════════════════
  Widget _buildRegistrationForm(L l) {
    return Scaffold(
      backgroundColor: context.bgPrimary,
      appBar: AppBar(
        backgroundColor: context.bgPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        toolbarHeight: 48,
        leading: IconButton(icon: Icon(Icons.close, color: context.textPrimary, size: 22), onPressed: () {
          if (_isEditMode) { setState(() => _isEditMode = false); } else { context.pop(); }
        }),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.volunteer_activism_rounded, color: AppColors.urgencyRoutine, size: 18),
            const SizedBox(width: 8),
            Text(_isEditMode ? l.t('Edit Profile', 'சுயவிவரம் திருத்து') : l.t('Become a Donor', 'தானியாளர்'),
              style: TextStyle(color: context.textPrimary, fontSize: 15, fontWeight: FontWeight.w700, letterSpacing: -0.3),
              maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Live Address Card ────────────────────
            _glassCard(context, 
              color: Colors.blue.withOpacity(0.08),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: Colors.blue.withOpacity(0.2), shape: BoxShape.circle),
                  child: _fetchingAddress
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.blue))
                    : Icon(Icons.location_on, color: Colors.blue, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(l.t('Your Location', 'உங்கள் இருப்பிடம்'), style: TextStyle(fontSize: 11, color: context.textSecondary)),
                    const SizedBox(height: 2),
                    Text(
                      _fetchingAddress
                        ? l.t('Detecting...', 'கண்டறிகிறது...')
                        : (_address.isNotEmpty ? _address : l.t('Tap refresh to detect', 'புதுப்பிக்க தட்டவும்')),
                      style: TextStyle(fontSize: 13, color: context.textPrimary, fontWeight: FontWeight.w500),
                      maxLines: 2, overflow: TextOverflow.ellipsis,
                    ),
                  ]),
                ),
                if (!_fetchingAddress)
                  IconButton(icon: Icon(Icons.refresh, color: context.textTertiary, size: 20),
                    onPressed: () { setState(() => _fetchingAddress = true); _fetchAddress(); }),
              ]),
            ),
            const SizedBox(height: 10),

            // ── Blood Group Grid ─────────────────────
            _glassCard(context, 
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.t('Your Blood Group', 'உங்கள் இரத்த வகை'),
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: context.textPrimary)),
                  const SizedBox(height: 12),
                  GridView.count(
                    crossAxisCount: 4, shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 6, crossAxisSpacing: 6,
                    childAspectRatio: 2.8,
                    children: _bloodGroups.map((g) {
                      final selected = _selectedGroup == g;
                      return GestureDetector(
                        onTap: () => setState(() => _selectedGroup = g),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: selected ? AppColors.bloodPrimary.withOpacity(0.2) : context.overlayLight,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: selected ? AppColors.bloodPrimary : context.borderSubtle, width: selected ? 2 : 1),
                          ),
                          child: Text(g, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold,
                            color: selected ? AppColors.bloodPrimary : context.textSecondary)),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // ── Emergency Contact Phone (Required) ──
            _glassCard(context, 
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.t('Emergency Contact Phone *', 'அவசர தொடர்பு எண் *'),
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.textPrimary)),
                const SizedBox(height: 8),
                TextField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  style: TextStyle(color: context.textPrimary, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: l.t('+91 98765 43210', '+91 98765 43210'),
                    hintStyle: TextStyle(color: context.textHint, fontSize: 13),
                    prefixIcon: Icon(Icons.phone_outlined, color: context.textTertiary, size: 20),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 10),

            // ── Last Donation Date ───────────────────
            _glassCard(context, 
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.t('Last Donation Date', 'கடைசி தானம் தேதி'),
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.textPrimary)),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context, initialDate: _lastDonationDate ?? DateTime.now().subtract(const Duration(days: 90)),
                      firstDate: DateTime(2020), lastDate: DateTime.now(),
                      builder: (ctx, child) => Theme(data: ThemeData.dark().copyWith(
                        colorScheme: ColorScheme.dark(primary: AppColors.bloodPrimary, surface: context.bgPrimary)),
                        child: child!),
                    );
                    if (picked != null) setState(() => _lastDonationDate = picked);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    decoration: BoxDecoration(
                      color: context.overlayLight,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: context.borderSubtle),
                    ),
                    child: Row(children: [
                      Icon(Icons.calendar_today_outlined, color: context.textTertiary, size: 18),
                      const SizedBox(width: 10),
                      Text(
                        _lastDonationDate != null
                          ? '${_lastDonationDate!.day} ${['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][_lastDonationDate!.month - 1]} ${_lastDonationDate!.year}'
                          : l.t('Tap to select', 'தேர்வு செய்ய தட்டவும்'),
                        style: TextStyle(fontSize: 13, color: _lastDonationDate != null ? context.textPrimary : context.textTertiary),
                      ),
                    ]),
                  ),
                ),
                if (_lastDonationDate != null) ...[
                  const SizedBox(height: 6),
                  Row(children: [
                    Icon(
                      DateTime.now().difference(_lastDonationDate!).inDays >= 90 ? Icons.check_circle : Icons.info_outline,
                      size: 14,
                      color: DateTime.now().difference(_lastDonationDate!).inDays >= 90 ? AppColors.urgencyRoutine : Colors.amber,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      DateTime.now().difference(_lastDonationDate!).inDays >= 90
                        ? l.t('Eligible to donate', 'தானம் செய்ய தகுதியுள்ளது')
                        : l.t('90-day cooldown required', '90 நாள் காத்திருப்பு தேவை'),
                      style: TextStyle(fontSize: 11, color: DateTime.now().difference(_lastDonationDate!).inDays >= 90 ? AppColors.urgencyRoutine : Colors.amber),
                    ),
                  ]),
                ],
              ]),
            ),
            const SizedBox(height: 10),

            // ── Travel Distance ──────────────────────
            _glassCard(context, 
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.t('Max Travel Distance', 'அதிகபட்ச பயண தூரம்'),
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.textPrimary)),
                const SizedBox(height: 8),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('${_travelDistance.round()} km', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: context.textPrimary)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: AppColors.bloodPrimary.withOpacity(0.15), borderRadius: BorderRadius.circular(6)),
                    child: Text(
                      _travelDistance <= 10 ? 'Nearby' : _travelDistance <= 25 ? 'Medium' : 'Far',
                      style: const TextStyle(fontSize: 11, color: AppColors.bloodPrimary, fontWeight: FontWeight.w600),
                    ),
                  ),
                ]),
                Slider(
                  value: _travelDistance, min: 5, max: 50, divisions: 9,
                  activeColor: AppColors.bloodPrimary,
                  inactiveColor: context.borderSubtle,
                  onChanged: (v) => setState(() => _travelDistance = v),
                ),
              ]),
            ),
            const SizedBox(height: 10),

            // ── Availability Toggle ──────────────────
            _glassCard(context, 
              child: Row(children: [
                Icon(Icons.check_circle_outline, color: AppColors.urgencyRoutine, size: 20),
                const SizedBox(width: 10),
                Expanded(child: Text(l.t('Available to donate now', 'இப்போது தானம் செய்ய தயார்'),
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: context.textPrimary))),
                Switch(
                  value: _isAvailable,
                  activeThumbColor: AppColors.urgencyRoutine,
                  onChanged: (v) => setState(() => _isAvailable = v),
                ),
              ]),
            ),
            const SizedBox(height: 20),

            // ── Register / Update Button ─────────────
            SizedBox(
              width: double.infinity, height: 56,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: _formValid ? 1.0 : 0.4,
                child: ElevatedButton(
                  onPressed: (!_formValid || _isLoading) ? null : _register,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.bloodPrimary,
                    disabledBackgroundColor: AppColors.bloodPrimary.withOpacity(0.3),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: _isLoading
                    ? SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, color: context.textPrimary))
                    : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(Icons.favorite, color: context.textPrimary),
                        const SizedBox(width: 8),
                        Text(_profile != null ? l.t('UPDATE PROFILE', 'சுயவிவரத்தைப் புதுப்பிக்கவும்') : l.t('REGISTER AS DONOR', 'தானியாளராக பதிவு செய்யுங்கள்'),
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, letterSpacing: 1)),
                      ]),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // ── Consent Text ─────────────────────────
            Center(
              child: Text(
                l.t('⚕️ By registering, you agree to be contacted\nduring blood emergencies.',
                     '⚕️ பதிவு செய்வதன் மூலம், இரத்த அவசரநிலைகளின்\nபோது தொடர்பு கொள்ள ஒப்புக்கொள்கிறீர்கள்.'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: context.textHint, height: 1.5),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // DONOR PROFILE VIEW (post-registration)
  // ═══════════════════════════════════════════════════════════
  Widget _buildProfileView(L l) {
    final p = _profile!;
    final s = p.stats;
    final badges = ['bronze', 'silver', 'gold', 'platinum', 'legend'];
    final badgeIcons = ['🥉', '🥈', '🥇', '💎', '🏆'];
    final badgeThresholds = [0, 3, 10, 25, 50];
    final currentBadgeIdx = badges.indexOf(s.badgeLevel).clamp(0, badges.length - 1);

    return Scaffold(
      backgroundColor: context.bgPrimary,
      appBar: AppBar(
        backgroundColor: context.bgPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        toolbarHeight: 48,
        leading: IconButton(icon: Icon(Icons.arrow_back, color: context.textPrimary, size: 22), onPressed: () => context.pop()),
        title: Text(l.t('My Donor Profile', 'எனது தானியாளர் சுயவிவரம்'),
          style: TextStyle(color: context.textPrimary, fontSize: 15, fontWeight: FontWeight.w700, letterSpacing: -0.3)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(Icons.edit_outlined, color: context.textSecondary, size: 20),
            onPressed: () => setState(() => _isEditMode = true),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Hero Card ────────────────────────────
            _glassCard(context, 
              color: AppColors.bloodPrimary.withOpacity(0.06),
              child: Column(children: [
                // Blood Group Badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.bloodPrimary.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.bloodPrimary.withOpacity(0.3)),
                  ),
                  child: Text('🩸 ${p.bloodGroup}', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: context.textPrimary)),
                ),
                const SizedBox(height: 12),
                if (p.district != null)
                  Text(p.district!, style: TextStyle(fontSize: 13, color: context.textSecondary)),
                const SizedBox(height: 8),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.amber.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('${badgeIcons[currentBadgeIdx]} ${badges[currentBadgeIdx].toUpperCase()}',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.amber)),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: (p.isAvailable ? AppColors.urgencyRoutine : Colors.red).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      p.isAvailable ? l.t('🟢 Available', '🟢 கிடைக்கும்') : l.t('🔴 Unavailable', '🔴 கிடைக்காது'),
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                        color: p.isAvailable ? AppColors.urgencyRoutine : Colors.red),
                    ),
                  ),
                ]),
              ]),
            ),
            const SizedBox(height: 14),

            // ── Performance Stats Row 1 ──────────────
            Text(l.t('Performance Stats', 'செயல்திறன் புள்ளிவிவரங்கள்'),
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.textSecondary)),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: _statCard('${s.totalDonations}', l.t('Donations', 'தானங்கள்'))),
              const SizedBox(width: 8),
              Expanded(child: _statCard('${s.livesSaved}', l.t('Lives Saved', 'உயிர்கள்'))),
              const SizedBox(width: 8),
              Expanded(child: _statCard('${s.streakCount} 🔥', l.t('Streak', 'தொடர்'))),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: _statCard('${(s.responseRate * 100).toInt()}%', l.t('Response', 'பதில்'))),
              const SizedBox(width: 8),
              Expanded(child: _statCard(
                s.avgResponseSecs != null ? '${(s.avgResponseSecs! / 60).toStringAsFixed(0)} min' : '—',
                l.t('Avg Time', 'சராசரி'))),
              const SizedBox(width: 8),
              Expanded(child: _statCard('${p.maxTravelKm.round()} km', l.t('Max Travel', 'பயணம்'))),
            ]),
            const SizedBox(height: 14),

            // ── Badge Progress ───────────────────────
            Text(l.t('Badge Progress', 'பேட்ஜ் முன்னேற்றம்'),
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.textSecondary)),
            const SizedBox(height: 8),
            _glassCard(context, 
              child: Column(
                children: List.generate(badges.length, (i) {
                  final achieved = i <= currentBadgeIdx;
                  final isCurrent = i == currentBadgeIdx;
                  final nextThreshold = i < badges.length - 1 ? badgeThresholds[i + 1] : badgeThresholds.last;
                  final progress = achieved ? 1.0 : (s.totalDonations / nextThreshold).clamp(0.0, 1.0);

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(children: [
                      SizedBox(width: 28, child: Text(badgeIcons[i], style: const TextStyle(fontSize: 16))),
                      const SizedBox(width: 8),
                      SizedBox(width: 60, child: Text(badges[i][0].toUpperCase() + badges[i].substring(1),
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                          color: achieved ? context.textPrimary : context.textHint))),
                      const SizedBox(width: 8),
                      if (achieved)
                        Icon(Icons.check_circle, size: 16, color: AppColors.urgencyRoutine)
                      else
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: progress,
                              backgroundColor: context.overlayLight,
                              valueColor: const AlwaysStoppedAnimation(AppColors.bloodPrimary),
                              minHeight: 6,
                            ),
                          ),
                        ),
                      if (!achieved) ...[
                        const SizedBox(width: 8),
                        Text('${nextThreshold - s.totalDonations} left', style: TextStyle(fontSize: 10, color: context.textHint)),
                      ],
                      if (isCurrent) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: AppColors.bloodPrimary.withOpacity(0.2), borderRadius: BorderRadius.circular(4)),
                          child: Text('YOU', style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: AppColors.bloodPrimary)),
                        ),
                      ],
                    ]),
                  );
                }),
              ),
            ),
            const SizedBox(height: 14),

            // ── Recent Activity (DB-driven) ─────────────
            Text(l.t('Recent SOS Requests', 'சமீபத்திய SOS கோரிக்கைகள்'),
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.textSecondary)),
            const SizedBox(height: 8),
            if (_requestHistory.isEmpty)
              _glassCard(context, 
                child: Center(
                  child: Column(children: [
                    Icon(Icons.history, color: context.textHint, size: 32),
                    const SizedBox(height: 8),
                    Text(l.t('No SOS requests yet', 'இன்னும் SOS கோரிக்கைகள் இல்லை'),
                      style: TextStyle(fontSize: 13, color: context.textHint)),
                  ]),
                ),
              )
            else
              ..._requestHistory.take(5).map((item) {
                final isActive = item.status == 'searching' || item.status == 'notified';
                final isFulfilled = item.status == 'fulfilled' || item.status == 'donor_found';
                final statusColor = isActive ? AppColors.urgencyCritical
                  : isFulfilled ? AppColors.urgencyRoutine
                  : AppColors.urgencyUrgent;
                final statusLabel = isActive ? l.t('LIVE', 'நேரடி')
                  : isFulfilled ? l.t('Fulfilled', 'நிறைவேற்றப்பட்டது')
                  : item.status == 'expired' ? l.t('Expired', 'காலாவதி')
                  : l.t('Cancelled', 'ரத்து');
                final urgencyEmoji = item.urgency == 'critical' ? '🔴' : item.urgency == 'urgent' ? '🟡' : '🟢';

                // Format time ago
                final created = DateTime.tryParse(item.createdAt);
                String timeAgo = '';
                if (created != null) {
                  final diff = DateTime.now().difference(created);
                  if (diff.inMinutes < 60) timeAgo = '${diff.inMinutes}m ago';
                  else if (diff.inHours < 24) timeAgo = '${diff.inHours}h ago';
                  else timeAgo = '${diff.inDays}d ago';
                }

                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: GestureDetector(
                    onTap: () => context.go('/blood/track?request_id=${item.id}'),
                    child: _glassCard(context, 
                      padding: const EdgeInsets.all(12),
                      child: Row(children: [
                        // Blood group badge
                        Container(
                          width: 40, height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.bloodPrimary.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(item.bloodGroup,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.bloodPrimary)),
                        ),
                        const SizedBox(width: 10),
                        // Details
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Text('$urgencyEmoji ${item.hospitalName ?? l.t('SOS Request', 'SOS கோரிக்கை')}',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: context.textPrimary)),
                          ]),
                          const SizedBox(height: 3),
                          Row(children: [
                            Text('${item.donorsAccepted}/${item.donorsNotified} ${l.t('donors', 'தானியாளர்கள்')}',
                              style: TextStyle(fontSize: 11, color: context.textTertiary)),
                            const SizedBox(width: 8),
                            Text('• $timeAgo', style: TextStyle(fontSize: 11, color: context.textHint)),
                          ]),
                        ])),
                        // Status badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: statusColor.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            if (isActive) ...[
                              Container(width: 6, height: 6, decoration: BoxDecoration(
                                color: statusColor, shape: BoxShape.circle)),
                              const SizedBox(width: 4),
                            ],
                            Text(statusLabel,
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: statusColor)),
                          ]),
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.chevron_right, color: context.textHint, size: 18),
                      ]),
                    ),
                  ),
                );
              }),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _statCard(String value, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: context.overlayLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.overlayLight),
      ),
      child: Column(children: [
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: context.textPrimary)),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 10, color: context.textTertiary)),
      ]),
    );
  }
}


// ═══════════════════════════════════════════════════════════
// 4. SOS TRACKING SCREEN
// ═══════════════════════════════════════════════════════════

class BloodTrackScreen extends ConsumerStatefulWidget {
  final String requestId;
  const BloodTrackScreen({super.key, required this.requestId});
  @override
  ConsumerState<BloodTrackScreen> createState() => _BloodTrackScreenState();
}

class _BloodTrackScreenState extends ConsumerState<BloodTrackScreen> with TickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  Timer? _refreshTimer;
  Timer? _elapsedTimer;
  Map<String, dynamic>? _trackData;
  bool _isLoading = true;
  String? _error;
  Duration _elapsed = Duration.zero;
  DateTime? _createdAt;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 2))
      ..repeat(reverse: true);
    _fetchTrackData();
    _refreshTimer = Timer.periodic(const Duration(seconds: 10), (_) => _fetchTrackData());
    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_createdAt != null && mounted) {
        setState(() => _elapsed = DateTime.now().difference(_createdAt!));
      }
    });
  }

  Future<void> _fetchTrackData() async {
    try {
      final data = await ref.read(bloodRepositoryProvider).getRequestDetail(widget.requestId);
      if (mounted) {
        final req = data['request'] as Map<String, dynamic>?;
        if (req != null && req['created_at'] != null) {
          _createdAt = DateTime.tryParse(req['created_at']);
        }
        setState(() { _trackData = data; _isLoading = false; _error = null; });
      }
    } catch (e) {
      if (mounted) setState(() { _isLoading = false; _error = e.toString(); });
    }
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _refreshTimer?.cancel();
    _elapsedTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final l = L(lang);

    return Scaffold(
      backgroundColor: context.bgPrimary,
      appBar: AppBar(
        backgroundColor: context.bgPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        toolbarHeight: 48,
        leading: IconButton(
          icon: Icon(Icons.close, color: context.textPrimary, size: 22),
          onPressed: () => context.go('/blood'),
        ),
        title: Text(l.t('SOS ACTIVE', 'SOS செயலில்'),
          style: const TextStyle(color: AppColors.urgencyCritical, fontSize: 15, fontWeight: FontWeight.w800, letterSpacing: 1)),
        centerTitle: true,
      ),
      body: _isLoading
        ? const Center(child: CircularProgressIndicator(color: AppColors.bloodPrimary))
        : _error != null
          ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.error_outline, color: context.textHint, size: 48),
              const SizedBox(height: 12),
              Text('Error loading request', style: TextStyle(color: context.textSecondary)),
              const SizedBox(height: 12),
              TextButton(onPressed: _fetchTrackData, child: const Text('Retry', style: TextStyle(color: AppColors.bloodPrimary))),
            ]))
          : _buildTrackingBody(l),
    );
  }

  Widget _buildTrackingBody(L l) {
    final req = _trackData?['request'] as Map<String, dynamic>? ?? {};
    final responses = List<Map<String, dynamic>>.from(_trackData?['responses'] ?? []);
    final summary = _trackData?['summary'] as Map<String, dynamic>? ?? {};
    final bloodGroup = req['blood_group'] ?? 'O+';
    final hospital = req['hospital_name'] ?? '';
    final status = req['status'] ?? 'searching';
    final searchRadius = req['search_radius_km'] ?? 15;
    final total = summary['total'] ?? 0;
    final accepted = summary['accepted'] ?? 0;

    final eMin = _elapsed.inMinutes.toString().padLeft(2, '0');
    final eSec = (_elapsed.inSeconds % 60).toString().padLeft(2, '0');

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(children: [
        // ── Pulse Animation Hero ────────────────
        AnimatedBuilder(
          animation: _pulseCtrl,
          builder: (_, __) => Container(
            width: 130, height: 130,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.urgencyCritical.withOpacity((0.05 + _pulseCtrl.value * 0.08).clamp(0.0, 1.0)),
              border: Border.all(
                color: AppColors.urgencyCritical.withOpacity((0.2 + _pulseCtrl.value * 0.3).clamp(0.0, 1.0)),
                width: 2 + _pulseCtrl.value,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.urgencyCritical.withOpacity((_pulseCtrl.value * 0.15).clamp(0.0, 1.0)),
                  blurRadius: 20 + _pulseCtrl.value * 20,
                  spreadRadius: _pulseCtrl.value * 8,
                ),
              ],
            ),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.bloodPrimary.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.bloodPrimary.withOpacity(0.4)),
                ),
                child: Text(bloodGroup,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.bloodPrimary, letterSpacing: 1)),
              ),
              const SizedBox(height: 6),
              Text('BLOOD', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700,
                color: AppColors.bloodPrimary.withOpacity(0.7), letterSpacing: 2)),
            ]),
          ),
        ),
        const SizedBox(height: 16),

        // ── Broadcasting Status ─────────────────
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(width: 8, height: 8, decoration: BoxDecoration(
            color: status == 'searching' || status == 'notified' ? AppColors.urgencyCritical : AppColors.urgencyRoutine,
            shape: BoxShape.circle,
          )),
          const SizedBox(width: 8),
          Text(
            status == 'searching' || status == 'notified'
              ? l.t('BROADCASTING SOS', 'SOS ஒலிபரப்பப்படுகிறது')
              : status == 'fulfilled'
                ? l.t('REQUEST FULFILLED', 'கோரிக்கை நிறைவேற்றப்பட்டது')
                : l.t('SOS ACTIVE', 'SOS செயலில்'),
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, letterSpacing: 1,
              color: status == 'fulfilled' ? AppColors.urgencyRoutine : AppColors.urgencyCritical),
          ),
        ]),
        if (hospital.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(hospital, style: TextStyle(fontSize: 13, color: context.textSecondary)),
        ],
        const SizedBox(height: 20),

        // ── Donor Responses Header ──────────────
        if (responses.isNotEmpty) ...[
          _glassCard(context, 
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(l.t('Donor Responses', 'தானியாளர் பதில்கள்'),
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: context.textPrimary)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.urgencyRoutine.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('$accepted/$total ${l.t('found', 'கிடைத்தது')}',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.urgencyRoutine)),
              ),
            ]),
          ),
          const SizedBox(height: 8),

          // ── Donor Response Cards ──────────────
          ...responses.asMap().entries.map((entry) {
            final i = entry.key;
            final d = entry.value;
            final dStatus = d['status'] ?? 'pending';
            final dBg = d['blood_group'] ?? '';
            final dDist = d['distance_km']?.toString() ?? '?';
            final dName = d['donor_name'] ?? '';
            final dTime = d['response_time'] != null ? _formatResponseTime(d['response_time']) : '';
            
            final emoji = dStatus == 'accepted' ? '✅' : dStatus == 'declined' ? '❌' : '⏳';
            final statusColor = dStatus == 'accepted' ? AppColors.urgencyRoutine : dStatus == 'declined' ? AppColors.urgencyCritical : AppColors.urgencyUrgent;
            final statusLabel = dStatus == 'accepted' ? 'Accepted' : dStatus == 'declined' ? 'Declined' : 'Pending response...';

            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: _glassCard(context, 
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Text(emoji, style: const TextStyle(fontSize: 16)),
                    const SizedBox(width: 8),
                    Text(dName.isNotEmpty ? dName : 'Donor #${i + 1}',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.textPrimary)),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.bloodPrimary.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(dBg, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.bloodPrimary)),
                    ),
                    const SizedBox(width: 8),
                    Text('$dDist km', style: TextStyle(fontSize: 11, color: context.textTertiary)),
                  ]),
                  const SizedBox(height: 6),
                  Row(children: [
                    const SizedBox(width: 24),
                    Text(dTime.isNotEmpty ? '$statusLabel • $dTime' : statusLabel,
                      style: TextStyle(fontSize: 11, color: statusColor.withOpacity(0.8))),
                  ]),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(child: Container(
                      height: 4,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2),
                        color: statusColor.withOpacity(dStatus == 'pending' ? 0.15 : 0.3),
                      ),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: dStatus == 'pending' ? 0.5 : 1.0,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(2),
                            color: statusColor,
                          ),
                        ),
                      ),
                    )),
                    const SizedBox(width: 8),
                    Container(width: 8, height: 8, decoration: BoxDecoration(
                      color: statusColor,
                      shape: BoxShape.circle,
                    )),
                  ]),
                ]),
              ),
            );
          }),
        ] else ...[
          _glassCard(context, 
            child: Column(children: [
              Icon(Icons.radar, color: context.textHint, size: 40),
              const SizedBox(height: 8),
              Text(l.t('Searching for donors...', 'தானியாளர்களைத் தேடுகிறது...'),
                style: TextStyle(fontSize: 14, color: context.textTertiary)),
            ]),
          ),
        ],

        const SizedBox(height: 16),

        // ── Timeline ────────────────────────────
        _glassCard(context, 
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(Icons.timeline, color: context.textSecondary, size: 18),
              const SizedBox(width: 8),
              Text(l.t('Timeline', 'நிகழ்வுகள்'),
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: context.textPrimary)),
            ]),
            const SizedBox(height: 12),
            if (_createdAt != null)
              _timelineItem('🕐', _formatTime(_createdAt!), l.t('Request created', 'கோரிக்கை உருவாக்கப்பட்டது')),
            if (total > 0)
              _timelineItem('📡', _formatTime(_createdAt!), '$total ${l.t('donors notified', 'தானியாளர்களுக்கு அறிவிக்கப்பட்டது')}'),
            ...responses.where((d) => d['status'] == 'accepted' && d['response_time'] != null).map((d) {
              final rt = DateTime.tryParse(d['response_time'] ?? '');
              return _timelineItem('✅', rt != null ? _formatTime(rt) : '--:--',
                '${d['donor_name'] ?? 'Donor'} ${l.t('accepted', 'ஏற்றுக்கொண்டார்')}');
            }),
            ...responses.where((d) => d['status'] == 'declined' && d['response_time'] != null).map((d) {
              final rt = DateTime.tryParse(d['response_time'] ?? '');
              return _timelineItem('❌', rt != null ? _formatTime(rt) : '--:--',
                '${d['donor_name'] ?? 'Donor'} ${l.t('declined', 'மறுத்தார்')}');
            }),
            if (responses.any((d) => d['status'] == 'pending')) ...[
              _timelineItem('⏳', '$eMin:$eSec',
                '${l.t('Waiting for', 'காத்திருக்கிறது')} ${responses.where((d) => d['status'] == 'pending').length} ${l.t('more...', 'மேலும்...')}'),
            ],
          ]),
        ),

        const SizedBox(height: 16),

        // ── Elapsed + Radius ────────────────────
        Row(children: [
          Expanded(child: _glassCard(context, 
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.timer_outlined, color: context.textTertiary, size: 16),
              const SizedBox(width: 6),
              Text('${l.t('Elapsed', 'நேரம்')}: $eMin:$eSec',
                style: TextStyle(fontSize: 12, color: context.textSecondary, fontWeight: FontWeight.w600)),
            ]),
          )),
          const SizedBox(width: 8),
          Expanded(child: _glassCard(context, 
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.radar, color: context.textTertiary, size: 16),
              const SizedBox(width: 6),
              Text('${l.t('Radius', 'சுற்றளவு')}: ${searchRadius}km',
                style: TextStyle(fontSize: 12, color: context.textSecondary, fontWeight: FontWeight.w600)),
            ]),
          )),
        ]),

        const SizedBox(height: 20),

        // ── Cancel Request Button ───────────────
        SizedBox(
          width: double.infinity, height: 48,
          child: OutlinedButton.icon(
            onPressed: () {
              showDialog(context: context, builder: (ctx) => AlertDialog(
                backgroundColor: context.bgPrimary,
                title: Text(l.t('Cancel Request?', 'கோரிக்கையை ரத்து செய்யவா?'),
                  style: TextStyle(color: context.textPrimary)),
                content: Text(l.t('This will stop broadcasting to all donors.', 'இது அனைத்து தானியாளர்களுக்கும் ஒலிபரப்பை நிறுத்தும்.'),
                  style: TextStyle(color: context.textSecondary)),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx),
                    child: Text(l.t('Keep Active', 'செயலில் வை'), style: TextStyle(color: context.textSecondary))),
                  TextButton(onPressed: () {
                    Navigator.pop(ctx);
                    context.go('/blood');
                  }, child: Text(l.t('Cancel Request', 'ரத்து செய்'), style: const TextStyle(color: AppColors.urgencyCritical))),
                ],
              ));
            },
            icon: const Icon(Icons.cancel_outlined, color: AppColors.urgencyCritical, size: 18),
            label: Text(l.t('Cancel Request', 'கோரிக்கையை ரத்து செய்'),
              style: const TextStyle(color: AppColors.urgencyCritical, fontWeight: FontWeight.w600)),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: AppColors.urgencyCritical.withOpacity(0.4)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _timelineItem(String emoji, String time, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        Text(emoji, style: const TextStyle(fontSize: 14)),
        const SizedBox(width: 10),
        SizedBox(width: 46, child: Text(time,
          style: TextStyle(fontSize: 11, color: context.textTertiary, fontFamily: 'monospace'))),
        const SizedBox(width: 8),
        Expanded(child: Text(label, style: TextStyle(fontSize: 12, color: context.textSecondary))),
      ]),
    );
  }

  String _formatTime(DateTime dt) {
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  String _formatResponseTime(String? isoString) {
    if (isoString == null) return '';
    final dt = DateTime.tryParse(isoString);
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    return '${diff.inHours}h ago';
  }
}


// ═══════════════════════════════════════════════════════════
// 5. DONOR NOTIFICATIONS
// ═══════════════════════════════════════════════════════════

class DonorNotificationScreen extends ConsumerWidget {
  const DonorNotificationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);
    final l = L(lang);
    final notifs = ref.watch(donorNotificationsProvider);

    return Scaffold(
      backgroundColor: context.bgPrimary,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(l.t('Notifications', 'அறிவிப்புகள்'), style: TextStyle(color: context.textPrimary)),
        leading: IconButton(icon: Icon(Icons.arrow_back, color: context.textPrimary), onPressed: () => context.pop()),
      ),
      body: notifs.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.bloodPrimary)),
        error: (e, _) => Center(child: Text('Error: $e', style: TextStyle(color: context.textSecondary))),
        data: (items) {
          if (items.isEmpty) {
            return Center(child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.notifications_none, size: 64, color: context.textHint),
                const SizedBox(height: 16),
                Text(l.t('No notifications', 'அறிவிப்புகள் இல்லை'),
                  style: TextStyle(color: context.textTertiary, fontSize: 16)),
              ],
            ));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            itemBuilder: (_, i) {
              final n = items[i];
              final req = n.bloodRequest;
              final bloodGroup = req?['blood_group'] ?? '';
              final urgency = req?['urgency'] ?? 'routine';
              final hospital = req?['hospital_name'] ?? 'Nearby Hospital';
              final isPending = n.status == 'pending';

              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _glassCard(context, 
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Container(
                          width: 42, height: 42,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _urgencyColor(urgency).withOpacity(0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(bloodGroup, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _urgencyColor(urgency))),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('🩸 $bloodGroup Blood Needed!', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: context.textPrimary)),
                            Text(hospital, style: TextStyle(fontSize: 12, color: context.textSecondary)),
                          ],
                        )),
                        if (!isPending)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: n.status == 'accepted' ? AppColors.urgencyRoutine.withOpacity(0.15) : context.overlayLight,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(n.status == 'accepted' ? 'Accepted' : 'Declined',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                                color: n.status == 'accepted' ? AppColors.urgencyRoutine : context.textTertiary)),
                          ),
                      ]),
                      if (isPending) ...[
                        const SizedBox(height: 12),
                        Row(children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () async {
                                await ref.read(bloodRepositoryProvider).respond(n.id, 'accepted');
                                ref.invalidate(donorNotificationsProvider);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.urgencyRoutine,
                                minimumSize: const Size(0, 40),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              child: const Text('Accept', style: TextStyle(fontWeight: FontWeight.w600)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () async {
                                await ref.read(bloodRepositoryProvider).respond(n.id, 'declined');
                                ref.invalidate(donorNotificationsProvider);
                              },
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(color: context.textHint),
                                minimumSize: const Size(0, 40),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              child: Text('Decline', style: TextStyle(color: context.textSecondary)),
                            ),
                          ),
                        ]),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
