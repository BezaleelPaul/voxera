import 'dart:js_interop';

@JS('Audio')
extension type _HtmlAudio._(JSObject _) implements JSObject {
  external factory _HtmlAudio([String src]);
  external JSPromise<JSAny?> play();
  external void pause();
  external set currentTime(num value);
}

_HtmlAudio? _activeAudio;

Future<bool> playBackendTtsUrl(String url) async {
  try {
    stopBackendTtsAudio();
    final audio = _HtmlAudio(url);
    _activeAudio = audio;
    await audio.play().toDart;
    return true;
  } catch (_) {
    return false;
  }
}

void stopBackendTtsAudio() {
  try {
    _activeAudio?.pause();
    _activeAudio?.currentTime = 0;
  } catch (_) {}
}
