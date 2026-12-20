import 'package:flutter/material.dart';

import '../models.dart';
import '../services/translator_service.dart';

class SettingsSheet extends StatefulWidget {
  final AppSettings initial;
  final TranslatorService translator;

  const SettingsSheet({
    super.key,
    required this.initial,
    required this.translator,
  });

  @override
  State<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<SettingsSheet> {
  late TextEditingController _apiKeyCtrl;
  late TextEditingController _liveModelCtrl;
  late TextEditingController _flashModelCtrl;
  late TargetLanguage _targetLanguage;
  late String _voiceName;
  late String _dialect;
  late double _volume;
  late double _speechRate;
  late bool _echoTarget;

  bool _hideKey = true;
  bool _testing = false;
  KeyTestResult? _testResult;

  static const _voices = <(String, String)>[
    ('', 'Default (Voice Match)'),
    ('Puck', 'Puck (স্বাভাবিক পুরুষ)'),
    ('Charon', 'Charon (গম্ভীর পুরুষ)'),
    ('Fenrir', 'Fenrir (দৃঢ় পুরুষ)'),
    ('Kore', 'Kore (স্পষ্ট নারী)'),
    ('Aoede', 'Aoede (নরম নারী)'),
    ('Leda', 'Leda (উজ্জ্বল নারী)'),
  ];

  @override
  void initState() {
    super.initState();
    _apiKeyCtrl = TextEditingController(text: widget.initial.apiKey);
    _liveModelCtrl = TextEditingController(text: widget.initial.liveModel);
    _flashModelCtrl = TextEditingController(text: widget.initial.flashModel);
    _targetLanguage = widget.initial.targetLanguage;
    _voiceName = widget.initial.voiceName;
    _dialect = widget.initial.dialect;
    _volume = widget.initial.volume;
    _speechRate = widget.initial.speechRate;
    _echoTarget = widget.initial.echoTargetLanguage;
  }

  @override
  void dispose() {
    _apiKeyCtrl.dispose();
    _liveModelCtrl.dispose();
    _flashModelCtrl.dispose();
    super.dispose();
  }

  Future<void> _runKeyTest() async {
    setState(() {
      _testing = true;
      _testResult = null;
    });
    final res = await widget.translator.testApiKey(
      apiKey: _apiKeyCtrl.text,
      liveModel: _liveModelCtrl.text,
      flashModel: _flashModelCtrl.text,
    );
    if (!mounted) return;
    setState(() {
      _testing = false;
      _testResult = res;
    });
  }

  void _save() {
    final updated = widget.initial.copyWith(
      apiKey: TranslatorService.sanitizeKey(_apiKeyCtrl.text),
      targetLanguage: _targetLanguage,
      liveModel: _liveModelCtrl.text.trim().isEmpty
          ? AppSettings.defaultLiveModel
          : _liveModelCtrl.text.trim(),
      flashModel: _flashModelCtrl.text.trim().isEmpty
          ? AppSettings.defaultFlashModel
          : _flashModelCtrl.text.trim(),
      voiceName: _voiceName,
      dialect: _dialect,
      volume: _volume,
      speechRate: _speechRate,
      echoTargetLanguage: _echoTarget,
    );
    Navigator.of(context).pop(updated);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF11182E),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Text(
                  'সেটিংস',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              'Gemini API Key (Live ও Flash মোডের জন্য)',
              style: TextStyle(fontSize: 13, color: Colors.white70),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _apiKeyCtrl,
              obscureText: _hideKey,
              decoration: InputDecoration(
                hintText: 'AIza...',
                filled: true,
                fillColor: const Color(0xFF0B1020),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Colors.white12),
                ),
                suffixIcon: IconButton(
                  icon: Icon(_hideKey ? Icons.visibility : Icons.visibility_off),
                  onPressed: () => setState(() => _hideKey = !_hideKey),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Key শুধু আপনার ফোনেই সংরক্ষিত থাকে। Free মোডে Key লাগে না।',
                    style: TextStyle(fontSize: 11.5, color: Colors.white.withAlpha(145)),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: _testing ? null : _runKeyTest,
                  icon: _testing
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.verified_outlined, size: 16),
                  label: const Text('Key পরীক্ষা'),
                ),
              ],
            ),
            if (_testResult != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _testResult!.ok
                      ? const Color(0xFF064E3B).withAlpha(150)
                      : const Color(0xFF7F1D1D).withAlpha(150),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _testResult!.ok
                        ? const Color(0xFF10B981)
                        : const Color(0xFFEF4444),
                  ),
                ),
                child: Text(
                  _testResult!.message,
                  style: const TextStyle(fontSize: 12.5),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildTextField('Live মডেল', _liveModelCtrl),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildTextField('Flash মডেল', _flashModelCtrl),
                ),
              ],
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<TargetLanguage>(
              initialValue: _targetLanguage,
              dropdownColor: const Color(0xFF16203D),
              decoration: InputDecoration(
                labelText: 'অনুবাদের ভাষা (বাংলা থেকে)',
                filled: true,
                fillColor: const Color(0xFF0B1020),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              items: TargetLanguage.values
                  .map(
                    (lang) => DropdownMenuItem<TargetLanguage>(
                      value: lang,
                      child: Text('${lang.bengaliLabel} (${lang.nativeName} - ${lang.shortChip})'),
                    ),
                  )
                  .toList(),
              onChanged: (val) => setState(() => _targetLanguage = val ?? TargetLanguage.english),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _voices.any((v) => v.$1 == _voiceName) ? _voiceName : '',
              dropdownColor: const Color(0xFF16203D),
              decoration: InputDecoration(
                labelText: 'আউটপুট ভয়েস (Live মোড)',
                filled: true,
                fillColor: const Color(0xFF0B1020),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              items: _voices
                  .map(
                    (v) => DropdownMenuItem<String>(
                      value: v.$1,
                      child: Text(v.$2, overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(),
              onChanged: (val) => setState(() => _voiceName = val ?? ''),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _dialect,
              dropdownColor: const Color(0xFF16203D),
              decoration: InputDecoration(
                labelText: 'বাংলা উচ্চারণ (Flash / Free মোড)',
                filled: true,
                fillColor: const Color(0xFF0B1020),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              items: const [
                DropdownMenuItem(value: 'bn_BD', child: Text('বাংলা (বাংলাদেশ) - bn_BD')),
                DropdownMenuItem(value: 'bn_IN', child: Text('বাংলা (ভারত) - bn_IN')),
              ],
              onChanged: (val) => setState(() => _dialect = val ?? 'bn_BD'),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Text('ভলিউম', style: TextStyle(fontSize: 13)),
                Expanded(
                  child: Slider(
                    value: _volume,
                    min: 0,
                    max: 1,
                    onChanged: (v) => setState(() => _volume = v),
                  ),
                ),
                Text('${(_volume * 100).round()}%'),
              ],
            ),
            Row(
              children: [
                const Text('TTS গতি', style: TextStyle(fontSize: 13)),
                Expanded(
                  child: Slider(
                    value: _speechRate,
                    min: 0.25,
                    max: 0.85,
                    onChanged: (v) => setState(() => _speechRate = v),
                  ),
                ),
                Text(_speechRate.toStringAsFixed(2)),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('লক্ষ্য ভাষায় বললে প্রতিধ্বনি (Echo Target)', style: TextStyle(fontSize: 13.5)),
              value: _echoTarget,
              onChanged: (v) => setState(() => _echoTarget = v),
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: _save,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF6366F1),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.save_rounded),
              label: const Text(
                'সেভ করুন',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 14),
            const Center(
              child: Text(
                'Developed By Mamun Golder',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.4,
                  color: Colors.white54,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller) {
    return TextField(
      controller: controller,
      style: const TextStyle(fontSize: 12.5),
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: const Color(0xFF0B1020),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}
