import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models.dart';

class TranslationResult {
  final String text;
  final String provider;

  const TranslationResult({required this.text, required this.provider});
}

class TranslatorService {
  static const String liveWsBase =
      'wss://generativelanguage.googleapis.com/ws/google.ai.generativelanguage.v1beta.GenerativeService.BidiGenerateContent';

  static String cleanModel(String model) {
    final trimmed = model.trim();
    if (trimmed.startsWith('models/')) {
      return trimmed.substring('models/'.length);
    }
    return trimmed;
  }

  static String sanitizeKey(String raw) {
    return raw.trim().replaceAll(RegExp(r'\s+'), '');
  }

  Future<TranslationResult> translateFree(
    String text, {
    TranslationDirection direction = TranslationDirection.bnToEn,
    LanguagePair? pair,
  }) async {
    final activePair = pair ?? direction.pair;
    final cleaned = text.trim();
    if (cleaned.isEmpty) {
      throw Exception('অনুবাদের জন্য কোনো টেক্সট পাওয়া যায়নি।');
    }

    // Primary: Google Translate free web endpoint
    try {
      final uri = Uri.https('translate.googleapis.com', '/translate_a/single', {
        'client': 'gtx',
        'sl': activePair.source.translateApiCode,
        'tl': activePair.target.translateApiCode,
        'dt': 't',
        'q': cleaned,
      });
      final resp = await http
          .get(uri, headers: {'User-Agent': 'Mozilla/5.0'})
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        if (data is List && data.isNotEmpty && data.first is List) {
          final buffer = StringBuffer();
          for (final seg in data.first as List) {
            if (seg is List && seg.isNotEmpty && seg.first != null) {
              buffer.write(seg.first.toString());
            }
          }
          final translated = buffer.toString().trim();
          if (translated.isNotEmpty) {
            return TranslationResult(text: translated, provider: 'Google Free');
          }
        }
      }
    } catch (_) {}

    // Fallback: MyMemory free public API
    try {
      final uri = Uri.https('api.mymemory.translated.net', '/get', {
        'q': cleaned,
        'langpair': activePair.myMemoryPair,
      });
      final resp = await http.get(uri).timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        if (data is Map<String, dynamic>) {
          final translated =
              ((data['responseData'] as Map<String, dynamic>?)?['translatedText'] ?? '')
                  .toString()
                  .trim();
          if (translated.isNotEmpty &&
              !translated.toUpperCase().contains('MYMEMORY WARNING')) {
            return TranslationResult(text: translated, provider: 'MyMemory Free');
          }
        }
      }
    } catch (_) {}

    throw Exception('ফ্রি অনুবাদ সার্ভিস থেকে উত্তর পাওয়া যায়নি। ইন্টারনেট সংযোগ দেখুন।');
  }

  Future<TranslationResult> translateWithGemini({
    required String text,
    required String apiKey,
    required String model,
    TranslationDirection direction = TranslationDirection.bnToEn,
    LanguagePair? pair,
  }) async {
    final activePair = pair ?? direction.pair;
    final cleaned = text.trim();
    if (cleaned.isEmpty) {
      throw Exception('অনুবাদের জন্য কোনো টেক্সট পাওয়া যায়নি।');
    }
    final key = sanitizeKey(apiKey);
    if (key.isEmpty) {
      throw Exception('Gemini API Key দেওয়া হয়নি। সেটিংসে Key দিন অথবা Free মোড ব্যবহার করুন।');
    }
    final modelName = cleanModel(model.isEmpty ? AppSettings.defaultFlashModel : model);
    final uri = Uri.https(
      'generativelanguage.googleapis.com',
      '/v1beta/models/$modelName:generateContent',
    );
    final sourceName = activePair.source.englishName;
    final targetName = activePair.target.englishName;
    final toneHint = switch (activePair.target) {
      AppLanguage.australianEnglish =>
        'Use natural, everyday Australian English spelling and phrasing (for example, colour, centre, natural Aussie tone without exaggerating slang). ',
      AppLanguage.german =>
        'Use polite, natural standard German (prefer "Sie" for respectful address unless the context clearly calls for informal "du"). ',
      AppLanguage.french =>
        'Use polite, natural standard French (prefer "vous" for respectful address unless the context clearly calls for informal "tu"). ',
      AppLanguage.arabic =>
        'Use clear, natural, polite Modern Standard Arabic. ',
      AppLanguage.malay =>
        'Use polite, natural standard Malay (Bahasa Melayu). ',
      AppLanguage.thai =>
        'Use polite, natural standard Thai. ',
      AppLanguage.chinese =>
        'Use clear, natural, polite Simplified Mandarin Chinese (简体中文). ',
      _ => '',
    };
    final body = {
      'systemInstruction': {
        'parts': [
          {
            'text':
                'You are a simultaneous $sourceName-to-$targetName interpreter. '
                'Translate the user\'s spoken $sourceName text into natural, accurate, '
                'conversational $targetName. $toneHint'
                'Output ONLY the $targetName translation—no '
                'notes, no explanations, no transliteration, and no surrounding quotes. '
                'If the text is already in $targetName, output it cleanly as-is.',
          }
        ],
      },
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': cleaned}
          ],
        }
      ],
      'generationConfig': {
        'temperature': 0.2,
        'maxOutputTokens': 256,
      },
    };

    final resp = await http
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'x-goog-api-key': key,
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 20));

    Map<String, dynamic> data = {};
    try {
      final decoded = jsonDecode(resp.body);
      if (decoded is Map<String, dynamic>) data = decoded;
    } catch (_) {}

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      final err = (data['error'] as Map<String, dynamic>?)?['message']?.toString() ??
          'HTTP ${resp.statusCode}';
      throw Exception('Gemini API ত্রুটি ($modelName): $err');
    }

    final candidates = data['candidates'];
    if (candidates is List && candidates.isNotEmpty) {
      final first = candidates.first as Map<String, dynamic>;
      final parts = (first['content'] as Map<String, dynamic>?)?['parts'];
      if (parts is List) {
        final textOut = parts
            .map((p) => (p is Map<String, dynamic>) ? (p['text'] ?? '').toString() : '')
            .join()
            .trim();
        if (textOut.isNotEmpty) {
          return TranslationResult(text: textOut, provider: modelName);
        }
      }
    }
    throw Exception('Gemini থেকে কোনো অনুবাদ পাওয়া যায়নি।');
  }

  Future<KeyTestResult> testApiKey({
    required String apiKey,
    required String liveModel,
    required String flashModel,
  }) async {
    final key = sanitizeKey(apiKey);
    if (key.isEmpty) {
      return const KeyTestResult(ok: false, message: 'অনুগ্রহ করে প্রথমে API Key লিখুন।');
    }
    try {
      final uri = Uri.https('generativelanguage.googleapis.com', '/v1beta/models', {
        'pageSize': '100',
      });
      final resp = await http
          .get(uri, headers: {'x-goog-api-key': key})
          .timeout(const Duration(seconds: 15));

      Map<String, dynamic> data = {};
      try {
        final decoded = jsonDecode(resp.body);
        if (decoded is Map<String, dynamic>) data = decoded;
      } catch (_) {}

      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        final err = (data['error'] as Map<String, dynamic>?)?['message']?.toString() ??
            'HTTP ${resp.statusCode}';
        return KeyTestResult(ok: false, message: 'Key সঠিক নয় বা ত্রুটি: $err');
      }

      final names = <String>{};
      final models = data['models'];
      if (models is List) {
        for (final m in models) {
          if (m is Map<String, dynamic> && m['name'] != null) {
            names.add(cleanModel(m['name'].toString()));
          }
        }
      }
      final liveOk = names.contains(cleanModel(liveModel));
      final flashOk = names.contains(cleanModel(flashModel));
      final parts = <String>['API Key সঠিক ✅'];
      parts.add('Live (${cleanModel(liveModel)}): ${liveOk ? "চালু" : "পাওয়া যায়নি"}');
      parts.add('Flash (${cleanModel(flashModel)}): ${flashOk ? "চালু" : "পাওয়া যায়নি"}');
      return KeyTestResult(
        ok: true,
        message: parts.join('\n'),
        liveAvailable: liveOk,
        flashAvailable: flashOk,
      );
    } catch (e) {
      return KeyTestResult(ok: false, message: 'ইন্টারনেট বা সংযোগ ত্রুটি: $e');
    }
  }
}
