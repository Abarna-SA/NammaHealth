import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers/language_provider.dart';
import '../../../core/constants/app_theme.dart';
import '../../providers/providers.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  String _getGreeting(L l) {
    final hour = DateTime.now().hour;
    if (hour < 12) return l.t('Good Morning', 'காலை வணக்கம்');
    if (hour < 17) return l.t('Good Afternoon', 'மதிய வணக்கம்');
    return l.t('Good Evening', 'மாலை வணக்கம்');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);
    final l = L(lang);
    
    return Scaffold(
      backgroundColor: context.bgPrimary,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // ── Sticky Header ──────────────────────────────
            SliverPersistentHeader(
              pinned: true,
              delegate: _StickyHeaderDelegate(l: l, greeting: _getGreeting(l)),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // Welcome Banner
                  _buildWelcomeCard(l, context, ref),
                  const SizedBox(height: 32),
                  
                  // Quick Actions
                  Row(
                    children: [
                      Text(
                        l.t('Quick Actions', 'விரைவு சேவைகள்'),
                        style: TextStyle(
                          color: context.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.accent.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          l.t('3 Services', '3 சேவைகள்'),
                          style: const TextStyle(
                            color: AppColors.accent,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildActionTile(
                    context,
                    title: l.t('AI Triage', 'AI பரிசோதனை'),
                    subtitle: l.t('AI-powered symptom check', 'AI அறிகுறி பரிசோதனை'),
                    icon: Icons.health_and_safety_rounded,
                    color: const Color(0xFF42A5F5),
                    onTap: () => context.go('/triage'),
                  ),
                  const SizedBox(height: 8),
                  _buildActionTile(
                    context,
                    title: l.t('Blood Bank', 'ரத்த வங்கி'),
                    subtitle: l.t('Find donors nearby', 'அருகிலுள்ள நன்கொடையாளர்கள்'),
                    icon: Icons.bloodtype_rounded,
                    color: const Color(0xFFEF5350),
                    onTap: () => context.go('/blood'),
                  ),
                  const SizedBox(height: 8),
                  _buildActionTile(
                    context,
                    title: l.t('Nutrition Log', 'உணவுப் பதிவு'),
                    subtitle: l.t('Track daily meals', 'தினசரி உணவைக் கண்காணிக்கவும்'),
                    icon: Icons.restaurant_rounded,
                    color: const Color(0xFF66BB6A),
                    onTap: () => context.go('/nutrition'),
                  ),
                  
                  const SizedBox(height: 20),

                  // ═══════════════════════════════════════════
                  // BLOOD DONOR NEED — ALERT NOTIFICATION
                  // ═══════════════════════════════════════════
                  Row(
                    children: [
                      Text(
                        l.t('Donor Alerts', 'நன்கொடை எச்சரிக்கை'),
                        style: TextStyle(
                          color: context.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEF5350).withOpacity(0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 5,
                              height: 5,
                              decoration: const BoxDecoration(
                                color: Color(0xFFEF5350),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'URGENT',
                              style: TextStyle(
                                color: Color(0xFFEF5350),
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      decoration: BoxDecoration(
                        color: context.cardColor,
                        border: Border(
                          left: BorderSide(color: Color(0xFFEF5350), width: 4),
                        ),
                      ),
                      padding: const EdgeInsets.fromLTRB(14, 16, 16, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEF5350).withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(Icons.bloodtype_rounded, color: Color(0xFFEF5350), size: 18),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          'O+',
                                          style: TextStyle(
                                            color: Color(0xFFEF5350),
                                            fontSize: 16,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          l.t('Blood Needed', 'ரத்தம் தேவை'),
                                          style: TextStyle(
                                            color: context.textPrimary,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Row(
                                      children: [
                                        Icon(Icons.location_on_outlined, size: 13, color: context.textTertiary),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            l.t('GH Madurai · 2.3 km', 'அரசு மருத்துவமனை மதுரை · 2.3 கி.மீ'),
                                            style: TextStyle(
                                              color: context.textTertiary,
                                              fontSize: 12,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: context.overlayLight,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.schedule_rounded, size: 12, color: context.textTertiary),
                                    const SizedBox(width: 4),
                                    Text(
                                      l.t('30 min ago', '30 நிமிடம் முன்'),
                                      style: TextStyle(
                                        color: context.textTertiary,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [Color(0xFFEF5350), Color(0xFFC62828)],
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  l.t('Respond Now', 'பதிலளிக்கவும்'),
                                  style: TextStyle(
                                    color: context.textPrimary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 28),


                  // Health Insights — Bento Grid
                  Row(
                    children: [
                      Text(
                        l.t('Health Insights', 'சுகாதார குறிப்புகள்'),
                        style: TextStyle(
                          color: context.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF42A5F5).withOpacity(0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Insights',
                          style: TextStyle(
                            color: Color(0xFF42A5F5),
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // ── Row 1: Hydration (tall) + Sleep & Steps (stacked) ──
                  SizedBox(
                    height: 180,
                    child: Row(
                      children: [
                        // Hydration — tall left card
                        Expanded(
                          flex: 5,
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  const Color(0xFF1565C0).withOpacity(0.25),
                                  const Color(0xFF0D47A1).withOpacity(0.15),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: const Color(0xFF42A5F5).withOpacity(0.12)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.water_drop_rounded, color: Color(0xFF42A5F5), size: 18),
                                    const SizedBox(width: 6),
                                    Text(
                                      l.t('Hydration', 'நீர்ச்சத்து'),
                                      style: const TextStyle(
                                        color: Color(0xFF42A5F5),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                const Spacer(),
                                // Circular ring
                                Center(
                                  child: SizedBox(
                                    width: 72,
                                    height: 72,
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        SizedBox(
                                          width: 72,
                                          height: 72,
                                          child: CircularProgressIndicator(
                                            value: 0.6,
                                            strokeWidth: 5,
                                            backgroundColor: context.overlayLight,
                                            valueColor: const AlwaysStoppedAnimation(Color(0xFF42A5F5)),
                                            strokeCap: StrokeCap.round,
                                          ),
                                        ),
                                        Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              '1.8L',
                                              style: TextStyle(
                                                color: context.textPrimary,
                                                fontSize: 18,
                                                fontWeight: FontWeight.w800,
                                                height: 1,
                                              ),
                                            ),
                                            Text(
                                              '/3L',
                                              style: TextStyle(
                                                color: context.textTertiary,
                                                fontSize: 10,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  l.t('60% of daily goal', 'தினசரி இலக்கின் 60%'),
                                  style: TextStyle(
                                    color: context.textTertiary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        // Right column: Sleep + Steps
                        Expanded(
                          flex: 4,
                          child: Column(
                            children: [
                              // Sleep
                              Expanded(
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        const Color(0xFF7C4DFF).withOpacity(0.2),
                                        const Color(0xFF6200EA).withOpacity(0.1),
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: const Color(0xFF7C4DFF).withOpacity(0.12)),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(Icons.nightlight_rounded, color: Color(0xFFB388FF), size: 16),
                                          const SizedBox(width: 5),
                                          Text(
                                            l.t('Sleep', 'தூக்கம்'),
                                            style: const TextStyle(
                                              color: Color(0xFFB388FF),
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Row(
                                        crossAxisAlignment: CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            '7.5',
                                            style: TextStyle(
                                              color: context.textPrimary,
                                              fontSize: 22,
                                              fontWeight: FontWeight.w800,
                                              height: 1,
                                            ),
                                          ),
                                          const SizedBox(width: 3),
                                          Text(
                                            l.t('hrs', 'மணி'),
                                            style: TextStyle(
                                              color: context.textTertiary,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              // Steps
                              Expanded(
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        const Color(0xFFFF8F00).withOpacity(0.2),
                                        const Color(0xFFE65100).withOpacity(0.1),
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: const Color(0xFFFFAB40).withOpacity(0.12)),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(Icons.directions_walk_rounded, color: Color(0xFFFFAB40), size: 16),
                                          const SizedBox(width: 5),
                                          Text(
                                            l.t('Steps', 'அடிகள்'),
                                            style: const TextStyle(
                                              color: Color(0xFFFFAB40),
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Row(
                                        crossAxisAlignment: CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            '4,230',
                                            style: TextStyle(
                                              color: context.textPrimary,
                                              fontSize: 22,
                                              fontWeight: FontWeight.w800,
                                              height: 1,
                                            ),
                                          ),
                                          const SizedBox(width: 3),
                                          Text(
                                            '/8K',
                                            style: TextStyle(
                                              color: context.textTertiary,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  // ── Row 2: Daily Tip (full-width) ──
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: context.cardColor,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: context.borderSubtle),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: const Color(0xFF66BB6A).withOpacity(0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(Icons.tips_and_updates_rounded, color: Color(0xFF66BB6A), size: 20),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l.t('Daily Tip', 'தினசரி குறிப்பு'),
                                style: TextStyle(
                                  color: context.textPrimary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l.t(
                                  'Eat 5 servings of fruits & vegetables daily.',
                                  'தினமும் 5 பரிமாறல் பழங்கள் & காய்கறிகள் சாப்பிடுங்கள்.',
                                ),
                                style: TextStyle(
                                  color: context.textTertiary,
                                  fontSize: 12,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: context.overlayMedium,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ═══════════════════════════════════════════
                  // RECENT TRIAGE SESSIONS
                  // ═══════════════════════════════════════════
                  Row(
                    children: [
                      Text(
                        l.t('Recent Triage', 'சமீபத்திய பரிசோதனை'),
                        style: TextStyle(
                          color: context.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF4CAF50).withOpacity(0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'AI',
                          style: TextStyle(
                            color: Color(0xFF4CAF50),
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Triage card 1
                  _buildTriageCard(
                    context, l,
                    title: l.t('Mild Headache', 'லேசான தலைவலி'),
                    severity: l.t('Mild', 'லேசான'),
                    severityColor: const Color(0xFF4CAF50),
                    time: l.t('2 hours ago', '2 மணி நேரம் முன்'),
                    icon: Icons.psychology_rounded,
                  ),
                  const SizedBox(height: 8),
                  // Triage card 2
                  _buildTriageCard(
                    context, l,
                    title: l.t('Stomach Ache', 'வயிற்று வலி'),
                    severity: l.t('Moderate', 'மிதமான'),
                    severityColor: const Color(0xFFFF9800),
                    time: l.t('Yesterday', 'நேற்று'),
                    icon: Icons.healing_rounded,
                  ),

                  const SizedBox(height: 28),

                  // ═══════════════════════════════════════════
                  // TODAY'S NUTRITION — PROFESSIONAL MEAL TRACKER
                  // ═══════════════════════════════════════════
                  Row(
                    children: [
                      Text(
                        l.t('Today\'s Nutrition', 'இன்றைய ஊட்டச்சத்து'),
                        style: TextStyle(
                          color: context.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFF66BB6A).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '1,310 / 2,000 cal',
                          style: TextStyle(
                            color: Color(0xFF66BB6A),
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Daily calorie progress bar
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: 0.655,
                      minHeight: 4,
                      backgroundColor: context.borderSubtle,
                      valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF66BB6A)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Macro summary row
                  Row(
                    children: [
                      _buildMacroPill('P', '52g', const Color(0xFF42A5F5)),
                      const SizedBox(width: 6),
                      _buildMacroPill('C', '168g', const Color(0xFFFFA726)),
                      const SizedBox(width: 6),
                      _buildMacroPill('F', '38g', const Color(0xFFEF5350)),
                      const Spacer(),
                      Text(
                        l.t('View All', 'அனைத்தும்'),
                        style: TextStyle(
                          color: AppColors.accent.withOpacity(0.7),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // Meal cards
                  _buildMealRow(
                    context: context,
                    icon: Icons.wb_sunny_rounded,
                    iconColor: const Color(0xFFFFA726),
                    meal: l.t('Breakfast', 'காலை'),
                    time: '8:30 AM',
                    calories: '320',
                    items: ['🥣 ${l.t('Oats', 'ஓட்ஸ்')}', '🍌 ${l.t('Banana', 'வாழை')}', '🥛 ${l.t('Milk', 'பால்')}'],
                    macros: {'P': '12g', 'C': '48g', 'F': '8g'},
                  ),
                  const SizedBox(height: 10),
                  _buildMealRow(
                    context: context,
                    icon: Icons.light_mode_rounded,
                    iconColor: const Color(0xFF42A5F5),
                    meal: l.t('Lunch', 'மதியம்'),
                    time: '1:15 PM',
                    calories: '580',
                    items: ['🍚 ${l.t('Rice', 'சாதம்')}', '🍲 ${l.t('Sambar', 'சாம்பார்')}', '🥗 ${l.t('Salad', 'சாலட்')}'],
                    macros: {'P': '24g', 'C': '82g', 'F': '18g'},
                  ),
                  const SizedBox(height: 10),
                  _buildMealRow(
                    context: context,
                    icon: Icons.nightlight_round,
                    iconColor: const Color(0xFFAB47BC),
                    meal: l.t('Dinner', 'இரவு'),
                    time: '8:00 PM',
                    calories: '410',
                    items: ['🫓 ${l.t('Chapati', 'சப்பாத்தி')}', '🫘 ${l.t('Dal', 'பருப்பு')}', '🥒 ${l.t('Raita', 'ரைத்தா')}'],
                    macros: {'P': '16g', 'C': '38g', 'F': '12g'},
                  ),

                  const SizedBox(height: 32),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeCard(L l, BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authNotifierProvider);
    final userName = authState.whenData((user) => user?.name ?? 'User').value ?? 'User';

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1B6B45), Color(0xFF134F34), Color(0xFF0F3D25)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1B6B45).withOpacity(0.35),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Decorative circle
          Positioned(
            right: -30,
            top: -30,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: context.overlayLight,
              ),
            ),
          ),
          Positioned(
            right: 10,
            bottom: -20,
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: context.overlayLight,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Health status pill
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: context.overlayMedium,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: context.overlayMedium),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFF5CB98A),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      l.t('Health Monitor Active', 'சுகாதார கண்காணிப்பு செயலில்'),
                      style: TextStyle(
                        color: context.textPrimary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              // Personalized title
              Text(
                l.t(
                  'Hi $userName,\nHow are you feeling?',
                  'வணக்கம் $userName,\nஎப்படி உணர்கிறீர்கள்?',
                ),
                style: TextStyle(
                  color: context.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 22),
              // Professional CTA
              GestureDetector(
                onTap: () => context.go('/triage'),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
                  decoration: BoxDecoration(
                    color: context.textPrimary,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.15),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.health_and_safety_rounded,
                        color: AppColors.primary,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        l.t('Start Health Check', 'சுகாதார பரிசோதனை'),
                        style: const TextStyle(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        color: AppColors.primary,
                        size: 16,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
  Widget _buildTriageCard(
    BuildContext context, L l, {
    required String title,
    required String severity,
    required Color severityColor,
    required String time,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderSubtle),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: severityColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: severityColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: context.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: severityColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        severity,
                        style: TextStyle(
                          color: severityColor,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      time,
                      style: TextStyle(
                        color: context.textTertiary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            color: context.textHint,
            size: 20,
          ),
        ],
      ),
    );
  }

  Widget _buildMacroPill(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            value,
            style: TextStyle(
              color: color.withOpacity(0.7),
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMealRow({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required String meal,
    required String time,
    required String calories,
    required List<String> items,
    required Map<String, String> macros,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row: icon + meal name + time + calories
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 17, color: iconColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      meal,
                      style: TextStyle(
                        color: context.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      time,
                      style: TextStyle(
                        color: context.textTertiary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$calories cal',
                  style: TextStyle(
                    color: iconColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Food items row
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: items.map((item) => Text(
              item,
              style: TextStyle(
                color: context.textSecondary,
                fontSize: 12,
              ),
            )).toList(),
          ),
          const SizedBox(height: 8),
          // Micro macro pills
          Row(
            children: [
              ...macros.entries.map((e) => Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: context.overlayLight,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '${e.key} ${e.value}',
                    style: TextStyle(
                      color: context.textTertiary,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              )),
            ],
          ),
        ],
      ),
    );
  }


  Widget _buildActionTile(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: context.cardColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: context.borderSubtle),
        ),
        child: Row(
          children: [
            // Icon container
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            // Title + subtitle
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: context.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: context.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            // Chevron
            Icon(
              Icons.chevron_right_rounded,
              color: context.textHint,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Sticky Header Delegate ─────────────────────────────────
class _StickyHeaderDelegate extends SliverPersistentHeaderDelegate {
  final L l;
  final String greeting;

  const _StickyHeaderDelegate({required this.l, required this.greeting});

  @override
  double get maxExtent => 80;
  @override
  double get minExtent => 80;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      decoration: BoxDecoration(
        color: context.bgPrimary,
        border: Border(
          bottom: BorderSide(
            color: AppColors.accent.withOpacity(0.12),
            width: 1,
          ),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(24, 12, 16, 12),
      child: Row(
            children: [
              // ── App Name + Greeting ──
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.t('Namma Health', 'நம்ம ஹெல்த்'),
                      style: TextStyle(
                        color: context.textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(
                          Icons.favorite_rounded,
                          size: 12,
                          color: AppColors.accent.withOpacity(0.7),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          greeting,
                          style: TextStyle(
                            color: context.textSecondary,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.1,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // ── Notification Bell ──
              _HeaderIconButton(
                icon: Icons.notifications_none_rounded,
                hasBadge: true,
                onTap: () => context.go('/blood/notifications'),
              ),
              const SizedBox(width: 8),

              // ── User Avatar ──
              GestureDetector(
                onTap: () => context.go('/profile'),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        AppColors.accent.withOpacity(0.3),
                        AppColors.primary.withOpacity(0.5),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    border: Border.all(
                      color: AppColors.accent.withOpacity(0.25),
                      width: 1.5,
                    ),
                  ),
                  child: Icon(
                    Icons.person_rounded,
                    color: context.textSecondary,
                    size: 22,
                  ),
                ),
              ),
            ],
          ),
    );
  }

  @override
  bool shouldRebuild(covariant _StickyHeaderDelegate oldDelegate) =>
      greeting != oldDelegate.greeting;
}

// ── Header Icon Button with optional Badge ─────────────────
class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final bool hasBadge;
  final VoidCallback onTap;

  const _HeaderIconButton({
    required this.icon,
    this.hasBadge = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: context.overlayLight,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: context.borderSubtle,
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(icon, color: context.textSecondary, size: 22),
            if (hasBadge)
              Positioned(
                top: 9,
                right: 9,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    shape: BoxShape.circle,
                    border: Border.all(color: context.bgPrimary, width: 1.5),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
