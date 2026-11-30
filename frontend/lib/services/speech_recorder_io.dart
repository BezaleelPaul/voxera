import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'speech_transcript.dart';

Process? _recProcess;
File? _recFile;

Future<bool> startLinuxMicRecording() async {
  if (!Platform.isLinux) return false;
  await _cleanupRecorder();

  final file = File(
    '${Directory.systemTemp.path}/voxera_mic_${DateTime.now().microsecondsSinceEpoch}.wav',
  );
  _recFile = file;

  // Try arecord first (ALSA direct capture, reliable across PipeWire/EasyEffects), then parecord
  try {
    _recProcess = await Process.start('arecord', [
      '-f',
      'S16_LE',
      '-r',
      '16000',
      '-c',
      '1',
      '-t',
      'wav',
      file.path,
    ]);
    return true;
  } catch (_) {
    try {
      _recProcess = await Process.start('parecord', [
        '--file-format=wav',
        '--rate=16000',
        '--channels=1',
        file.path,
      ]);
      return true;
    } catch (_) {
      _recFile = null;
      return false;
    }
  }
}

Future<SpeechTranscript?> stopLinuxMicRecordingAndTranscribe({
  required String apiBaseUrl,
  required String languageCode,
}) async {
  if (!Platform.isLinux) return null;
  final proc = _recProcess;
  final file = _recFile;
  _recProcess = null;
  _recFile = null;

  if (proc != null) {
    proc.kill(ProcessSignal.sigint);
    try {
      await proc.exitCode.timeout(const Duration(seconds: 2));
    } catch (_) {
      proc.kill(ProcessSignal.sigkill);
    }
  }

  if (file == null || !file.existsSync()) return null;

  try {
    final len = await file.length();
    if (len < 256) return null;

    final uri = Uri.parse(
      '$apiBaseUrl/api/v1/tts/transcribe?lang=${Uri.encodeQueryComponent(languageCode)}',
    );
    final req = http.MultipartRequest('POST', uri)
      ..files.add(await http.MultipartFile.fromPath('file', file.path));
    final streamed = await req.send().timeout(const Duration(seconds: 40));
    final body = await streamed.stream.bytesToString();
    if (streamed.statusCode == 200) {
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      final transcript = SpeechTranscript.fromJson(decoded);
      return transcript.rawText.isNotEmpty ? transcript : null;
    }
  } catch (_) {
    return null;
  } finally {
    if (file.existsSync()) {
      try {
        file.deleteSync();
      } catch (_) {}
    }
  }
  return null;
}

Future<void> _cleanupRecorder() async {
  try {
    _recProcess?.kill(ProcessSignal.sigkill);
    _recProcess = null;
  } catch (_) {}
  try {
    if (_recFile != null && _recFile!.existsSync()) {
      _recFile!.deleteSync();
    }
    _recFile = null;
  } catch (_) {}
}
