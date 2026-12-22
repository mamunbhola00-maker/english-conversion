import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'models.dart';
import 'services/live_audio_bridge.dart';
import 'services/translator_service.dart';
import 'widgets/settings_sheet.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BnEnInterpreterApp());
}

class BnEnInterpreterApp extends StatelessWidget {
  const BnEnInterpreterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Live Voice Interpreter',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0B1020),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6366F1),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const InterpreterHomePage(),
    );
  }
}

enum _ConnState { idle, connecting, live, error }

class InterpreterHomePage extends StatefulWidget {
  const InterpreterHomePage({super.key});

  @override
  State<InterpreterHomePage> createState() => _InterpreterHomePageState();
}

class _InterpreterHomePageState extends State<InterpreterHomePage> {
  final TranslatorService _translator = TranslatorService();
  final LiveAudioBridge _audio = LiveAudioBridge();
  final SpeechToText _stt = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  final TextEditingController _manualCtrl = TextEditingController();

  AppSettings _settings = const AppSettings();
  bool _loaded = false;
  bool _isRunning = false;
  bool _isStarting = false;
  bool _sttInitialized = false;
  bool _speaking = false;
  bool _translatingManual = false;
  _ConnState _connState = _ConnState.idle;
  String _statusText = 'প্রস্তুত';
  String? _alertMessage;
  bool _showSwitchToFree = false;

  String _bnText = '';
  String _enText = '';
  double _micLevel = 0.0;
  final List<TranslationEntry> _history = [];

  // Live WebSocket state
  WebSocket? _ws;
  StreamSubscription<dynamic>? _wsSub;
  bool _wsReady = false;
  String _turnBn = '';
  String _turnEn = '';

  // Speech-to-text restart guard
  bool _sttBusy = false;
  String _lastFinalStt = '';
  Timer? _sttRestartTimer;
  Timer? _levelDecayTimer;

  // Two-way conversation state
  bool _secondSpeakerTurn = false;
  bool _waitingForTtsToResume = false;
  Timer? _nextTurnTimer;

  LanguagePair get _activePair =>
      (_settings.conversationMode && _secondSpeakerTurn)
          ? _settings.direction.pair.reversed
          : _settings.direction.pair;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final loaded = await AppSettings.load();
    if (!mounted) return;
    setState(() {
      _settings = loaded;
      _loaded = true;
    });
    _levelDecayTimer = Timer.periodic(const Duration(milliseconds: 120), (_) {
      if (_micLevel > 0.01 && mounted) {
        setState(() => _micLevel = (_micLevel * 0.78).clamp(0.0, 1.0));
      }
    });
    unawaited(_configureTts(loaded));
  }

  Future<void> _configureTts(AppSettings s) async {
    try {
      await _tts.setLanguage(s.direction.target.ttsLocale);
      await _tts.setVolume(s.muted ? 0.0 : s.volume);
      await _tts.setSpeechRate(s.speechRate);
      await _tts.setPitch(1.0);
      _tts.setStartHandler(() {
        if (mounted) setState(() => _speaking = true);
      });
      _tts.setCompletionHandler(() {
        if (mounted) setState(() => _speaking = false);
        _onTtsFinishedForConversation();
      });
      _tts.setCancelHandler(() {
        if (mounted) setState(() => _speaking = false);
        _onTtsFinishedForConversation();
      });
      _tts.setErrorHandler((_) {
        if (mounted) setState(() => _speaking = false);
        _onTtsFinishedForConversation();
      });
    } catch (_) {}
  }

  Future<void> _checkTtsLanguageAvailability(AppLanguage lang) async {
    try {
      final result = await _tts.isLanguageAvailable(lang.ttsLocale);
      final available = result == true || result == 1;
      if (!available && lang != AppLanguage.english && mounted) {
        _toast(
          'ফোনে ${lang.englishName} TTS ভয়েস না থাকলে Settings → Text-to-speech থেকে ডাউনলোড করুন।',
        );
      }
    } catch (_) {}
  }

  void _onTtsFinishedForConversation() {
    if (!_waitingForTtsToResume) return;
    _waitingForTtsToResume = false;
    if (!_isRunning || !_settings.conversationMode) return;
    _nextTurnTimer?.cancel();
    _nextTurnTimer = Timer(const Duration(milliseconds: 350), () {
      if (!mounted || !_isRunning || !_settings.conversationMode) return;
      if (_settings.autoAlternate) {
        setState(() {
          _secondSpeakerTurn = !_secondSpeakerTurn;
          _lastFinalStt = '';
        });
      } else {
        _lastFinalStt = '';
      }
      _setStatus(
        _ConnState.live,
        'শুনছি — ${_activePair.source.speakPromptBn}',
      );
      _listenOnce();
    });
  }

  @override
  void dispose() {
    _levelDecayTimer?.cancel();
    _sttRestartTimer?.cancel();
    _nextTurnTimer?.cancel();
    _stopAll();
    _manualCtrl.dispose();
    _tts.stop();
    super.dispose();
  }

  void _setStatus(_ConnState st, String text) {
    if (!mounted) return;
    setState(() {
      _connState = st;
      _statusText = text;
    });
  }

  void _showAlert(String msg, {bool offerFree = false}) {
    if (!mounted) return;
    setState(() {
      _alertMessage = msg;
      _showSwitchToFree = offerFree;
    });
  }

  void _clearAlert() {
    if (!mounted) return;
    setState(() {
      _alertMessage = null;
      _showSwitchToFree = false;
    });
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<bool> _ensureMicPermission() async {
    final status = await Permission.microphone.request();
    if (status.isGranted) return true;
    _showAlert(
      status.isPermanentlyDenied
          ? 'মাইক্রোফোন অনুমতি বন্ধ আছে। ফোনের Settings থেকে Microphone Allow করুন।'
          : 'মাইক্রোফোন অনুমতি ছাড়া ভয়েস অনুবাদ চালু করা যাবে না।',
    );
    return false;
  }

  Future<void> _switchMode(InterpreterMode mode) async {
    if (_settings.mode == mode) return;
    if (_isRunning || _isStarting) {
      await _stopAll();
    }
    final turnOffConv = mode == InterpreterMode.live && _settings.conversationMode;
    final next = _settings.copyWith(
      mode: mode,
      conversationMode: turnOffConv ? false : _settings.conversationMode,
    );
    setState(() {
      _settings = next;
      if (turnOffConv) _secondSpeakerTurn = false;
      _alertMessage = null;
      _showSwitchToFree = false;
    });
    await next.save();
    if (turnOffConv) {
      _toast('Live মোড একমুখী; দ্বিমুখী আলাপ বন্ধ করা হয়েছে।');
    }
  }

  Future<void> _toggleConversationMode() async {
    if (_isRunning || _isStarting) {
      await _stopAll();
    }
    final enable = !_settings.conversationMode;
    var targetMode = _settings.mode;
    bool switchedFromLive = false;
    if (enable && targetMode == InterpreterMode.live) {
      targetMode = TranslatorService.sanitizeKey(_settings.apiKey).isNotEmpty
          ? InterpreterMode.flash
          : InterpreterMode.free;
      switchedFromLive = true;
    }
    final next = _settings.copyWith(
      conversationMode: enable,
      mode: targetMode,
    );
    setState(() {
      _settings = next;
      _secondSpeakerTurn = false;
      _waitingForTtsToResume = false;
      _alertMessage = null;
    });
    await next.save();
    if (switchedFromLive) {
      _toast(
        'দ্বিমুখী আলাপের জন্য ${targetMode.label} মোডে সুইচ করা হয়েছে।',
      );
    } else {
      _toast(
        enable
            ? 'দ্বিমুখী আলাপ চালু — দুজন পালা করে কথা বলুন!'
            : 'দ্বিমুখী আলাপ বন্ধ করা হয়েছে।',
      );
    }
  }

  Future<void> _toggleAutoAlternate() async {
    final next = _settings.copyWith(autoAlternate: !_settings.autoAlternate);
    setState(() => _settings = next);
    await next.save();
    _toast(
      next.autoAlternate
          ? 'Auto Turn চালু — বলার পর অটোমেটিক পরের জনের পালা হবে।'
          : 'Auto Turn বন্ধ — বাটনে ট্যাপ করে পালা বদলান।',
    );
  }

  Future<void> _startSpeakerTurn(bool isSecondSpeaker) async {
    final alreadyOnThisSpeaker =
        _isRunning && _settings.conversationMode && _secondSpeakerTurn == isSecondSpeaker;
    if (alreadyOnThisSpeaker) {
      await _stopAll();
      return;
    }
    _nextTurnTimer?.cancel();
    _waitingForTtsToResume = false;
    await _tts.stop();
    try {
      if (_stt.isListening) await _stt.stop();
    } catch (_) {}

    if (mounted) {
      setState(() {
        _secondSpeakerTurn = isSecondSpeaker;
        _lastFinalStt = '';
        _bnText = '';
        _enText = '';
      });
    }
    await _startSttMode();
  }

  Future<void> _switchDirection(TranslationDirection direction) async {
    if (_settings.direction == direction) return;
    if (_isRunning || _isStarting) {
      await _stopAll();
    }
    final next = _settings.copyWith(direction: direction);
    setState(() {
      _settings = next;
      _secondSpeakerTurn = false;
      _waitingForTtsToResume = false;
      _bnText = '';
      _enText = '';
      _turnBn = '';
      _turnEn = '';
      _lastFinalStt = '';
      _alertMessage = null;
    });
    await next.save();
    await _tts.stop();
    await _tts.setLanguage(direction.target.ttsLocale);
    unawaited(_checkTtsLanguageAvailability(direction.target));
    _toast('অনুবাদ: ${direction.bengaliLabel}');
  }

  Future<void> _toggleRun() async {
    if (_isRunning || _isStarting) {
      await _stopAll();
      return;
    }
    if (_settings.mode == InterpreterMode.live) {
      await _startLiveMode();
    } else {
      await _startSttMode();
    }
  }

  Future<void> _startLiveMode() async {
    final apiKey = TranslatorService.sanitizeKey(_settings.apiKey);
    if (apiKey.isEmpty) {
      _showAlert(
        'Gemini Live মোডের জন্য সেটিংসে API Key দিন, অথবা Free মোডে ব্যবহার করুন।',
        offerFree: true,
      );
      return;
    }
    if (!await _ensureMicPermission()) return;

    _clearAlert();
    setState(() {
      _isStarting = true;
      _wsReady = false;
      _turnBn = '';
      _turnEn = '';
      _bnText = '';
      _enText = '';
    });
    _setStatus(_ConnState.connecting, 'সংযোগ হচ্ছে...');

    final model = TranslatorService.cleanModel(_settings.liveModel);
    final wsUrl = '${TranslatorService.liveWsBase}?key=${Uri.encodeQueryComponent(apiKey)}';

    try {
      await _audio.setVolume(_settings.muted ? 0.0 : _settings.volume);
      await _audio.startPlayback(sampleRate: 24000);
      final ws = await WebSocket.connect(wsUrl).timeout(const Duration(seconds: 15));
      _ws = ws;
      setState(() {
        _isRunning = true;
        _isStarting = false;
      });

      final generationConfig = <String, dynamic>{
        'responseModalities': ['AUDIO'],
        'translationConfig': {
          'targetLanguageCode': _settings.direction.target.code,
          'echoTargetLanguage': _settings.echoTargetLanguage,
        },
      };
      if (_settings.voiceName.isNotEmpty) {
        generationConfig['speechConfig'] = {
          'voiceConfig': {
            'prebuiltVoiceConfig': {'voiceName': _settings.voiceName},
          },
        };
      }

      ws.add(
        jsonEncode({
          'setup': {
            'model': 'models/$model',
            'inputAudioTranscription': {},
            'outputAudioTranscription': {},
            'generationConfig': generationConfig,
          },
        }),
      );

      _wsSub = ws.listen(
        _handleLiveMessage,
        onError: (Object err) {
          _showAlert(
            'Gemini Live সংযোগে ত্রুটি: $err। চাইলে Free মোডে চেষ্টা করুন।',
            offerFree: true,
          );
          _stopAll();
        },
        onDone: () {
          if (_isRunning) {
            final reason = ws.closeReason ?? '';
            if (reason.isNotEmpty) {
              _showAlert('সংযোগ বন্ধ হয়েছে: $reason', offerFree: true);
            }
            _stopAll();
          }
        },
      );

      await _audio.startCapture(
        onChunk: _sendPcmToWs,
        onLevel: (lvl) {
          if (mounted && lvl > _micLevel) {
            setState(() => _micLevel = lvl);
          }
        },
        onError: (Object err) {
          _showAlert('মাইক্রোফোন ত্রুটি: $err');
          _stopAll();
        },
      );
    } catch (e) {
      setState(() => _isStarting = false);
      _setStatus(_ConnState.error, 'সংযোগ ব্যর্থ');
      _showAlert(
        'Gemini Live চালু করা যায়নি: $e। Key/ইন্টারনেট দেখুন অথবা Free মোড চালান।',
        offerFree: true,
      );
      await _stopAll(keepErrorStatus: true);
    }
  }

  void _sendPcmToWs(Uint8List pcmBytes) {
    final ws = _ws;
    if (ws == null || !_wsReady || ws.readyState != WebSocket.open) return;
    try {
      ws.add(
        jsonEncode({
          'realtimeInput': {
            'audio': {
              'data': base64Encode(pcmBytes),
              'mimeType': 'audio/pcm;rate=16000',
            },
          },
        }),
      );
    } catch (_) {}
  }

  void _handleLiveMessage(dynamic raw) {
    String text;
    if (raw is String) {
      text = raw;
    } else if (raw is List<int>) {
      text = utf8.decode(raw, allowMalformed: true);
    } else {
      return;
    }

    Map<String, dynamic> msg;
    try {
      final decoded = jsonDecode(text);
      if (decoded is! Map<String, dynamic>) return;
      msg = decoded;
    } catch (_) {
      return;
    }

    if (msg.containsKey('setupComplete')) {
      _wsReady = true;
      _setStatus(_ConnState.live, 'লাইভ — ${_settings.direction.source.speakPromptBn}');
      return;
    }

    if (msg['error'] != null) {
      final err = msg['error'];
      final detail = err is Map<String, dynamic> ? (err['message'] ?? err.toString()) : err.toString();
      _showAlert('Gemini Live ত্রুটি: $detail', offerFree: true);
      _stopAll();
      return;
    }

    if (msg['goAway'] != null) {
      _toast('সেশন শীঘ্রই রিসেট হবে — প্রয়োজনে আবার শুরু করুন।');
      return;
    }

    final sc = msg['serverContent'];
    if (sc is! Map<String, dynamic>) return;

    if (sc['interrupted'] == true) {
      _audio.clearPlayback();
      if (mounted) setState(() => _speaking = false);
    }

    final inTr = sc['inputTranscription'];
    if (inTr is Map<String, dynamic> && inTr['text'] != null) {
      _turnBn = _mergeTranscript(_turnBn, inTr['text'].toString());
      if (mounted) setState(() => _bnText = _turnBn);
    }

    final outTr = sc['outputTranscription'];
    if (outTr is Map<String, dynamic> && outTr['text'] != null) {
      _turnEn = _mergeTranscript(_turnEn, outTr['text'].toString());
      if (mounted) setState(() => _enText = _turnEn);
    }

    final modelTurn = sc['modelTurn'];
    if (modelTurn is Map<String, dynamic> && modelTurn['parts'] is List) {
      for (final part in modelTurn['parts'] as List) {
        if (part is! Map<String, dynamic>) continue;
        final inlineData = part['inlineData'];
        if (inlineData is Map<String, dynamic> && inlineData['data'] != null) {
          final mime = (inlineData['mimeType'] ?? 'audio/pcm;rate=24000').toString();
          if (mime.startsWith('audio/pcm') && !_settings.muted) {
            try {
              final pcmBytes = base64Decode(inlineData['data'].toString());
              final rate = LiveAudioBridge.parseSampleRate(mime);
              _audio.writePcm(pcmBytes, sampleRate: rate);
              if (mounted && !_speaking) setState(() => _speaking = true);
            } catch (_) {}
          }
        }
        if (part['text'] != null) {
          _turnEn = _mergeTranscript(_turnEn, part['text'].toString());
          if (mounted) setState(() => _enText = _turnEn);
        }
      }
    }

    if (sc['turnComplete'] == true) {
      _flushLiveTurn();
      if (mounted) setState(() => _speaking = false);
    }
  }

  String _mergeTranscript(String current, String incoming) {
    final add = incoming.trim();
    if (add.isEmpty) return current;
    if (current.isEmpty) return add;
    if (add.startsWith(current)) return add;
    return '$current $add';
  }

  void _flushLiveTurn() {
    final source = _turnBn.trim();
    final translated = _turnEn.trim();
    if (source.isNotEmpty || translated.isNotEmpty) {
      _addHistory(
        source.isEmpty ? '(ভয়েস ইনপুট)' : source,
        translated,
        'Live',
        _settings.direction.source.shortChip,
        _settings.direction.target.shortChip,
      );
    }
    _turnBn = '';
    _turnEn = '';
  }

  Future<void> _startSttMode() async {
    if (_settings.mode == InterpreterMode.flash &&
        TranslatorService.sanitizeKey(_settings.apiKey).isEmpty) {
      _showAlert(
        'Smart Flash মোডের জন্য সেটিংসে API Key দিন, অথবা Free মোডে ব্যবহার করুন।',
        offerFree: true,
      );
      return;
    }
    if (!await _ensureMicPermission()) return;

    _clearAlert();
    _setStatus(_ConnState.connecting, 'মাইক্রোফোন প্রস্তুত হচ্ছে...');

    if (!_sttInitialized) {
      _sttInitialized = await _stt.initialize(
        onStatus: (status) {
          if (!_isRunning) return;
          if (status == 'done' || status == 'notListening') {
            _scheduleSttRestart();
          }
        },
        onError: (err) {
          if (!_isRunning) return;
          if (err.errorMsg != 'error_no_match' && err.errorMsg != 'error_speech_timeout') {
            _showAlert('Speech Recognition: ${err.errorMsg}');
          }
          _scheduleSttRestart();
        },
      );
    }

    if (!_sttInitialized) {
      _setStatus(_ConnState.error, 'Speech সেবা চালু হয়নি');
      _showAlert(
        'এই ফোনে বাংলা Speech Recognition চালু হয়নি। Google app আপডেট আছে কিনা দেখুন, অথবা নিচের বক্সে বাংলা লিখে অনুবাদ করুন।',
      );
      return;
    }

    setState(() {
      _isRunning = true;
      _lastFinalStt = '';
      _bnText = '';
      _enText = '';
    });
    _setStatus(_ConnState.live, 'শুনছি — ${_activePair.source.speakPromptBn}');
    await _listenOnce();
  }

  Future<void> _listenOnce() async {
    if (!_isRunning || _sttBusy || _waitingForTtsToResume) return;
    _sttBusy = true;
    final activePair = _activePair;
    try {
      await _stt.listen(
        listenOptions: SpeechListenOptions(
          localeId: activePair.sttLocale(_settings.dialect),
          partialResults: true,
          cancelOnError: false,
          listenMode: ListenMode.dictation,
        ),
        onSoundLevelChange: (level) {
          if (!mounted) return;
          final normalized = ((level + 2) / 12).clamp(0.0, 1.0);
          if (normalized > _micLevel) {
            setState(() => _micLevel = normalized);
          }
        },
        onResult: (result) {
          final words = result.recognizedWords.trim();
          if (words.isEmpty) return;
          if (mounted) setState(() => _bnText = words);
          if (result.finalResult && words != _lastFinalStt) {
            _lastFinalStt = words;
            if (_settings.conversationMode) {
              _waitingForTtsToResume = true;
              _sttRestartTimer?.cancel();
              _stt.stop().catchError((_) {});
            }
            _translateAndSpeak(words, overridePair: activePair);
          }
        },
      );
    } catch (_) {}
    _sttBusy = false;
  }

  void _scheduleSttRestart() {
    _sttRestartTimer?.cancel();
    if (!_isRunning || _waitingForTtsToResume) return;
    _sttRestartTimer = Timer(const Duration(milliseconds: 350), () {
      if (_isRunning && !_waitingForTtsToResume) _listenOnce();
    });
  }

  Future<void> _translateAndSpeak(String input, {LanguagePair? overridePair}) async {
    final cleaned = input.trim();
    if (cleaned.isEmpty) return;
    final useFlash = _settings.mode == InterpreterMode.flash &&
        TranslatorService.sanitizeKey(_settings.apiKey).isNotEmpty;

    final pair = overridePair ?? _activePair;
    try {
      final result = useFlash
          ? await _translator.translateWithGemini(
              text: cleaned,
              apiKey: _settings.apiKey,
              model: _settings.flashModel,
              pair: pair,
            )
          : await _translator.translateFree(
              cleaned,
              pair: pair,
            );

      if (!mounted) return;
      setState(() {
        _bnText = cleaned;
        _enText = result.text;
      });
      _addHistory(
        cleaned,
        result.text,
        useFlash ? 'Flash' : 'Free',
        pair.source.shortChip,
        pair.target.shortChip,
      );
      if (!_settings.muted) {
        await _tts.setLanguage(pair.target.ttsLocale);
        await _tts.setVolume(_settings.volume);
        await _tts.setSpeechRate(_settings.speechRate);
        if (_settings.conversationMode && _isRunning) {
          _setStatus(_ConnState.live, 'বলছি — ${pair.target.bengaliLabel}');
        }
        await _tts.stop();
        await _tts.speak(result.text);
      } else if (_settings.conversationMode && _isRunning && _waitingForTtsToResume) {
        _onTtsFinishedForConversation();
      }
    } catch (e) {
      _waitingForTtsToResume = false;
      _showAlert(
        e.toString().replaceFirst('Exception: ', ''),
        offerFree: useFlash,
      );
    }
  }

  Future<void> _translateManual() async {
    final text = _manualCtrl.text.trim();
    if (text.isEmpty || _translatingManual) return;
    FocusScope.of(context).unfocus();
    setState(() => _translatingManual = true);
    _manualCtrl.clear();
    await _translateAndSpeak(text);
    if (mounted) setState(() => _translatingManual = false);
  }

  void _addHistory(
    String sourceText,
    String translatedText,
    String modeLabel,
    String sourceCode,
    String targetCode,
  ) {
    if (!mounted) return;
    setState(() {
      _history.insert(
        0,
        TranslationEntry(
          timestamp: DateTime.now(),
          sourceText: sourceText,
          translatedText: translatedText,
          modeLabel: modeLabel,
          sourceCode: sourceCode,
          targetCode: targetCode,
        ),
      );
    });
  }

  Future<void> _stopAll({bool keepErrorStatus = false}) async {
    _sttRestartTimer?.cancel();
    _nextTurnTimer?.cancel();
    _waitingForTtsToResume = false;
    _wsReady = false;

    if (_turnBn.trim().isNotEmpty || _turnEn.trim().isNotEmpty) {
      _flushLiveTurn();
    }

    await _audio.stopCapture();
    await _audio.stopPlayback();

    final sub = _wsSub;
    _wsSub = null;
    await sub?.cancel();

    final ws = _ws;
    _ws = null;
    try {
      await ws?.close(1000);
    } catch (_) {}

    try {
      if (_stt.isListening) await _stt.stop();
    } catch (_) {}

    if (mounted) {
      setState(() {
        _isRunning = false;
        _isStarting = false;
        _speaking = false;
        _micLevel = 0;
        if (!keepErrorStatus) {
          _connState = _ConnState.idle;
          _statusText = 'প্রস্তুত';
        }
      });
    }
  }

  Future<void> _openSettings() async {
    final updated = await showModalBottomSheet<AppSettings>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SettingsSheet(
        initial: _settings,
        translator: _translator,
      ),
    );
    if (updated == null) return;
    final prevDir = _settings.direction;
    await updated.save();
    await _configureTts(updated);
    await _audio.setVolume(updated.muted ? 0.0 : updated.volume);
    if (!mounted) return;
    setState(() {
      _settings = updated;
      if (prevDir != updated.direction) {
        _bnText = '';
        _enText = '';
        _turnBn = '';
        _turnEn = '';
        _lastFinalStt = '';
      }
      _alertMessage = null;
    });
    if (prevDir != updated.direction) {
      unawaited(_checkTtsLanguageAvailability(updated.direction.target));
    }
    _toast('সেটিংস সেভ হয়েছে');
  }

  Future<void> _toggleMute() async {
    final next = _settings.copyWith(muted: !_settings.muted);
    setState(() => _settings = next);
    await next.save();
    await _tts.setVolume(next.muted ? 0.0 : next.volume);
    await _audio.setVolume(next.muted ? 0.0 : next.volume);
    if (next.muted) {
      await _tts.stop();
      await _audio.clearPlayback();
    }
    _toast(next.muted ? 'ভয়েস মিউট করা হয়েছে' : 'ভয়েস চালু করা হয়েছে');
  }

  Future<void> _copyText(String text, String label) async {
    await Clipboard.setData(ClipboardData(text: text));
    _toast('$label কপি করা হয়েছে');
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final needsKey = _settings.mode != InterpreterMode.free &&
        TranslatorService.sanitizeKey(_settings.apiKey).isEmpty;

    final activePair = _activePair;
    final srcLang = activePair.source;
    final dstLang = activePair.target;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildLanguageStrip(),
            _buildModeStrip(),
            _buildConversationBar(),
            if (needsKey) _buildKeyBanner(),
            if (_alertMessage != null) _buildAlertBanner(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                children: [
                  _buildTextPanel(
                    chip: srcLang.shortChip,
                    chipColor: _accentForLanguage(srcLang),
                    title: '${srcLang.nativeName} (আপনার কথা)',
                    text: _bnText,
                    placeholder: srcLang.sourcePlaceholder,
                    isRtl: srcLang.isRtl,
                    trailing: _isRunning
                        ? _buildMiniTag('শুনছি...')
                        : null,
                  ),
                  const SizedBox(height: 10),
                  _buildTextPanel(
                    chip: dstLang.shortChip,
                    chipColor: _accentForLanguage(dstLang),
                    title: '${dstLang.nativeName} (${dstLang.bengaliLabel})',
                    text: _enText,
                    placeholder: dstLang.targetPlaceholder,
                    isRtl: dstLang.isRtl,
                    trailing: _speaking
                        ? _buildMiniTag('বলছি...', color: _accentForLanguage(dstLang))
                        : (_enText.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.volume_up_rounded, size: 18),
                                tooltip: 'আবার শুনুন',
                                visualDensity: VisualDensity.compact,
                                onPressed: () async {
                                  if (_enText.trim().isEmpty) return;
                                  await _tts.setLanguage(dstLang.ttsLocale);
                                  await _tts.setVolume(_settings.volume);
                                  await _tts.setSpeechRate(_settings.speechRate);
                                  await _tts.stop();
                                  await _tts.speak(_enText);
                                },
                              )
                            : null),
                  ),
                  const SizedBox(height: 10),
                  _buildManualInput(),
                  const SizedBox(height: 14),
                  _buildHistorySection(),
                ],
              ),
            ),
            _buildBottomDock(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final badgeColor = switch (_connState) {
      _ConnState.live => const Color(0xFF10B981),
      _ConnState.connecting => const Color(0xFFF59E0B),
      _ConnState.error => const Color(0xFFEF4444),
      _ConnState.idle => const Color(0xFF94A3B8),
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 6),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF6366F1), Color(0xFF10B981)],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.mic_rounded, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _settings.conversationMode
                      ? '${_settings.direction.source.bengaliLabel} ↔ ${_settings.direction.target.bengaliLabel}'
                      : _settings.direction.bengaliLabel,
                  style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700),
                ),
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: badgeColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        _statusText,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11.5, color: badgeColor),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _openSettings,
            icon: const Icon(Icons.settings_rounded),
            tooltip: 'সেটিংস',
          ),
        ],
      ),
    );
  }

  Color _accentForLanguage(AppLanguage lang) {
    switch (lang) {
      case AppLanguage.bengali:
        return const Color(0xFF10B981);
      case AppLanguage.english:
        return const Color(0xFF6366F1);
      case AppLanguage.australianEnglish:
        return const Color(0xFF38BDF8);
      case AppLanguage.german:
        return const Color(0xFFF59E0B);
      case AppLanguage.french:
        return const Color(0xFF60A5FA);
      case AppLanguage.arabic:
        return const Color(0xFF22C55E);
      case AppLanguage.urdu:
        return const Color(0xFF34D399);
      case AppLanguage.malay:
        return const Color(0xFFE879F9);
      case AppLanguage.thai:
        return const Color(0xFFFB7185);
      case AppLanguage.chinese:
        return const Color(0xFFEF4444);
      case AppLanguage.hindi:
        return const Color(0xFFF97316);
    }
  }

  Color _accentForDirection(TranslationDirection d) {
    switch (d) {
      case TranslationDirection.bnToEn:
        return const Color(0xFF10B981);
      case TranslationDirection.bnToEnAu:
        return const Color(0xFF38BDF8);
      case TranslationDirection.bnToDe:
        return const Color(0xFFEC4899);
      case TranslationDirection.bnToFr:
        return const Color(0xFF60A5FA);
      case TranslationDirection.bnToAr:
        return const Color(0xFF22C55E);
      case TranslationDirection.bnToMs:
        return const Color(0xFFE879F9);
      case TranslationDirection.bnToTh:
        return const Color(0xFFFB7185);
      case TranslationDirection.bnToZh:
        return const Color(0xFFEF4444);
      case TranslationDirection.arToBn:
        return const Color(0xFF84CC16);
      case TranslationDirection.urToBn:
        return const Color(0xFF34D399);
      case TranslationDirection.msToBn:
        return const Color(0xFFC084FC);
      case TranslationDirection.thToBn:
        return const Color(0xFFF43F5E);
      case TranslationDirection.hiToBn:
        return const Color(0xFFF97316);
      case TranslationDirection.enToBn:
        return const Color(0xFF14B8A6);
      case TranslationDirection.enToDe:
        return const Color(0xFF6366F1);
      case TranslationDirection.enToFr:
        return const Color(0xFF818CF8);
      case TranslationDirection.frToEn:
        return const Color(0xFFA78BFA);
      case TranslationDirection.deToBn:
        return const Color(0xFF06B6D4);
      case TranslationDirection.deToEn:
        return const Color(0xFFF59E0B);
    }
  }

  String _toBengaliDigits(int value) {
    const digits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
    return value
        .toString()
        .split('')
        .map((c) {
          final i = int.tryParse(c);
          return i != null ? digits[i] : c;
        })
        .join();
  }

  Future<void> _openLanguagePicker() async {
    final chosen = await showModalBottomSheet<TranslationDirection>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheetCtx).size.height * 0.72,
          ),
          decoration: const BoxDecoration(
            color: Color(0xFF11182E),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.translate_rounded, color: Color(0xFF10B981), size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'অনুবাদের ভাষা বাছাই করুন (${_toBengaliDigits(TranslationDirection.values.length)}টি)',
                      style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Navigator.of(sheetCtx).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: TranslationDirection.values.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, idx) {
                    final d = TranslationDirection.values[idx];
                    final active = _settings.direction == d;
                    final accent = _accentForDirection(d);
                    return InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => Navigator.of(sheetCtx).pop(d),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: active ? accent.withAlpha(50) : const Color(0xFF16203D),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: active ? accent : Colors.white10,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: accent.withAlpha(45),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: accent.withAlpha(140)),
                              ),
                              child: Text(
                                d.shortLabel,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: accent,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                d.bengaliLabel,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (active)
                              Icon(Icons.check_circle_rounded, color: accent, size: 20),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
    if (chosen != null) {
      await _switchDirection(chosen);
    }
  }

  Widget _buildLanguageStrip() {
    final activeDir = _settings.direction;
    final activeAccent = _accentForDirection(activeDir);

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 2, 14, 4),
      child: Column(
        children: [
          InkWell(
            onTap: _openLanguagePicker,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: activeAccent.withAlpha(40),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: activeAccent.withAlpha(180)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: activeAccent.withAlpha(55),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      activeDir.shortLabel,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: activeAccent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      activeDir.bengaliLabel,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    'সব ${_toBengaliDigits(TranslationDirection.values.length)}টি',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: activeAccent,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(Icons.keyboard_arrow_down_rounded, color: activeAccent, size: 20),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: TranslationDirection.values.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (_, idx) {
                final d = TranslationDirection.values[idx];
                final active = activeDir == d;
                final accent = _accentForDirection(d);
                return InkWell(
                  onTap: () => _switchDirection(d),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: active ? accent.withAlpha(55) : const Color(0xFF11182E),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: active ? accent : Colors.white12,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          d.bengaliLabel,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: active ? Colors.white : Colors.white70,
                          ),
                        ),
                        Text(
                          d.shortLabel,
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            color: active ? accent : Colors.white38,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeStrip() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
      child: Row(
        children: InterpreterMode.values.map((m) {
          final active = _settings.mode == m;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: InkWell(
                onTap: () => _switchMode(m),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                  decoration: BoxDecoration(
                    color: active
                        ? const Color(0xFF6366F1).withAlpha(65)
                        : const Color(0xFF141C34),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: active ? const Color(0xFF6366F1) : Colors.white10,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        m.label,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: active ? Colors.white : Colors.white70,
                        ),
                      ),
                      Text(
                        m.subtitle,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          color: active ? Colors.white70 : Colors.white38,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildConversationBar() {
    final active = _settings.conversationMode;
    final pair = _settings.direction.pair;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 2, 14, 4),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: _toggleConversationMode,
              borderRadius: BorderRadius.circular(11),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                decoration: BoxDecoration(
                  color: active
                      ? const Color(0xFF10B981).withAlpha(45)
                      : const Color(0xFF121A30),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: active ? const Color(0xFF10B981) : Colors.white12,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.swap_horiz_rounded,
                      size: 18,
                      color: active ? const Color(0xFF10B981) : Colors.white54,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        active
                            ? 'দ্বিমুখী আলাপ চালু (${pair.source.shortChip} ↔ ${pair.target.shortChip})'
                            : 'দ্বিমুখী আলাপ (দুজন পালা করে বলুন)',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: active ? Colors.white : Colors.white70,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: active
                            ? const Color(0xFF10B981).withAlpha(65)
                            : Colors.white10,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        active ? 'ON' : 'OFF',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: active ? const Color(0xFFA7F3D0) : Colors.white54,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (active) ...[
            const SizedBox(width: 6),
            InkWell(
              onTap: _toggleAutoAlternate,
              borderRadius: BorderRadius.circular(11),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                decoration: BoxDecoration(
                  color: _settings.autoAlternate
                      ? const Color(0xFF6366F1).withAlpha(55)
                      : const Color(0xFF121A30),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: _settings.autoAlternate
                        ? const Color(0xFF6366F1)
                        : Colors.white12,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.autorenew_rounded,
                      size: 14,
                      color: _settings.autoAlternate
                          ? const Color(0xFFA5B4FC)
                          : Colors.white54,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Auto',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _settings.autoAlternate ? Colors.white : Colors.white54,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildKeyBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 6, 14, 2),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF312E81).withAlpha(110),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF6366F1).withAlpha(130)),
      ),
      child: Row(
        children: [
          const Icon(Icons.key_rounded, size: 18, color: Color(0xFFA5B4FC)),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'এই মোডে Gemini API Key লাগবে',
              style: TextStyle(fontSize: 12.5),
            ),
          ),
          TextButton(
            onPressed: _openSettings,
            child: const Text('Key দিন'),
          ),
          TextButton(
            onPressed: () => _switchMode(InterpreterMode.free),
            child: const Text('Free মোড'),
          ),
        ],
      ),
    );
  }

  Widget _buildAlertBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 6, 14, 2),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF7F1D1D).withAlpha(130),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFEF4444).withAlpha(170)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _alertMessage!,
              style: const TextStyle(fontSize: 12),
            ),
          ),
          if (_showSwitchToFree)
            TextButton(
              onPressed: () => _switchMode(InterpreterMode.free),
              child: const Text('Free'),
            ),
          IconButton(
            icon: const Icon(Icons.close, size: 16),
            visualDensity: VisualDensity.compact,
            onPressed: _clearAlert,
          ),
        ],
      ),
    );
  }

  Widget _buildTextPanel({
    required String chip,
    required Color chipColor,
    required String title,
    required String text,
    required String placeholder,
    bool isRtl = false,
    Widget? trailing,
  }) {
    final isEmpty = text.trim().isEmpty;
    return Container(
      constraints: const BoxConstraints(minHeight: 125),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF131B33),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: chipColor.withAlpha(45),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: chipColor.withAlpha(140)),
                ),
                child: Text(
                  chip,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: chipColor,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
              ?trailing,
              if (!isEmpty)
                IconButton(
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  tooltip: 'কপি করুন',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _copyText(text, chip),
                ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: SelectableText(
              isEmpty ? placeholder : text,
              textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
              textAlign: isRtl ? TextAlign.right : TextAlign.left,
              style: TextStyle(
                fontSize: 17.5,
                height: 1.45,
                color: isEmpty ? Colors.white38 : Colors.white,
                fontWeight: isEmpty ? FontWeight.w400 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniTag(String text, {Color color = const Color(0xFF10B981)}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withAlpha(45),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 10.5, color: color, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _buildManualInput() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _manualCtrl,
            textDirection: _activePair.source.isRtl
                ? TextDirection.rtl
                : TextDirection.ltr,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => _translateManual(),
            decoration: InputDecoration(
              hintText: _activePair.source.manualInputHint,
              hintStyle: const TextStyle(fontSize: 13, color: Colors.white38),
              filled: true,
              fillColor: const Color(0xFF131B33),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Colors.white12),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Colors.white12),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        FilledButton(
          onPressed: _translatingManual ? null : _translateManual,
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF6366F1),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: _translatingManual
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Icon(Icons.send_rounded, size: 18),
        ),
      ],
    );
  }

  Widget _buildHistorySection() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF10172B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'কথোপকথনের লগ (${_history.length})',
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              if (_history.isNotEmpty) ...[
                TextButton(
                  onPressed: () {
                    final all = _history
                        .map((e) =>
                            '[${e.formattedTime}] ${e.sourceCode}: ${e.sourceText}\n${e.targetCode}: ${e.translatedText}')
                        .join('\n\n');
                    _copyText(all, 'সব লগ');
                  },
                  child: const Text('কপি', style: TextStyle(fontSize: 12)),
                ),
                TextButton(
                  onPressed: () => setState(() => _history.clear()),
                  child: const Text(
                    'মুছুন',
                    style: TextStyle(fontSize: 12, color: Color(0xFFF87171)),
                  ),
                ),
              ],
            ],
          ),
          if (_history.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Center(
                child: Text(
                  'এখনও কোনো অনুবাদ রেকর্ড হয়নি।',
                  style: TextStyle(fontSize: 12.5, color: Colors.white38),
                ),
              ),
            )
          else
            ..._history.take(30).map(
                  (e) => Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF16203D),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              '${e.formattedTime} • ${e.modeLabel} • ${e.pairLabel}',
                              style: const TextStyle(fontSize: 10.5, color: Colors.white54),
                            ),
                            const Spacer(),
                            InkWell(
                              onTap: () => _copyText(e.translatedText, e.targetCode),
                              child: const Icon(Icons.copy_rounded, size: 14, color: Colors.white54),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          e.sourceText,
                          textDirection:
                              (e.sourceCode == 'AR' || e.sourceCode == 'UR')
                                  ? TextDirection.rtl
                                  : TextDirection.ltr,
                          style: const TextStyle(fontSize: 13.5),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          e.translatedText,
                          textDirection:
                              (e.targetCode == 'AR' || e.targetCode == 'UR')
                                  ? TextDirection.rtl
                                  : TextDirection.ltr,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: Color(0xFFA5B4FC),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  Widget _buildBottomDock() {
    if (_settings.conversationMode) {
      return _buildConversationDock();
    }
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: const BoxDecoration(
        color: Color(0xFF0E1528),
        border: Border(top: BorderSide(color: Colors.white10)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              _buildLevelBars(),
              const Spacer(),
              GestureDetector(
                onTap: _isStarting ? null : _toggleRun,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _isRunning
                          ? [const Color(0xFFEF4444), const Color(0xFFDC2626)]
                          : [const Color(0xFF6366F1), const Color(0xFF4F46E5)],
                    ),
                    borderRadius: BorderRadius.circular(99),
                    boxShadow: [
                      BoxShadow(
                        color: (_isRunning
                                ? const Color(0xFFEF4444)
                                : const Color(0xFF6366F1))
                            .withAlpha(110),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_isStarting)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      else
                        Icon(
                          _isRunning ? Icons.stop_rounded : Icons.mic_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      const SizedBox(width: 8),
                      Text(
                        _isStarting
                            ? 'চালু হচ্ছে...'
                            : (_isRunning ? 'বন্ধ করুন' : 'শুরু করুন'),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              IconButton.filledTonal(
                onPressed: _toggleMute,
                style: IconButton.styleFrom(
                  backgroundColor: _settings.muted
                      ? const Color(0xFF7F1D1D)
                      : const Color(0xFF1E293B),
                ),
                icon: Icon(
                  _settings.muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                  color: Colors.white,
                ),
                tooltip: _settings.muted ? 'ভয়েস চালু' : 'ভয়েস মিউট',
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Developed By Mamun Golder',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.4,
              color: Colors.white54,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConversationDock() {
    final pairA = _settings.direction.pair;
    final pairB = pairA.reversed;
    final aListening = _isRunning && !_secondSpeakerTurn;
    final bListening = _isRunning && _secondSpeakerTurn;
    final accentA = _accentForLanguage(pairA.source);
    final accentB = _accentForLanguage(pairB.source);

    Widget buildSpeakerBtn({
      required LanguagePair pair,
      required bool listening,
      required Color accent,
      required VoidCallback onTap,
    }) {
      return Expanded(
        child: GestureDetector(
          onTap: _isStarting ? null : onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: listening
                    ? [const Color(0xFFEF4444), const Color(0xFFDC2626)]
                    : [accent.withAlpha(220), accent.withAlpha(170)],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                if (listening)
                  BoxShadow(
                    color: const Color(0xFFEF4444).withAlpha(110),
                    blurRadius: 14,
                    offset: const Offset(0, 3),
                  ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      listening ? Icons.stop_rounded : Icons.mic_rounded,
                      color: Colors.white,
                      size: 19,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        pair.source.bengaliLabel,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 1),
                Text(
                  listening ? 'শুনছি... (বন্ধ করুন)' : pair.shortLabel,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: const BoxDecoration(
        color: Color(0xFF0E1528),
        border: Border(top: BorderSide(color: Colors.white10)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              buildSpeakerBtn(
                pair: pairA,
                listening: aListening,
                accent: accentA,
                onTap: () => _startSpeakerTurn(false),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                onPressed: _toggleMute,
                style: IconButton.styleFrom(
                  backgroundColor: _settings.muted
                      ? const Color(0xFF7F1D1D)
                      : const Color(0xFF1E293B),
                ),
                icon: Icon(
                  _settings.muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                  color: Colors.white,
                  size: 20,
                ),
                tooltip: _settings.muted ? 'ভয়েস চালু' : 'ভয়েস মিউট',
              ),
              const SizedBox(width: 8),
              buildSpeakerBtn(
                pair: pairB,
                listening: bListening,
                accent: accentB,
                onTap: () => _startSpeakerTurn(true),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Developed By Mamun Golder',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.4,
              color: Colors.white54,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLevelBars() {
    const weights = [0.45, 0.75, 1.0, 0.7, 0.4];
    return SizedBox(
      width: 44,
      height: 28,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: weights.map((w) {
          final h = _isRunning ? (5 + 22 * _micLevel * w).clamp(5.0, 27.0) : 5.0;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 90),
            width: 5,
            height: h,
            decoration: BoxDecoration(
              color: _isRunning ? const Color(0xFF10B981) : Colors.white24,
              borderRadius: BorderRadius.circular(99),
            ),
          );
        }).toList(),
      ),
    );
  }
}
