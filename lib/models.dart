import 'package:shared_preferences/shared_preferences.dart';

enum AppLanguage { bengali, english, german, arabic }

extension AppLanguageX on AppLanguage {
  String get code {
    switch (this) {
      case AppLanguage.bengali:
        return 'bn';
      case AppLanguage.english:
        return 'en';
      case AppLanguage.german:
        return 'de';
      case AppLanguage.arabic:
        return 'ar';
    }
  }

  String get shortChip => code.toUpperCase();

  bool get isRtl => this == AppLanguage.arabic;

  String get englishName {
    switch (this) {
      case AppLanguage.bengali:
        return 'Bengali';
      case AppLanguage.english:
        return 'English';
      case AppLanguage.german:
        return 'German';
      case AppLanguage.arabic:
        return 'Arabic';
    }
  }

  String get nativeName {
    switch (this) {
      case AppLanguage.bengali:
        return 'বাংলা';
      case AppLanguage.english:
        return 'English';
      case AppLanguage.german:
        return 'Deutsch';
      case AppLanguage.arabic:
        return 'العربية';
    }
  }

  String get bengaliLabel {
    switch (this) {
      case AppLanguage.bengali:
        return 'বাংলা';
      case AppLanguage.english:
        return 'ইংরেজি';
      case AppLanguage.german:
        return 'জার্মান';
      case AppLanguage.arabic:
        return 'আরবি';
    }
  }

  String get ttsLocale {
    switch (this) {
      case AppLanguage.bengali:
        return 'bn-BD';
      case AppLanguage.english:
        return 'en-US';
      case AppLanguage.german:
        return 'de-DE';
      case AppLanguage.arabic:
        return 'ar-SA';
    }
  }

  String get speakPromptBn {
    switch (this) {
      case AppLanguage.bengali:
        return 'বাংলায় বলুন';
      case AppLanguage.english:
        return 'ইংরেজিতে বলুন';
      case AppLanguage.german:
        return 'জার্মানে বলুন';
      case AppLanguage.arabic:
        return 'আরবিতে বলুন';
    }
  }

  String get sourcePlaceholder {
    switch (this) {
      case AppLanguage.bengali:
        return 'নিচের মাইক্রোফোন বাটনে ট্যাপ করে বাংলায় কথা বলুন...';
      case AppLanguage.english:
        return 'Tap the mic button below and speak in English...';
      case AppLanguage.german:
        return 'Tippen Sie unten auf das Mikrofon und sprechen Sie auf Deutsch...';
      case AppLanguage.arabic:
        return 'اضغط على زر الميكروفون أدناه وتحدث باللغة العربية...';
    }
  }

  String get targetPlaceholder {
    switch (this) {
      case AppLanguage.bengali:
        return 'আপনার বাংলা অনুবাদ এখানে দেখাবে এবং পড়ে শোনাবে...';
      case AppLanguage.english:
        return 'Your English translation will appear and speak here...';
      case AppLanguage.german:
        return 'Ihre deutsche Übersetzung erscheint und wird hier gesprochen...';
      case AppLanguage.arabic:
        return 'ستظهر الترجمة العربية هنا وسيتم نطقها تلقائياً...';
    }
  }

  String get manualInputHint {
    switch (this) {
      case AppLanguage.bengali:
        return 'বাংলায় লিখেও অনুবাদ করতে পারেন...';
      case AppLanguage.english:
        return 'ইংরেজিতে লিখেও অনুবাদ করতে পারেন...';
      case AppLanguage.german:
        return 'জার্মানে লিখেও অনুবাদ করতে পারেন...';
      case AppLanguage.arabic:
        return 'আরবিতে লিখেও অনুবাদ করতে পারেন...';
    }
  }
}

enum TranslationDirection {
  bnToEn,
  bnToDe,
  bnToAr,
  arToBn,
  enToBn,
  enToDe,
  deToBn,
  deToEn,
}

extension TranslationDirectionX on TranslationDirection {
  String get id {
    switch (this) {
      case TranslationDirection.bnToEn:
        return 'bn_en';
      case TranslationDirection.bnToDe:
        return 'bn_de';
      case TranslationDirection.bnToAr:
        return 'bn_ar';
      case TranslationDirection.arToBn:
        return 'ar_bn';
      case TranslationDirection.enToBn:
        return 'en_bn';
      case TranslationDirection.enToDe:
        return 'en_de';
      case TranslationDirection.deToBn:
        return 'de_bn';
      case TranslationDirection.deToEn:
        return 'de_en';
    }
  }

  AppLanguage get source {
    switch (this) {
      case TranslationDirection.bnToEn:
      case TranslationDirection.bnToDe:
      case TranslationDirection.bnToAr:
        return AppLanguage.bengali;
      case TranslationDirection.arToBn:
        return AppLanguage.arabic;
      case TranslationDirection.enToBn:
      case TranslationDirection.enToDe:
        return AppLanguage.english;
      case TranslationDirection.deToEn:
      case TranslationDirection.deToBn:
        return AppLanguage.german;
    }
  }

  AppLanguage get target {
    switch (this) {
      case TranslationDirection.bnToEn:
      case TranslationDirection.deToEn:
        return AppLanguage.english;
      case TranslationDirection.bnToDe:
      case TranslationDirection.enToDe:
        return AppLanguage.german;
      case TranslationDirection.bnToAr:
        return AppLanguage.arabic;
      case TranslationDirection.arToBn:
      case TranslationDirection.enToBn:
      case TranslationDirection.deToBn:
        return AppLanguage.bengali;
    }
  }

  String get shortLabel => '${source.shortChip} → ${target.shortChip}';

  String get bengaliLabel => '${source.bengaliLabel} → ${target.bengaliLabel}';

  String get myMemoryPair => '${source.code}|${target.code}';

  String sttLocale(String bengaliDialect) {
    switch (source) {
      case AppLanguage.bengali:
        return bengaliDialect;
      case AppLanguage.english:
        return 'en_US';
      case AppLanguage.german:
        return 'de_DE';
      case AppLanguage.arabic:
        return 'ar_SA';
    }
  }

  static TranslationDirection fromId(String? value) {
    switch (value) {
      case 'bn_de':
        return TranslationDirection.bnToDe;
      case 'bn_ar':
        return TranslationDirection.bnToAr;
      case 'ar_bn':
        return TranslationDirection.arToBn;
      case 'en_bn':
        return TranslationDirection.enToBn;
      case 'en_de':
        return TranslationDirection.enToDe;
      case 'de_en':
        return TranslationDirection.deToEn;
      case 'de_bn':
        return TranslationDirection.deToBn;
      default:
        return TranslationDirection.bnToEn;
    }
  }
}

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
  static const _kDirection = 'translation_direction';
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
  final TranslationDirection direction;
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
    this.direction = TranslationDirection.bnToEn,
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
    TranslationDirection? direction,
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
      direction: direction ?? this.direction,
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
    final direction = TranslationDirectionX.fromId(prefs.getString(_kDirection));
    final savedLiveModel = (prefs.getString(_kLiveModel) ?? '').trim();
    final savedFlashModel = (prefs.getString(_kFlashModel) ?? '').trim();
    return AppSettings(
      apiKey: key,
      mode: mode,
      direction: direction,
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
    await prefs.setString(_kDirection, direction.id);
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
  final String sourceText;
  final String translatedText;
  final String modeLabel;
  final String sourceCode;
  final String targetCode;

  const TranslationEntry({
    required this.timestamp,
    required this.sourceText,
    required this.translatedText,
    required this.modeLabel,
    required this.sourceCode,
    required this.targetCode,
  });

  String get pairLabel => '$sourceCode → $targetCode';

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
