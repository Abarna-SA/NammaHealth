import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers/language_provider.dart';
import '../../../core/constants/app_theme.dart';
import '../../providers/providers.dart';
import 'auth_widgets.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});
  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _nameCtrl  = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _otpCtrl   = TextEditingController();
  String _district = 'Chennai';
  bool _otpSent = false;
  bool _loading = false;
  String? _error;

  static const _districts = [
    'Chennai', 'Coimbatore', 'Madurai', 'Tiruchirappalli', 'Salem',
    'Tirunelveli', 'Vellore', 'Erode', 'Thoothukudi', 'Dindigul',
    'Thanjavur', 'Ranipet', 'Sivaganga', 'Kanchipuram', 'Virudhunagar',
    'Karur', 'Namakkal', 'Nagapattinam', 'Dharmapuri', 'Krishnagiri',
    'Perambalur', 'Ariyalur', 'Villupuram', 'Cuddalore', 'Tiruppur',
    'Nilgiris', 'Tiruvarur', 'Pudukkottai', 'Ramanathapuram', 'Tenkasi',
    'Tirupattur', 'Chengalpattu', 'Kallakurichi', 'Mayiladuthurai',
    'Tiruvannamalai',
  ];

  @override
  void dispose() { _nameCtrl.dispose(); _phoneCtrl.dispose(); _otpCtrl.dispose(); super.dispose(); }

  Future<void> _sendOtp(L l) async {
    final phone = _phoneCtrl.text.trim();
    final name  = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = l.t('Please enter your name', 'உங்கள் பெயரை உள்ளிடுங்கள்'));
      return;
    }
    if (phone.length != 10) {
      setState(() => _error = l.t('Enter a valid 10-digit number', '10 இலக்க மொபைல் எண் உள்ளிடுங்கள்'));
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      await ref.read(authNotifierProvider.notifier).sendOtp(phone);
      setState(() { _otpSent = true; _loading = false; });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(l.t('OTP sent to +91 $phone', '+91 $phone-க்கு OTP அனுப்பப்பட்டது')),
          backgroundColor: AppColors.primary, behavior: SnackBarBehavior.floating,
        ));
      }
    } catch (e) {
      setState(() { _loading = false; _error = l.t('Failed to send OTP.', 'OTP அனுப்புவதில் தோல்வி.'); });
    }
  }

  Future<void> _register(L l) async {
    if (_otpCtrl.text.trim().length != 6) {
      setState(() => _error = l.t('Enter the 6-digit OTP', '6 இலக்க OTP உள்ளிடுங்கள்'));
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      await ref.read(authNotifierProvider.notifier).register(
        phone: _phoneCtrl.text.trim(),
        name: _nameCtrl.text.trim(),
        otp: _otpCtrl.text.trim(),
        district: _district,
        language: ref.read(languageProvider),
      );
      if (mounted) context.go('/home');
    } catch (e) {
      setState(() { _loading = false; _error = l.t('Registration failed. Try again.', 'பதிவு தோல்வி. மீண்டும் முயற்சிக்கவும்.'); });
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final l    = L(lang);

    return Scaffold(
      backgroundColor: AppColors.darkBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent, elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white70),
          onPressed: () => context.go('/login'),
        ),
        title: Text(l.t('Create Account', 'கணக்கு உருவாக்கு'),
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        actions: [
          AuthLangChip(lang: lang, onSwitch: (v) => ref.read(languageProvider.notifier).setLanguage(v)),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 48),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l.t('Join நம்ம Health 🌿', 'நம்ம Health-ல் சேருங்கள் 🌿'),
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 6),
          Text(l.t("Healthcare for Tamil Nadu's rural communities",
              'தமிழ்நாட்டின் ஊரக சமூகங்களுக்கான சுகாதாரம்'),
            style: const TextStyle(fontSize: 13, color: Colors.white54)),
          const SizedBox(height: 32),

          // Name
          AuthFieldLabel(l.t('Full Name', 'முழு பெயர்')),
          const SizedBox(height: 8),
          AuthDarkField(
            controller: _nameCtrl,
            hint: l.t('Your name', 'உங்கள் பெயர்'),
            keyboardType: TextInputType.name,
            enabled: !_otpSent,
          ),
          const SizedBox(height: 20),

          // Phone
          AuthFieldLabel(l.t('Mobile Number', 'மொபைல் எண்')),
          const SizedBox(height: 8),
          AuthDarkField(
            controller: _phoneCtrl,
            hint: l.t('10-digit number', '10 இலக்க எண்'),
            prefix: Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              decoration: const BoxDecoration(
                border: Border(right: BorderSide(color: AppColors.darkBorder))),
              child: const Text('+91', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600)),
            ),
            keyboardType: TextInputType.phone,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
            enabled: !_otpSent,
          ),
          const SizedBox(height: 20),

          // District
          AuthFieldLabel(l.t('District', 'மாவட்டம்')),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: AppColors.darkField,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.darkBorder),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _district,
                dropdownColor: AppColors.darkField,
                icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white54),
                style: const TextStyle(color: Colors.white, fontSize: 15),
                isExpanded: true,
                items: _districts.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                onChanged: _otpSent ? null : (v) => setState(() => _district = v!),
              ),
            ),
          ),

          // OTP field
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
              onPressed: _loading ? null : () => _otpSent ? _register(l) : _sendOtp(l),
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
                    _otpSent ? l.t('Create Account', 'கணக்கு உருவாக்கு') : l.t('Send OTP', 'OTP அனுப்பு'),
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                  ),
            ),
          ),
          const SizedBox(height: 20),
          Center(child: TextButton(
            onPressed: () => context.go('/login'),
            child: RichText(text: TextSpan(
              style: const TextStyle(fontSize: 14, color: Colors.white54),
              children: [
                TextSpan(text: l.t('Already have an account? ', 'ஏற்கனவே கணக்கு உள்ளதா? ')),
                TextSpan(text: l.t('Sign in', 'உள்நுழைக'),
                  style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w600)),
              ],
            )),
          )),
        ]),
      ),
    );
  }
}
