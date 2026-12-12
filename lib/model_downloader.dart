import 'dart:async';
import 'dart:io';

import 'models.dart';

Future<void> downloadFile({
  required String url,
  required String destPath,
  required int minBytes,
  required void Function(int received) onBytes,
}) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
  var received = 0;
  try {
    final tmp = File('$destPath.part');
    await tmp.parent.create(recursive: true);
    if (await tmp.exists()) await tmp.delete();

    final request = await client.getUrl(Uri.parse(url));
    final response = await request.close();
    if (response.statusCode != 200) {
      throw EngineException('خطای سرور: کد ${response.statusCode}');
    }

    final sink = tmp.openWrite();
    try {
      await for (final c in response.timeout(const Duration(seconds: 30))) {
        sink.add(c);
        received += c.length;
        onBytes(received);
      }
    } finally {
      await sink.flush();
      await sink.close();
    }

    if (received < minBytes) {
      await tmp.delete();
      final mb = (received / 1048576).toStringAsFixed(1);
      throw EngineException('فایل دریافت‌شده ناقص است ($mb مگابایت).');
    }
    final dest = File(destPath);
    if (await dest.exists()) await dest.delete();
    await tmp.rename(destPath);
  } on TimeoutException {
    throw const EngineException('ارتباط با سرور قطع شد (مهلت تمام شد).');
  } on EngineException {
    rethrow;
  } catch (e) {
    throw EngineException('خطا در دانلود مدل: $e');
  } finally {
    client.close(force: true);
  }
}
