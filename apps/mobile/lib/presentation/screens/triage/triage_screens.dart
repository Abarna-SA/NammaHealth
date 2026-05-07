import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../../providers/providers.dart';
import '../../../core/providers/language_provider.dart';
import '../../../data/repositories/repositories.dart';
import '../../../core/constants/app_theme.dart';

class TriageHomeScreen extends ConsumerWidget {
  const TriageHomeScreen({super.key});
  
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);
    final l = L(lang);
    
    return Scaffold(
      backgroundColor: context.bgPrimary,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(l.t('AI Triage', 'AI பரிசோதனை'), style: TextStyle(color: context.textPrimary)),
        iconTheme: IconThemeData(color: context.textPrimary),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Spacer(),
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF2E7D32).withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.health_and_safety_rounded, size: 80, color: Color(0xFF4CAF50)),
            ),
            const SizedBox(height: 32),
            Text(
              l.t('Consult our AI for your symptoms', 'உங்கள் உடல் நலத்தை AI விடம் கேளுங்கள்'),
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: context.textPrimary, height: 1.3),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              l.t('This is not medical advice. Use for informational purposes only.', 'இது மருத்துவ ஆலோசனை அல்ல. தகவல் நோக்கத்திற்கு மட்டுமே.'),
              style: TextStyle(color: context.textSecondary, fontSize: 14),
              textAlign: TextAlign.center,
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: FilledButton.icon(
                icon: Icon(Icons.chat_bubble_outline),
                label: Text(l.t('Start Consultation', 'தொடங்குங்கள்'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF2E7D32),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: () => context.go('/triage/chat'),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: OutlinedButton.icon(
                icon: Icon(Icons.history),
                label: Text(l.t('Previous Records', 'முந்தைய பதிவுகள்'), style: const TextStyle(fontSize: 16)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: context.textPrimary,
                  side: BorderSide(color: context.borderSubtle),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: () => context.go('/triage/history'),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class TriageChatScreen extends ConsumerStatefulWidget {
  final String? sessionId;
  const TriageChatScreen({this.sessionId, super.key});
  @override
  ConsumerState<TriageChatScreen> createState() => _TriageChatScreenState();
}

class _TriageChatScreenState extends ConsumerState<TriageChatScreen> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();
  final _stt = SpeechToText();
  bool _isListening = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(triageNotifierProvider.notifier).reset();
    });
  }

  @override
  void dispose() { _ctrl.dispose(); _scroll.dispose(); super.dispose(); }

  void _scrollDown() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _send() async {
    final msg = _ctrl.text.trim();
    if (msg.isEmpty) return;
    _ctrl.clear();
    final response = await ref.read(triageNotifierProvider.notifier).sendMessage(msg);
    _scrollDown();
    if (response != null && response.emergencyTriggered && mounted) {
      _showEmergencyDialog();
    } else if (response != null && response.isComplete && mounted) {
      await Future.delayed(const Duration(seconds: 1));
      if (!mounted) return;
      context.go('/triage/result', extra: {
        'risk_level': response.riskLevel,
        'reply_ta': response.replyTa,
        'safe_actions_ta': response.safeActionsTa,
        'session_id': response.sessionId,
      });
    }
  }

  void _showEmergencyDialog() {
    final lang = ref.read(languageProvider);
    final l = L(lang);
    showDialog(context: context, barrierDismissible: false, builder: (_) =>
      AlertDialog(
        backgroundColor: context.cardColor,
        title: Text(l.t('🚨 Emergency!', '🚨 அவசர நிலை!'), style: const TextStyle(color: Color(0xFFCF6679))),
        content: Text(
          l.t('Call 108 immediately or go to the nearest hospital.', 'உடனடியாக 108 அழையுங்கள் அல்லது அருகிலுள்ள மருத்துவமனைக்கு செல்லுங்கள்.'),
          style: TextStyle(color: context.textPrimary),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFCF6679)),
            onPressed: () {},
            child: Text(l.t('Call 108', '108 அழை'), style: TextStyle(color: context.textPrimary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context), 
            child: Text(l.t('Close', 'மூடு'), style: TextStyle(color: context.textSecondary))
          ),
        ],
      )
    );
  }

  Future<void> _toggleVoice() async {
    if (_isListening) {
      _stt.stop();
      setState(() => _isListening = false);
      return;
    }
    final available = await _stt.initialize();
    if (available) {
      setState(() => _isListening = true);
      final lang = ref.read(languageProvider);
      _stt.listen(
        localeId: lang == 'ta' ? 'ta_IN' : 'en_US',
        onResult: (result) {
          _ctrl.text = result.recognizedWords;
          if (result.finalResult) setState(() => _isListening = false);
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(triageNotifierProvider);
    final lang = ref.watch(languageProvider);
    final l = L(lang);

    return Scaffold(
      backgroundColor: context.bgPrimary,
      appBar: AppBar(
        backgroundColor: context.cardColor,
        title: Text(l.t('AI Checkup', 'AI உடல் நலம்'), style: TextStyle(color: context.textPrimary, fontSize: 18)),
        iconTheme: IconThemeData(color: context.textPrimary),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(child: _RiskChip(riskLevel: state.riskLevel, l: l)),
          )
        ],
      ),
      body: Column(
        children: [
          // Disclaimer
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: const Color(0xFFF57F17).withOpacity(0.1),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: Color(0xFFFFB300), size: 18),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l.t('This is an AI assistant, not a doctor. Seek medical help for emergencies.', 'இது மருத்துவ ஆலோசனை அல்ல. மருத்துவரை அணுகவும்.'),
                    style: TextStyle(fontSize: 12, color: context.textSecondary),
                  ),
                ),
              ],
            ),
          ),

          // Messages
          Expanded(
            child: state.messages.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center, 
                    children: [
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2E7D32).withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.health_and_safety, size: 60, color: Color(0xFF4CAF50)),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        l.t('Tell me your symptoms', 'உங்கள் அறிகுறிகளை சொல்லுங்கள்'), 
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: context.textPrimary),
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 40),
                        child: Text(
                          l.t('Headache, fever, pain — ask me anything', 'தலைவலி, காய்ச்சல், வலி — எதுவாக இருந்தாலும் கேளுங்கள்'),
                          style: TextStyle(color: context.textSecondary, fontSize: 14), 
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ]
                  ),
                )
              : ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.all(16),
                  itemCount: state.messages.length + (state.isLoading ? 1 : 0),
                  itemBuilder: (_, i) {
                    if (i == state.messages.length) return _LoadingBubble();
                    final m = state.messages[i];
                    return _ChatBubble(
                      text: m.content,
                      isUser: m.isUser,
                      riskLevel: null,
                    );
                  },
                ),
          ),

          // Input bar
          Container(
            padding: EdgeInsets.only(left: 16, right: 16, bottom: MediaQuery.of(context).viewInsets.bottom + 24, top: 12),
            decoration: BoxDecoration(
              color: context.cardColor,
              border: Border(top: BorderSide(color: context.borderSubtle)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Voice button
                GestureDetector(
                  onTap: _toggleVoice,
                  child: Container(
                    width: 48, height: 48,
                    margin: const EdgeInsets.only(bottom: 2),
                    decoration: BoxDecoration(
                      color: _isListening ? const Color(0xFFCF6679).withOpacity(0.2) : context.overlayLight,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(_isListening ? Icons.stop : Icons.mic, color: _isListening ? const Color(0xFFCF6679) : context.textSecondary),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: context.overlayLight,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: TextField(
                      controller: _ctrl,
                      maxLines: 4,
                      minLines: 1,
                      style: TextStyle(color: context.textPrimary),
                      decoration: InputDecoration(
                        hintText: _isListening ? l.t('Listening...', 'கேட்கிறேன்...') : l.t('Type your symptoms...', 'அறிகுறிகளை தட்டச்சு செய்யவும்...'),
                        hintStyle: TextStyle(color: context.textHint),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: _send,
                  child: Container(
                    width: 48, height: 48,
                    margin: const EdgeInsets.only(bottom: 2),
                    decoration: const BoxDecoration(
                      color: Color(0xFF2E7D32),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.send_rounded, color: context.textPrimary, size: 20),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  final String text;
  final bool isUser;
  final String? riskLevel;
  const _ChatBubble({required this.text, required this.isUser, this.riskLevel});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        decoration: BoxDecoration(
          color: isUser ? const Color(0xFF2E7D32) : context.cardColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft: Radius.circular(isUser ? 20 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 20),
          ),
          border: isUser ? null : Border.all(color: context.borderSubtle),
        ),
        child: Text(
          text, 
          style: TextStyle(
            color: isUser ? context.textPrimary : context.textPrimary, 
            fontSize: 15, 
            height: 1.5,
          ),
        ),
      ),
    );
  }
}

class _LoadingBubble extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: context.cardColor, 
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
            bottomLeft: Radius.circular(4),
            bottomRight: Radius.circular(20),
          ),
          border: Border.all(color: context.borderSubtle),
        ),
        child: const SizedBox(
          height: 10, width: 40, 
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [_Dot(delay: 0), _Dot(delay: 200), _Dot(delay: 400)],
          ),
        ),
      ),
    );
  }
}

class _Dot extends StatefulWidget {
  final int delay;
  const _Dot({required this.delay});
  @override
  State<_Dot> createState() => _DotState();
}

class _DotState extends State<_Dot> with SingleTickerProviderStateMixin {
  late final _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 600))..repeat(reverse: true);
  late final _anim = Tween(begin: 0.3, end: 1.0).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: widget.delay), () { if (mounted) _ctrl.repeat(reverse: true); });
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _anim, 
    builder: (_, __) => Opacity(
      opacity: _anim.value,
      child: const CircleAvatar(radius: 4, backgroundColor: Color(0xFF4CAF50))
    ),
  );
}

class _RiskChip extends StatelessWidget {
  final String riskLevel;
  final L l;
  const _RiskChip({required this.riskLevel, required this.l});

  Color get _color => switch(riskLevel) {
    'low' => const Color(0xFF4CAF50),
    'moderate' => const Color(0xFFFBC02D),
    'high' => const Color(0xFFE53935),
    'emergency' => const Color(0xFFD32F2F),
    _ => Colors.grey,
  };

  String get _label => switch(riskLevel) {
    'low' => l.t('Low', 'குறைந்த'),
    'moderate' => l.t('Moderate', 'மிதமான'),
    'high' => l.t('High', 'அதிக'),
    'emergency' => l.t('Emergency', 'அவசரம்'),
    _ => l.t('Unknown', 'தெரியவில்லை'),
  };

  @override
  Widget build(BuildContext context) {
    if (riskLevel.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _color.withOpacity(0.5), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8, height: 8,
            decoration: BoxDecoration(shape: BoxShape.circle, color: _color),
          ),
          const SizedBox(width: 6),
          Text(_label, style: TextStyle(fontSize: 12, color: _color, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class TriageResultScreen extends ConsumerWidget {
  final Map<String, dynamic> result;
  const TriageResultScreen({required this.result, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);
    final l = L(lang);
    
    final riskLevel = result['risk_level'] as String? ?? 'unknown';
    final replyTa   = result['reply_ta'] as String? ?? '';
    final actions   = List<String>.from(result['safe_actions_ta'] ?? []);

    final colorMap = {
      'low': const Color(0xFF4CAF50), 
      'moderate': const Color(0xFFFBC02D), 
      'high': const Color(0xFFE53935), 
      'emergency': const Color(0xFFD32F2F)
    };
    final color = colorMap[riskLevel] ?? Colors.grey;
    
    final labelMapTa = {
      'low': 'குறைந்த அபாயம்', 'moderate': 'மிதமான அபாயம்', 'high': 'அதிக அபாயம்', 'emergency': '🚨 அவசர நிலை!'
    };
    final labelMapEn = {
      'low': 'Low Risk', 'moderate': 'Moderate Risk', 'high': 'High Risk', 'emergency': '🚨 Emergency!'
    };
    
    final label = l.isTamil ? (labelMapTa[riskLevel] ?? '') : (labelMapEn[riskLevel] ?? '');

    return Scaffold(
      backgroundColor: context.bgPrimary,
      appBar: AppBar(
        title: Text(l.t('Results', 'பரிசோதனை முடிவு'), style: TextStyle(color: context.textPrimary)),
        backgroundColor: Colors.transparent,
        iconTheme: IconThemeData(color: context.textPrimary),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // Risk gauge
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1), 
                shape: BoxShape.circle,
                border: Border.all(color: color.withOpacity(0.5), width: 2),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center, 
                children: [
                  Icon(riskLevel == 'emergency' ? Icons.warning_amber_rounded : Icons.health_and_safety, color: color, size: 64),
                  const SizedBox(height: 12),
                  Text(
                    label, 
                    style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16), 
                    textAlign: TextAlign.center,
                  ),
                ]
              ),
            ),
            const SizedBox(height: 40),

            // AI feedback
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: context.cardColor,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: context.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, 
                children: [
                  Text(
                    l.t('AI Assessment', 'AI ஆலோசனை'), 
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: context.textPrimary),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    replyTa, 
                    style: TextStyle(height: 1.6, color: context.textPrimary, fontSize: 15),
                  ),
                ]
              )
            ),
            const SizedBox(height: 16),

            // Safe actions
            if (actions.isNotEmpty) 
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: context.cardColor,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: context.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, 
                  children: [
                    Text(
                      l.t('Recommended Actions', 'பாதுகாப்பான நடவடிக்கைகள்'), 
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: context.textPrimary),
                    ),
                    const SizedBox(height: 16),
                    ...actions.map((a) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 2),
                            child: Icon(Icons.check_circle, color: Color(0xFF4CAF50), size: 18),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(a, style: TextStyle(color: context.textSecondary, height: 1.5)),
                          ),
                        ],
                      ),
                    )),
                  ]
                )
              ),
            const SizedBox(height: 24),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => context.go('/triage/chat'), 
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      foregroundColor: context.textPrimary,
                      side: BorderSide(color: context.borderSubtle),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: Text(l.t('New Checkup', 'புதிய பரிசோதனை')),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: FilledButton(
                    onPressed: () => context.go('/home'), 
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: const Color(0xFF2E7D32),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: Text(l.t('Home', 'முகப்பு')),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class TriageHistoryScreen extends ConsumerWidget {
  const TriageHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);
    final l = L(lang);
    final history = ref.watch(FutureProvider((ref) => ref.read(triageRepositoryProvider).getHistory()));
    
    return Scaffold(
      backgroundColor: context.bgPrimary,
      appBar: AppBar(
        title: Text(l.t('History', 'முந்தைய பரிசோதனைகள்'), style: TextStyle(color: context.textPrimary)),
        backgroundColor: Colors.transparent,
        iconTheme: IconThemeData(color: context.textPrimary),
      ),
      body: history.when(
        loading: () => const Center(child: CircularProgressIndicator(color: Color(0xFF4CAF50))),
        error: (e, _) => Center(child: Text('Error: $e', style: TextStyle(color: context.textSecondary))),
        data: (sessions) => sessions.isEmpty
          ? Center(
              child: Text(
                l.t('No checkups yet', 'இதுவரை பரிசோதனை இல்லை'), 
                style: TextStyle(color: context.textSecondary)
              )
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: sessions.length,
              itemBuilder: (_, i) {
                final s = sessions[i];
                final colorMap = {
                  'low': const Color(0xFF4CAF50), 
                  'moderate': const Color(0xFFFBC02D), 
                  'high': const Color(0xFFE53935), 
                  'emergency': const Color(0xFFD32F2F)
                };
                final color = colorMap[s.riskLevel] ?? context.textTertiary;
                
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: context.cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: context.borderSubtle),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    leading: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.15), 
                        shape: BoxShape.circle
                      ),
                      child: Icon(Icons.health_and_safety, color: color, size: 24),
                    ),
                    title: Text(
                      s.aiSummaryTa ?? (l.isTamil ? 'அறிகுறி பரிசோதனை' : 'Symptom Checkup'), 
                      maxLines: 2, 
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: context.textPrimary, fontWeight: FontWeight.w500),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        '${s.sessionStart.day}/${s.sessionStart.month}/${s.sessionStart.year}',
                        style: TextStyle(color: context.textSecondary, fontSize: 13),
                      ),
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.1), 
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: color.withOpacity(0.3)),
                      ),
                      child: Text(
                        s.riskLevel.toUpperCase(), 
                        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)
                      )
                    ),
                  ),
                );
              },
            ),
      ),
    );
  }
}
