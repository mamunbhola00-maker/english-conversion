import 'package:shared_preferences/shared_preferences.dart';

enum AppLanguage {
  bengali,
  english,
  australianEnglish,
  german,
  french,
  arabic,
  urdu,
  malay,
  thai,
  chinese,
  hindi,
}

extension AppLanguageX on AppLanguage {
  String get code {
    switch (this) {
      case AppLanguage.bengali:
        return 'bn';
      case AppLanguage.english:
      case AppLanguage.australianEnglish:
        return 'en';
      case AppLanguage.german:
        return 'de';
      case AppLanguage.french:
        return 'fr';
      case AppLanguage.arabic:
        return 'ar';
      case AppLanguage.urdu:
        return 'ur';
      case AppLanguage.malay:
        return 'ms';
      case AppLanguage.thai:
        return 'th';
      case AppLanguage.chinese:
        return 'zh';
      case AppLanguage.hindi:
        return 'hi';
    }
  }

  /// Language code for Google Translate free endpoint & MyMemory API.
  String get translateApiCode {
    switch (this) {
      case AppLanguage.chinese:
        return 'zh-CN';
      default:
        return code;
    }
  }

  String get shortChip {
    switch (this) {
      case AppLanguage.australianEnglish:
        return 'EN-AU';
      default:
        return code.toUpperCase();
    }
  }

  bool get isRtl => this == AppLanguage.arabic || this == AppLanguage.urdu;

  String get englishName {
    switch (this) {
      case AppLanguage.bengali:
        return 'Bengali';
      case AppLanguage.english:
        return 'English';
      case AppLanguage.australianEnglish:
        return 'Australian English';
      case AppLanguage.german:
        return 'German';
      case AppLanguage.french:
        return 'French';
      case AppLanguage.arabic:
        return 'Arabic';
      case AppLanguage.urdu:
        return 'Urdu';
      case AppLanguage.malay:
        return 'Malay';
      case AppLanguage.thai:
        return 'Thai';
      case AppLanguage.chinese:
        return 'Mandarin Chinese';
      case AppLanguage.hindi:
        return 'Hindi';
    }
  }

  String get nativeName {
    switch (this) {
      case AppLanguage.bengali:
        return 'বাংলা';
      case AppLanguage.english:
        return 'English';
      case AppLanguage.australianEnglish:
        return 'English (AU)';
      case AppLanguage.german:
        return 'Deutsch';
      case AppLanguage.french:
        return 'Français';
      case AppLanguage.arabic:
        return 'العربية';
      case AppLanguage.urdu:
        return 'اردو';
      case AppLanguage.malay:
        return 'Bahasa Melayu';
      case AppLanguage.thai:
        return 'ไทย';
      case AppLanguage.chinese:
        return '中文';
      case AppLanguage.hindi:
        return 'हिन्दी';
    }
  }

  String get bengaliLabel {
    switch (this) {
      case AppLanguage.bengali:
        return 'বাংলা';
      case AppLanguage.english:
        return 'ইংরেজি';
      case AppLanguage.australianEnglish:
        return 'অস্ট্রেলিয়ান ইংরেজি';
      case AppLanguage.german:
        return 'জার্মান';
      case AppLanguage.french:
        return 'ফরাসি';
      case AppLanguage.arabic:
        return 'আরবি';
      case AppLanguage.urdu:
        return 'উর্দু (পাকিস্তান)';
      case AppLanguage.malay:
        return 'মালয় (মালয়েশিয়া)';
      case AppLanguage.thai:
        return 'থাই';
      case AppLanguage.chinese:
        return 'চাইনিজ';
      case AppLanguage.hindi:
        return 'হিন্দি';
    }
  }

  String get ttsLocale {
    switch (this) {
      case AppLanguage.bengali:
        return 'bn-BD';
      case AppLanguage.english:
        return 'en-US';
      case AppLanguage.australianEnglish:
        return 'en-AU';
      case AppLanguage.german:
        return 'de-DE';
      case AppLanguage.french:
        return 'fr-FR';
      case AppLanguage.arabic:
        return 'ar-SA';
      case AppLanguage.urdu:
        return 'ur-PK';
      case AppLanguage.malay:
        return 'ms-MY';
      case AppLanguage.thai:
        return 'th-TH';
      case AppLanguage.chinese:
        return 'zh-CN';
      case AppLanguage.hindi:
        return 'hi-IN';
    }
  }

  String get speakPromptBn {
    switch (this) {
      case AppLanguage.bengali:
        return 'বাংলায় বলুন';
      case AppLanguage.english:
        return 'ইংরেজিতে বলুন';
      case AppLanguage.australianEnglish:
        return 'অস্ট্রেলিয়ান ইংরেজিতে বলুন';
      case AppLanguage.german:
        return 'জার্মানে বলুন';
      case AppLanguage.french:
        return 'ফরাসিতে বলুন';
      case AppLanguage.arabic:
        return 'আরবিতে বলুন';
      case AppLanguage.urdu:
        return 'উর্দুতে বলুন';
      case AppLanguage.malay:
        return 'মালয় ভাষায় বলুন';
      case AppLanguage.thai:
        return 'থাই ভাষায় বলুন';
      case AppLanguage.chinese:
        return 'চাইনিজে বলুন';
      case AppLanguage.hindi:
        return 'হিন্দিতে বলুন';
    }
  }

  String get sourcePlaceholder {
    switch (this) {
      case AppLanguage.bengali:
        return 'নিচের মাইক্রোফোন বাটনে ট্যাপ করে বাংলায় কথা বলুন...';
      case AppLanguage.english:
      case AppLanguage.australianEnglish:
        return 'Tap the mic button below and speak in English...';
      case AppLanguage.german:
        return 'Tippen Sie unten auf das Mikrofon und sprechen Sie auf Deutsch...';
      case AppLanguage.french:
        return 'Appuyez sur le micro ci-dessous et parlez en français...';
      case AppLanguage.arabic:
        return 'اضغط على زر الميكروفون أدناه وتحدث باللغة العربية...';
      case AppLanguage.urdu:
        return 'نیچے مائیک بٹن پر ٹیپ کریں اور اردو میں بولیں...';
      case AppLanguage.malay:
        return 'Ketik butang mikrofon di bawah dan bercakap dalam Bahasa Melayu...';
      case AppLanguage.thai:
        return 'แตะปุ่มไมโครโฟนด้านล่างแล้วพูดภาษาไทย...';
      case AppLanguage.chinese:
        return '点击下方麦克风按钮并用中文说话...';
      case AppLanguage.hindi:
        return 'नीचे माइक बटन दबाएँ और हिंदी में बोलें...';
    }
  }

  String get targetPlaceholder {
    switch (this) {
      case AppLanguage.bengali:
        return 'আপনার বাংলা অনুবাদ এখানে দেখাবে এবং পড়ে শোনাবে...';
      case AppLanguage.english:
        return 'Your English translation will appear and speak here...';
      case AppLanguage.australianEnglish:
        return 'Your Australian English translation will appear and speak here...';
      case AppLanguage.german:
        return 'Ihre deutsche Übersetzung erscheint und wird hier gesprochen...';
      case AppLanguage.french:
        return 'Votre traduction française apparaîtra et sera lue ici...';
      case AppLanguage.arabic:
        return 'ستظهر الترجمة العربية هنا وسيتم نطقها تلقائياً...';
      case AppLanguage.urdu:
        return 'آپ کا اردو ترجمہ یہاں نظر آئے گا اور خود بخود سنایا جائے گا...';
      case AppLanguage.malay:
        return 'Terjemahan Bahasa Melayu anda akan dipaparkan dan disebut di sini...';
      case AppLanguage.thai:
        return 'คำแปลภาษาไทยของคุณจะแสดงและอ่านออกเสียงที่นี่...';
      case AppLanguage.chinese:
        return '您的中文翻译将在此显示并自动朗读...';
      case AppLanguage.hindi:
        return 'आपका हिंदी अनुवाद यहाँ दिखेगा और सुनाई देगा...';
    }
  }

  String get manualInputHint {
    switch (this) {
      case AppLanguage.bengali:
        return 'বাংলায় লিখেও অনুবাদ করতে পারেন...';
      case AppLanguage.english:
        return 'ইংরেজিতে লিখেও অনুবাদ করতে পারেন...';
      case AppLanguage.australianEnglish:
        return 'অস্ট্রেলিয়ান ইংরেজিতে লিখেও অনুবাদ করতে পারেন...';
      case AppLanguage.german:
        return 'জার্মানে লিখেও অনুবাদ করতে পারেন...';
      case AppLanguage.french:
        return 'ফরাসিতে লিখেও অনুবাদ করতে পারেন...';
      case AppLanguage.arabic:
        return 'আরবিতে লিখেও অনুবাদ করতে পারেন...';
      case AppLanguage.urdu:
        return 'উর্দুতে লিখেও অনুবাদ করতে পারেন...';
      case AppLanguage.malay:
        return 'মালয় ভাষায় লিখেও অনুবাদ করতে পারেন...';
      case AppLanguage.thai:
        return 'থাই ভাষায় লিখেও অনুবাদ করতে পারেন...';
      case AppLanguage.chinese:
        return 'চাইনিজে লিখেও অনুবাদ করতে পারেন...';
      case AppLanguage.hindi:
        return 'হিন্দিতে লিখেও অনুবাদ করতে পারেন...';
    }
  }
}

enum TranslationDirection {
  bnToEn,
  bnToEnAu,
  bnToDe,
  bnToFr,
  bnToAr,
  bnToMs,
  bnToTh,
  bnToZh,
  arToBn,
  urToBn,
  msToBn,
  thToBn,
  hiToBn,
  enToBn,
  enToDe,
  enToFr,
  frToEn,
  deToBn,
  deToEn,
}

extension TranslationDirectionX on TranslationDirection {
  String get id {
    switch (this) {
      case TranslationDirection.bnToEn:
        return 'bn_en';
      case TranslationDirection.bnToEnAu:
        return 'bn_en_au';
      case TranslationDirection.bnToDe:
        return 'bn_de';
      case TranslationDirection.bnToFr:
        return 'bn_fr';
      case TranslationDirection.bnToAr:
        return 'bn_ar';
      case TranslationDirection.bnToMs:
        return 'bn_ms';
      case TranslationDirection.bnToTh:
        return 'bn_th';
      case TranslationDirection.bnToZh:
        return 'bn_zh';
      case TranslationDirection.arToBn:
        return 'ar_bn';
      case TranslationDirection.urToBn:
        return 'ur_bn';
      case TranslationDirection.msToBn:
        return 'ms_bn';
      case TranslationDirection.thToBn:
        return 'th_bn';
      case TranslationDirection.hiToBn:
        return 'hi_bn';
      case TranslationDirection.enToBn:
        return 'en_bn';
      case TranslationDirection.enToDe:
        return 'en_de';
      case TranslationDirection.enToFr:
        return 'en_fr';
      case TranslationDirection.frToEn:
        return 'fr_en';
      case TranslationDirection.deToBn:
        return 'de_bn';
      case TranslationDirection.deToEn:
        return 'de_en';
    }
  }

  AppLanguage get source {
    switch (this) {
      case TranslationDirection.bnToEn:
      case TranslationDirection.bnToEnAu:
      case TranslationDirection.bnToDe:
      case TranslationDirection.bnToFr:
      case TranslationDirection.bnToAr:
      case TranslationDirection.bnToMs:
      case TranslationDirection.bnToTh:
      case TranslationDirection.bnToZh:
        return AppLanguage.bengali;
      case TranslationDirection.arToBn:
        return AppLanguage.arabic;
      case TranslationDirection.urToBn:
        return AppLanguage.urdu;
      case TranslationDirection.msToBn:
        return AppLanguage.malay;
      case TranslationDirection.thToBn:
        return AppLanguage.thai;
      case TranslationDirection.hiToBn:
        return AppLanguage.hindi;
      case TranslationDirection.enToBn:
      case TranslationDirection.enToDe:
      case TranslationDirection.enToFr:
        return AppLanguage.english;
      case TranslationDirection.frToEn:
        return AppLanguage.french;
      case TranslationDirection.deToEn:
      case TranslationDirection.deToBn:
        return AppLanguage.german;
    }
  }

  AppLanguage get target {
    switch (this) {
      case TranslationDirection.bnToEn:
      case TranslationDirection.frToEn:
      case TranslationDirection.deToEn:
        return AppLanguage.english;
      case TranslationDirection.bnToEnAu:
        return AppLanguage.australianEnglish;
      case TranslationDirection.bnToDe:
      case TranslationDirection.enToDe:
        return AppLanguage.german;
      case TranslationDirection.bnToFr:
      case TranslationDirection.enToFr:
        return AppLanguage.french;
      case TranslationDirection.bnToAr:
        return AppLanguage.arabic;
      case TranslationDirection.bnToMs:
        return AppLanguage.malay;
      case TranslationDirection.bnToTh:
        return AppLanguage.thai;
      case TranslationDirection.bnToZh:
        return AppLanguage.chinese;
      case TranslationDirection.arToBn:
      case TranslationDirection.urToBn:
      case TranslationDirection.msToBn:
      case TranslationDirection.thToBn:
      case TranslationDirection.hiToBn:
      case TranslationDirection.enToBn:
      case TranslationDirection.deToBn:
        return AppLanguage.bengali;
    }
  }

  String get shortLabel => '${source.shortChip} → ${target.shortChip}';

  String get bengaliLabel => '${source.bengaliLabel} → ${target.bengaliLabel}';

  String get myMemoryPair => pair.myMemoryPair;

  LanguagePair get pair => LanguagePair(source: source, target: target);

  String sttLocale(String bengaliDialect) => pair.sttLocale(bengaliDialect);

  static TranslationDirection fromId(String? value) {
    switch (value) {
      case 'bn_en_au':
        return TranslationDirection.bnToEnAu;
      case 'bn_de':
        return TranslationDirection.bnToDe;
      case 'bn_fr':
        return TranslationDirection.bnToFr;
      case 'bn_ar':
        return TranslationDirection.bnToAr;
      case 'bn_ms':
        return TranslationDirection.bnToMs;
      case 'bn_th':
        return TranslationDirection.bnToTh;
      case 'bn_zh':
        return TranslationDirection.bnToZh;
      case 'ar_bn':
        return TranslationDirection.arToBn;
      case 'ur_bn':
        return TranslationDirection.urToBn;
      case 'ms_bn':
        return TranslationDirection.msToBn;
      case 'th_bn':
        return TranslationDirection.thToBn;
      case 'hi_bn':
        return TranslationDirection.hiToBn;
      case 'en_bn':
        return TranslationDirection.enToBn;
      case 'en_de':
        return TranslationDirection.enToDe;
      case 'en_fr':
        return TranslationDirection.enToFr;
      case 'fr_en':
        return TranslationDirection.frToEn;
      case 'de_en':
        return TranslationDirection.deToEn;
      case 'de_bn':
        return TranslationDirection.deToBn;
      default:
        return TranslationDirection.bnToEn;
    }
  }
}

class LanguagePair {
  final AppLanguage source;
  final AppLanguage target;

  const LanguagePair({required this.source, required this.target});

  LanguagePair get reversed => LanguagePair(source: target, target: source);

  String get shortLabel => '${source.shortChip} → ${target.shortChip}';

  String get bengaliLabel => '${source.bengaliLabel} → ${target.bengaliLabel}';

  String get myMemoryPair => '${source.translateApiCode}|${target.translateApiCode}';

  String sttLocale(String bengaliDialect) {
    switch (source) {
      case AppLanguage.bengali:
        return bengaliDialect;
      case AppLanguage.english:
        return 'en_US';
      case AppLanguage.australianEnglish:
        return 'en_AU';
      case AppLanguage.german:
        return 'de_DE';
      case AppLanguage.french:
        return 'fr_FR';
      case AppLanguage.arabic:
        return 'ar_SA';
      case AppLanguage.urdu:
        return 'ur_PK';
      case AppLanguage.malay:
        return 'ms_MY';
      case AppLanguage.thai:
        return 'th_TH';
      case AppLanguage.chinese:
        return 'zh_CN';
      case AppLanguage.hindi:
        return 'hi_IN';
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
  static const _kConversationMode = 'conversation_mode';
  static const _kAutoAlternate = 'auto_alternate';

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
  final bool conversationMode;
  final bool autoAlternate;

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
    this.conversationMode = false,
    this.autoAlternate = true,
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
    bool? conversationMode,
    bool? autoAlternate,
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
      conversationMode: conversationMode ?? this.conversationMode,
      autoAlternate: autoAlternate ?? this.autoAlternate,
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
      conversationMode: prefs.getBool(_kConversationMode) ?? false,
      autoAlternate: prefs.getBool(_kAutoAlternate) ?? true,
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
    await prefs.setBool(_kConversationMode, conversationMode);
    await prefs.setBool(_kAutoAlternate, autoAlternate);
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
