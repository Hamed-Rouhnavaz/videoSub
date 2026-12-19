import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'api_key_store.dart';
import 'chat_image.dart';

class ChatMsg {
  const ChatMsg(this.mine, this.text, {this.image});

  final bool mine;
  final String text;
  final String? image;
}

const String _kChatUrl = 'https://api.groq.com/openai/v1/chat/completions';
const String _kModelsUrl = 'https://api.groq.com/openai/v1/models';
const List<String> _kChatModels = [
  'openai/gpt-oss-120b',
  'openai/gpt-oss-20b',
  'qwen/qwen3.8-27b',
];

const List<String> _kVisionModels = ['qwen/qwen3.8-27b'];

const String _kChatSystem =
    'You are a friendly creative assistant inside a Persian photo and video '
    'editing app. The user makes Instagram stories, posts, reels covers and '
    'subtitled videos. Reply in Persian unless the user writes in another '
    'language. Be short and practical: give concrete ideas, caption texts, '
    'color and layout suggestions. Use plain text only, no markdown, no '
    'asterisks, no tables. When the user sends a photo, look at it carefully '
    'and base your ideas on what you really see in it.';

/// One shared conversation, used by the assistant tab and the photo page.
class AiChat extends ChangeNotifier {
  final List<ChatMsg> messages = [];
  bool busy = false;
  String error = '';

  void clear() {
    messages.clear();
    error = '';
    notifyListeners();
  }

  Future<void> send(String text, {String? image}) async {
    final t = text.trim();
    if ((t.isEmpty && image == null) || busy) return;
    final shown = t.isEmpty ? 'این عکس را ببین و ایده بده.' : t;
    messages.add(ChatMsg(true, shown, image: image));
    error = '';
    busy = true;
    notifyListeners();
    try {
      messages.add(ChatMsg(false, await _ask()));
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
    }
    busy = false;
    notifyListeners();
  }

  Set<String>? _ids;

  /// Model ids that Groq lists right now (null when the list is unavailable).
  Future<Set<String>?> _liveIds(String key) async {
    if (_ids != null) return _ids;
    try {
      final res = await http
          .get(
            Uri.parse(_kModelsUrl),
            headers: {'Authorization': 'Bearer $key'},
          )
          .timeout(const Duration(seconds: 15));
      if (res.statusCode == 200) {
        final m = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        _ids = (m['data'] as List)
            .map((e) => (e as Map)['id'])
            .whereType<String>()
            .toSet();
      }
    } catch (_) {
      // no list: use the default models
    }
    return _ids;
  }

  /// Keeps only the wanted models that Groq still lists, so a retired model
  /// is skipped instead of breaking the chat.
  Future<List<String>> _pick(String key, List<String> wanted) async {
    final ids = await _liveIds(key);
    if (ids == null) return wanted;
    final alive = wanted.where(ids.contains).toList();
    return alive.isEmpty ? wanted : alive;
  }

  Future<String> _ask() async {
    final key = await ApiKeyStore.load();
    if (key.isEmpty) {
      throw Exception('اول کلید Groq را در تنظیمات ذخیره کن.');
    }
    final recent = messages.length > 12
        ? messages.sublist(messages.length - 12)
        : messages;
    var lastImage = -1;
    for (var i = 0; i < recent.length; i++) {
      if (recent[i].image != null) lastImage = i;
    }
    final body = <Map<String, dynamic>>[
      {'role': 'system', 'content': _kChatSystem},
    ];
    for (var i = 0; i < recent.length; i++) {
      final m = recent[i];
      final role = m.mine ? 'user' : 'assistant';
      if (i == lastImage) {
        String url;
        try {
          url = await chatImageDataUrl(m.image!);
        } catch (_) {
          throw Exception('عکس خوانده نشد؛ دوباره انتخابش کن.');
        }
        body.add({
          'role': role,
          'content': [
            {'type': 'text', 'text': m.text},
            {
              'type': 'image_url',
              'image_url': {'url': url},
            },
          ],
        });
      } else {
        body.add({
          'role': role,
          'content': m.image == null ? m.text : '[photo] ${m.text}',
        });
      }
    }
    final wanted = lastImage >= 0 ? _kVisionModels : _kChatModels;
    var why = '';
    String? fatal;
    for (final model in await _pick(key, wanted)) {
      try {
        final res = await http
            .post(
              Uri.parse(_kChatUrl),
              headers: {
                'Authorization': 'Bearer $key',
                'Content-Type': 'application/json',
              },
              body: json.encode({
                'model': model,
                'temperature': 0.7,
                'messages': body,
              }),
            )
            .timeout(const Duration(seconds: 60));
        if (res.statusCode == 401) {
          fatal = 'کلید Groq درست نیست.';
          break;
        }
        if (res.statusCode == 429) {
          fatal = 'سقف رایگان Groq پر شده؛ چند دقیقه بعد امتحان کن.';
          break;
        }
        if (res.statusCode != 200) {
          why = 'کد ${res.statusCode}';
          continue;
        }
        final m = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        final raw =
            (m['choices'] as List).first['message']['content'] as String?;
        final text = (raw ?? '')
            .replaceAll(RegExp(r'<think>[\s\S]*?</think>'), '')
            .trim();
        if (text.isNotEmpty) return text;
        why = 'جواب خالی';
      } catch (e) {
        why = e.toString();
      }
    }
    throw Exception(fatal ?? 'دستیار جواب نداد ($why). کلید و VPN را چک کن.');
  }
}

final AiChat aiChat = AiChat();
