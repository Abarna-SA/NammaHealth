import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../providers/providers.dart';
import '../../../core/providers/language_provider.dart';
import '../../../data/models/models.dart';
import '../../../core/constants/app_theme.dart';

const _green = Color(0xFF4CAF50);
const _darkGreen = Color(0xFF2E7D32);
const _amber = Color(0xFFFBC02D);
const _blue = Color(0xFF42A5F5);
const _orange = Color(0xFFFFB74D);
const _red = Color(0xFFD32F2F);
const _redLight = Color(0xFFEF5350);
const _purple = Color(0xFF7E57C2);
const _teal = Color(0xFF26A69A);

Color scoreColor(int s) => s >= 70 ? _green : s >= 40 ? _amber : _red;

final categoryColors = <String, Color>{
  'healthy': _green, 'balanced': _blue, 'high_sugar': _orange,
  'high_salt': _purple, 'high_fat': _red, 'risky': _redLight,
};

String categoryLabel(String c, L l) {
  switch (c) {
    case 'healthy': return l.t('Healthy', 'ஆரோக்கியம்');
    case 'balanced': return l.t('Balanced', 'சமநிலை');
    case 'high_sugar': return l.t('High Sugar', 'அதிக சர்க்கரை');
    case 'high_salt': return l.t('High Salt', 'அதிக உப்பு');
    case 'high_fat': return l.t('High Fat', 'அதிக கொழுப்பு');
    case 'risky': return l.t('Risky', 'ஆபத்தான');
    default: return l.t('Unknown', 'தெரியாத');
  }
}

IconData _mealIcon(String t) {
  switch (t) { case 'breakfast': return Icons.wb_sunny_outlined; case 'lunch': return Icons.wb_cloudy_outlined; case 'dinner': return Icons.nights_stay_outlined; default: return Icons.cookie_outlined; }
}

// ═══════════════════════════════════════════════════════════════
// NUTRITION HOME SCREEN
// ═══════════════════════════════════════════════════════════════
class NutritionHomeScreen extends ConsumerWidget {
  const NutritionHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);
    final l = L(lang);
    final summary = ref.watch(todaySummaryProvider);
    final streak = ref.watch(habitStreakProvider);
    final tips = ref.watch(dailyTipsProvider);

    return Scaffold(
      backgroundColor: context.bgPrimary,
      appBar: AppBar(
        title: Row(children: [
          Icon(Icons.restaurant_menu_rounded, color: _green, size: 24),
          const SizedBox(width: 10),
          Text(l.t('Nutrition Guide', 'ஊட்டச்சத்து வழிகாட்டி'), style: TextStyle(color: context.textPrimary, fontWeight: FontWeight.bold, fontSize: 18)),
        ]),
        backgroundColor: Colors.transparent,
        iconTheme: IconThemeData(color: context.textPrimary),
        actions: [
          // Language toggle pill
          GestureDetector(
            onTap: () => ref.read(languageProvider.notifier).setLanguage(lang == 'en' ? 'ta' : 'en'),
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.language, size: 14, color: AppColors.accent),
                const SizedBox(width: 4),
                Text(lang == 'en' ? 'EN' : 'TA', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.accent)),
              ]),
            ),
          ),
          IconButton(
            icon: Container(padding: EdgeInsets.all(8), decoration: BoxDecoration(color: context.overlayMedium, shape: BoxShape.circle),
              child: Icon(Icons.settings_outlined, size: 20)),
            onPressed: () => context.go('/nutrition/profile'),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: _green, backgroundColor: AppColors.darkGradientEnd,
        onRefresh: () async {
          ref.invalidate(todaySummaryProvider);
          ref.invalidate(habitStreakProvider);
          ref.invalidate(dailyTipsProvider);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const SizedBox(height: 8),
                _buildAdvisory(context, l),
                const SizedBox(height: 20),
                summary.when(loading: () => _skel(context, 360), error: (_, __) => _setupCard(context, l), data: (s) => _scoreCard(context, s, l)),
                const SizedBox(height: 20),
                streak.when(loading: () => const SizedBox.shrink(), error: (_, __) => const SizedBox.shrink(),
                  data: (s) => s.currentStreak > 0 ? _streakCard(context, s, l) : const SizedBox.shrink()),
                if (streak.valueOrNull != null && streak.valueOrNull!.currentStreak > 0) const SizedBox(height: 20),
                _hdr(context, l.t('Log a Meal', 'உணவு பதிவு செய்'), Icons.add_circle_outline),
                const SizedBox(height: 12),
                _logGrid(l, context),
                const SizedBox(height: 24),
                summary.when(loading: () => const SizedBox.shrink(), error: (_, __) => const SizedBox.shrink(),
                  data: (s) => s.logs.isNotEmpty ? _mealsSection(context, s, l) : const SizedBox.shrink()),
                tips.when(loading: () => const SizedBox.shrink(), error: (_, __) => const SizedBox.shrink(),
                  data: (t) => t.isNotEmpty ? _tipsSection(context, t, l) : const SizedBox.shrink()),
                summary.when(loading: () => const SizedBox.shrink(), error: (_, __) => const SizedBox.shrink(),
                  data: (s) => _swapsSection(context, s, l)),
                _hdr(context, l.t('Weekly Overview', 'வாராந்திர சுருக்கம்'), Icons.bar_chart_rounded),
                const SizedBox(height: 12),
                _WeeklyChart(ref: ref, l: l),
                const SizedBox(height: 24),
                _histBtn(l, context),
                const SizedBox(height: 20),
                _disclaimer(context, l),
                const SizedBox(height: 32),
              ]),
            )),
          ],
        ),
      ),
    );
  }
}

// ── Advisory ──
Widget _buildAdvisory(BuildContext context, L l) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  decoration: BoxDecoration(
    gradient: LinearGradient(colors: [const Color(0xFF1A237E).withOpacity(0.3), const Color(0xFF0D47A1).withOpacity(0.2)]),
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: _blue.withOpacity(0.2)),
  ),
  child: Row(children: [
    Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: _blue.withOpacity(0.15), shape: BoxShape.circle),
      child: Icon(Icons.medical_information_outlined, color: _blue, size: 20)),
    const SizedBox(width: 12),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(l.t('NON-CLINICAL ADVISORY', 'மருத்துவ ஆலோசனை அல்ல'),
        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: _blue.withOpacity(0.9), letterSpacing: 1.2)),
      const SizedBox(height: 4),
      Text(l.t('General nutrition guidance only. Not medical advice.', 'பொதுவான ஊட்டச்சத்து வழிகாட்டல் மட்டுமே.'),
        style: TextStyle(fontSize: 12, color: context.textSecondary, height: 1.3)),
    ])),
  ]),
);

// ── Health Score Card ──
Widget _scoreCard(BuildContext context, TodaySummary s, L l) {
  final t = s.totals;
  final cal = (t['total_calories'] as num?)?.toDouble() ?? 0;
  final pro = (t['total_protein'] as num?)?.toDouble() ?? 0;
  final carb = (t['total_carbs'] as num?)?.toDouble() ?? 0;
  final fat = (t['total_fat'] as num?)?.toDouble() ?? 0;
  final cG = (s.goals['calorie_goal'] as num?)?.toDouble() ?? 2000;
  final pG = (s.goals['protein_goal'] as num?)?.toDouble() ?? 50;
  final carbG = (s.goals['carb_goal'] as num?)?.toDouble() ?? 250;
  final fG = (s.goals['fat_goal'] as num?)?.toDouble() ?? 65;
  final sc = scoreColor(s.dailyHealthScore);
  String lbl;
  if (s.dailyHealthScore >= 80) lbl = l.t('Excellent!', 'சிறப்பு!');
  else if (s.dailyHealthScore >= 70) lbl = l.t('Good Day!', 'நல்ல நாள்!');
  else if (s.dailyHealthScore >= 50) lbl = l.t('Keep Going', 'தொடருங்கள்');
  else if (s.dailyHealthScore >= 30) lbl = l.t('Needs Care', 'கவனிக்கவும்');
  else lbl = l.t('Improve', 'மேம்படுத்தவும்');

  return Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      gradient: LinearGradient(colors: [context.cardColor, AppColors.darkGradientEnd.withOpacity(0.9)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      borderRadius: BorderRadius.circular(28),
      border: Border.all(color: context.overlayLight),
      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 8))],
    ),
    child: Column(children: [
      Row(children: [
        Icon(Icons.monitor_heart_outlined, color: sc, size: 20),
        const SizedBox(width: 8),
        Text(l.t("Today's Health Score", 'இன்றைய ஆரோக்கிய மதிப்பெண்'), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: context.textPrimary)),
      ]),
      const SizedBox(height: 24),
      SizedBox(width: 170, height: 170, child: CustomPaint(
        painter: _GaugePainter(score: s.dailyHealthScore, color: sc, trackColor: context.overlayMedium),
        child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('${s.dailyHealthScore}', style: TextStyle(fontSize: 48, fontWeight: FontWeight.w900, color: sc, height: 1)),
          Text('/100', style: TextStyle(fontSize: 16, color: sc.withOpacity(0.6))),
          const SizedBox(height: 4),
          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(color: sc.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
            child: Text(lbl, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: sc))),
        ])),
      )),
      const SizedBox(height: 24),
      Row(children: [
        _macro(context, l.t('Calories', 'கலோரி'), cal.toStringAsFixed(0), 'kcal', cG, cal, _amber, Icons.local_fire_department_outlined),
        const SizedBox(width: 10),
        _macro(context, l.t('Protein', 'புரதம்'), '${pro.toStringAsFixed(0)}g', '', pG, pro, _blue, Icons.fitness_center_outlined),
        const SizedBox(width: 10),
        _macro(context, l.t('Carbs', 'கார்ப்ஸ்'), '${carb.toStringAsFixed(0)}g', '', carbG, carb, _orange, Icons.grain_outlined),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        _macro(context, l.t('Fat', 'கொழுப்பு'), '${fat.toStringAsFixed(0)}g', '', fG, fat, _redLight, Icons.water_drop_outlined),
        const SizedBox(width: 10),
        Expanded(flex: 2, child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: _green.withOpacity(0.08), borderRadius: BorderRadius.circular(16), border: Border.all(color: _green.withOpacity(0.2))),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.restaurant_outlined, color: _green, size: 20),
            const SizedBox(width: 8),
            Text('${s.mealCount} ${l.t("meals logged", "உணவுகள் பதிவு")}', style: const TextStyle(color: _green, fontWeight: FontWeight.w600, fontSize: 13)),
          ]),
        )),
      ]),
    ]),
  );
}

Widget _macro(BuildContext context, String label, String val, String unit, double goal, double cur, Color c, IconData icon) {
  final p = goal > 0 ? (cur / goal).clamp(0.0, 1.0) : 0.0;
  return Expanded(child: Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: c.withOpacity(0.08), borderRadius: BorderRadius.circular(16), border: Border.all(color: c.withOpacity(0.15))),
    child: Column(children: [
      Icon(icon, color: c, size: 16),
      const SizedBox(height: 4),
      Text(val, style: TextStyle(fontWeight: FontWeight.bold, color: c, fontSize: 16)),
      if (unit.isNotEmpty) Text(unit, style: TextStyle(fontSize: 10, color: c.withOpacity(0.7))),
      Text(label, style: TextStyle(fontSize: 10, color: context.textTertiary)),
      const SizedBox(height: 6),
      ClipRRect(borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(value: p, backgroundColor: context.overlayMedium, valueColor: AlwaysStoppedAnimation(c), minHeight: 4)),
      const SizedBox(height: 4),
      Text('/${goal.toStringAsFixed(0)}', style: TextStyle(fontSize: 9, color: context.textTertiary)),
    ]),
  ));
}

// ── Gauge Painter (FIXED - no SweepGradient crash) ──
class _GaugePainter extends CustomPainter {
  final int score; final Color color; final Color trackColor;
  _GaugePainter({required this.score, required this.color, required this.trackColor});
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 12;
    const sa = 135 * pi / 180;
    const total = 270 * pi / 180;
    final sweep = total * (score / 100).clamp(0.0, 1.0);
    // Track
    canvas.drawArc(Rect.fromCircle(center: c, radius: r), sa, total, false,
      Paint()..color = trackColor..style = PaintingStyle.stroke..strokeWidth = 14..strokeCap = StrokeCap.round);
    // Progress — use solid color paint (no SweepGradient to avoid crash when sweep=0)
    if (sweep > 0.01) {
      canvas.drawArc(Rect.fromCircle(center: c, radius: r), sa, sweep, false,
        Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 14..strokeCap = StrokeCap.round);
      final ea = sa + sweep;
      final dot = Offset(c.dx + r * cos(ea), c.dy + r * sin(ea));
      canvas.drawCircle(dot, 7, Paint()..color = color);
      canvas.drawCircle(dot, 12, Paint()..color = color.withOpacity(0.2));
    }
  }
  @override
  bool shouldRepaint(covariant _GaugePainter o) => o.score != score;
}

// ── Streak ──
Widget _streakCard(BuildContext context, HabitStreak s, L l) => Container(
  padding: const EdgeInsets.all(20),
  decoration: BoxDecoration(
    gradient: const LinearGradient(colors: [Color(0xFFFF6D00), Color(0xFFFF8F00), Color(0xFFFFC107)], begin: Alignment.topLeft, end: Alignment.bottomRight),
    borderRadius: BorderRadius.circular(20),
    boxShadow: [BoxShadow(color: const Color(0xFFFF6D00).withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 6))],
  ),
  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [
      Icon(Icons.local_fire_department_rounded, color: context.textPrimary, size: 28),
      const SizedBox(width: 12),
      Text('${l.t("Streak:", "ஸ்ட்ரீக்:")} ${s.currentStreak} ${l.t("days", "நாட்கள்")}',
        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: context.textPrimary)),
      const Spacer(),
      Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: context.overlayMedium, borderRadius: BorderRadius.circular(10)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.emoji_events_outlined, color: context.textPrimary, size: 14),
          const SizedBox(width: 4),
          Text('${l.t("Best:", "சிறந்த:")} ${s.longestStreak}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: context.textPrimary)),
        ])),
    ]),
    const SizedBox(height: 14),
    ClipRRect(borderRadius: BorderRadius.circular(6),
      child: LinearProgressIndicator(value: (s.consistencyScore / 100).clamp(0.0, 1.0), backgroundColor: context.overlayMedium, valueColor: const AlwaysStoppedAnimation(Colors.white), minHeight: 10)),
    const SizedBox(height: 8),
    Text('${s.consistencyScore}% ${l.t("consistency", "சீரான தன்மை")}  •  ${l.t("This week:", "இந்த வாரம்:")} ${s.thisWeekCount}/7',
      style: TextStyle(fontSize: 12, color: context.textPrimary)),
  ]),
);

// ── Log Grid ──
Widget _logGrid(L l, BuildContext ctx) => Row(children: [
  _logTile(Icons.edit_note_rounded, l.t('Type it', 'எழுதுக'), _green, () => ctx.go('/nutrition/log?method=text')),
  const SizedBox(width: 12),
  _logTile(Icons.camera_alt_rounded, l.t('Snap Photo', 'புகைப்படம்'), _amber, () => ctx.go('/nutrition/log?method=camera')),
  const SizedBox(width: 12),
  _logTile(Icons.mic_rounded, l.t('Voice Log', 'குரல் பதிவு'), _purple, () => ctx.go('/nutrition/log?method=voice')),
]);

Widget _logTile(IconData icon, String label, Color c, VoidCallback onTap) => Expanded(child: Material(
  color: Colors.transparent,
  child: InkWell(borderRadius: BorderRadius.circular(20), onTap: onTap,
    child: Container(padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(color: c.withOpacity(0.08), borderRadius: BorderRadius.circular(20), border: Border.all(color: c.withOpacity(0.2))),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: c, size: 32),
        const SizedBox(height: 8),
        Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c, height: 1.3), textAlign: TextAlign.center),
      ]),
    ),
  ),
));

// ── Today's Meals ──
Widget _mealsSection(BuildContext context, TodaySummary s, L l) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
  _hdr(context, l.t("Today's Meals", 'இன்றைய உணவுகள்'), Icons.restaurant_menu_outlined),
  const SizedBox(height: 12),
  ...s.logs.map((log) {
    final mt = log['meal_type'] as String? ?? 'snack';
    final fEn = log['food_identified_en'] as String? ?? log['food_identified_ta'] as String? ?? '';
    final fTa = log['food_identified_ta'] as String? ?? fEn;
    final cal = ((log['calories_kcal'] as num?)?.toDouble() ?? 0).toStringAsFixed(0);
    final cat = log['food_category'] as String? ?? 'balanced';
    final sc = log['health_score'] as int? ?? 50;
    final time = _fmtTime(log['created_at'] as String?);
    final cc = categoryColors[cat] ?? _blue;
    final mLbl = mt == 'breakfast' ? l.t('Breakfast', 'காலை') : mt == 'lunch' ? l.t('Lunch', 'மதியம்') : mt == 'dinner' ? l.t('Dinner', 'இரவு') : l.t('Snack', 'சிற்றுண்டி');
    return Container(margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: context.cardColor, borderRadius: BorderRadius.circular(18), border: Border.all(color: context.borderSubtle)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(_mealIcon(mt), color: _amber, size: 20), const SizedBox(width: 8),
          Text(mLbl, style: TextStyle(fontWeight: FontWeight.w600, color: context.textPrimary, fontSize: 14)),
          const Spacer(),
          if (time.isNotEmpty) Text(time, style: TextStyle(fontSize: 12, color: context.textTertiary)),
        ]),
        const SizedBox(height: 8),
        Text(l.isTamil ? fTa : fEn, style: TextStyle(fontSize: 13, color: context.textPrimary, height: 1.3), maxLines: 2, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 10),
        Row(children: [
          Icon(Icons.local_fire_department_outlined, color: _amber, size: 14), const SizedBox(width: 4),
          Text('$cal kcal', style: const TextStyle(fontWeight: FontWeight.bold, color: _amber, fontSize: 13)),
          const SizedBox(width: 12),
          Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: cc.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
            child: Text(categoryLabel(cat, l), style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: cc))),
          const Spacer(),
          Icon(Icons.speed_outlined, color: scoreColor(sc), size: 14), const SizedBox(width: 4),
          Text('$sc', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: scoreColor(sc))),
        ]),
      ]),
    );
  }),
  const SizedBox(height: 8),
]);

// ── Daily Tips ──
Widget _tipsSection(BuildContext context, List<NutritionTip> tips, L l) {
  IconData tipIcon(String c) {
    switch (c.toLowerCase()) { case 'grain': return Icons.grass_outlined; case 'fruit': return Icons.spa_outlined; case 'vegetable': return Icons.eco_outlined; case 'hydration': return Icons.water_drop_outlined; case 'protein': return Icons.fitness_center_outlined; default: return Icons.lightbulb_outlined; }
  }
  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    _hdr(context, l.t('Daily Tips', 'தினசரி குறிப்புகள்'), Icons.lightbulb_outlined),
    const SizedBox(height: 12),
    Container(decoration: BoxDecoration(color: context.cardColor, borderRadius: BorderRadius.circular(20), border: Border.all(color: _green.withOpacity(0.15))),
      child: Column(children: [
        for (int i = 0; i < tips.length; i++) ...[
          if (i > 0) Divider(height: 1, color: context.borderSubtle),
          Padding(padding: const EdgeInsets.all(16), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(tipIcon(tips[i].category), color: _green, size: 20), const SizedBox(width: 12),
            Expanded(child: Text(l.isTamil ? tips[i].tipTa : tips[i].tipEn, style: TextStyle(fontSize: 13, color: context.textPrimary, height: 1.4))),
          ])),
        ],
      ])),
    const SizedBox(height: 24),
  ]);
}

// ── Smart Swaps ──
Widget _swapsSection(BuildContext context, TodaySummary s, L l) {
  final swaps = <String>[];
  for (final log in s.logs) {
    final sl = l.isTamil ? List<String>.from(log['swap_suggestions_ta'] ?? []) : List<String>.from(log['swap_suggestions_en'] ?? log['swap_suggestions_ta'] ?? []);
    swaps.addAll(sl);
  }
  if (swaps.isEmpty) return const SizedBox.shrink();
  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    _hdr(context, l.t('Smart Swaps', 'ஆரோக்கிய மாற்றுகள்'), Icons.swap_horiz_rounded),
    const SizedBox(height: 12),
    Container(width: double.infinity, padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: context.cardColor, borderRadius: BorderRadius.circular(20), border: Border.all(color: _teal.withOpacity(0.2))),
      child: Column(children: [
        for (int i = 0; i < swaps.length && i < 5; i++) ...[
          if (i > 0) Padding(padding: EdgeInsets.symmetric(vertical: 6), child: Divider(height: 1, color: context.borderSubtle)),
          Row(children: [Icon(Icons.swap_horiz, color: _teal, size: 18), const SizedBox(width: 10),
            Expanded(child: Text(swaps[i], style: TextStyle(fontSize: 13, color: context.textPrimary, height: 1.3)))]),
        ],
      ])),
    const SizedBox(height: 24),
  ]);
}

// ── Weekly Chart ──
class _WeeklyChart extends StatelessWidget {
  final WidgetRef ref; final L l;
  const _WeeklyChart({required this.ref, required this.l});
  @override
  Widget build(BuildContext context) {
    final w = ref.watch(weeklySummaryProvider);
    return w.when(loading: () => _skel(context, 220), error: (_, __) => const SizedBox.shrink(), data: (week) {
      if (week.isEmpty) return const SizedBox.shrink();
      double mx = 0; double tot = 0; int bs = 0; String bd = '';
      final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      for (var i = 0; i < week.length; i++) {
        final c = (week[i]['summary']?['total_calories'] as num?)?.toDouble() ?? 0;
        if (c > mx) mx = c; tot += c;
        final sc = week[i]['summary']?['daily_health_score'] as int? ?? 0;
        if (sc > bs) { bs = sc; bd = i < days.length ? days[i] : ''; }
      }
      if (mx < 2000) mx = 2000;
      final avg = week.isNotEmpty ? (tot / week.length) : 0;
      return Container(padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: context.cardColor, borderRadius: BorderRadius.circular(24), border: Border.all(color: context.borderSubtle)),
        child: Column(children: [
          SizedBox(height: 160, child: BarChart(BarChartData(
            alignment: BarChartAlignment.spaceAround, maxY: mx * 1.2,
            borderData: FlBorderData(show: false),
            gridData: FlGridData(show: true, drawVerticalLine: false, horizontalInterval: 1000,
              getDrawingHorizontalLine: (v) => FlLine(color: context.borderSubtle, strokeWidth: 1)),
            titlesData: FlTitlesData(
              leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: (v, _) {
                final idx = v.toInt();
                if (idx >= 0 && idx < week.length) {
                  final ds = week[idx]['date'] as String? ?? '';
                  String lb; try { lb = days[DateTime.parse(ds).weekday - 1]; } catch (_) { lb = ds.length >= 5 ? ds.substring(ds.length - 5) : ds; }
                  return Padding(padding: EdgeInsets.only(top: 8), child: Text(lb, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: context.textSecondary)));
                }
                return const SizedBox.shrink();
              }))),
            barGroups: week.asMap().entries.map((e) {
              final c = (e.value['summary']?['total_calories'] as num?)?.toDouble() ?? 0;
              return BarChartGroupData(x: e.key, barRods: [BarChartRodData(toY: c, width: 18, color: c > 0 ? _green : context.overlayMedium,
                borderRadius: const BorderRadius.only(topLeft: Radius.circular(6), topRight: Radius.circular(6)),
                backDrawRodData: BackgroundBarChartRodData(show: true, toY: mx * 1.2, color: context.overlayLight))]);
            }).toList(),
          ))),
          const SizedBox(height: 16),
          Row(children: [
            _chip('${l.t("Avg:", "சராசரி:")} ${avg.toStringAsFixed(0)} kcal', _blue, Icons.analytics_outlined),
            const SizedBox(width: 12),
            _chip('${l.t("Best:", "சிறந்த:")} $bd ($bs)', _green, Icons.emoji_events_outlined),
          ]),
        ]));
    });
  }
}

Widget _chip(String t, Color c, IconData icon) => Expanded(child: Container(
  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
  decoration: BoxDecoration(color: c.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
  child: Row(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, color: c, size: 14), const SizedBox(width: 6),
    Flexible(child: Text(t, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c), textAlign: TextAlign.center, overflow: TextOverflow.ellipsis)),
  ]),
));

// ── History Button ──
Widget _histBtn(L l, BuildContext context) => SizedBox(width: double.infinity, height: 52,
  child: OutlinedButton.icon(
    style: OutlinedButton.styleFrom(side: BorderSide(color: context.overlayMedium),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), backgroundColor: context.overlayLight),
    icon: Icon(Icons.history_rounded, color: context.textSecondary),
    label: Text(l.t('View Full Meal History', 'முழு உணவு வரலாறு'), style: TextStyle(color: context.textPrimary, fontWeight: FontWeight.w600, fontSize: 14)),
    onPressed: () => context.go('/nutrition/history'),
  ));

// ── Disclaimer ──
Widget _disclaimer(BuildContext context, L l) => Container(
  padding: const EdgeInsets.all(16),
  decoration: BoxDecoration(color: const Color(0xFFF57F17).withOpacity(0.08), borderRadius: BorderRadius.circular(16),
    border: Border.all(color: const Color(0xFFF57F17).withOpacity(0.15))),
  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Icon(Icons.info_outline_rounded, color: Color(0xFFF57F17), size: 20),
    const SizedBox(width: 12),
    Expanded(child: Text(l.t('For informational purposes only. Consult a nutritionist for medical advice.',
      'இது தகவல் நோக்கங்களுக்காக மட்டுமே. மருத்துவ ஆலோசனைக்கு ஊட்டச்சத்து நிபுணரை அணுகவும்.'),
      style: TextStyle(fontSize: 12, color: context.textSecondary, height: 1.4))),
  ]),
);

// ── Shared helpers ──
Widget _hdr(BuildContext context, String text, IconData icon) => Padding(padding: const EdgeInsets.only(top: 4),
  child: Row(children: [Icon(icon, color: _green, size: 20), const SizedBox(width: 8),
    Text(text, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: context.textPrimary))]));

Widget _setupCard(BuildContext context, L l) => Container(width: double.infinity, padding: const EdgeInsets.all(32),
  decoration: BoxDecoration(color: context.cardColor, borderRadius: BorderRadius.circular(28), border: Border.all(color: _green.withOpacity(0.3))),
  child: Column(children: [
    Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: _green.withOpacity(0.1), shape: BoxShape.circle),
      child: Icon(Icons.restaurant_outlined, size: 40, color: _green)),
    const SizedBox(height: 20),
    Text(l.t('Setup Your Nutrition Profile', 'ஊட்டச்சத்து சுயவிவரம் உருவாக்கவும்'),
      style: TextStyle(fontWeight: FontWeight.bold, color: context.textPrimary, fontSize: 16), textAlign: TextAlign.center),
    const SizedBox(height: 8),
    Text(l.t('Get personalized recommendations', 'தனிப்பயனாக்கப்பட்ட பரிந்துரைகள்'),
      style: TextStyle(color: context.textSecondary, fontSize: 13), textAlign: TextAlign.center),
    const SizedBox(height: 24),
    SizedBox(width: double.infinity, height: 48, child: FilledButton(
      style: FilledButton.styleFrom(backgroundColor: _darkGreen, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
      onPressed: () => context.go('/nutrition/profile'),
      child: Text(l.t('Create Profile', 'சுயவிவரம் உருவாக்கு'), style: TextStyle(color: context.textPrimary, fontWeight: FontWeight.bold)))),
  ]),
);

Widget _skel(BuildContext context, double h) => Container(height: h, decoration: BoxDecoration(color: context.overlayLight, borderRadius: BorderRadius.circular(24)),
  child: const Center(child: CircularProgressIndicator(color: _green, strokeWidth: 2)));

String _fmtTime(String? iso) {
  if (iso == null || iso.isEmpty) return '';
  try { final dt = DateTime.parse(iso); return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}'; } catch (_) { return ''; }
}

// ═══════════════════════════════════════════════════════════════
// NUTRITION LOG SCREEN
// ═══════════════════════════════════════════════════════════════
class NutritionLogScreen extends ConsumerStatefulWidget {
  final String inputMethod;
  const NutritionLogScreen({this.inputMethod = 'text', super.key});
  @override
  ConsumerState<NutritionLogScreen> createState() => _NutritionLogScreenState();
}

class _NutritionLogScreenState extends ConsumerState<NutritionLogScreen>
    with TickerProviderStateMixin {
  final _tc = TextEditingController();
  String _mt = 'lunch';
  File? _img;

  // ── Voice Mode ──
  final stt.SpeechToText _speech = stt.SpeechToText();
  final FlutterTts _tts = FlutterTts();
  bool _speechAvailable = false;
  bool _voiceMode = false;
  bool _isListening = false;
  bool _isSpeaking = false;
  bool _waitingForAI = false;
  String _liveTranscript = '';
  String _voiceLocale = 'ta-IN';
  late AnimationController _pulseController;
  Timer? _durationTimer;
  int _voiceDurationSecs = 0;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));
    if (widget.inputMethod == 'camera') {
      WidgetsBinding.instance.addPostFrameCallback((_) => _pickCamera());
    } else if (widget.inputMethod == 'voice') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _initSpeech().then((_) { if (_speechAvailable && mounted) _enterVoiceMode(); });
      });
    }
    _initSpeech();
    _initTTS();
  }

  @override
  void dispose() {
    if (_isListening) _speech.stop();
    _tts.stop();
    _durationTimer?.cancel();
    _tc.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  // ─── STT Init ───
  Future<void> _initSpeech() async {
    _speechAvailable = await _speech.initialize(
      onStatus: (s) {
        if ((s == 'done' || s == 'notListening') && mounted && _isListening && !_voiceMode) {
          setState(() => _isListening = false);
        }
        if ((s == 'done' || s == 'notListening') && _voiceMode && mounted) {
          if (_liveTranscript.trim().isNotEmpty) _onVoiceInputComplete();
        }
      },
      onError: (e) {
        if (mounted) setState(() => _isListening = false);
      },
    );
  }

  // ─── TTS Init ───
  Future<void> _initTTS() async {
    await _tts.setSpeechRate(0.5);
    await _tts.setPitch(1.0);
    await _tts.setVolume(1.0);
    _tts.setCompletionHandler(() {
      if (mounted) setState(() => _isSpeaking = false);
    });
    _tts.setStartHandler(() {
      if (mounted) setState(() => _isSpeaking = true);
    });
  }

  // ─── Voice Mode ───
  void _enterVoiceMode() {
    if (!_speechAvailable) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: const Text('Speech recognition not available'), backgroundColor: _red));
      return;
    }
    setState(() { _voiceMode = true; _liveTranscript = ''; _voiceDurationSecs = 0; });
    _durationTimer?.cancel();
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _voiceMode) setState(() => _voiceDurationSecs++);
    });
    _pulseController.repeat(reverse: true);
    _startVoiceListening();
  }

  void _exitVoiceMode() {
    _speech.stop(); _tts.stop(); _durationTimer?.cancel();
    _pulseController.stop(); _pulseController.reset();
    setState(() { _voiceMode = false; _isListening = false; _isSpeaking = false; _waitingForAI = false; _liveTranscript = ''; _voiceDurationSecs = 0; });
  }

  Future<void> _startVoiceListening() async {
    if (!_voiceMode || !mounted) return;
    final lang = ref.read(languageProvider);
    _voiceLocale = lang == 'en' ? 'en-IN' : 'ta-IN';
    setState(() { _isListening = true; _liveTranscript = ''; });
    try {
      await _speech.listen(
        onResult: (result) {
          if (mounted) {
            setState(() => _liveTranscript = result.recognizedWords);
            if (result.finalResult && _voiceMode && result.recognizedWords.trim().isNotEmpty) {
              _onVoiceInputComplete();
            }
          }
        },
        listenFor: const Duration(seconds: 60),
        pauseFor: const Duration(seconds: 4),
        listenOptions: stt.SpeechListenOptions(partialResults: true, cancelOnError: false, autoPunctuation: true),
        localeId: _voiceLocale,
      );
    } catch (_) {
      if (mounted) setState(() => _isListening = false);
    }
  }

  Future<void> _onVoiceInputComplete() async {
    final text = _liveTranscript.trim();
    if (text.isEmpty) { setState(() => _isListening = false); return; }
    _speech.stop();
    setState(() { _waitingForAI = true; _isListening = false; _liveTranscript = ''; });

    // Put voice text into food description and auto-submit
    _tc.text = text;
    final lang = ref.read(languageProvider);
    await ref.read(nutritionNotifierProvider.notifier).logFood(
      foodText: text, mealType: _mt, inputMethod: 'voice', language: lang,
    );
    if (!mounted || !_voiceMode) return;
    setState(() => _waitingForAI = false);

    final state = ref.read(nutritionNotifierProvider);
    if (!state.hasError && state.valueOrNull != null) {
      final a = state.valueOrNull!;
      // Speak the AI summary
      final summary = lang == 'ta'
          ? (a.foodIdentifiedTa.isNotEmpty ? a.foodIdentifiedTa : a.foodIdentifiedEn)
          : a.foodIdentifiedEn;
      final warnings = lang == 'ta' ? a.conditionWarningsTa : a.conditionWarningsEn;
      final warning = warnings.isNotEmpty ? warnings.join('. ') : '';
      final toSpeak = warning.toString().isNotEmpty ? '$summary. $warning' : summary.toString();
      if (toSpeak.toString().isNotEmpty) await _speakText(toSpeak.toString());

      ref.invalidate(todaySummaryProvider);
      ref.invalidate(weeklySummaryProvider);
      ref.invalidate(habitStreakProvider);
      if (mounted) context.go('/nutrition/result', extra: a);
    }
  }

  Future<void> _speakText(String text) async {
    if (!mounted) return;
    final hasTamil = RegExp(r'[\u0B80-\u0BFF]').hasMatch(text);
    await _tts.setLanguage(hasTamil ? 'ta' : 'en-IN');
    await _tts.setSpeechRate(hasTamil ? 0.45 : 0.5);
    setState(() => _isSpeaking = true);
    await _tts.speak(text);
  }

  String _fmtDur(int s) => '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  // ─── Image Pickers ───
  Future<void> _pickCamera() async {
    final xf = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 70);
    if (xf != null && mounted) setState(() => _img = File(xf.path));
  }
  Future<void> _pickGallery() async {
    final xf = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (xf != null && mounted) setState(() => _img = File(xf.path));
  }

  Future<void> _submit(L l) async {
    if (_tc.text.trim().isEmpty && _img == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.t('Please enter food details or take a photo', 'உணவு விவரங்களை உள்ளிடவும்'))));
      return;
    }
    String? b64;
    if (_img != null) b64 = base64Encode(await _img!.readAsBytes());
    final lang = ref.read(languageProvider);
    await ref.read(nutritionNotifierProvider.notifier).logFood(
      foodText: _tc.text.trim().isEmpty ? null : _tc.text.trim(),
      imageBase64: b64, mealType: _mt,
      inputMethod: _img != null ? 'camera' : 'text', language: lang,
    );
    if (!mounted) return;
    final state = ref.read(nutritionNotifierProvider);
    if (state.hasError) return;
    final a = state.valueOrNull;
    if (a != null) {
      ref.invalidate(todaySummaryProvider);
      ref.invalidate(weeklySummaryProvider);
      ref.invalidate(habitStreakProvider);
      context.go('/nutrition/result', extra: a);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final l = L(lang);
    final st = ref.watch(nutritionNotifierProvider);
    return Scaffold(
      backgroundColor: context.bgPrimary,
      appBar: AppBar(
        title: Text(l.t('Log Meal', 'உணவு பதிவு'), style: TextStyle(color: context.textPrimary)),
        backgroundColor: Colors.transparent,
        iconTheme: IconThemeData(color: context.textPrimary),
        actions: [
          GestureDetector(
            onTap: () => ref.read(languageProvider.notifier).setLanguage(lang == 'en' ? 'ta' : 'en'),
            child: Container(
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.language, size: 14, color: AppColors.accent),
                const SizedBox(width: 4),
                Text(lang == 'en' ? 'EN' : 'TA', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.accent)),
              ]),
            ),
          ),
        ],
      ),
      body: Stack(children: [
        // ── Main form body ──
        SingleChildScrollView(padding: const EdgeInsets.all(24), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l.t('Meal Type', 'உணவு வகை'), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: context.textPrimary)),
          const SizedBox(height: 16),
          Row(children: [
            for (final m in [('breakfast', l.t('Breakfast', 'காலை')), ('lunch', l.t('Lunch', 'மதியம்')), ('dinner', l.t('Dinner', 'இரவு')), ('snack', l.t('Snacks', 'சிற்றுண்டி'))])
              Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ChoiceChip(label: Center(child: Text(m.$2, style: TextStyle(fontSize: 11, color: _mt == m.$1 ? context.textPrimary : context.textSecondary))),
                  selected: _mt == m.$1, selectedColor: _green, backgroundColor: context.cardColor,
                  side: BorderSide(color: _mt == m.$1 ? _green : context.overlayMedium),
                  onSelected: (_) => setState(() => _mt = m.$1)))),
          ]),
          const SizedBox(height: 32),
          if (_img != null) ...[
            ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.file(_img!, height: 240, width: double.infinity, fit: BoxFit.cover)),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: OutlinedButton.icon(icon: Icon(Icons.refresh, color: context.textPrimary), label: Text(l.t('Retake', 'மாற்று'), style: TextStyle(color: context.textPrimary)),
                style: OutlinedButton.styleFrom(side: BorderSide(color: context.textTertiary)), onPressed: _pickCamera)),
              const SizedBox(width: 16),
              Expanded(child: OutlinedButton.icon(icon: Icon(Icons.delete_outline, color: _redLight), label: Text(l.t('Remove', 'நீக்கு'), style: const TextStyle(color: _redLight)),
                style: OutlinedButton.styleFrom(side: BorderSide(color: _redLight.withOpacity(0.5))), onPressed: () => setState(() => _img = null))),
            ]),
          ] else ...[
            // Camera + Gallery buttons
            Row(children: [
              Expanded(child: OutlinedButton.icon(
                icon: Icon(Icons.camera_alt_outlined, color: _green), label: Text(l.t('Camera', 'கேமரா'), style: TextStyle(color: _green)),
                style: OutlinedButton.styleFrom(side: BorderSide(color: _green.withOpacity(0.5)), padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), backgroundColor: _green.withOpacity(0.05)),
                onPressed: _pickCamera)),
              const SizedBox(width: 12),
              Expanded(child: OutlinedButton.icon(
                icon: Icon(Icons.photo_library_outlined, color: _blue), label: Text(l.t('Gallery', 'தொகுப்பு'), style: TextStyle(color: _blue)),
                style: OutlinedButton.styleFrom(side: BorderSide(color: _blue.withOpacity(0.5)), padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), backgroundColor: _blue.withOpacity(0.05)),
                onPressed: _pickGallery)),
            ]),
            const SizedBox(height: 24),
            TextField(controller: _tc, maxLines: 4, style: TextStyle(color: context.textPrimary),
              decoration: InputDecoration(
                labelText: l.t('Describe your meal', 'உணவை விவரி'),
                hintText: l.t('e.g: 2 Idlis, 1 bowl sambar, 1 coconut chutney', 'எ.கா: 2 இட்லி, 1 சாம்பார்'),
                hintStyle: TextStyle(color: context.textTertiary), labelStyle: TextStyle(color: context.textTertiary),
                filled: true, fillColor: context.cardColor,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none))),
          ],
          const SizedBox(height: 24),
          // Voice input button
          SizedBox(width: double.infinity, height: 52, child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(side: BorderSide(color: _purple.withOpacity(0.5)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), backgroundColor: _purple.withOpacity(0.05)),
            icon: Icon(Icons.mic_rounded, color: _purple),
            label: Text(l.t('Speak Your Meal', 'உணவை பேசுங்கள்'), style: TextStyle(color: _purple, fontWeight: FontWeight.w600)),
            onPressed: _enterVoiceMode,
          )),
          const SizedBox(height: 24),
          SizedBox(width: double.infinity, height: 56, child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: _darkGreen, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
            onPressed: st.isLoading ? null : () => _submit(l),
            icon: st.isLoading ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: context.textPrimary, strokeWidth: 2)) : Icon(Icons.auto_awesome, color: context.textPrimary),
            label: Text(st.isLoading ? l.t('AI analyzing...', 'AI பகுப்பாய்வு...') : l.t('Analyze Nutrition', 'ஊட்டச்சத்து பகுப்பாய்வு'),
              style: TextStyle(color: context.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)))),
          if (st.hasError) ...[
            const SizedBox(height: 16),
            Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: _red.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
              child: Text('Error: ${st.error}', style: const TextStyle(color: _redLight))),
          ],
        ])),

        // ── Voice Overlay ──
        if (_voiceMode) _buildVoiceOverlay(context, l),
      ]),
    );
  }

  Widget _buildVoiceOverlay(BuildContext context, L l) => Positioned.fill(
    child: Container(
      color: context.bgPrimary,
      child: SafeArea(child: Column(children: [
        // Header
        Padding(padding: const EdgeInsets.fromLTRB(20, 12, 20, 8), child: Row(children: [
          Container(width: 36, height: 36,
            decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [_green, _darkGreen])),
            child: Icon(Icons.restaurant_outlined, color: Colors.white, size: 18)),
          const SizedBox(width: 12),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l.t('Nutrition AI', 'ஊட்டச்சத்து AI'), style: TextStyle(color: context.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
            Row(children: [
              Container(width: 6, height: 6, decoration: const BoxDecoration(shape: BoxShape.circle, color: _green)),
              const SizedBox(width: 6),
              Text('${l.t("Voice Active", "குரல் செயலில்")}  •  ${_fmtDur(_voiceDurationSecs)}',
                style: TextStyle(color: context.textSecondary, fontSize: 11)),
            ]),
          ]),
          const Spacer(),
          // Close
          IconButton(
            icon: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: _red.withOpacity(0.15), shape: BoxShape.circle),
              child: Icon(Icons.close, color: _red, size: 18)),
            onPressed: _exitVoiceMode),
        ])),
        Container(height: 1, margin: const EdgeInsets.symmetric(horizontal: 20), color: context.borderSubtle),

        // Empty state / transcript
        Expanded(child: Center(child: Padding(padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(_isListening ? Icons.record_voice_over_rounded : Icons.restaurant_outlined, color: context.textHint, size: 48),
            const SizedBox(height: 16),
            Text(
              _waitingForAI ? l.t('AI is analyzing your food...', 'AI உங்கள் உணவை பகுப்பாய்வு செய்கிறது...')
                : _isListening ? l.t('Describe what you ate...', 'நீங்கள் என்ன சாப்பிட்டீர்கள் என்று சொல்லுங்கள்...')
                : l.t('Tap the mic to start', 'பேச மைக்கைத் தொடவும்'),
              style: TextStyle(color: context.textTertiary, fontSize: 14), textAlign: TextAlign.center),
            if (_liveTranscript.isNotEmpty) ...[
              const SizedBox(height: 20),
              Container(padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: _green.withOpacity(0.08), borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _green.withOpacity(0.2))),
                child: Row(children: [
                  Icon(Icons.mic_rounded, color: _green, size: 16), const SizedBox(width: 10),
                  Expanded(child: Text(_liveTranscript, style: TextStyle(color: context.textPrimary, fontSize: 15, height: 1.4))),
                ])),
            ],
          ])))),

        // Pulsing orb
        Padding(padding: const EdgeInsets.only(bottom: 40), child: AnimatedBuilder(
          animation: _pulseController,
          builder: (context, _) {
            final scale = 1.0 + (_pulseController.value * 0.12);
            final glow = 0.1 + (_pulseController.value * 0.25);
            return Column(mainAxisSize: MainAxisSize.min, children: [
              AnimatedSwitcher(duration: const Duration(milliseconds: 200),
                child: Text(
                  _isSpeaking ? '🔊 ${l.t("Speaking", "பேசுகிறது")}'
                    : _waitingForAI ? '⏳ ${l.t("Processing", "செயலாக்கம்")}'
                    : _isListening ? '🎙️ ${l.t("Listening", "கேட்கிறது")}'
                    : '👆 ${l.t("Tap to speak", "பேச தொடவும்")}',
                  key: ValueKey('vs_$_isSpeaking$_waitingForAI$_isListening'),
                  style: TextStyle(color: _isListening ? _green : context.textSecondary, fontSize: 13, fontWeight: FontWeight.w600))),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () {
                  if (!_isListening && !_isSpeaking && !_waitingForAI) {
                    _speech.stop();
                    Future.delayed(const Duration(milliseconds: 200), () { if (mounted && _voiceMode) _startVoiceListening(); });
                  } else if (_isSpeaking) {
                    _tts.stop(); setState(() => _isSpeaking = false);
                    _speech.stop();
                    Future.delayed(const Duration(milliseconds: 300), () { if (mounted && _voiceMode) _startVoiceListening(); });
                  }
                },
                child: Stack(alignment: Alignment.center, children: [
                  if (_isListening) Transform.scale(scale: scale * 1.3,
                    child: Container(width: 100, height: 100, decoration: BoxDecoration(shape: BoxShape.circle,
                      border: Border.all(color: _green.withOpacity((glow * 0.5).clamp(0.0, 1.0)), width: 2)))),
                  if (_isListening) Transform.scale(scale: scale * 1.1,
                    child: Container(width: 100, height: 100, decoration: BoxDecoration(shape: BoxShape.circle,
                      border: Border.all(color: _green.withOpacity((glow * 0.7).clamp(0.0, 1.0)), width: 1.5)))),
                  Transform.scale(scale: _isListening ? scale : 1.0,
                    child: Container(width: 80, height: 80,
                      decoration: BoxDecoration(shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: _isSpeaking ? [_amber, _green]
                            : _waitingForAI ? [context.borderSubtle, context.cardColor]
                            : !_isListening ? [_orange, _green]
                            : [_green, const Color(0xFF2ECC71)]),
                        boxShadow: [BoxShadow(color: _green.withOpacity(glow.clamp(0.0, 1.0)), blurRadius: 30, spreadRadius: 8)]),
                      child: Icon(
                        _isSpeaking ? Icons.volume_up_rounded : _waitingForAI ? Icons.auto_awesome_rounded
                          : !_isListening ? Icons.touch_app_rounded : Icons.mic_rounded,
                        color: Colors.white, size: 32))),
                ])),
            ]);
          })),
      ])),
    ),
  );
}
