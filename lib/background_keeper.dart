import 'package:flutter_foreground_task/flutter_foreground_task.dart';

@pragma('vm:entry-point')
void foregroundStartCallback() {}

/// Keeps the app process alive (with a notification) during a long job.
class BackgroundKeeper {
  static bool _ready = false;

  static void _init() {
    if (_ready) return;
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'videosub_export',
        channelName: 'Video export',
        channelDescription: 'Shows the progress of the video export',
      ),
      iosNotificationOptions: const IOSNotificationOptions(),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.nothing(),
      ),
    );
    _ready = true;
  }

  static Future<void> start(String text) async {
    try {
      _init();
      await FlutterForegroundTask.requestNotificationPermission();
      await FlutterForegroundTask.startService(
        notificationTitle: 'videoSub',
        notificationText: text,
        callback: foregroundStartCallback,
      );
    } catch (_) {}
  }

  static Future<void> update(String text) async {
    try {
      await FlutterForegroundTask.updateService(notificationText: text);
    } catch (_) {}
  }

  static Future<void> stop() async {
    try {
      await FlutterForegroundTask.stopService();
    } catch (_) {}
  }
}
