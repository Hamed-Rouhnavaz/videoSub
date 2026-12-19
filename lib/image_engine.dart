import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// A service that turns an English prompt into image bytes.
abstract class ImageEngine {
  String get name;

  Future<Uint8List> generate(String prompt, int width, int height);
}

/// Free service, no key needed (can be slow or limited).
class PollinationsEngine implements ImageEngine {
  @override
  String get name => 'Pollinations';

  @override
  Future<Uint8List> generate(String prompt, int width, int height) async {
    final text = Uri.encodeComponent(prompt);
    final seed = math.Random().nextInt(1 << 30);
    final url = 'https://image.pollinations.ai/prompt/$text'
        '?width=$width&height=$height&nologo=true&seed=$seed';
    final res = await http
        .get(Uri.parse(url))
        .timeout(const Duration(seconds: 120));
    if (res.statusCode == 429) {
      throw Exception('درخواست زیاد است؛ کمی بعد دوباره امتحان کن.');
    }
    final type = res.headers['content-type'] ?? '';
    if (res.statusCode != 200 || !type.startsWith('image')) {
      throw Exception('جواب درست نداد (کد ${res.statusCode}).');
    }
    return res.bodyBytes;
  }
}

/// Cloudflare Workers AI with the FLUX.1 schnell model (free daily quota).
/// The model returns a square image; the caller crops it to the frame.
class CloudflareEngine implements ImageEngine {
  CloudflareEngine(this.accountId, this.token);

  final String accountId;
  final String token;

  static const String model = '@cf/black-forest-labs/flux-1-schnell';

  @override
  String get name => 'Cloudflare FLUX';

  @override
  Future<Uint8List> generate(String prompt, int width, int height) async {
    final url = 'https://api.cloudflare.com/client/v4/accounts/'
        '$accountId/ai/run/$model';
    final res = await http
        .post(
          Uri.parse(url),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: json.encode({'prompt': prompt, 'steps': 4}),
        )
        .timeout(const Duration(seconds: 90));
    if (res.statusCode == 401 || res.statusCode == 403) {
      throw Exception('Account ID یا توکن درست نیست.');
    }
    if (res.statusCode == 429) {
      throw Exception('سهمیه‌ی رایگان امروز تمام شده.');
    }
    if (res.statusCode != 200) {
      throw Exception('جواب درست نداد (کد ${res.statusCode}).');
    }
    final m = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final result = m['result'];
    final b64 = result is Map<String, dynamic> ? result['image'] : null;
    if (b64 is! String || b64.isEmpty) {
      throw Exception('جواب بدون تصویر بود.');
    }
    return base64.decode(b64);
  }
}
