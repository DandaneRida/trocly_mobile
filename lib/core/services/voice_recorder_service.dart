import 'dart:async';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart' show XFile;
import 'package:record/record.dart';

class RecordedVoiceClip {
  final Uint8List bytes;
  final String mimeType;
  final Duration duration;

  const RecordedVoiceClip({
    required this.bytes,
    required this.mimeType,
    required this.duration,
  });
}

/// Encodes raw 16-bit signed mono PCM bytes into a standard 44-byte RIFF/WAVE file (`audio/wav`).
class WavEncoder {
  WavEncoder._();

  static Uint8List wrapPcm16Mono(
    Uint8List pcmBytes, {
    int sampleRate = 16000,
  }) {
    const int numChannels = 1;
    const int bitsPerSample = 16;
    final int byteRate = sampleRate * numChannels * (bitsPerSample ~/ 8);
    const int blockAlign = numChannels * (bitsPerSample ~/ 8);
    final int dataSize = pcmBytes.length;
    final int chunkSize = 36 + dataSize;

    final header = ByteData(44);
    // "RIFF"
    header.setUint8(0, 0x52);
    header.setUint8(1, 0x49);
    header.setUint8(2, 0x46);
    header.setUint8(3, 0x46);
    header.setUint32(4, chunkSize, Endian.little);
    // "WAVE"
    header.setUint8(8, 0x57);
    header.setUint8(9, 0x41);
    header.setUint8(10, 0x56);
    header.setUint8(11, 0x45);
    // "fmt "
    header.setUint8(12, 0x66);
    header.setUint8(13, 0x6D);
    header.setUint8(14, 0x74);
    header.setUint8(15, 0x20);
    header.setUint32(16, 16, Endian.little); // Subchunk1Size (PCM)
    header.setUint16(20, 1, Endian.little); // AudioFormat = 1 (PCM)
    header.setUint16(22, numChannels, Endian.little);
    header.setUint32(24, sampleRate, Endian.little);
    header.setUint32(28, byteRate, Endian.little);
    header.setUint16(32, blockAlign, Endian.little);
    header.setUint16(34, bitsPerSample, Endian.little);
    // "data"
    header.setUint8(36, 0x64);
    header.setUint8(37, 0x61);
    header.setUint8(38, 0x74);
    header.setUint8(39, 0x61);
    header.setUint32(40, dataSize, Endian.little);

    final out = BytesBuilder(copy: false);
    out.add(header.buffer.asUint8List());
    out.add(pcmBytes);
    return out.toBytes();
  }
}

abstract class VoiceRecorderGateway {
  Future<bool> hasPermission();
  Future<void> start();
  Future<void> pause();
  Future<void> resume();
  Future<RecordedVoiceClip?> stop();
  Future<void> cancel();
  Future<void> dispose();
}

class RealVoiceRecorderGateway implements VoiceRecorderGateway {
  AudioRecorder? _recorder;
  StreamSubscription<Uint8List>? _streamSub;
  BytesBuilder? _pcmBuffer;
  bool _usingStream = false;
  bool _isPaused = false;
  DateTime? _startedAt;

  AudioRecorder _ensureRecorder() => _recorder ??= AudioRecorder();

  @override
  Future<bool> hasPermission() async {
    return _ensureRecorder().hasPermission();
  }

  @override
  Future<void> start() async {
    final rec = _ensureRecorder();
    final allowed = await rec.hasPermission();
    if (!allowed) {
      throw StateError('MICROPHONE_PERMISSION_DENIED');
    }

    _startedAt = DateTime.now();
    _pcmBuffer = BytesBuilder(copy: false);
    _usingStream = false;
    _isPaused = false;

    try {
      final stream = await rec.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
        ),
      );
      _usingStream = true;
      await _streamSub?.cancel();
      _streamSub = stream.listen((chunk) {
        if (!_isPaused) {
          _pcmBuffer?.add(chunk);
        }
      });
    } catch (_) {
      // Fallback for browsers/devices where PCM stream is unavailable
      _usingStream = false;
      await rec.start(
        const RecordConfig(encoder: AudioEncoder.opus),
        path: 'trocly_voice.webm',
      );
    }
  }

  @override
  Future<void> pause() async {
    _isPaused = true;
    if (!_usingStream) {
      try {
        await _recorder?.pause();
      } catch (_) {}
    }
  }

  @override
  Future<void> resume() async {
    _isPaused = false;
    if (!_usingStream) {
      try {
        await _recorder?.resume();
      } catch (_) {}
    }
  }

  @override
  Future<RecordedVoiceClip?> stop() async {
    final rec = _recorder;
    if (rec == null) return null;
    final elapsed = _startedAt != null
        ? DateTime.now().difference(_startedAt!)
        : Duration.zero;
    _startedAt = null;

    if (_usingStream) {
      await rec.stop();
      await _streamSub?.cancel();
      _streamSub = null;
      final pcm = _pcmBuffer?.takeBytes() ?? Uint8List(0);
      _pcmBuffer = null;
      if (pcm.isEmpty) return null;
      final wav = WavEncoder.wrapPcm16Mono(pcm, sampleRate: 16000);
      return RecordedVoiceClip(
        bytes: wav,
        mimeType: 'audio/wav',
        duration: elapsed,
      );
    }

    final path = await rec.stop();
    if (path == null || path.isEmpty) return null;
    final bytes = await XFile(path).readAsBytes();
    if (bytes.isEmpty) return null;
    final lower = path.toLowerCase();
    final mime = lower.endsWith('.m4a') || lower.endsWith('.mp4')
        ? 'audio/mp4'
        : lower.endsWith('.ogg')
            ? 'audio/ogg'
            : 'audio/webm';
    return RecordedVoiceClip(
      bytes: bytes,
      mimeType: mime,
      duration: elapsed,
    );
  }

  @override
  Future<void> cancel() async {
    _startedAt = null;
    await _streamSub?.cancel();
    _streamSub = null;
    _pcmBuffer = null;
    await _recorder?.cancel();
  }

  @override
  Future<void> dispose() async {
    await _streamSub?.cancel();
    _streamSub = null;
    _pcmBuffer = null;
    final rec = _recorder;
    _recorder = null;
    await rec?.dispose();
  }
}
