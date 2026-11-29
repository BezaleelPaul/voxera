import 'dart:io';

Process? _activeProcess;
File? _activeTempFile;

Future<bool> playBackendTtsUrl(String url) async {
  if (!Platform.isLinux) return false;

  stopBackendTtsAudio();
  final uri = Uri.tryParse(url);
  if (uri == null) return false;

  final tmpFile = File(
    '${Directory.systemTemp.path}/voxera_tts_${DateTime.now().microsecondsSinceEpoch}.wav',
  );

  try {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    final req = await client.getUrl(uri);
    final resp = await req.close().timeout(const Duration(seconds: 8));
    if (resp.statusCode == 200) {
      final bytes = await resp.fold<List<int>>([], (acc, chunk) => acc..addAll(chunk));
      client.close();
      if (bytes.length > 64) {
        await tmpFile.writeAsBytes(bytes, flush: true);
        _activeTempFile = tmpFile;
        return await _playWavFile(tmpFile);
      }
    } else {
      client.close();
    }
  } catch (_) {
    // Fall back to local espeak-ng below
  }

  // Offline / backend-unavailable local fallback on Linux
  final text = uri.queryParameters['text']?.trim() ?? '';
  final lang = uri.queryParameters['lang']?.trim() ?? 'en';
  if (text.isEmpty) return false;

  try {
    _activeProcess = await Process.start('espeak-ng', ['-v', lang, '-s', '145', text]);
    await _activeProcess!.exitCode;
    return true;
  } catch (_) {
    return false;
  }
}

Future<bool> _playWavFile(File wavFile) async {
  for (final player in ['paplay', 'pw-play', 'aplay']) {
    try {
      final proc = await Process.start(player, [wavFile.path]);
      _activeProcess = proc;
      final code = await proc.exitCode;
      if (wavFile.existsSync()) {
        wavFile.deleteSync();
      }
      if (code == 0) return true;
    } catch (_) {
      // Try next audio player
    }
  }
  if (wavFile.existsSync()) {
    wavFile.deleteSync();
  }
  return false;
}

void stopBackendTtsAudio() {
  try {
    _activeProcess?.kill();
    _activeProcess = null;
  } catch (_) {}
  try {
    if (_activeTempFile != null && _activeTempFile!.existsSync()) {
      _activeTempFile!.deleteSync();
    }
    _activeTempFile = null;
  } catch (_) {}
}
