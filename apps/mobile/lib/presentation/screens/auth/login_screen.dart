import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers/language_provider.dart';
import '../../../core/constants/app_theme.dart';
import '../../providers/providers.dart';
import 'auth_widgets.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _phoneCtrl = TextEditingController();
  final _otpCtrl   = TextEditingController();
  bool _otpSent = false;
  bool _loading = false;
  String? _error;

  @override
  void dispose() { _phoneCtrl.dispose(); _otpCtrl.dispose(); super.dispose(); }

  Future<void> _sendOtp(L l) async {
    final phone = _phoneCtrl.text.trim();
    if (phone.length != 10) {
      setState(() => _error = l.t('Enter a valid 10-digit mobile number', '10 இலக்க மொபைல் எண் உள்ளிடுங்கள்'));
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      await ref.read(authNotifierProvider.notifier).sendOtp(phone);
      setState(() { _otpSent = true; _loading = false; });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l.t('OTP sent to +91 $phone', '+91 $phone-க்கு OTP அனுப்பப்பட்டது')),
            backgroundColor: AppColors.primary,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      setState(() { _loading = false; _error = l.t('Failed to send OTP. Try again.', 'OTP அனுப்புவதில் தோல்வி. மீண்டும் முயற்சிக்கவும்.'); });
    }
  }

  Future<void> _verify(L l) async {
    if (_otpCtrl.text.trim().length != 6) {
      setState(() => _error = l.t('Enter the 6-digit OTP', '6 இலக்க OTP உள்ளிடுங்கள்'));
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      await ref.read(authNotifierProvider.notifier).login(
        phone: _phoneCtrl.text.trim(),
        otp: _otpCtrl.text.trim(),
      );
      if (mounted) context.go('/home');
    } catch (e) {
      setState(() { _loading = false; _error = l.t('Invalid OTP. Please try again.', 'OTP தவறானது. மீண்டும் முயற்சிக்கவும்.'); });
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final l    = L(lang);

    return Scaffold(
      backgroundColor: AppColors.darkBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white70),
          onPressed: () => context.go('/onboarding'),
        ),
        title: Text(l.t('Sign In', 'உள்நுழைக'),
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        actions: [
          AuthLangChip(lang: lang, onSwitch: (v) => ref.read(languageProvider.notifier).setLanguage(v)),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 8),
          Text(
            l.t('Welcome back 👋', 'மீண்டும் வரவேற்கிறோம் 👋'),
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          const SizedBox(height: 6),
          Text(
            l.t('Sign in with your mobile number', 'உங்கள் மொபைல் எண்ணில் உள்நுழையுங்கள்'),
            style: const TextStyle(fontSize: 14, color: Colors.white54),
          ),
          const SizedBox(height: 36),

          // Phone field
          AuthFieldLabel(l.t('Mobile Number', 'மொபைல் எண்')),
          const SizedBox(height: 8),
          AuthDarkField(
            controller: _phoneCtrl,
            hint: l.t('10-digit number', '10 இலக்க எண்'),
            prefix: Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              decoration: const BoxDecoration(
                border: Border(right: BorderSide(color: AppColors.darkBorder)),
              ),
              child: const Text('+91', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600)),
            ),
            keyboardType: TextInputType.phone,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
            enabled: !_otpSent,
          ),

          // OTP field (shown after sending)
          if (_otpSent) ...[
            const SizedBox(height: 24),
            AuthFieldLabel(l.t('OTP Code', 'OTP குறியீடு')),
            const SizedBox(height: 8),
            AuthDarkField(
              controller: _otpCtrl,
              hint: '• • • • • •',
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
              textAlign: TextAlign.center,
              letterSpacing: 8,
              fontSize: 22,
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _loading ? null : () => _sendOtp(l),
                child: Text(l.t('Resend OTP', 'OTP மீண்டும் அனுப்பு'),
                  style: const TextStyle(color: AppColors.accent, fontSize: 13)),
              ),
            ),
          ],

          // Error
          if (_error != null) ...[
            const SizedBox(height: 16),
            AuthErrorBanner(_error!),
          ],

          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _loading ? null : () => _otpSent ? _verify(l) : _sendOtp(l),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                disabledBackgroundColor: AppColors.primary.withOpacity(0.4),
                padding: const EdgeInsets.symmetric(vertical: 18),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: _loading
                ? const SizedBox(width: 22, height: 22,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                : Text(
                    _otpSent ? l.t('Verify OTP', 'OTP சரிபார்') : l.t('Send OTP', 'OTP அனுப்பு'),
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                  ),
            ),
          ),
          const SizedBox(height: 20),
          Center(child: TextButton(
            onPressed: () => context.go('/register'),
            child: RichText(text: TextSpan(
              style: const TextStyle(fontSize: 14, color: Colors.white54),
              children: [
                TextSpan(text: l.t("Don't have an account? ", 'கணக்கு இல்லையா? ')),
                TextSpan(
                  text: l.t('Create one', 'இங்கே பதிவு செய்க'),
                  style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w600),
                ),
              ],
            )),
          )),
        ]),
      ),
    );
  }
}


