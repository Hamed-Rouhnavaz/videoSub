import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

Future<File> _logFile() async {
  final dir = await getApplicationDocumentsDirectory();
  return File('${dir.path}/error_log.txt');
}

/// Appends one error to the log. Never throws.
Future<void> logError(Object error, [StackTrace? stack]) async {
  try {
    final file = await _logFile();
    if (file.existsSync() && file.lengthSync() > 100000) file.deleteSync();
    file.writeAsStringSync(
      '--- ${DateTime.now()}\n$error\n${stack ?? ''}\n',
      mode: FileMode.append,
    );
  } catch (_) {}
}

/// Records errors that nothing else catches.
void installErrorLog() {
  final old = FlutterError.onError;
  FlutterError.onError = (details) {
    old?.call(details);
    logError(details.exception, details.stack);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    logError(error, stack);
    return false;
  };
}

/// Opens the share sheet; returns false when there is nothing to send.
Future<bool> shareErrorLog() async {
  final file = await _logFile();
  if (!file.existsSync()) return false;
  await SharePlus.instance.share(
    ShareParams(files: [XFile(file.path, mimeType: 'text/plain')]),
  );
  return true;
}
