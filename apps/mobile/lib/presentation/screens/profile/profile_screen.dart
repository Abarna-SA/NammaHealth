import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/providers/language_provider.dart';
import '../../../core/providers/theme_provider.dart';
import '../../providers/providers.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);
    final l = L(lang);
    final authState = ref.watch(authNotifierProvider);
    final themeMode = ref.watch(themeNotifierProvider);

    final user = authState.valueOrNull;
    final userName = user?.name ?? 'User';
    final userPhone = user?.phone ?? '';
    final userLanguage = lang == 'ta' ? l.t('Tamil', 'தமிழ்') : l.t('English', 'ஆங்கிலம்');
    final userDistrict = user?.district ?? l.t('Not set', 'அமைக்கவில்லை');

    // Initials for avatar
    final initials = userName.split(' ').where((s) => s.isNotEmpty).take(2).map((s) => s[0].toUpperCase()).join();

    return Scaffold(
      backgroundColor: context.bgPrimary,
      appBar: AppBar(
        backgroundColor: context.bgPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: context.textPrimary),
          onPressed: () => context.go('/home'),
        ),
        title: Text(
          l.t('Profile', 'சுயவிவரம்'),
          style: TextStyle(
            color: context.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── User Info Card ──────────────────────────────────
            _UserInfoCard(
              initials: initials,
              name: userName,
              phone: userPhone,
              language: userLanguage,
              district: userDistrict,
              userId: user?.id ?? '',
              l: l,
            ),
            const SizedBox(height: 28),

            // ── Account Section ────────────────────────────────
            _SectionLabel(label: l.t('ACCOUNT', 'கணக்கு')),
            const SizedBox(height: 10),
            _SettingsGroup(children: [
              _SettingsTile(
                icon: Icons.language_rounded,
                iconColor: const Color(0xFF3B82F6),
                title: l.t('Language', 'மொழி'),
                value: userLanguage,
                onTap: () => _showLanguageSheet(context, ref, l),
              ),
              _SettingsTile(
                icon: Icons.location_on_outlined,
                iconColor: const Color(0xFFF59E0B),
                title: l.t('District', 'மாவட்டம்'),
                value: userDistrict,
                onTap: () {},
              ),
            ]),
            const SizedBox(height: 28),

            // ── Preferences Section ────────────────────────────
            _SectionLabel(label: l.t('PREFERENCES', 'விருப்பங்கள்')),
            const SizedBox(height: 10),
            _SettingsGroup(children: [
              _SettingsTile(
                icon: themeMode == ThemeMode.dark
                    ? Icons.dark_mode_rounded
                    : themeMode == ThemeMode.light
                        ? Icons.light_mode_rounded
                        : Icons.brightness_auto_rounded,
                iconColor: const Color(0xFF8B5CF6),
                title: l.t('Color Mode', 'நிற பயன்முறை'),
                value: _themeModeLabel(themeMode, l),
                onTap: () => _showThemeSheet(context, ref, l, themeMode),
              ),
            ]),
            const SizedBox(height: 28),

            // ── App Info Section ───────────────────────────────
            _SectionLabel(label: l.t('APP INFO', 'செயலி தகவல்')),
            const SizedBox(height: 10),
            _SettingsGroup(children: [
              _SettingsTile(
                icon: Icons.info_outline_rounded,
                iconColor: const Color(0xFF06B6D4),
                title: l.t('About NammaHealth', 'நம்ம ஹெல்த் பற்றி'),
                onTap: () {},
              ),
              _SettingsTile(
                icon: Icons.description_outlined,
                iconColor: const Color(0xFF64748B),
                title: l.t('Terms of Service', 'சேவை விதிமுறைகள்'),
                onTap: () {},
              ),
              _SettingsTile(
                icon: Icons.shield_outlined,
                iconColor: const Color(0xFF10B981),
                title: l.t('Privacy Policy', 'தனியுரிமை கொள்கை'),
                onTap: () {},
                showDivider: false,
              ),
            ]),
            const SizedBox(height: 32),

            // ── Sign Out Button ────────────────────────────────
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () async {
                  final confirmed = await _showSignOutConfirm(context, l);
                  if (confirmed == true && context.mounted) {
                    ref.read(authNotifierProvider.notifier).logout();
                    if (context.mounted) context.go('/login');
                  }
                },
                icon: Icon(Icons.logout_rounded, size: 18),
                label: Text(l.t('Sign Out', 'வெளியேறு')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFEF4444),
                  side: const BorderSide(color: Color(0xFFEF4444), width: 1.2),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // ── Footer ─────────────────────────────────────────
            Center(
              child: Text(
                'v1.0.0 · NammaHealth',
                style: TextStyle(
                  color: context.textTertiary,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _themeModeLabel(ThemeMode mode, L l) => switch (mode) {
    ThemeMode.dark   => l.t('Dark', 'இருண்ட'),
    ThemeMode.light  => l.t('Light', 'ஒளி'),
    ThemeMode.system => l.t('System', 'சாதன'),
  };

  Future<bool?> _showSignOutConfirm(BuildContext context, L l) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          l.t('Sign Out?', 'வெளியேறுவீர்களா?'),
          style: TextStyle(color: ctx.textPrimary, fontWeight: FontWeight.w700),
        ),
        content: Text(
          l.t(
            'You will need to sign in again to access your health data.',
            'உங்கள் சுகாதார தரவை அணுக மீண்டும் உள்நுழைய வேண்டும்.',
          ),
          style: TextStyle(color: ctx.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.t('Cancel', 'ரத்து'), style: TextStyle(color: ctx.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.t('Sign Out', 'வெளியேறு'), style: const TextStyle(color: Color(0xFFEF4444))),
          ),
        ],
      ),
    );
  }

  void _showThemeSheet(BuildContext context, WidgetRef ref, L l, ThemeMode current) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ThemeBottomSheet(
        currentMode: current,
        l: l,
        onSelect: (mode) {
          ref.read(themeNotifierProvider.notifier).setTheme(mode);
          Navigator.pop(ctx);
        },
      ),
    );
  }

  void _showLanguageSheet(BuildContext context, WidgetRef ref, L l) {
    final currentLang = ref.read(languageProvider);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _LanguageBottomSheet(
        currentLang: currentLang,
        l: l,
        onSelect: (lang) {
          ref.read(languageProvider.notifier).setLanguage(lang);
          Navigator.pop(ctx);
        },
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// ── User Info Card ────────────────────────────────────────
// ═══════════════════════════════════════════════════════════
class _UserInfoCard extends StatelessWidget {
  final String initials, name, phone, language, district, userId;
  final L l;

  const _UserInfoCard({
    required this.initials,
    required this.name,
    required this.phone,
    required this.language,
    required this.district,
    required this.userId,
    required this.l,
  });

  @override
  Widget build(BuildContext context) {
    final shortId = userId.length > 8 ? '${userId.substring(0, 8)}…' : userId;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.borderSubtle),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(context.isDark ? 0.3 : 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              // ── Avatar ──
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.accent],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    initials,
                    style: TextStyle(
                      color: context.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // ── Details ──
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        color: context.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      phone,
                      style: TextStyle(
                        color: context.textSecondary,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$language · $district',
                      style: TextStyle(
                        color: context.textTertiary,
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(color: context.borderSubtle, height: 1),
          const SizedBox(height: 14),
          Row(
            children: [
              _InfoChip(
                icon: Icons.calendar_today_rounded,
                label: l.t('Member since Mar 2026', 'உறுப்பினர் மார் 2026 முதல்'),
                context: context,
              ),
              const SizedBox(width: 16),
              _InfoChip(
                icon: Icons.fingerprint_rounded,
                label: 'ID: $shortId',
                context: context,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final BuildContext context;

  const _InfoChip({required this.icon, required this.label, required this.context});

  @override
  Widget build(BuildContext cxt) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: context.textTertiary),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            color: context.textTertiary,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════
// ── Shared Section / Settings Widgets ─────────────────────
// ═══════════════════════════════════════════════════════════
class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        label,
        style: TextStyle(
          color: AppColors.primary,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  final List<Widget> children;
  const _SettingsGroup({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderSubtle),
      ),
      child: Column(children: children),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String? value;
  final VoidCallback onTap;
  final bool showDivider;

  const _SettingsTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    this.value,
    required this.onTap,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: showDivider ? null : const BorderRadius.vertical(bottom: Radius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: iconColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 18, color: iconColor),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: context.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                if (value != null)
                  Text(
                    value!,
                    style: TextStyle(
                      color: context.textTertiary,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                const SizedBox(width: 6),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: context.textHint,
                ),
              ],
            ),
          ),
        ),
        if (showDivider)
          Divider(height: 1, indent: 64, color: context.borderSubtle),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════
// ── Theme Bottom Sheet ────────────────────────────────────
// ═══════════════════════════════════════════════════════════
class _ThemeBottomSheet extends StatelessWidget {
  final ThemeMode currentMode;
  final L l;
  final ValueChanged<ThemeMode> onSelect;

  const _ThemeBottomSheet({
    required this.currentMode,
    required this.l,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: context.textHint,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            l.t('Color Mode', 'நிற பயன்முறை'),
            style: TextStyle(
              color: context.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 20),
          _ThemeOption(
            icon: Icons.dark_mode_rounded,
            label: l.t('Dark', 'இருண்ட'),
            subtitle: l.t('Easy on the eyes', 'கண்களுக்கு இதம்'),
            isSelected: currentMode == ThemeMode.dark,
            onTap: () => onSelect(ThemeMode.dark),
          ),
          const SizedBox(height: 10),
          _ThemeOption(
            icon: Icons.light_mode_rounded,
            label: l.t('Light', 'ஒளி'),
            subtitle: l.t('Clean & bright', 'சுத்தமான & பிரகாசமான'),
            isSelected: currentMode == ThemeMode.light,
            onTap: () => onSelect(ThemeMode.light),
          ),
          const SizedBox(height: 10),
          _ThemeOption(
            icon: Icons.brightness_auto_rounded,
            label: l.t('System', 'சாதன'),
            subtitle: l.t('Follow device theme', 'சாதன தீமை பின்பற்று'),
            isSelected: currentMode == ThemeMode.system,
            onTap: () => onSelect(ThemeMode.system),
          ),
        ],
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  final IconData icon;
  final String label, subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  const _ThemeOption({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withOpacity(context.isDark ? 0.12 : 0.08)
              : context.overlayLight,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppColors.primary.withOpacity(0.4) : context.borderSubtle,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 22, color: isSelected ? AppColors.primary : context.textSecondary),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: context.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: context.textTertiary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Container(
                width: 24,
                height: 24,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary,
                ),
                child: Icon(Icons.check_rounded, size: 16, color: context.textPrimary),
              ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// ── Language Bottom Sheet ─────────────────────────────────
// ═══════════════════════════════════════════════════════════
class _LanguageBottomSheet extends StatelessWidget {
  final String currentLang;
  final L l;
  final ValueChanged<String> onSelect;

  const _LanguageBottomSheet({
    required this.currentLang,
    required this.l,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: context.textHint,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            l.t('Language', 'மொழி'),
            style: TextStyle(
              color: context.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 20),
          _ThemeOption(
            icon: Icons.translate_rounded,
            label: 'English',
            subtitle: 'Use English throughout the app',
            isSelected: currentLang == 'en',
            onTap: () => onSelect('en'),
          ),
          const SizedBox(height: 10),
          _ThemeOption(
            icon: Icons.translate_rounded,
            label: 'தமிழ்',
            subtitle: 'செயலி முழுவதும் தமிழ் பயன்படுத்து',
            isSelected: currentLang == 'ta',
            onTap: () => onSelect('ta'),
          ),
        ],
      ),
    );
  }
}
