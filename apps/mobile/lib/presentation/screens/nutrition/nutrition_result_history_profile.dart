import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/providers.dart';
import '../../../core/providers/language_provider.dart';
import '../../../data/repositories/repositories.dart';
import '../../../data/models/models.dart';
import '../../../core/constants/app_theme.dart';
import 'nutrition_screens.dart' show scoreColor, categoryColors, categoryLabel;

// ── Colors (shared) ────────
const _green = Color(0xFF4CAF50);
const _darkGreen = Color(0xFF2E7D32);
const _amber = Color(0xFFFBC02D);
const _blue = Color(0xFF42A5F5);
const _orange = Color(0xFFFFB74D);
const _red = Color(0xFFD32F2F);
const _redLight = Color(0xFFEF5350);
const _purple = Color(0xFF7E57C2);

// ── Nutrition Result Screen ─────────────────────────────────
class NutritionResultScreen extends ConsumerWidget {
  final FoodAnalysis analysis;
  const NutritionResultScreen({required this.analysis, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);
    final l = L(lang);
    final sc = scoreColor(analysis.healthScore);
    final catColor = categoryColors[analysis.foodCategory] ?? _blue;

    return Scaffold(
      backgroundColor: context.bgPrimary,
      appBar: AppBar(
        title: Text(l.t('Analysis Result', 'ஊட்டச்சத்து பகுப்பாய்வு'), style: TextStyle(color: context.textPrimary)),
        backgroundColor: Colors.transparent,
        iconTheme: IconThemeData(color: context.textPrimary),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          // Health score circle
          Center(child: Container(
            width: 140, height: 140,
            decoration: BoxDecoration(shape: BoxShape.circle, color: sc.withOpacity(0.1),
              border: Border.all(color: sc, width: 4),
              boxShadow: [BoxShadow(color: sc.withOpacity(0.2), blurRadius: 20, spreadRadius: 5)]),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text('${analysis.healthScore}', style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: sc)),
              Text('/100', style: TextStyle(color: sc.withOpacity(0.7), fontSize: 16)),
            ]),
          )),
          const SizedBox(height: 16),
          Text(l.isTamil ? analysis.foodIdentifiedTa : analysis.foodIdentifiedEn,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: context.textPrimary), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          // Category + Serving badges
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: catColor.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
              child: Text(categoryLabel(analysis.foodCategory, l), style: TextStyle(color: catColor, fontWeight: FontWeight.bold, fontSize: 12))),
            const SizedBox(width: 8),
            Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: context.overlayMedium, borderRadius: BorderRadius.circular(12)),
              child: Text(analysis.servingSize, style: TextStyle(color: context.textSecondary, fontSize: 12))),
          ]),
          const SizedBox(height: 24),

          // Full Macros grid
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: context.cardColor, borderRadius: BorderRadius.circular(24), border: Border.all(color: context.borderSubtle)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.t('Nutritional Breakdown', 'ஊட்டச்சத்து விவரம்'), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: context.textPrimary)),
              const SizedBox(height: 20),
              _MacroRow(l.t('Calories', 'கலோரி'), '${analysis.caloriesKcal.toStringAsFixed(0)} kcal', _amber),
              _MacroRow(l.t('Protein', 'புரதம்'), '${analysis.proteinG.toStringAsFixed(1)}g', _blue),
              _MacroRow(l.t('Carbs', 'கார்ப்ஸ்'), '${analysis.carbsG.toStringAsFixed(1)}g', _orange),
              _MacroRow(l.t('Fat', 'கொழுப்பு'), '${analysis.fatG.toStringAsFixed(1)}g', _redLight),
              Divider(color: context.borderSubtle, height: 24),
              _MacroRow(l.t('Fiber', 'நார்ச்சத்து'), '${analysis.fiberG.toStringAsFixed(1)}g', _green),
              _MacroRow(l.t('Sugar', 'சர்க்கரை'), '${analysis.sugarG.toStringAsFixed(1)}g', _purple),
              _MacroRow(l.t('Sodium', 'சோடியம்'), '${analysis.sodiumMg.toStringAsFixed(0)}mg', const Color(0xFF78909C)),
            ]),
          ),
          const SizedBox(height: 16),

          // AI Feedback
          Container(
            width: double.infinity, padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: context.cardColor, borderRadius: BorderRadius.circular(24), border: Border.all(color: _green.withOpacity(0.3))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(Icons.auto_awesome, color: _green, size: 20),
                const SizedBox(width: 12),
                Text(l.t('AI Assessment', 'AI பரிந்துரை'), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: context.textPrimary)),
              ]),
              const SizedBox(height: 12),
              Text(l.isTamil ? analysis.briefFeedbackTa : analysis.briefFeedbackEn,
                style: TextStyle(height: 1.5, color: context.textPrimary)),
            ]),
          ),

          // Warnings
          if (analysis.conditionWarningsTa.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity, padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: _red.withOpacity(0.1), borderRadius: BorderRadius.circular(24), border: Border.all(color: _red.withOpacity(0.3))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(Icons.warning_amber_rounded, color: _redLight, size: 20),
                  const SizedBox(width: 12),
                  Text(l.t('Health Warnings', '⚠️ எச்சரிக்கைகள்'), style: const TextStyle(fontWeight: FontWeight.bold, color: _redLight, fontSize: 16)),
                ]),
                const SizedBox(height: 12),
                ...(l.isTamil ? analysis.conditionWarningsTa : analysis.conditionWarningsEn).map((w) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('• ', style: TextStyle(color: _redLight)),
                    Expanded(child: Text(w, style: TextStyle(color: context.textPrimary, height: 1.4))),
                  ]),
                )),
              ]),
            ),
          ],

          // Swaps
          if (analysis.swapSuggestionsTa.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity, padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: context.cardColor, borderRadius: BorderRadius.circular(24), border: Border.all(color: context.borderSubtle)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(Icons.swap_horiz, color: _green, size: 20),
                  const SizedBox(width: 12),
                  Text(l.t('Healthier Swaps', 'ஆரோக்கியமான மாற்றுகள்'), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: context.textPrimary)),
                ]),
                const SizedBox(height: 16),
                ...(l.isTamil ? analysis.swapSuggestionsTa : analysis.swapSuggestionsEn).map((s) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Padding(padding: EdgeInsets.only(top: 2), child: Icon(Icons.arrow_forward_ios, size: 12, color: _green)),
                    const SizedBox(width: 8),
                    Expanded(child: Text(s, style: TextStyle(color: context.textSecondary, height: 1.4))),
                  ]),
                )),
              ]),
            ),
          ],

          const SizedBox(height: 24),
          // Disclaimer
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: const Color(0xFFF57F17).withOpacity(0.1), borderRadius: BorderRadius.circular(16)),
            child: Row(children: [
              Icon(Icons.info_outline, color: Color(0xFFFFB300), size: 20),
              const SizedBox(width: 12),
              Expanded(child: Text(l.t('⚕️ For informational purposes only. Not medical advice.', '⚕️ இது தகவல் மட்டுமே. மருத்துவ ஆலோசனை அல்ல.'),
                style: TextStyle(fontSize: 12, color: context.textSecondary))),
            ]),
          ),
          const SizedBox(height: 32),
          Row(children: [
            Expanded(child: OutlinedButton(
              style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16),
                side: BorderSide(color: context.overlayMedium), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              onPressed: () => context.go('/nutrition/log'),
              child: Text(l.t('Add More', 'மேலும் சேர்'), style: TextStyle(color: context.textPrimary)),
            )),
            const SizedBox(width: 16),
            Expanded(child: FilledButton(
              style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: _darkGreen, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              onPressed: () => context.go('/nutrition'),
              child: Text(l.t('Done', 'சுருக்கம்'), style: TextStyle(color: context.textPrimary)),
            )),
          ]),
          const SizedBox(height: 24),
        ]),
      ),
    );
  }
}

class _MacroRow extends StatelessWidget {
  final String label, value;
  final Color color;
  const _MacroRow(this.label, this.value, this.color);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(children: [
      Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 12),
      Text(label, style: TextStyle(color: context.textSecondary, fontSize: 14)),
      const Spacer(),
      Text(value, style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 14)),
    ]),
  );
}

// ── Nutrition History Screen ─────────────────────────────────
class NutritionHistoryScreen extends ConsumerStatefulWidget {
  const NutritionHistoryScreen({super.key});
  @override
  ConsumerState<NutritionHistoryScreen> createState() => _NutritionHistoryScreenState();
}

class _NutritionHistoryScreenState extends ConsumerState<NutritionHistoryScreen> {
  String? _filterMealType;

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final l = L(lang);
    final history = ref.watch(mealHistoryProvider({'page': 1, 'limit': 50, if (_filterMealType != null) 'meal_type': _filterMealType!}));

    return Scaffold(
      backgroundColor: context.bgPrimary,
      appBar: AppBar(
        title: Text(l.t('Meal History', 'உணவு வரலாறு'), style: TextStyle(color: context.textPrimary)),
        backgroundColor: Colors.transparent,
        iconTheme: IconThemeData(color: context.textPrimary),
      ),
      body: Column(children: [
        // Filter chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: Row(children: [
            for (final f in [
              (null, l.t('All', 'அனைத்தும்')),
              ('breakfast', l.t('Breakfast', 'காலை')),
              ('lunch', l.t('Lunch', 'மதியம்')),
              ('dinner', l.t('Dinner', 'இரவு')),
              ('snack', l.t('Snacks', 'சிற்றுண்டி')),
            ]) ...[
              ChoiceChip(
                label: Text(f.$2, style: TextStyle(fontSize: 12, color: _filterMealType == f.$1 ? context.textPrimary : context.textSecondary)),
                selected: _filterMealType == f.$1,
                selectedColor: _green, backgroundColor: context.cardColor,
                side: BorderSide(color: _filterMealType == f.$1 ? _green : context.overlayMedium),
                onSelected: (_) => setState(() => _filterMealType = f.$1),
              ),
              const SizedBox(width: 8),
            ],
          ]),
        ),
        // List
        Expanded(child: history.when(
          loading: () => const Center(child: CircularProgressIndicator(color: _green)),
          error: (e, _) => Center(child: Text('Error: $e', style: const TextStyle(color: _redLight))),
          data: (data) {
            if (data.items.isEmpty) {
              return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.restaurant_outlined, size: 64, color: context.overlayMedium),
                const SizedBox(height: 16),
                Text(l.t('No meals logged yet', 'இன்னும் உணவு பதிவு இல்லை'), style: TextStyle(color: context.textTertiary)),
              ]));
            }
            return ListView.separated(
              padding: const EdgeInsets.all(24),
              itemCount: data.items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) => _HistoryCard(data.items[i], l, ref),
            );
          },
        )),
      ]),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final MealHistoryItem item;
  final L l;
  final WidgetRef ref;
  const _HistoryCard(this.item, this.l, this.ref);

  String _mealIcon(String t) {
    switch (t) { case 'breakfast': return '🌅'; case 'lunch': return '☀️'; case 'dinner': return '🌙'; default: return '🍪'; }
  }

  @override
  Widget build(BuildContext context) {
    final catColor = categoryColors[item.foodCategory] ?? _blue;
    return Dismissible(
      key: Key(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(color: _red.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
        child: Icon(Icons.delete_outline, color: _redLight, size: 28),
      ),
      confirmDismiss: (_) async {
        final confirm = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
          backgroundColor: context.cardColor, title: Text(l.t('Delete meal?', 'உணவை நீக்கவா?'), style: TextStyle(color: context.textPrimary)),
          actions: [
            TextButton(onPressed: () => ctx.pop(false), child: Text(l.t('Cancel', 'ரத்து'), style: TextStyle(color: context.textSecondary))),
            TextButton(onPressed: () => ctx.pop(true), child: Text(l.t('Delete', 'நீக்கு'), style: const TextStyle(color: _redLight))),
          ],
        ));
        if (confirm == true) {
          await ref.read(nutritionRepositoryProvider).deleteMealLog(item.id);
          ref.invalidate(mealHistoryProvider);
          ref.invalidate(todaySummaryProvider);
        }
        return false;
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: context.cardColor, borderRadius: BorderRadius.circular(20), border: Border.all(color: context.borderSubtle)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(_mealIcon(item.mealType), style: const TextStyle(fontSize: 24)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.isTamil ? item.foodIdentifiedTa : item.foodIdentifiedEn,
                style: TextStyle(fontWeight: FontWeight.w600, color: context.textPrimary, fontSize: 15), maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 4),
              Text(_formatDate(item.createdAt), style: TextStyle(fontSize: 11, color: context.textTertiary)),
            ])),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: catColor.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
              child: Text(categoryLabel(item.foodCategory, l), style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: catColor)),
            ),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            _MiniMacro('${item.caloriesKcal.toStringAsFixed(0)} kcal', _amber),
            _MiniMacro('P:${item.proteinG.toStringAsFixed(0)}g', _blue),
            _MiniMacro('C:${item.carbsG.toStringAsFixed(0)}g', _orange),
            _MiniMacro('F:${item.fatG.toStringAsFixed(0)}g', _redLight),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: scoreColor(item.healthScore).withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
              child: Text('${item.healthScore}/100', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: scoreColor(item.healthScore))),
            ),
          ]),
        ]),
      ),
    );
  }

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso);
      final months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      return '${months[dt.month - 1]} ${dt.day}, ${dt.hour.toString().padLeft(2,'0')}:${dt.minute.toString().padLeft(2,'0')}';
    } catch (_) { return iso; }
  }
}

class _MiniMacro extends StatelessWidget {
  final String text;
  final Color color;
  const _MiniMacro(this.text, this.color);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: Text(text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
  );
}

// ── Nutrition Profile ───────────────────────────────────────
class NutritionProfileScreen extends ConsumerStatefulWidget {
  const NutritionProfileScreen({super.key});
  @override
  ConsumerState<NutritionProfileScreen> createState() => _NutritionProfileScreenState();
}

class _NutritionProfileScreenState extends ConsumerState<NutritionProfileScreen> {
  final _conditions = <String>{'none'};
  String _ageGroup = 'adult';
  String _activityLevel = 'moderate';
  String _diet = 'vegetarian';
  String _gender = 'male';
  String _healthGoal = 'maintain';
  final _weightCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  final _bloodSugarCtrl = TextEditingController();
  final _hba1cCtrl = TextEditingController();
  final _allergiesCtrl = TextEditingController();
  bool _saving = false;
  bool _loaded = false;

  @override
  void dispose() {
    _weightCtrl.dispose(); _heightCtrl.dispose();
    _bloodSugarCtrl.dispose(); _hba1cCtrl.dispose(); _allergiesCtrl.dispose();
    super.dispose();
  }

  void _loadExistingProfile(NutritionProfileData p) {
    if (_loaded) return;
    _loaded = true;
    setState(() {
      _conditions.clear();
      if (p.conditions.isEmpty) {
        _conditions.add('none');
      } else {
        _conditions.addAll(p.conditions);
      }
      _ageGroup = p.ageGroup;
      _activityLevel = p.activityLevel;
      _diet = p.dietaryPreference;
      _gender = p.gender;
      _healthGoal = p.healthGoal;
      if (p.weightKg != null) _weightCtrl.text = p.weightKg!.toStringAsFixed(1);
      if (p.heightCm != null) _heightCtrl.text = p.heightCm!.toStringAsFixed(1);
      if (p.bloodSugarLevel != null) _bloodSugarCtrl.text = p.bloodSugarLevel!.toStringAsFixed(0);
      if (p.hba1c != null) _hba1cCtrl.text = p.hba1c!.toStringAsFixed(1);
      if (p.allergies != null) _allergiesCtrl.text = p.allergies!;
    });
  }

  Future<void> _save(L l) async {
    setState(() => _saving = true);
    try {
      final w = double.tryParse(_weightCtrl.text);
      final h = double.tryParse(_heightCtrl.text);
      final bs = double.tryParse(_bloodSugarCtrl.text);
      final hba = double.tryParse(_hba1cCtrl.text);
      await ref.read(nutritionRepositoryProvider).saveProfile(
        conditions: _conditions.toList(), ageGroup: _ageGroup,
        activityLevel: _activityLevel, dietaryPreference: _diet,
        weightKg: w, heightCm: h,
        gender: _gender, healthGoal: _healthGoal,
        bloodSugarLevel: _conditions.contains('diabetes') ? bs : null,
        hba1c: _conditions.contains('diabetes') ? hba : null,
        allergies: _allergiesCtrl.text.trim().isEmpty ? null : _allergiesCtrl.text.trim(),
      );
      if (!mounted) return;
      ref.invalidate(todaySummaryProvider);
      ref.invalidate(nutritionProfileProvider);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(l.t('Profile saved successfully', 'சுயவிவரம் சேமிக்கப்பட்டது')),
        backgroundColor: _green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
      context.go('/nutrition');
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e'), backgroundColor: _red));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // ── Bottom-sheet option picker ──
  void _showOptionSheet({
    required String title,
    required String subtitle,
    required List<(String, String, IconData)> options,
    required String current,
    required ValueChanged<String> onSelect,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: context.cardColor,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: 12),
            Container(width: 40, height: 4,
              decoration: BoxDecoration(color: context.textHint, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 20),
            // Title
            Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: context.textPrimary)),
            const SizedBox(height: 4),
            Text(subtitle, style: TextStyle(fontSize: 13, color: context.textTertiary)),
            const SizedBox(height: 20),
            // Options
            ...options.map((o) {
              final isSelected = o.$1 == current;
              return InkWell(
                onTap: () { onSelect(o.$1); Navigator.pop(ctx); },
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.primary.withValues(alpha: 0.15) : context.overlayLight,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: isSelected ? AppColors.primary : Colors.transparent, width: 1.5),
                  ),
                  child: Row(children: [
                    Icon(o.$3, size: 20, color: isSelected ? AppColors.accent : context.textSecondary),
                    const SizedBox(width: 16),
                    Expanded(child: Text(o.$2,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                        color: isSelected ? AppColors.accent : context.textSecondary,
                      ),
                    )),
                    if (isSelected)
                      Container(
                        width: 24, height: 24,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.primary),
                        child: Icon(Icons.check, size: 16, color: context.textPrimary),
                      )
                    else
                      Container(
                        width: 24, height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: context.textHint, width: 1.5),
                        ),
                      ),
                  ]),
                ),
              );
            }),
            const SizedBox(height: 24),
          ]),
        ),
      ),
    );
  }

  // ── Label maps ──
  String _ageLabel(String v, L l) {
    switch (v) {
      case 'child': return l.t('Child (0-12)', 'குழந்தை (0-12)');
      case 'teen': return l.t('Teen (13-19)', 'இளைஞர் (13-19)');
      case 'adult': return l.t('Adult (20-59)', 'முதிர்வு (20-59)');
      case 'senior': return l.t('Senior (60+)', 'முதியோர் (60+)');
      default: return v;
    }
  }
  String _activityLabel(String v, L l) {
    switch (v) {
      case 'sedentary': return l.t('Sedentary', 'குறைவு');
      case 'moderate': return l.t('Moderate', 'மிதம்');
      case 'active': return l.t('Active', 'அதிகம்');
      default: return v;
    }
  }
  String _dietLabel(String v, L l) {
    switch (v) {
      case 'vegetarian': return l.t('Vegetarian', 'சைவம்');
      case 'non-vegetarian': return l.t('Non-Vegetarian', 'அசைவம்');
      case 'vegan': return l.t('Vegan', 'வீகன்');
      default: return v;
    }
  }
  String _genderLabel(String v, L l) {
    switch (v) {
      case 'male': return l.t('Male', 'ஆண்');
      case 'female': return l.t('Female', 'பெண்');
      case 'other': return l.t('Other', 'மற்றவை');
      default: return v;
    }
  }
  String _goalLabel(String v, L l) {
    switch (v) {
      case 'lose': return l.t('Weight Loss', 'எடை இழப்பு');
      case 'gain': return l.t('Weight Gain', 'எடை அதிகரிப்பு');
      case 'maintain': return l.t('Maintain', 'பராமரிப்பு');
      case 'manage': return l.t('Manage Condition', 'நிலை நிர்வாகம்');
      default: return v;
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final l = L(lang);
    final profileAsync = ref.watch(nutritionProfileProvider);

    // Load existing profile data
    profileAsync.whenData((p) => _loadExistingProfile(p));

    return Scaffold(
      backgroundColor: context.bgPrimary,
      appBar: AppBar(
        title: Text(l.t('Nutrition Profile', 'ஊட்டச்சத்து சுயவிவரம்'), style: TextStyle(color: context.textPrimary, fontSize: 18, fontWeight: FontWeight.w600)),
        backgroundColor: Colors.transparent,
        iconTheme: IconThemeData(color: context.textPrimary),
        elevation: 0,
        actions: [
          // Language toggle pill
          GestureDetector(
            onTap: () => ref.read(languageProvider.notifier).setLanguage(lang == 'en' ? 'ta' : 'en'),
            child: Container(
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.language, size: 16, color: AppColors.accent),
                const SizedBox(width: 4),
                Text(lang == 'en' ? 'EN' : 'TA', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.accent)),
              ]),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // ── SECTION: Personal Settings ──
          _SectionHeader(l.t('PERSONAL SETTINGS', 'தனிப்பட்ட அமைப்புகள்')),
          const SizedBox(height: 8),
          _SettingsGroup(children: [
            _SettingRow(
              icon: Icons.cake_outlined,
              label: l.t('Age Group', 'வயது வகை'),
              value: _ageLabel(_ageGroup, l),
              onTap: () => _showOptionSheet(
                title: l.t('Age Group', 'வயது வகை'),
                subtitle: l.t('Select your age range', 'உங்கள் வயது வரம்பைத் தேர்ந்தெடுக்கவும்'),
                current: _ageGroup,
                options: [
                  ('child', l.t('Child (0-12)', 'குழந்தை (0-12)'), Icons.child_care_outlined),
                  ('teen', l.t('Teen (13-19)', 'இளைஞர் (13-19)'), Icons.boy_outlined),
                  ('adult', l.t('Adult (20-59)', 'முதிர்வு (20-59)'), Icons.person_outline),
                  ('senior', l.t('Senior (60+)', 'முதியோர் (60+)'), Icons.elderly_outlined),
                ],
                onSelect: (v) => setState(() => _ageGroup = v),
              ),
            ),
            _SettingRow(
              icon: Icons.person_outline,
              label: l.t('Gender', 'பாலினம்'),
              value: _genderLabel(_gender, l),
              onTap: () => _showOptionSheet(
                title: l.t('Gender', 'பாலினம்'),
                subtitle: l.t('Select your gender', 'உங்கள் பாலினத்தைத் தேர்ந்தெடுக்கவும்'),
                current: _gender,
                options: [
                  ('male', l.t('Male', 'ஆண்'), Icons.male_outlined),
                  ('female', l.t('Female', 'பெண்'), Icons.female_outlined),
                  ('other', l.t('Other', 'மற்றவை'), Icons.transgender_outlined),
                ],
                onSelect: (v) => setState(() => _gender = v),
              ),
            ),
            _SettingRow(
              icon: Icons.directions_run_outlined,
              label: l.t('Activity Level', 'உடல் உழைப்பு'),
              value: _activityLabel(_activityLevel, l),
              valueColor: _activityLevel == 'active' ? AppColors.accent : _activityLevel == 'moderate' ? _amber : context.textSecondary,
              onTap: () => _showOptionSheet(
                title: l.t('Activity Level', 'உடல் உழைப்பு'),
                subtitle: l.t('How active are you daily?', 'நீங்கள் தினமும் எவ்வளவு சுறுசுறுப்பாக இருக்கிறீர்கள்?'),
                current: _activityLevel,
                options: [
                  ('sedentary', l.t('Sedentary', 'குறைவு'), Icons.weekend_outlined),
                  ('moderate', l.t('Moderate', 'மிதம்'), Icons.directions_walk_outlined),
                  ('active', l.t('Active', 'அதிகம்'), Icons.directions_run_outlined),
                ],
                onSelect: (v) => setState(() => _activityLevel = v),
              ),
            ),
            _SettingRow(
              icon: Icons.restaurant_outlined,
              label: l.t('Dietary Preference', 'உணவு விருப்பம்'),
              value: _dietLabel(_diet, l),
              valueColor: _diet == 'vegan' ? _green : _diet == 'vegetarian' ? AppColors.accent : _orange,
              onTap: () => _showOptionSheet(
                title: l.t('Dietary Preference', 'உணவு விருப்பம்'),
                subtitle: l.t('Choose your diet type', 'உணவு வகையைத் தேர்ந்தெடுக்கவும்'),
                current: _diet,
                options: [
                  ('vegetarian', l.t('Vegetarian', 'சைவம்'), Icons.eco_outlined),
                  ('non-vegetarian', l.t('Non-Vegetarian', 'அசைவம்'), Icons.lunch_dining_outlined),
                  ('vegan', l.t('Vegan', 'வீகன்'), Icons.grass_outlined),
                ],
                onSelect: (v) => setState(() => _diet = v),
              ),
            ),
            _SettingRow(
              icon: Icons.flag_outlined,
              label: l.t('Health Goal', 'உடல்நல இலக்கு'),
              value: _goalLabel(_healthGoal, l),
              valueColor: _healthGoal == 'lose' ? _orange : _healthGoal == 'gain' ? _blue : _green,
              onTap: () => _showOptionSheet(
                title: l.t('Health Goal', 'உடல்நல இலக்கு'),
                subtitle: l.t('What is your primary goal?', 'உங்கள் முதன்மை இலக்கு என்ன?'),
                current: _healthGoal,
                options: [
                  ('lose', l.t('Weight Loss', 'எடை இழப்பு'), Icons.trending_down_outlined),
                  ('gain', l.t('Weight Gain', 'எடை அதிகரிப்பு'), Icons.trending_up_outlined),
                  ('maintain', l.t('Maintain', 'பராமரிப்பு'), Icons.balance_outlined),
                  ('manage', l.t('Manage Condition', 'நிலை நிர்வாகம்'), Icons.medical_services_outlined),
                ],
                onSelect: (v) => setState(() => _healthGoal = v),
              ),
            ),
          ]),

          const SizedBox(height: 28),

          // ── SECTION: Health Conditions ──
          _SectionHeader(l.t('HEALTH CONDITIONS', 'உடல் நிலைகள்')),
          const SizedBox(height: 8),
          _SettingsGroup(children: [
            for (final c in [
              ('diabetes', l.t('Diabetes', 'நீரிழிவு'), Icons.bloodtype_outlined),
              ('hypertension', l.t('Hypertension', 'உயர் இரத்த அழுத்தம்'), Icons.monitor_heart_outlined),
              ('heart_disease', l.t('Heart Disease', 'இதய நோய்'), Icons.favorite_border_outlined),
              ('thyroid', l.t('Thyroid', 'தைராய்டு'), Icons.shield_outlined),
              ('cholesterol', l.t('Cholesterol', 'கொலஸ்ட்ரால்'), Icons.opacity_outlined),
              ('pregnancy', l.t('Pregnancy', 'கர்ப்பம்'), Icons.pregnant_woman_outlined),
              ('anemia', l.t('Anemia', 'இரத்த சோகை'), Icons.water_drop_outlined),
              ('kidney', l.t('Kidney Issue', 'சிறுநீரக பிரச்சனை'), Icons.medical_services_outlined),
            ])
              _SettingToggleRow(
                icon: c.$3,
                label: c.$2,
                value: _conditions.contains(c.$1),
                onChanged: (on) => setState(() {
                  if (on) {
                    _conditions.remove('none');
                    _conditions.add(c.$1);
                  } else {
                    _conditions.remove(c.$1);
                    if (_conditions.isEmpty) _conditions.add('none');
                  }
                }),
              ),
          ]),

          // ── SECTION: Diabetes Biometrics (conditional) ──
          if (_conditions.contains('diabetes')) ...[
            const SizedBox(height: 20),
            _SectionHeader(l.t('DIABETES MONITORING', 'நீரிழிவு கண்காணிப்பு')),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _red.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _red.withValues(alpha: 0.15)),
              ),
              child: Column(children: [
                Row(children: [
                  Icon(Icons.bloodtype, color: _red, size: 18),
                  const SizedBox(width: 8),
                  Text(l.t('These values help AI assess food risk', 'இந்த மதிப்புகள் AI உணவு ஆபத்தை மதிப்பிட உதவுகின்றன'),
                    style: TextStyle(fontSize: 12, color: _red.withValues(alpha: 0.8), fontStyle: FontStyle.italic)),
                ]),
                const SizedBox(height: 16),
                _MetricInputRow(
                  icon: Icons.water_drop_outlined,
                  label: l.t('Fasting Sugar', 'உண்ணாவிரத சர்க்கரை'),
                  suffix: 'mg/dL',
                  controller: _bloodSugarCtrl,
                ),
                const SizedBox(height: 8),
                _MetricInputRow(
                  icon: Icons.analytics_outlined,
                  label: l.t('HbA1c Level', 'HbA1c அளவு'),
                  suffix: '%',
                  controller: _hba1cCtrl,
                ),
              ]),
            ),
          ],

          const SizedBox(height: 28),

          // ── SECTION: Allergies ──
          _SectionHeader(l.t('ALLERGIES & RESTRICTIONS', 'ஒவ்வாமை & கட்டுப்பாடுகள்')),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.overlayLight),
            ),
            child: Row(children: [
              Icon(Icons.no_food_outlined, size: 20, color: context.textSecondary),
              const SizedBox(width: 16),
              Expanded(child: TextField(
                controller: _allergiesCtrl,
                style: TextStyle(color: context.textPrimary, fontSize: 14),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: l.t('e.g., nuts, shellfish, gluten', 'எ.கா., கொட்டைகள், மீன், குளுட்டன்'),
                  hintStyle: TextStyle(color: context.textHint, fontSize: 13),
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              )),
            ]),
          ),

          const SizedBox(height: 28),

          // ── SECTION: Physical Metrics ──
          _SectionHeader(l.t('PHYSICAL METRICS', 'உடல் அளவீடுகள்')),
          const SizedBox(height: 8),
          _SettingsGroup(children: [
            _MetricInputRow(
              icon: Icons.monitor_weight_outlined,
              label: l.t('Weight', 'எடை'),
              suffix: 'kg',
              controller: _weightCtrl,
            ),
            _MetricInputRow(
              icon: Icons.height_outlined,
              label: l.t('Height', 'உயரம்'),
              suffix: 'cm',
              controller: _heightCtrl,
            ),
          ]),

          // BMI indicator (show if both values available)
          Builder(builder: (_) {
            final w = double.tryParse(_weightCtrl.text);
            final h = double.tryParse(_heightCtrl.text);
            if (w == null || h == null || h == 0) return const SizedBox.shrink();
            final bmi = w / ((h / 100) * (h / 100));
            final bmiColor = bmi < 18.5 ? _blue : bmi < 25 ? _green : bmi < 30 ? _amber : _red;
            final bmiLabel = bmi < 18.5
                ? l.t('Underweight', 'எடை குறைவு')
                : bmi < 25
                    ? l.t('Normal', 'சாதாரண')
                    : bmi < 30
                        ? l.t('Overweight', 'எடை அதிகம்')
                        : l.t('Obese', 'பருமன்');
            return Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: bmiColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: bmiColor.withValues(alpha: 0.2)),
              ),
              child: Row(children: [
                Icon(Icons.analytics_outlined, color: bmiColor, size: 20),
                const SizedBox(width: 12),
                Text('BMI: ${bmi.toStringAsFixed(1)}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: bmiColor)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: bmiColor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
                  child: Text(bmiLabel, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: bmiColor)),
                ),
              ]),
            );
          }),

          const SizedBox(height: 36),

          // ── Save Button ──
          SizedBox(
            width: double.infinity, height: 56,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: _saving ? null : () => _save(l),
              child: _saving
                ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: context.textPrimary))
                : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.check_circle_outline, color: context.textPrimary, size: 20),
                    const SizedBox(width: 10),
                    Text(l.t('Save Profile', 'சேமி'), style: TextStyle(color: context.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
                  ]),
            ),
          ),

          const SizedBox(height: 16),

          // Disclaimer
          Center(
            child: Text(
              l.t('This data helps AI provide personalized nutrition analysis.', 'இந்த தரவு AI தனிப்பயனாக்கப்பட்ட ஊட்டச்சத்து பகுப்பாய்வை வழங்க உதவுகிறது.'),
              style: TextStyle(fontSize: 12, color: context.textHint),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 16),
        ]),
      ),
    );
  }
}

// ── Reusable UI primitives for settings UI ──

class _SectionHeader extends StatelessWidget {
  final String label;
  const _SectionHeader(this.label);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 4),
    child: Text(label, style: TextStyle(
      fontSize: 12, fontWeight: FontWeight.w600,
      color: AppColors.accent.withValues(alpha: 0.7),
      letterSpacing: 1.2,
    )),
  );
}

class _SettingsGroup extends StatelessWidget {
  final List<Widget> children;
  const _SettingsGroup({required this.children});
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: context.cardColor,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: context.overlayLight),
    ),
    child: Column(children: [
      for (int i = 0; i < children.length; i++) ...[
        children[i],
        if (i < children.length - 1) Divider(
          height: 0, thickness: 0.5,
          color: context.overlayLight,
          indent: 56,
        ),
      ],
    ]),
  );
}

class _SettingRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;
  final VoidCallback onTap;
  const _SettingRow({required this.icon, required this.label, required this.value, this.valueColor, required this.onTap});
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(16),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      child: Row(children: [
        Icon(icon, size: 20, color: context.textSecondary),
        const SizedBox(width: 16),
        Expanded(child: Text(label, style: TextStyle(fontSize: 15, color: context.textPrimary, fontWeight: FontWeight.w400))),
        Text(value, style: TextStyle(fontSize: 14, color: valueColor ?? context.textTertiary, fontWeight: FontWeight.w500)),
        const SizedBox(width: 8),
        Icon(Icons.chevron_right_rounded, size: 20, color: context.textHint),
      ]),
    ),
  );
}

class _SettingToggleRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _SettingToggleRow({required this.icon, required this.label, required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    child: Row(children: [
      Icon(icon, size: 20, color: value ? AppColors.accent : context.textTertiary),
      const SizedBox(width: 16),
      Expanded(child: Text(label, style: TextStyle(fontSize: 15, color: value ? context.textPrimary : context.textSecondary))),
      SizedBox(
        height: 28,
        child: Switch.adaptive(
          value: value,
          onChanged: onChanged,
          activeThumbColor: AppColors.accent,
          activeTrackColor: AppColors.primary.withValues(alpha: 0.4),
          inactiveTrackColor: context.overlayLight,
          inactiveThumbColor: context.textTertiary,
        ),
      ),
    ]),
  );
}

class _MetricInputRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String suffix;
  final TextEditingController controller;
  const _MetricInputRow({required this.icon, required this.label, required this.suffix, required this.controller});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    child: Row(children: [
      Icon(icon, size: 20, color: context.textSecondary),
      const SizedBox(width: 16),
      Expanded(child: Text(label, style: TextStyle(fontSize: 15, color: context.textPrimary))),
      SizedBox(
        width: 90,
        height: 38,
        child: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textAlign: TextAlign.center,
          style: TextStyle(color: context.textPrimary, fontSize: 15, fontWeight: FontWeight.w500),
          decoration: InputDecoration(
            filled: true,
            fillColor: context.borderSubtle,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
            suffixText: suffix,
            suffixStyle: TextStyle(fontSize: 12, color: context.textTertiary),
            hintText: '–',
            hintStyle: TextStyle(color: context.textHint),
          ),
        ),
      ),
    ]),
  );
}

