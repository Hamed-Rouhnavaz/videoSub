import 'package:flutter/services.dart';

/// Receives a video that another app (for example the gallery) shared with
/// this app. The Android side is in MainActivity.kt.
class ShareReceiver {
  static const MethodChannel _channel = MethodChannel('videosub/share');

  static Future<void> listen(void Function(String path) onVideo) async {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'shared') {
        final path = call.arguments as String?;
        if (path != null) onVideo(path);
      }
    });
    try {
      final initial = await _channel.invokeMethod<String>('getInitial');
      if (initial != null) onVideo(initial);
    } on MissingPluginException {
      // Not running on Android.
    }
  }
}
