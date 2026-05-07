import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers/language_provider.dart';
import '../../../core/constants/app_theme.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen>
    with TickerProviderStateMixin {
  final _ctrl = PageController();
  int _page = 0;
  late final AnimationController _fadeCtrl;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _fadeCtrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }

  void _onPageChanged(int i) {
    setState(() => _page = i);
    _fadeCtrl.reset();
    _fadeCtrl.forward();
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final l = L(lang);
    final size = MediaQuery.of(context).size;

    final pages = [
      _Page(
        image: 'assets/images/onboarding/triage.png',
        color: AppColors.primary,
        tag: l.t('AI POWERED', 'AI இயக்கம்'),
        title: l.t('Smart Health\nAssistant', 'நம்ம AI\nமருத்துவ உதவி'),
        body: l.t(
          'Describe your symptoms in English or Tamil.\nGet safe, AI-powered guidance instantly.',
          'உங்கள் அறிகுறிகளை ஆங்கிலத்திலோ தமிழிலோ சொல்லுங்கள்.\nAI மருத்துவ ஆலோசனை உடனே பெறலாம்.',
        ),
      ),
      _Page(
        image: 'assets/images/onboarding/blood.png',
        color: AppColors.blood,
        tag: l.t('EMERGENCY', 'அவசரம்'),
        title: l.t('Blood Donor\nNetwork', 'இரத்த தானம்\nநெட்வொர்க்'),
        body: l.t(
          'Find matching blood donors within 15 km\nduring emergencies. Fast. Reliable.',
          '15 கி.மீ. சுற்றளவில் பொருத்தமான\nதானியாளர்களை உடனே கண்டுபிடியுங்கள்.',
        ),
      ),
      _Page(
        image: 'assets/images/onboarding/nutrition.png',
        color: AppColors.riskModerate,
        tag: l.t('SCAN & TRACK', 'புகைப்படம் & கண்காணிப்பு'),
        title: l.t('Nutrition\nAnalysis', 'ஊட்டச்சத்து\nபகுப்பாய்வு'),
        body: l.t(
          'Photograph your meal for instant AI nutrition\nanalysis tailored to your health profile.',
          'உணவை புகைப்படம் எடுத்து உடனடி AI\nஊட்டச்சத்து பகுப்பாய்வு பெறுங்கள்.',
        ),
      ),
    ];

    final isLast = _page == pages.length - 1;
    final currentPage = pages[_page];

    return Scaffold(
      backgroundColor: AppColors.darkBg,
      body: Stack(
        children: [
          // ── Background glow ───────────────────────────
          Positioned(
            top: -80,
            left: -80,
            right: -80,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 500),
              height: size.height * 0.55,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.topCenter,
                  radius: 1.2,
                  colors: [
                    currentPage.color.withOpacity(0.15),
                    AppColors.darkBg,
                  ],
                ),
              ),
            ),
          ),

          // ── Page content ──────────────────────────────
          PageView.builder(
            controller: _ctrl,
            itemCount: pages.length,
            onPageChanged: _onPageChanged,
            physics: const BouncingScrollPhysics(),
            itemBuilder: (_, i) => _OnboardPage(
              page: pages[i],
              fadeAnimation: _fadeAnim,
            ),
          ),

          // ── Bottom controls ───────────────────────────
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(
                28,
                32,
                28,
                MediaQuery.of(context).padding.bottom + 24,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    AppColors.darkBg.withOpacity(0.8),
                    AppColors.darkBg,
                  ],
                  stops: const [0.0, 0.4, 1.0],
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Page indicator
                  _PageIndicator(
                    count: pages.length,
                    current: _page,
                    color: currentPage.color,
                  ),
                  const SizedBox(height: 28),

                  // Buttons
                  if (isLast) ...[
                    // Sign In
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => context.go('/login'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          elevation: 4,
                          shadowColor: AppColors.primary.withOpacity(0.4),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              l.t('Get Started', 'தொடங்குங்கள்'),
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.3,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.arrow_forward_rounded, size: 20),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Create Account
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () => context.go('/register'),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                            color: AppColors.accent.withOpacity(0.4),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          l.t('Create Account', 'புதிய கணக்கு உருவாக்கு'),
                          style: const TextStyle(
                            color: AppColors.accent,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ] else
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => _ctrl.nextPage(
                          duration: const Duration(milliseconds: 400),
                          curve: Curves.easeInOut,
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: currentPage.color,
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          elevation: 4,
                          shadowColor:
                              currentPage.color.withOpacity(0.4),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              l.t('Next', 'அடுத்து'),
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.arrow_forward_rounded, size: 20),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // ── Skip button ───────────────────────────────
          if (!isLast)
            Positioned(
              top: MediaQuery.of(context).padding.top + 8,
              right: 16,
              child: TextButton(
                onPressed: () => context.go('/login'),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                ),
                child: Text(
                  l.t('Skip', 'தவிர்'),
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.5),
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),

          // ── Language toggle ────────────────────────────
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            left: 16,
            child: _LangToggle(),
          ),
        ],
      ),
    );
  }
}

// ── Page indicator ──────────────────────────────────────────

class _PageIndicator extends StatelessWidget {
  final int count;
  final int current;
  final Color color;
  const _PageIndicator({
    required this.count,
    required this.current,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(
          count,
          (i) => AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: i == current ? 32 : 8,
            height: 4,
            decoration: BoxDecoration(
              color: i == current ? color : Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(2),
              boxShadow: i == current
                  ? [
                      BoxShadow(
                        color: color.withOpacity(0.5),
                        blurRadius: 8,
                      ),
                    ]
                  : null,
            ),
          ),
        ),
      );
}

// ── Language toggle ─────────────────────────────────────────

class _LangToggle extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);
    return GestureDetector(
      onTap: () => ref
          .read(languageProvider.notifier)
          .setLanguage(lang == 'en' ? 'ta' : 'en'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.08),
          borderRadius: BorderRadius.circular(24),
          border:
              Border.all(color: Colors.white.withOpacity(0.12)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              lang == 'en' ? '🇮🇳' : '🇬🇧',
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(width: 6),
            Text(
              lang == 'en' ? 'தமிழ்' : 'EN',
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Page data ───────────────────────────────────────────────

class _Page {
  final String image;
  final Color color;
  final String tag;
  final String title;
  final String body;
  const _Page({
    required this.image,
    required this.color,
    required this.tag,
    required this.title,
    required this.body,
  });
}

// ── Onboard page content ────────────────────────────────────

class _OnboardPage extends StatelessWidget {
  final _Page page;
  final Animation<double> fadeAnimation;
  const _OnboardPage({required this.page, required this.fadeAnimation});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        28,
        MediaQuery.of(context).padding.top + 56,
        28,
        240,
      ),
      child: Column(
        children: [
          // ── Hero image ────────────────────────────
          FadeTransition(
            opacity: fadeAnimation,
            child: Container(
              width: size.width * 0.65,
              height: size.width * 0.65,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                boxShadow: [
                  BoxShadow(
                    color: page.color.withOpacity(0.3),
                    blurRadius: 48,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(32),
                child: Image.asset(
                  page.image,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          const SizedBox(height: 40),

          // ── Tag chip ──────────────────────────────
          FadeTransition(
            opacity: fadeAnimation,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: page.color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: page.color.withOpacity(0.3),
                ),
              ),
              child: Text(
                page.tag,
                style: TextStyle(
                  color: page.color,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // ── Title ─────────────────────────────────
          FadeTransition(
            opacity: fadeAnimation,
            child: Text(
              page.title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                height: 1.15,
                letterSpacing: -0.5,
              ),
            ),
          ),
          const SizedBox(height: 16),

          // ── Body ──────────────────────────────────
          FadeTransition(
            opacity: fadeAnimation,
            child: Text(
              page.body,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                color: Colors.white.withOpacity(0.6),
                height: 1.7,
                letterSpacing: 0.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
