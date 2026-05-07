import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/constants/app_theme.dart';

// ── Auth shared widgets ────────────────────────────────────────────────────────

class AuthFieldLabel extends StatelessWidget {
  final String text;
  const AuthFieldLabel(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Text(text,
    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
      color: Colors.white60, letterSpacing: 0.5));
}

class AuthDarkField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final Widget? prefix;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final bool enabled;
  final TextAlign textAlign;
  final double letterSpacing;
  final double fontSize;

  const AuthDarkField({
    super.key,
    required this.controller,
    required this.hint,
    this.prefix,
    this.keyboardType,
    this.inputFormatters,
    this.enabled = true,
    this.textAlign = TextAlign.start,
    this.letterSpacing = 0,
    this.fontSize = 16,
  });

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: enabled ? AppColors.darkField : AppColors.darkFieldDisabled,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.darkBorder),
    ),
    child: Row(children: [
      if (prefix != null) prefix!,
      Expanded(child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        enabled: enabled,
        textAlign: textAlign,
        style: TextStyle(color: Colors.white, fontSize: fontSize, letterSpacing: letterSpacing),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.white24),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
      )),
    ]),
  );
}

class AuthLangChip extends StatelessWidget {
  final String lang;
  final void Function(String) onSwitch;
  const AuthLangChip({super.key, required this.lang, required this.onSwitch});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => onSwitch(lang == 'en' ? 'ta' : 'en'),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.12)),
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

/// Auth error banner widget
class AuthErrorBanner extends StatelessWidget {
  final String message;
  const AuthErrorBanner(this.message, {super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.red.shade900.withOpacity(0.4),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.red.shade800),
    ),
    child: Row(children: [
      const Icon(Icons.error_outline_rounded, color: Colors.redAccent, size: 18),
      const SizedBox(width: 8),
      Expanded(child: Text(message, style: const TextStyle(color: Colors.redAccent, fontSize: 13))),
    ]),
  );
}
