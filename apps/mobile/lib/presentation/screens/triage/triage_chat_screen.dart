import 'dart:async';
import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_theme.dart';
import '../../../data/models/models.dart';
import '../../providers/providers.dart';
import 'triage_drawer.dart';

/// Strip markdown fences, control chars, and lone surrogates to prevent UTF-16 crashes
String _sanitizeText(String text) {
  var s = text;
  // Remove ```json ... ``` code fence wrappers
  final fencePattern = RegExp(r'^```(?:json)?\s*\n?([\s\S]*?)\n?\s*```$');
  final m = fencePattern.firstMatch(s.trim());
  if (m != null) s = m.group(1) ?? s;
  s = s.replaceAll('```json', '').replaceAll('```', '');
  s = s.replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), '');
  final codeUnits = s.codeUnits.map((cu) {
    if (cu >= 0xD800 && cu <= 0xDBFF) return 0xFFFD;
    if (cu >= 0xDC00 && cu <= 0xDFFF) return 0xFFFD;
    return cu;
  }).toList();
  return String.fromCharCodes(codeUnits).trim();
}

/// Full-screen AI triage chat screen — Gemini-like interface.
/// No bottom navigation. Slideout drawer for conversation history.
class TriageChatScreen extends ConsumerStatefulWidget {
  final String? initialSessionId;

  const TriageChatScreen({super.key, this.initialSessionId});

  @override
  ConsumerState<TriageChatScreen> createState() => _TriageChatScreenState();
}

class _TriageChatScreenState extends ConsumerState<TriageChatScreen>
    with TickerProviderStateMixin {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _focusNode = FocusNode();

  late AnimationController _typingController;

  // ── Speech-to-Text ──
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _speechAvailable = false;

  // ── Text-to-Speech ──
  final FlutterTts _tts = FlutterTts();

  // ── Voice Conversation Mode ──
  bool _voiceMode = false;
  bool _isListening = false;
  bool _isSpeaking = false;
  bool _waitingForAI = false;
  String _liveTranscript = '';
  String _voiceLocale = 'ta-IN'; // Default: Tamil (handles Tanglish + pure Tamil)

  // ── Language Switcher ──
  String _selectedLanguage = 'ta'; // 'ta' = Tamil, 'en' = English
  late AnimationController _pulseController;

  // ── Voice History (shown in overlay) ──
  final List<_VoiceMessage> _voiceHistory = [];
  final _voiceScrollController = ScrollController();

  // ── Voice Duration Timer ──
  Timer? _durationTimer;
  int _voiceDurationSecs = 0;

  @override
  void initState() {
    super.initState();
    _typingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    // Initialize speech & TTS
    _initSpeech();
    _initTTS();

    // Eagerly load conversation history so sidebar is ready
    Future.microtask(() {
      ref.read(triageHistoryProvider.notifier).loadHistory();
    });

    // Load initial session if provided
    if (widget.initialSessionId != null) {
      Future.microtask(() {
        ref.read(triageChatProvider.notifier).loadConversation(widget.initialSessionId!);
      });
    }
  }

  @override
  void dispose() {
    if (_isListening) _speech.stop();
    _tts.stop();
    _durationTimer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    _voiceScrollController.dispose();
    _typingController.dispose();
    _pulseController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 150), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    _messageController.clear();
    ref.read(triageChatProvider.notifier).sendMessage(text, language: _selectedLanguage);
    _scrollToBottom();
    // Refresh history after sending (new session might be created)
    Future.delayed(const Duration(seconds: 2), () {
      ref.read(triageHistoryProvider.notifier).loadHistory();
    });
  }

  // ─── SPEECH-TO-TEXT INIT ──────────────────────────────────────
  Future<void> _initSpeech() async {
    _speechAvailable = await _speech.initialize(
      onStatus: (status) {
        debugPrint('[VOICE] STT status: $status');
        if (status == 'done' || status == 'notListening') {
          // Only update isListening if NOT in voice mode
          // In voice mode, onResult/onError handles the state
          if (mounted && _isListening && !_voiceMode) {
            setState(() => _isListening = false);
          }
        }
      },
      onError: (error) {
        debugPrint('[VOICE] STT error: ${error.errorMsg} (permanent: ${error.permanent})');
        if (mounted) {
          setState(() => _isListening = false);

          if (_voiceMode) {
            // If we have partial transcript, send it
            if (_liveTranscript.trim().isNotEmpty) {
              _onVoiceInputComplete();
            } else {
              // No retry — just stop and wait for user to tap the orb
              debugPrint('[VOICE] No speech detected — waiting for user tap');
            }
          }
        }
      },
    );
    debugPrint('[VOICE] STT initialized: $_speechAvailable');
  }

  // ─── TEXT-TO-SPEECH INIT ──────────────────────────────────────
  Future<void> _initTTS() async {
    // Don't set language here — it's set per-call based on content
    await _tts.setSpeechRate(0.5);
    await _tts.setPitch(1.0);
    await _tts.setVolume(1.0);

    _tts.setCompletionHandler(() {
      if (mounted) {
        setState(() => _isSpeaking = false);
        // After AI finishes speaking, DON'T auto-listen.
        // Wait for user to tap the orb to speak again.
        if (_voiceMode) {
          debugPrint('[VOICE] TTS done — waiting for user tap to speak');
        }
      }
    });

    _tts.setStartHandler(() {
      if (mounted) setState(() => _isSpeaking = true);
    });
  }

  // ─── VOICE CONVERSATION MODE ─────────────────────────────────

  /// Enter voice conversation mode
  void _enterVoiceMode() {
    debugPrint('[VOICE] Entering voice mode. speechAvailable=$_speechAvailable');
    if (!_speechAvailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Speech recognition not available'),
          backgroundColor: AppColors.riskModerate,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    setState(() {
      _voiceMode = true;
      _liveTranscript = '';
      _voiceHistory.clear();
      _voiceDurationSecs = 0;
    });

    // Start duration timer
    _durationTimer?.cancel();
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _voiceMode) {
        setState(() => _voiceDurationSecs++);
      }
    });

    _pulseController.repeat(reverse: true);
    _startVoiceListening();
  }

  /// Exit voice conversation mode
  void _exitVoiceMode() {
    _speech.stop();
    _tts.stop();
    _durationTimer?.cancel();
    _pulseController.stop();
    _pulseController.reset();
    setState(() {
      _voiceMode = false;
      _isListening = false;
      _isSpeaking = false;
      _waitingForAI = false;
      _liveTranscript = '';
      _voiceDurationSecs = 0;
    });
  }

  /// Toggle voice locale between English and Tamil
  void _toggleVoiceLocale() {
    setState(() {
      if (_voiceLocale == 'en-IN') {
        _voiceLocale = 'ta-IN';
        _selectedLanguage = 'ta';
      } else {
        _voiceLocale = 'en-IN';
        _selectedLanguage = 'en';
      }
    });
  }

  /// Start listening in voice mode
  Future<void> _startVoiceListening() async {
    debugPrint('[VOICE] _startVoiceListening called. voiceMode=$_voiceMode mounted=$mounted locale=$_voiceLocale');
    if (!_voiceMode || !mounted) return;

    setState(() {
      _isListening = true;
      _liveTranscript = '';
    });

    try {
      await _speech.listen(
        onResult: (result) {
          debugPrint('[VOICE] onResult: "${result.recognizedWords}" final=${result.finalResult}');
          if (mounted) {
            setState(() {
              _liveTranscript = result.recognizedWords;
            });
            // Auto-submit immediately on final result (no wait for onStatus)
            if (result.finalResult && _voiceMode && result.recognizedWords.trim().isNotEmpty) {
              debugPrint('[VOICE] Final result — calling _onVoiceInputComplete');
              _onVoiceInputComplete();
            }
          }
        },
        listenFor: const Duration(seconds: 60),  // Support long descriptions
        pauseFor: const Duration(seconds: 4),    // Give user time to think between words
        listenOptions: stt.SpeechListenOptions(
          partialResults: true,
          cancelOnError: false,
          autoPunctuation: true,
        ),
        localeId: _voiceLocale,  // Dynamic: 'en-IN' or 'ta-IN'
      );
      debugPrint('[VOICE] _speech.listen() completed (listener attached)');
    } catch (e) {
      debugPrint('[VOICE] _speech.listen() THREW: $e');
      if (mounted) setState(() => _isListening = false);
    }
  }

  /// Called when user finishes speaking in voice mode — DIRECT AWAIT (no polling)
  Future<void> _onVoiceInputComplete() async {
    final text = _liveTranscript.trim();
    debugPrint('[VOICE] _onVoiceInputComplete: "$text"');
    if (text.isEmpty) {
      debugPrint('[VOICE] Empty text — waiting for user tap');
      setState(() => _isListening = false);
      return;
    }

    // Stop listening before processing
    _speech.stop();

    // Add to voice history
    setState(() {
      _waitingForAI = true;
      _isListening = false;
      _liveTranscript = '';
      _voiceHistory.add(_VoiceMessage(text: text, isUser: true, time: DateTime.now()));
    });
    _scrollVoiceToBottom();
    // Send with selected language
    debugPrint('[VOICE] Sending to API: lang=$_selectedLanguage text="$text"');

    // DIRECT AWAIT — no polling, no Timer.periodic
    final response = await ref.read(triageChatProvider.notifier).sendMessage(
      text,
      language: _selectedLanguage,
      timeout: const Duration(seconds: 90),
    );

    debugPrint('[VOICE] API response: ${response != null ? 'OK' : 'NULL'}');
    if (!mounted || !_voiceMode) return;

    setState(() => _waitingForAI = false);

    if (response != null) {
      // Use reply matching selected language, sanitize for UTF-16 safety
      final replyText = _sanitizeText(
        _selectedLanguage == 'ta' ? response.replyTa : response.replyEn,
      );
      debugPrint('[VOICE] AI reply (${_voiceLocale}): "${replyText.substring(0, replyText.length.clamp(0, 80))}..."');

      // Add AI reply with triage metadata to voice history
      setState(() {
        _voiceHistory.add(_VoiceMessage(
          text: replyText,
          isUser: false,
          time: DateTime.now(),
          riskLevel: response.riskLevel,
          severityScore: response.severityScore,
          possibleCategories: response.possibleCategories,
          safeActions: _selectedLanguage == 'en'
              ? response.safeActionsEn
              : response.safeActionsTa,
        ));
      });
      _scrollVoiceToBottom();

      // Speak the full AI reply — no truncation
      // The AI model itself controls response length based on user input
      _speakText(replyText);
    } else {
      debugPrint('[VOICE] Response null — waiting for user tap');
      // Error — DON'T auto-restart, wait for user tap
      setState(() {
        _voiceHistory.add(_VoiceMessage(
          text: 'Could not get a response. Tap the mic to try again.',
          isUser: false,
          time: DateTime.now(),
        ));
      });
      _scrollVoiceToBottom();
    }

    // Refresh history sidebar
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) ref.read(triageHistoryProvider.notifier).loadHistory();
    });
  }

  /// Speak text aloud via TTS with auto-detected language
  Future<void> _speakText(String text) async {
    if (!_voiceMode || !mounted) return;

    // Auto-detect language based on Unicode content
    final lang = _detectTTSLanguage(text);
    debugPrint('[VOICE] TTS speaking: lang=$lang length=${text.length}');
    await _tts.setLanguage(lang);
    await _tts.setSpeechRate(lang == 'ta' ? 0.45 : 0.5);

    setState(() => _isSpeaking = true);
    await _tts.speak(text);
  }

  // _truncateForTTS removed — AI speaks full response dynamically

  /// Detect if text is primarily Tamil or English for TTS
  String _detectTTSLanguage(String text) {
    final tamilChars = text.runes.where((r) => r >= 0x0B80 && r <= 0x0BFF).length;
    final totalChars = text.runes.length;
    if (totalChars == 0) return 'en-IN';
    return (tamilChars / totalChars) > 0.3 ? 'ta' : 'en-IN';
  }

  /// Scroll voice conversation to bottom
  void _scrollVoiceToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_voiceScrollController.hasClients) {
        _voiceScrollController.animateTo(
          _voiceScrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  /// Format seconds as M:SS
  String _formatDuration(int totalSeconds) {
    final m = totalSeconds ~/ 60;
    final s = totalSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final chatState = ref.watch(triageChatProvider);

    // Auto-scroll when messages change
    ref.listen(triageChatProvider, (prev, next) {
      if ((prev?.messages.length ?? 0) < next.messages.length) {
        _scrollToBottom();
      }
    });

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: context.bgPrimary,
      drawer: TriageConversationDrawer(
        onConversationSelected: (sessionId) {
          ref.read(triageChatProvider.notifier).loadConversation(sessionId);
        },
        onNewChat: () {
          ref.read(triageChatProvider.notifier).newConversation();
        },
      ),
      body: Stack(
        children: [
          // ── Main Chat UI ──
          SafeArea(
            child: Column(
              children: [
                _buildAppBar(chatState),
                _buildDisclaimer(),
                Expanded(
                  child: chatState.isEmpty && !chatState.isLoading
                    ? _buildEmptyState()
                    : _buildChatMessages(chatState),
                ),
                if (chatState.isEmpty) _buildSuggestionChips(),
                _buildInputBar(chatState),
              ],
            ),
          ),

          // ── Voice Conversation Overlay (Premium) ──
          if (_voiceMode)
            Positioned.fill(
              child: Container(
                color: context.bgPrimary, // FULLY OPAQUE
                child: SafeArea(
                  child: Column(
                    children: [
                      // ─── Header ───
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                        child: Row(
                          children: [
                            // App icon + title
                            Container(
                              width: 36,
                              height: 36,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [AppColors.primary, AppColors.accent],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                              ),
                              child: Icon(Icons.healing_rounded, color: context.textPrimary, size: 18),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'NammaHealth AI',
                                  style: TextStyle(
                                    color: context.textPrimary,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                                Row(
                                  children: [
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: AppColors.riskLow,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Voice Active  •  ${_formatDuration(_voiceDurationSecs)}',
                                      style: TextStyle(
                                        color: context.textSecondary,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const Spacer(),
                            // Language Toggle (same pill as app bar)
                            _buildLanguageToggle(),
                          ],
                        ),
                      ),

                      // Divider
                      Container(
                        height: 1,
                        margin: const EdgeInsets.symmetric(horizontal: 20),
                        color: context.borderSubtle,
                      ),

                      // ─── Conversation History ───
                      Expanded(
                        flex: 3,
                        child: _voiceHistory.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.record_voice_over_rounded, color: context.textHint, size: 48),
                                  const SizedBox(height: 12),
                                  Text(
                                    _isListening ? 'Start speaking...' : 'Initializing...',
                                    style: TextStyle(
                                      color: context.textTertiary,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : ListView.builder(
                              controller: _voiceScrollController,
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                              itemCount: _voiceHistory.length,
                              itemBuilder: (context, index) {
                                final msg = _voiceHistory[index];
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisAlignment: msg.isUser
                                      ? MainAxisAlignment.end
                                      : MainAxisAlignment.start,
                                    children: [
                                      if (!msg.isUser) ...[
                                        Container(
                                          width: 28,
                                          height: 28,
                                          margin: const EdgeInsets.only(right: 8, top: 2),
                                          decoration: const BoxDecoration(
                                            shape: BoxShape.circle,
                                            gradient: LinearGradient(
                                              colors: [AppColors.primary, AppColors.accent],
                                            ),
                                          ),
                                          child: Icon(Icons.auto_awesome_rounded, color: context.textPrimary, size: 14),
                                        ),
                                      ],
                                      Flexible(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                              decoration: BoxDecoration(
                                                borderRadius: BorderRadius.circular(16),
                                                color: msg.isUser
                                                  ? AppColors.primary.withOpacity(0.25)
                                                  : context.cardColor,
                                                border: Border.all(
                                                  color: msg.isUser
                                                    ? AppColors.primary.withOpacity(0.4)
                                                    : context.borderSubtle,
                                                  width: 1,
                                                ),
                                              ),
                                              child: Text(
                                                msg.text,
                                                style: TextStyle(
                                                  color: context.textPrimary,
                                                  fontSize: 14,
                                                  height: 1.4,
                                                ),
                                              ),
                                            ),
                                            // ── Voice Triage Widgets ──
                                            if (!msg.isUser && msg.hasTriageMetadata) ...[
                                              const SizedBox(height: 8),
                                              _buildVoiceSeverityBadge(msg),
                                              if (msg.safeActions != null && msg.safeActions!.isNotEmpty) ...[
                                                const SizedBox(height: 8),
                                                _buildSafeActionsCard(msg.safeActions!),
                                              ],
                                              if ((msg.severityScore ?? 0) >= 4) ...[
                                                const SizedBox(height: 8),
                                                _buildActionCards(
                                                  msg.riskLevel ?? 'unknown',
                                                  msg.severityScore ?? 0,
                                                ),
                                              ],
                                            ],
                                          ],
                                        ),
                                      ),
                                      if (msg.isUser) const SizedBox(width: 36),
                                    ],
                                  ),
                                );
                              },
                            ),
                      ),

                      // ─── Live Transcript ───
                      if (_liveTranscript.isNotEmpty || _isListening)
                        Container(
                          margin: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: context.overlayLight,
                            border: Border.all(
                              color: _isListening
                                ? AppColors.primary.withOpacity(0.6)
                                : context.borderSubtle,
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.mic_rounded,
                                color: _isListening ? AppColors.accent : context.textHint,
                                size: 16,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _liveTranscript.isNotEmpty
                                    ? _liveTranscript
                                    : 'Listening...',
                                  style: TextStyle(
                                    color: _liveTranscript.isNotEmpty ? context.textPrimary : context.textHint,
                                    fontSize: 14,
                                    fontStyle: _liveTranscript.isEmpty ? FontStyle.italic : FontStyle.normal,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                      // ─── Voice Indicator ───
                      Flexible(
                        child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: AnimatedBuilder(
                          animation: _pulseController,
                          builder: (context, child) {
                            final scale = 1.0 + (_pulseController.value * 0.12);
                            final glowOpacity = 0.1 + (_pulseController.value * 0.25);
                            return Column(
                              children: [
                                // Status label
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 200),
                                  child: Text(
                                    _isSpeaking
                                      ? '🔊 AI Speaking'
                                      : _waitingForAI
                                        ? '⏳ Processing...'
                                        : _isListening
                                          ? '🎙️ Listening'
                                          : '👆 Tap to speak',
                                    key: ValueKey('status_$_isSpeaking$_waitingForAI$_isListening'),
                                    style: TextStyle(
                                      color: _isListening ? AppColors.accent : context.textSecondary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                // Pulsing orb with rings
                                Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    // Outer ring
                                    if (_isListening)
                                      Transform.scale(
                                        scale: scale * 1.3,
                                        child: Container(
                                          width: 100,
                                          height: 100,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: AppColors.primary.withOpacity((glowOpacity * 0.5).clamp(0.0, 1.0)),
                                              width: 2,
                                            ),
                                          ),
                                        ),
                                      ),
                                    // Middle ring
                                    if (_isListening)
                                      Transform.scale(
                                        scale: scale * 1.1,
                                        child: Container(
                                          width: 100,
                                          height: 100,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: AppColors.primary.withOpacity((glowOpacity * 0.7).clamp(0.0, 1.0)),
                                              width: 1.5,
                                            ),
                                          ),
                                        ),
                                      ),
                                    // Core orb — tappable to restart listening
                                    GestureDetector(
                                      onTap: () {
                                        if (!_isListening && !_isSpeaking && !_waitingForAI) {
                                          debugPrint('[VOICE] Orb tapped — starting listener');
                                          _speech.stop(); // Reset audio subsystem
                                          Future.delayed(const Duration(milliseconds: 200), () {
                                            if (mounted && _voiceMode) _startVoiceListening();
                                          });
                                        } else if (_isSpeaking) {
                                          // Tap to skip AI speech and start talking
                                          debugPrint('[VOICE] Orb tapped — skipping TTS');
                                          _tts.stop();
                                          setState(() => _isSpeaking = false);
                                          _speech.stop();
                                          Future.delayed(const Duration(milliseconds: 300), () {
                                            if (mounted && _voiceMode) _startVoiceListening();
                                          });
                                        }
                                      },
                                      child: Transform.scale(
                                        scale: _isListening ? scale : 1.0,
                                        child: Container(
                                          width: 80,
                                          height: 80,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            gradient: LinearGradient(
                                              colors: _isSpeaking
                                                ? [AppColors.accent, AppColors.primary]
                                                : _waitingForAI
                                                  ? [context.borderSubtle, context.cardColor]
                                                  : !_isListening && !_isSpeaking && !_waitingForAI
                                                    ? [Colors.orange, AppColors.accent]
                                                    : [AppColors.primary, const Color(0xFF2ECC71)],
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: (_isSpeaking
                                                  ? AppColors.accent
                                                  : AppColors.primary
                                                ).withOpacity(glowOpacity.clamp(0.0, 1.0)),
                                                blurRadius: 30,
                                                spreadRadius: 8,
                                              ),
                                            ],
                                          ),
                                          child: Icon(
                                            _isSpeaking
                                              ? Icons.volume_up_rounded
                                              : _waitingForAI
                                                ? Icons.auto_awesome_rounded
                                                : !_isListening
                                                  ? Icons.touch_app_rounded
                                                  : Icons.mic_rounded,
                                            color: context.textPrimary,
                                            size: 32,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                      ),

                      // ─── Footer: Timer + Stop Button ───
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Duration
                            Text(
                              _formatDuration(_voiceDurationSecs),
                              style: TextStyle(
                                color: context.textTertiary,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                            const SizedBox(width: 20),
                            // End Call Button (red pill)
                            GestureDetector(
                              onTap: _exitVoiceMode,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(30),
                                  color: AppColors.riskHigh,
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.riskHigh.withOpacity(0.3),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.call_end_rounded, color: context.textPrimary, size: 20),
                                    SizedBox(width: 8),
                                    Text(
                                      'End',
                                      style: TextStyle(
                                        color: context.textPrimary,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 20),
                            // Placeholder for symmetry
                            SizedBox(
                              width: _formatDuration(_voiceDurationSecs).length * 8.0 + 6,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ─── PREMIUM APP BAR ─────────────────────────────────────────
  Widget _buildAppBar(ConversationState chatState) {
    final hasConversation = chatState.currentSessionId != null && !chatState.isEmpty;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            context.bgPrimary,
            context.cardColor.withOpacity(0.6),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        border: Border(
          bottom: BorderSide(color: context.borderSubtle, width: 0.5),
        ),
      ),
      child: Row(
        children: [
          // ── Sidebar toggle (premium glassmorphic icon) ──
          _buildGlassIconButton(
            icon: Icons.segment_rounded,
            onTap: () => _scaffoldKey.currentState?.openDrawer(),
            tooltip: 'History',
          ),
          const SizedBox(width: 14),

          // ── Center title with gradient + status ──
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ShaderMask(
                      shaderCallback: (bounds) => LinearGradient(
                        colors: [context.textPrimary, AppColors.accent],
                      ).createShader(bounds),
                      child: Text(
                        'NammaHealth AI',
                        style: TextStyle(
                          color: context.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                          fontFamily: 'Inter',
                        ),
                      ),
                    ),
                  ],
                ),
                if (hasConversation) ...[
                  const SizedBox(height: 2),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 5,
                        height: 5,
                        decoration: const BoxDecoration(
                          color: AppColors.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Active session',
                        style: TextStyle(
                          color: AppColors.accent.withOpacity(0.7),
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(width: 8),
          // ── Language toggle ──
          _buildLanguageToggle(),
          const SizedBox(width: 8),
          // ── Risk level badge (animated) ──
          _buildAppBarRiskBadge(chatState.riskLevel),
        ],
      ),
    );
  }

  /// Premium language toggle (Tamil / English) in the app bar.
  Widget _buildLanguageToggle() {
    final isTamil = _selectedLanguage == 'ta';
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedLanguage = isTamil ? 'en' : 'ta';
          _voiceLocale = isTamil ? 'en-IN' : 'ta-IN';
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isTamil
                ? [const Color(0xFF6C3CE0), const Color(0xFF9B6DFF)]
                : [const Color(0xFF0D8F6F), const Color(0xFF11C49A)],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: (isTamil ? const Color(0xFF6C3CE0) : const Color(0xFF0D8F6F))
                  .withOpacity(0.35),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isTamil ? 'த' : 'En',
              style: TextStyle(
                color: context.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                fontFamily: 'Inter',
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.swap_horiz_rounded,
              color: context.textPrimary,
              size: 14,
            ),
          ],
        ),
      ),
    );
  }

  /// Premium glassmorphic icon button used in the app bar.
  Widget _buildGlassIconButton({
    required IconData icon,
    required VoidCallback onTap,
    String? tooltip,
  }) {
    return Tooltip(
      message: tooltip ?? '',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: context.cardColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: context.borderSubtle,
                width: 1,
              ),
            ),
            child: Icon(icon, color: AppColors.accent, size: 20),
          ),
        ),
      ),
    );
  }

  // ─── DISCLAIMER ────────────────────────────────────────────
  Widget _buildDisclaimer() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.riskModerate.withOpacity(0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.riskModerate.withOpacity(0.12)),
      ),
      child: const Row(
        children: [
          Icon(Icons.info_outline_rounded, color: AppColors.riskModerate, size: 14),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Not medical advice. Always consult a healthcare professional.',
              style: TextStyle(color: Color(0xFFFBBF24), fontSize: 11, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  // ─── EMPTY STATE ───────────────────────────────────────────
  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: SingleChildScrollView(child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Gradient spark icon
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.primary.withOpacity(0.15),
                    AppColors.accent.withOpacity(0.08),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.primary.withOpacity(0.2),
                  width: 1.5,
                ),
              ),
              child: ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  colors: [AppColors.primary, AppColors.accent],
                ).createShader(bounds),
                child: Icon(Icons.health_and_safety_rounded, color: context.textPrimary, size: 38),
              ),
            ),
            const SizedBox(height: 24),
            ShaderMask(
              shaderCallback: (bounds) => LinearGradient(
                colors: [context.textPrimary, AppColors.accent],
              ).createShader(bounds),
              child: Text(
                'NammaHealth AI',
                style: TextStyle(
                  color: context.textPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                  fontFamily: 'Inter',
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'I can help you assess symptoms,\nunderstand health concerns, and guide\nyou to the right care.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.textSecondary,
                fontSize: 14,
                height: 1.5,
                fontFamily: 'Inter',
              ),
            ),
            const SizedBox(height: 32),
            // Feature pills
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                _buildFeaturePill(Icons.health_and_safety_rounded, 'Symptom Check'),
                _buildFeaturePill(Icons.psychology_rounded, 'Health Guidance'),
                _buildFeaturePill(Icons.translate_rounded, 'Tamil Support'),
              ],
            ),
          ],
        )),
      ),
    );
  }

  Widget _buildFeaturePill(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.borderSubtle, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.accent, size: 14),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: context.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w500,
              fontFamily: 'Inter',
            ),
          ),
        ],
      ),
    );
  }

  // ─── CHAT MESSAGES ─────────────────────────────────────────
  Widget _buildChatMessages(ConversationState chatState) {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: chatState.messages.length + (chatState.isLoading ? 1 : 0),
      itemBuilder: (context, index) {
        // Typing indicator at the end
        if (index == chatState.messages.length && chatState.isLoading) {
          return _buildTypingIndicator();
        }

        final msg = chatState.messages[index];
        // Only animate if this is the message that was just received live
        final shouldAnimate = !msg.isUser &&
            msg.id == chatState.lastLiveAIMessageId &&
            !chatState.isLoading;

        return msg.isUser
          ? _buildUserBubble(msg)
          : _buildAIReply(msg, animate: shouldAnimate);
      },
    );
  }

  Widget _buildUserBubble(ChatMessage msg) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16, left: 48),
      child: Align(
        alignment: Alignment.centerRight,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.primary, AppColors.primaryDark],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(18),
              topRight: Radius.circular(18),
              bottomLeft: Radius.circular(18),
              bottomRight: Radius.circular(4),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.2),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _sanitizeText(msg.content),
                style: TextStyle(color: context.textPrimary, fontSize: 14, height: 1.4, fontFamily: 'Inter'),
              ),
              const SizedBox(height: 4),
              Text(
                _formatTime(msg.createdAt),
                style: TextStyle(color: context.textTertiary, fontSize: 10),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Open flowing AI reply — with severity badge, safe actions, and CTA cards.
  Widget _buildAIReply(ChatMessage msg, {bool animate = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Slim AI label ──
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.primary, AppColors.accent],
                    ),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                ShaderMask(
                  shaderCallback: (bounds) => const LinearGradient(
                    colors: [AppColors.accent, AppColors.primaryLight],
                  ).createShader(bounds),
                  child: Text(
                    'NammaHealth AI',
                    style: TextStyle(
                      color: context.textPrimary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Icon(Icons.verified_rounded, color: AppColors.primary, size: 11),
                const Spacer(),
                Text(
                  _formatTime(msg.createdAt),
                  style: TextStyle(
                    color: context.textHint,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),

          // ── Open text content (with optional typewriter) ──
          animate
            ? _TypewriterText(
                text: _sanitizeText(msg.content),
                style: TextStyle(
                  color: context.textPrimary,
                  fontSize: 14,
                  height: 1.6,
                  fontFamily: 'Inter',
                ),
              )
            : Text(
                _sanitizeText(msg.content),
                style: TextStyle(
                  color: context.textPrimary,
                  fontSize: 14,
                  height: 1.6,
                  fontFamily: 'Inter',
                ),
              ),

          // ── Severity Badge (when triage metadata exists) ──
          if (msg.hasTriageMetadata) ...[
            const SizedBox(height: 12),
            _buildSeverityBadge(msg),
          ],

          // ── Safe Actions (when available) ──
          if (msg.safeActions != null && msg.safeActions!.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildSafeActionsCard(msg.safeActions!),
          ],

          // ── CTA Action Cards (when risk >= moderate) ──
          if (msg.hasTriageMetadata && msg.severityScore! >= 4) ...[
            const SizedBox(height: 12),
            _buildActionCards(msg.riskLevel!, msg.severityScore!),
          ],

          // ── Subtle separator ──
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Container(
              height: 0.5,
              color: context.borderSubtle,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Slim label
          Row(
            children: [
              Container(
                width: 6, height: 6,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(colors: [AppColors.primary, AppColors.accent]),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  colors: [AppColors.accent, AppColors.primaryLight],
                ).createShader(bounds),
                child: Text(
                  'NammaHealth AI',
                  style: TextStyle(color: context.textPrimary, fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Bouncing dots
          AnimatedBuilder(
            animation: _typingController,
            builder: (_, __) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(3, (i) {
                  final delay = i * 0.15;
                  final t = ((_typingController.value - delay) % 1.0).clamp(0.0, 1.0);
                  final y = -4.0 * (1 - (2 * t - 1) * (2 * t - 1));
                  return Container(
                    margin: EdgeInsets.only(right: i < 2 ? 4 : 0),
                    child: Transform.translate(
                      offset: Offset(0, y),
                      child: Container(
                        width: 7, height: 7,
                        decoration: BoxDecoration(
                          color: Color.lerp(context.borderSubtle, AppColors.accent, t),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  );
                }),
              );
            },
          ),
        ],
      ),
    );
  }

  // ─── SUGGESTION CHIPS ──────────────────────────────────────
  Widget _buildSuggestionChips() {
    final suggestions = [
      (Icons.medical_services_rounded, 'Check my symptoms'),
      (Icons.thermostat_rounded, 'I have a fever'),
      (Icons.medication_rounded, 'Medicine information'),
      (Icons.translate_rounded, 'Get help in Tamil'),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: suggestions.map((s) => InkWell(
          onTap: () {
            _messageController.text = s.$2;
            _sendMessage();
          },
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: context.cardColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: context.borderSubtle, width: 1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(s.$1, color: AppColors.accent, size: 14),
                const SizedBox(width: 8),
                Text(
                  s.$2,
                  style: TextStyle(
                    color: context.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    fontFamily: 'Inter',
                  ),
                ),
              ],
            ),
          ),
        )).toList(),
      ),
    );
  }

  // ─── INPUT BAR (Floating Gemini-style) ──────────────────────
  Widget _buildInputBar(ConversationState chatState) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      color: Colors.transparent,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: context.cardColor,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 16,
              offset: const Offset(0, -2),
            ),
            BoxShadow(
              color: AppColors.primary.withOpacity(0.05),
              blurRadius: 24,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Text Input Area ──
            TextField(
              controller: _messageController,
              focusNode: _focusNode,
              maxLines: 5,
              minLines: 1,
              style: TextStyle(
                color: context.textPrimary,
                fontSize: 15,
                fontFamily: 'Inter',
                height: 1.4,
              ),
              textInputAction: TextInputAction.newline,
              decoration: InputDecoration(
                filled: false,
                hintText: 'Ask anything...',
                hintStyle: TextStyle(
                  color: context.textHint,
                  fontSize: 15,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w400,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
              ),
            ),

            // ── Bottom Action Row ──
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: Row(
                children: [
                  // ── + Button (left) ──
                  _buildInputAction(
                    icon: Icons.add_rounded,
                    onTap: () {
                      // TODO: Attach files / quick actions
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Attachments coming soon!'),
                          backgroundColor: context.cardColor,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      );
                    },
                    color: context.textSecondary,
                    size: 22,
                  ),

                  const Spacer(),

                  // ── Mic Button (right) — Enter Voice Mode ──
                  GestureDetector(
                    onTap: _enterVoiceMode,
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.mic_none_rounded,
                        color: context.textSecondary,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),

                  // ── Send Button (right, gradient) ──
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: chatState.isLoading ? null : _sendMessage,
                      borderRadius: BorderRadius.circular(22),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          gradient: chatState.isLoading
                            ? null
                            : const LinearGradient(
                                colors: [AppColors.primary, AppColors.accent],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                          color: chatState.isLoading
                            ? context.borderSubtle.withOpacity(0.3)
                            : null,
                          shape: BoxShape.circle,
                          boxShadow: chatState.isLoading ? null : [
                            BoxShadow(
                              color: AppColors.primary.withOpacity(0.4),
                              blurRadius: 10,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.arrow_upward_rounded,
                          color: chatState.isLoading
                            ? context.textHint
                            : context.textPrimary,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Reusable action icon for the input bar bottom row.
  Widget _buildInputAction({
    required IconData icon,
    required VoidCallback onTap,
    required Color color,
    double size = 20,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, color: color, size: size),
        ),
      ),
    );
  }

  // ─── SEVERITY BADGE ─────────────────────────────────────────
  Color _riskColor(String risk) {
    switch (risk) {
      case 'low': return AppColors.riskLow;
      case 'moderate': return AppColors.riskModerate;
      case 'high': return AppColors.riskHigh;
      case 'emergency': return AppColors.riskEmergency;
      default: return AppColors.grey600;
    }
  }

  String _riskLabel(String risk) {
    switch (risk) {
      case 'low': return 'LOW RISK';
      case 'moderate': return 'MODERATE';
      case 'high': return 'HIGH RISK';
      case 'emergency': return 'EMERGENCY';
      default: return 'ASSESSING';
    }
  }

  IconData _riskIcon(String risk) {
    switch (risk) {
      case 'low': return Icons.check_circle_rounded;
      case 'moderate': return Icons.warning_rounded;
      case 'high': return Icons.error_rounded;
      case 'emergency': return Icons.emergency_rounded;
      default: return Icons.help_outline_rounded;
    }
  }

  Widget _buildSeverityBadge(ChatMessage msg) {
    final risk = msg.riskLevel ?? 'unknown';
    final score = msg.severityScore ?? 0;
    final color = _riskColor(risk);
    final categories = msg.possibleCategories ?? [];

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.25), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Risk label row ──
          Row(
            children: [
              Icon(_riskIcon(risk), color: color, size: 18),
              const SizedBox(width: 8),
              Text(
                _riskLabel(risk),
                style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  fontFamily: 'Inter',
                ),
              ),
              const Spacer(),
              // Score badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Score: $score/10',
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Inter',
                  ),
                ),
              ),
            ],
          ),
          if (score > 0) ...[
            const SizedBox(height: 8),
            // ── Score bar ──
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: score / 10.0,
                backgroundColor: context.textHint,
                valueColor: AlwaysStoppedAnimation<Color>(color),
                minHeight: 4,
              ),
            ),
          ],
          // ── Category chips ──
          if (categories.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: categories.map((cat) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: context.cardColor,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: context.borderSubtle, width: 0.5),
                ),
                child: Text(
                  cat,
                  style: TextStyle(
                    color: context.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    fontFamily: 'Inter',
                  ),
                ),
              )).toList(),
            ),
          ],
        ],
      ),
    );
  }

  /// Severity badge for voice messages (uses _VoiceMessage metadata).
  Widget _buildVoiceSeverityBadge(_VoiceMessage msg) {
    final risk = msg.riskLevel ?? 'unknown';
    final score = msg.severityScore ?? 0;
    final color = _riskColor(risk);
    final categories = msg.possibleCategories ?? [];

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.25), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(_riskIcon(risk), color: color, size: 18),
              const SizedBox(width: 8),
              Text(
                _riskLabel(risk),
                style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  fontFamily: 'Inter',
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Score: $score/10',
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Inter',
                  ),
                ),
              ),
            ],
          ),
          if (score > 0) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: score / 10.0,
                backgroundColor: context.textHint,
                valueColor: AlwaysStoppedAnimation<Color>(color),
                minHeight: 4,
              ),
            ),
          ],
          if (categories.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: categories.map((cat) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: context.cardColor,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: context.borderSubtle, width: 0.5),
                ),
                child: Text(
                  cat,
                  style: TextStyle(
                    color: context.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    fontFamily: 'Inter',
                  ),
                ),
              )).toList(),
            ),
          ],
        ],
      ),
    );
  }

  // ─── SAFE ACTIONS CARD ──────────────────────────────────────
  Widget _buildSafeActionsCard(List<String> actions) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.riskLow.withOpacity(0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.riskLow.withOpacity(0.15), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.shield_rounded, color: AppColors.riskLow.withOpacity(0.8), size: 16),
              const SizedBox(width: 6),
              Text(
                'Safe Steps',
                style: TextStyle(
                  color: AppColors.riskLow.withOpacity(0.9),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                  fontFamily: 'Inter',
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...actions.map((action) => Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Container(
                    width: 4,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.riskLow.withOpacity(0.6),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    action,
                    style: TextStyle(
                      color: context.textPrimary,
                      fontSize: 13,
                      height: 1.4,
                      fontFamily: 'Inter',
                    ),
                  ),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }

  // ─── CTA ACTION CARDS ───────────────────────────────────────
  Widget _buildActionCards(String riskLevel, int severityScore) {
    final isEmergency = riskLevel == 'emergency' || severityScore >= 8;

    return Column(
      children: [
        // ── Emergency: Call 108 (only for high/emergency) ──
        if (isEmergency) ...[
          _buildCTAButton(
            icon: Icons.emergency_rounded,
            label: 'Call Emergency (108)',
            subtitle: 'Immediate medical assistance',
            gradient: [AppColors.riskEmergency, AppColors.riskHigh],
            onTap: () => _launchUrl('tel:108'),
          ),
          const SizedBox(height: 8),
        ],
        // ── Two-column: Hospital + Video Consult ──
        Row(
          children: [
            Expanded(
              child: _buildCTAButton(
                icon: Icons.local_hospital_rounded,
                label: 'Find Hospital',
                subtitle: 'Open in Maps',
                gradient: [AppColors.primary, AppColors.primaryLight],
                onTap: () => _launchUrl('https://www.google.com/maps/search/hospitals+near+me'),
                compact: true,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildCTAButton(
                icon: Icons.videocam_rounded,
                label: 'Video Consult',
                subtitle: 'Book a Doctor',
                gradient: [const Color(0xFF3B82F6), const Color(0xFF6366F1)],
                onTap: () => _launchUrl('https://www.practo.com/consult'),
                compact: true,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCTAButton({
    required IconData icon,
    required String label,
    required String subtitle,
    required List<Color> gradient,
    required VoidCallback onTap,
    bool compact = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 12 : 16,
            vertical: compact ? 10 : 12,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: gradient.map((c) => c.withOpacity(0.15)).toList(),
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: gradient.first.withOpacity(0.3),
              width: 1,
            ),
          ),
          child: compact
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, color: gradient.first, size: 20),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    style: TextStyle(
                      color: context.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Inter',
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: gradient.first.withOpacity(0.7),
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      fontFamily: 'Inter',
                    ),
                  ),
                ],
              )
            : Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: gradient.first.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: gradient.first, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: TextStyle(
                            color: context.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'Inter',
                          ),
                        ),
                        Text(
                          subtitle,
                          style: TextStyle(
                            color: gradient.first.withOpacity(0.7),
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            fontFamily: 'Inter',
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: gradient.first.withOpacity(0.5), size: 20),
                ],
              ),
        ),
      ),
    );
  }

  // ─── APP BAR RISK BADGE ─────────────────────────────────────
  Widget _buildAppBarRiskBadge(String riskLevel) {
    if (riskLevel == 'unknown') {
      return const SizedBox(width: 40);
    }

    final color = _riskColor(riskLevel);
    final label = _riskLabel(riskLevel);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
              fontFamily: 'Inter',
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final ap = dt.hour < 12 ? 'AM' : 'PM';
    return '$h:$m $ap';
  }
}

/// Typewriter animation widget — reveals text character by character.
class _TypewriterText extends StatefulWidget {
  final String text;
  final TextStyle style;
  final Duration charDuration;

  const _TypewriterText({
    required this.text,
    required this.style,
    this.charDuration = const Duration(milliseconds: 20),
  });

  @override
  State<_TypewriterText> createState() => _TypewriterTextState();
}

class _TypewriterTextState extends State<_TypewriterText> {
  int _visibleChars = 0;
  bool _complete = false;

  @override
  void initState() {
    super.initState();
    _animateText();
  }

  Future<void> _animateText() async {
    for (int i = 1; i <= widget.text.length; i++) {
      await Future.delayed(widget.charDuration);
      if (!mounted) return;
      setState(() => _visibleChars = i);
    }
    if (mounted) setState(() => _complete = true);
  }

  @override
  void didUpdateWidget(covariant _TypewriterText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _visibleChars = 0;
      _complete = false;
      _animateText();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_complete) {
      return Text(widget.text, style: widget.style);
    }
    return Text(
      widget.text.substring(0, _visibleChars),
      style: widget.style,
    );
  }
}

/// Voice conversation message model (used in voice overlay history)
class _VoiceMessage {
  final String text;
  final bool isUser;
  final DateTime time;
  // ── Triage metadata (AI messages only) ──
  final String? riskLevel;
  final int? severityScore;
  final List<String>? possibleCategories;
  final List<String>? safeActions;

  _VoiceMessage({
    required this.text,
    required this.isUser,
    required this.time,
    this.riskLevel,
    this.severityScore,
    this.possibleCategories,
    this.safeActions,
  });

  bool get hasTriageMetadata =>
      riskLevel != null &&
      riskLevel != 'unknown' &&
      (severityScore ?? 0) > 0;
}
