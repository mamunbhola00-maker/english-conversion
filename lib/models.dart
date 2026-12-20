import 'package:shared_preferences/shared_preferences.dart';

enum InterpreterMode { live, flash, free }

extension InterpreterModeX on InterpreterMode {
  String get id => name;

  String get label {
    switch (this) {
      case InterpreterMode.live:
        return 'Live';
      case InterpreterMode.flash:
        return 'Flash';
      case InterpreterMode.free:
        return 'Free';
    }
  }

  String get subtitle {
    switch (this) {
      case InterpreterMode.live:
        return 'ভয়েস-টু-ভয়েস';
      case InterpreterMode.flash:
        return 'Gemini + TTS';
      case InterpreterMode.free:
        return 'Key ছাড়াই';
    }
  }

  static InterpreterMode fromId(String? value) {
    switch (value) {
      case 'live':
        return InterpreterMode.live;
      case 'flash':
        return InterpreterMode.flash;
      default:
        return InterpreterMode.free;
    }
  }
}

class AppSettings {
  static const _kApiKey = 'api_key';
  static const _kMode = 'mode';
  static const _kLiveModel = 'live_model';
  static const _kFlashModel = 'flash_model';
  static const _kVoiceName = 'voice_name';
  static const _kDialect = 'dialect';
  static const _kVolume = 'volume';
  static const _kSpeechRate = 'speech_rate';
  static const _kMuted = 'muted';
  static const _kEchoTarget = 'echo_target';

  static const defaultLiveModel = 'gemini-4-live-translate';
  static const defaultFlashModel = 'gemini-3.8-flash';

  final String apiKey;
  final InterpreterMode mode;
  final String liveModel;
  final String flashModel;
  final String voiceName;
  final String dialect;
  final double volume;
  final double speechRate;
  final bool muted;
  final bool echoTargetLanguage;

  const AppSettings({
    this.apiKey = '',
    this.mode = InterpreterMode.free,
    this.liveModel = defaultLiveModel,
    this.flashModel = defaultFlashModel,
    this.voiceName = '',
    this.dialect = 'bn_BD',
    this.volume = 1.0,
    this.speechRate = 0.5,
    this.muted = false,
    this.echoTargetLanguage = false,
  });

  AppSettings copyWith({
    String? apiKey,
    InterpreterMode? mode,
    String? liveModel,
    String? flashModel,
    String? voiceName,
    String? dialect,
    double? volume,
    double? speechRate,
    bool? muted,
    bool? echoTargetLanguage,
  }) {
    return AppSettings(
      apiKey: apiKey ?? this.apiKey,
      mode: mode ?? this.mode,
      liveModel: liveModel ?? this.liveModel,
      flashModel: flashModel ?? this.flashModel,
      voiceName: voiceName ?? this.voiceName,
      dialect: dialect ?? this.dialect,
      volume: volume ?? this.volume,
      speechRate: speechRate ?? this.speechRate,
      muted: muted ?? this.muted,
      echoTargetLanguage: echoTargetLanguage ?? this.echoTargetLanguage,
    );
  }

  static Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final key = (prefs.getString(_kApiKey) ?? '').trim();
    final savedMode = prefs.getString(_kMode);
    final mode = savedMode != null
        ? InterpreterModeX.fromId(savedMode)
        : (key.isNotEmpty ? InterpreterMode.live : InterpreterMode.free);
    final savedLiveModel = (prefs.getString(_kLiveModel) ?? '').trim();
    final savedFlashModel = (prefs.getString(_kFlashModel) ?? '').trim();
    return AppSettings(
      apiKey: key,
      mode: mode,
      liveModel: savedLiveModel.isEmpty ? defaultLiveModel : savedLiveModel,
      flashModel: savedFlashModel.isEmpty ? defaultFlashModel : savedFlashModel,
      voiceName: prefs.getString(_kVoiceName) ?? '',
      dialect: prefs.getString(_kDialect) ?? 'bn_BD',
      volume: (prefs.getDouble(_kVolume) ?? 1.0).clamp(0.0, 1.0),
      speechRate: (prefs.getDouble(_kSpeechRate) ?? 0.5).clamp(0.25, 0.9),
      muted: prefs.getBool(_kMuted) ?? false,
      echoTargetLanguage: prefs.getBool(_kEchoTarget) ?? false,
    );
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kApiKey, apiKey.trim());
    await prefs.setString(_kMode, mode.id);
    await prefs.setString(_kLiveModel, liveModel.trim());
    await prefs.setString(_kFlashModel, flashModel.trim());
    await prefs.setString(_kVoiceName, voiceName);
    await prefs.setString(_kDialect, dialect);
    await prefs.setDouble(_kVolume, volume);
    await prefs.setDouble(_kSpeechRate, speechRate);
    await prefs.setBool(_kMuted, muted);
    await prefs.setBool(_kEchoTarget, echoTargetLanguage);
  }
}

class TranslationEntry {
  final DateTime timestamp;
  final String bnText;
  final String enText;
  final String modeLabel;

  const TranslationEntry({
    required this.timestamp,
    required this.bnText,
    required this.enText,
    required this.modeLabel,
  });

  String get formattedTime {
    final h = timestamp.hour.toString().padLeft(2, '0');
    final m = timestamp.minute.toString().padLeft(2, '0');
    final s = timestamp.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }
}

class KeyTestResult {
  final bool ok;
  final String message;
  final bool liveAvailable;
  final bool flashAvailable;

  const KeyTestResult({
    required this.ok,
    required this.message,
    this.liveAvailable = false,
    this.flashAvailable = false,
  });
}
