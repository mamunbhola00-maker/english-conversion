import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart';

class LiveAudioBridge {
  static const MethodChannel _method = MethodChannel('bnen.live/audio');
  static const EventChannel _captureEvents = EventChannel('bnen.live/audio_capture');

  StreamSubscription<dynamic>? _captureSub;

  Future<void> startCapture({
    required void Function(Uint8List pcmBytes) onChunk,
    required void Function(double level) onLevel,
    void Function(Object error)? onError,
  }) async {
    await stopCapture();
    _captureSub = _captureEvents.receiveBroadcastStream().listen(
      (event) {
        if (event is Uint8List && event.isNotEmpty) {
          onLevel(computeRmsLevel(event));
          onChunk(event);
        }
      },
      onError: onError,
    );
    await _method.invokeMethod('startCapture');
  }

  Future<void> stopCapture() async {
    await _captureSub?.cancel();
    _captureSub = null;
    try {
      await _method.invokeMethod('stopCapture');
    } catch (_) {}
  }

  Future<void> startPlayback({int sampleRate = 24000}) async {
    try {
      await _method.invokeMethod('startPlayback', {'sampleRate': sampleRate});
    } catch (_) {}
  }

  Future<void> writePcm(Uint8List bytes, {int sampleRate = 24000}) async {
    if (bytes.isEmpty) return;
    try {
      await _method.invokeMethod('writePcm', {
        'bytes': bytes,
        'sampleRate': sampleRate,
      });
    } catch (_) {}
  }

  Future<void> clearPlayback() async {
    try {
      await _method.invokeMethod('clearPlayback');
    } catch (_) {}
  }

  Future<void> setVolume(double volume) async {
    try {
      await _method.invokeMethod('setVolume', {'volume': volume.clamp(0.0, 1.0)});
    } catch (_) {}
  }

  Future<void> stopPlayback() async {
    try {
      await _method.invokeMethod('stopPlayback');
    } catch (_) {}
  }

  static double computeRmsLevel(Uint8List pcm16le) {
    final sampleCount = pcm16le.length ~/ 2;
    if (sampleCount == 0) return 0;
    final data = ByteData.sublistView(pcm16le);
    double sumSquares = 0;
    for (int i = 0; i < sampleCount; i++) {
      final sample = data.getInt16(i * 2, Endian.little) / 32768.0;
      sumSquares += sample * sample;
    }
    final rms = math.sqrt(sumSquares / sampleCount);
    return (rms * 4.5).clamp(0.0, 1.0);
  }

  static int parseSampleRate(String mimeType) {
    final match = RegExp(r'rate=(\d+)').firstMatch(mimeType);
    if (match != null) {
      return int.tryParse(match.group(1)!) ?? 24000;
    }
    return 24000;
  }
}
