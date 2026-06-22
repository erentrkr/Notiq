import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../core/theme/app_colors.dart';
import '../../providers/providers.dart';

/// Sesli öğretmen modu: öğrenci mikrofonla konuşur, Gemini öğretmen gibi
/// yanıt verir ve yanıt sesli okunur (TTS). Yazılı sohbet de desteklenir.
class VoiceTeacherScreen extends ConsumerStatefulWidget {
  const VoiceTeacherScreen({super.key});

  @override
  ConsumerState<VoiceTeacherScreen> createState() =>
      _VoiceTeacherScreenState();
}

class _VoiceMessage {
  final String text;
  final bool fromUser;
  _VoiceMessage(this.text, {required this.fromUser});
}

class _VoiceTeacherScreenState extends ConsumerState<VoiceTeacherScreen> {
  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();

  bool _speechReady = false;
  bool _listening = false;
  bool _thinking = false;
  String _partial = '';

  final List<_VoiceMessage> _messages = [
    _VoiceMessage(
      'Merhaba! Ben senin sesli öğretmeninim. Hangi konuyu konuşmak '
      'istersin? Mikrofona dokunup sorunu sorabilirsin.',
      fromUser: false,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _initSpeech();
    _initTts();
  }

  /// TTS'i güvenli kur: Türkçe ses paketi cihazda yoksa varsayılana düş,
  /// hataları yakala (aksi halde native TTS çağrısı uygulamayı kapatabilir).
  Future<void> _initTts() async {
    try {
      await _tts.awaitSpeakCompletion(true);
      _tts.setErrorHandler((msg) => debugPrint('TTS error: $msg'));
      var lang = 'tr-TR';
      try {
        final available = await _tts.isLanguageAvailable('tr-TR');
        if (available == false) lang = 'en-US';
      } catch (_) {/* bazı platformlar desteklemez; tr-TR dene */}
      await _tts.setLanguage(lang);
      await _tts.setSpeechRate(0.5);
      await _tts.setPitch(1.0);
    } catch (e) {
      debugPrint('TTS init error: $e');
    }
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    _speech.cancel();
    _tts.stop();
    super.dispose();
  }

  Future<void> _initSpeech() async {
    try {
      _speechReady = await _speech.initialize(
        onStatus: (s) {
          if (s == 'done' || s == 'notListening') {
            if (mounted) setState(() => _listening = false);
          }
        },
        onError: (_) {
          if (mounted) setState(() => _listening = false);
        },
      );
    } catch (e) {
      debugPrint('Speech init error: $e');
      _speechReady = false;
    }
    if (mounted) setState(() {});
  }

  Future<void> _toggleListen() async {
    if (!_speechReady) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Mikrofon erişimi yok. Yazarak da sorabilirsin.'),
        ),
      );
      return;
    }
    if (_listening) {
      try {
        await _speech.stop();
      } catch (_) {}
      setState(() => _listening = false);
      if (_partial.trim().isNotEmpty) _send(_partial.trim());
      _partial = '';
    } else {
      try {
        await _tts.stop();
      } catch (_) {}
      setState(() {
        _listening = true;
        _partial = '';
      });
      try {
        await _speech.listen(
          listenOptions: SpeechListenOptions(
            partialResults: true,
            localeId: 'tr_TR',
          ),
          onResult: (r) {
            setState(() => _partial = r.recognizedWords);
            if (r.finalResult && _partial.trim().isNotEmpty) {
              final text = _partial.trim();
              _partial = '';
              setState(() => _listening = false);
              _send(text);
            }
          },
        );
      } catch (e) {
        debugPrint('Speech listen error: $e');
        setState(() => _listening = false);
      }
    }
  }

  Future<void> _send(String text) async {
    setState(() {
      _messages.add(_VoiceMessage(text, fromUser: true));
      _thinking = true;
    });
    _scrollDown();

    String reply;
    try {
      reply =
          await ref.read(geminiServiceProvider).teacherReply(userMessage: text);
    } catch (e) {
      debugPrint('teacherReply error: $e');
      reply = 'Şu an yanıt veremedim. İnternet bağlantını kontrol edip '
          'tekrar dener misin?';
    }

    if (!mounted) return;
    setState(() {
      _messages.add(_VoiceMessage(reply, fromUser: false));
      _thinking = false;
    });
    _scrollDown();

    // TTS native çağrıları bazı cihazlarda hata fırlatabilir; yakalanmazsa
    // uygulama kapanır. Bu yüzden konuşmayı koruma altına alıyoruz.
    try {
      await _tts.stop();
      await _tts.speak(reply);
    } catch (e) {
      debugPrint('TTS speak error: $e');
    }
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _sendTyped() {
    final t = _input.text.trim();
    if (t.isEmpty) return;
    _input.clear();
    _send(t);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sesli Öğretmen'),
        actions: [
          IconButton(
            tooltip: 'Sesi durdur',
            icon: const Icon(Icons.volume_off_outlined),
            onPressed: () => _tts.stop(),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              itemCount: _messages.length + (_thinking ? 1 : 0),
              itemBuilder: (_, i) {
                if (i == _messages.length) return const _ThinkingBubble();
                return _Bubble(message: _messages[i]);
              },
            ),
          ),
          if (_listening && _partial.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                '"$_partial"',
                style: const TextStyle(
                  color: AppColors.textTertiary,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          _InputBar(
            controller: _input,
            listening: _listening,
            onMic: _toggleListen,
            onSend: _sendTyped,
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final _VoiceMessage message;
  const _Bubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final fromUser = message.fromUser;
    return Align(
      alignment: fromUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        decoration: BoxDecoration(
          color: fromUser ? AppColors.primary : AppColors.surfaceMuted,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(fromUser ? 16 : 4),
            bottomRight: Radius.circular(fromUser ? 4 : 16),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!fromUser)
              const Padding(
                padding: EdgeInsets.only(right: 8, top: 2),
                child: Icon(Icons.school_outlined,
                    size: 18, color: AppColors.primary),
              ),
            Flexible(
              child: Text(
                message.text,
                style: TextStyle(
                  color: fromUser ? Colors.white : AppColors.textPrimary,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThinkingBubble extends StatelessWidget {
  const _ThinkingBubble();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}

class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final bool listening;
  final VoidCallback onMic;
  final VoidCallback onSend;

  const _InputBar({
    required this.controller,
    required this.listening,
    required this.onMic,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        12,
        8,
        12,
        8 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: onMic,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: listening ? AppColors.error : AppColors.primary,
                shape: BoxShape.circle,
              ),
              child: Icon(
                listening ? Icons.stop : Icons.mic,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              decoration: const InputDecoration(
                hintText: 'Yaz ya da mikrofona dokun...',
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.send_rounded, color: AppColors.primary),
            onPressed: onSend,
          ),
        ],
      ),
    );
  }
}
