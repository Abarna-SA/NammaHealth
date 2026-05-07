import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_theme.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers/language_provider.dart';

class LanguageScreen extends ConsumerWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.darkBg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),
              // Logo
              Container(
                width: 64, height: 64,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(Icons.favorite_rounded, color: Colors.white, size: 36),
              ),
              const SizedBox(height: 32),
              const Text(
                'Choose Language',
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              const Text(
                'மொழியை தேர்ந்தெடுங்கள்',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w400, color: AppColors.accent),
              ),
              const SizedBox(height: 12),
              const Text(
                'Select your preferred language to continue',
                style: TextStyle(fontSize: 14, color: Colors.white54),
              ),
              const SizedBox(height: 48),

              // English option
              _LanguageTile(
                flag: '🇬🇧',
                language: 'English',
                subtitle: 'Continue in English',
                onTap: () async {
                  await ref.read(languageProvider.notifier).setLanguage('en');
                  if (context.mounted) context.go('/onboarding');
                },
              ),
              const SizedBox(height: 16),

              // Tamil option
              _LanguageTile(
                flag: '🇮🇳',
                language: 'தமிழ்',
                subtitle: 'தமிழில் தொடருங்கள்',
                onTap: () async {
                  await ref.read(languageProvider.notifier).setLanguage('ta');
                  if (context.mounted) context.go('/onboarding');
                },
              ),

              const Spacer(),
              Center(
                child: Text(
                  'நம்ம Health • v1.0',
                  style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.3)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LanguageTile extends StatefulWidget {
  final String flag;
  final String language;
  final String subtitle;
  final VoidCallback onTap;
  const _LanguageTile({
    required this.flag, required this.language,
    required this.subtitle, required this.onTap,
  });

  @override
  State<_LanguageTile> createState() => _LanguageTileState();
}

class _LanguageTileState extends State<_LanguageTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTapDown: (_) => setState(() => _pressed = true),
    onTapUp: (_) { setState(() => _pressed = false); widget.onTap(); },
    onTapCancel: () => setState(() => _pressed = false),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      transform: Matrix4.diagonal3Values(_pressed ? 0.97 : 1.0, _pressed ? 0.97 : 1.0, 1.0),
      decoration: BoxDecoration(
        color: _pressed ? AppColors.primary : AppColors.darkField,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _pressed ? AppColors.accent : AppColors.darkBorder,
          width: 1.5,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
      child: Row(children: [
        Text(widget.flag, style: const TextStyle(fontSize: 36)),
        const SizedBox(width: 20),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.language,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 4),
          Text(widget.subtitle,
            style: const TextStyle(fontSize: 14, color: Colors.white54)),
        ])),
        const Icon(Icons.arrow_forward_ios_rounded, color: AppColors.accent, size: 18),
      ]),
    ),
  );
}
