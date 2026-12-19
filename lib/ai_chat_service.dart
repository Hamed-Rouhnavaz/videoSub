import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'api_key_store.dart';

class ChatMsg {
  const ChatMsg(this.mine, this.text);

  final bool mine;
  final String text;
}

const String _kChatUrl = 'https://api.groq.com/openai/v1/chat/completions';
const String _kModelsUrl = 'https://api.groq.com/openai/v1/models';
const List<String> _kChatModels = [
  'openai/gpt-oss-120b',
  'openai/gpt-oss-20b',
  'qwen/qwen3.8-27b',
];

const String _kChatSystem =
    'You are a friendly creative assistant inside a Persian photo and video '
    'editing app. The user makes Instagram stories, posts, reels covers and '
    'subtitled videos. Reply in Persian unless the user writes in another '
    'language. Be short and practical: give concrete ideas, caption texts, '
    'color and layout suggestions. Use plain text only, no markdown, no '
    'asterisks, no tables.';

/// One shared conversation, used by the assistant tab and the photo page.
class AiChat extends ChangeNotifier {
  final List<ChatMsg> messages = [];
  bool busy = false;
  String error = '';
  List<String>? _alive;

  void clear() {
    messages.clear();
    error = '';
    notifyListeners();
  }

  Future<void> send(String text) async {
    final t = text.trim();
    if (t.isEmpty || busy) return;
    messages.add(ChatMsg(true, t));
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

  /// Keeps only the models that Groq still lists, so a retired model is
  /// skipped instead of breaking the chat.
  Future<List<String>> _models(String key) async {
    final cached = _alive;
    if (cached != null) return cached;
    var list = List<String>.from(_kChatModels);
    try {
      final res = await http
          .get(
            Uri.parse(_kModelsUrl),
            headers: {'Authorization': 'Bearer $key'},
          )
          .timeout(const Duration(seconds: 15));
      if (res.statusCode == 200) {
        final m = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        final ids = (m['data'] as List)
            .map((e) => (e as Map)['id'])
            .whereType<String>()
            .toSet();
        final alive = list.where(ids.contains).toList();
        if (alive.isNotEmpty) list = alive;
      }
    } catch (_) {
      // keep the default list
    }
    _alive = list;
    return list;
  }

  Future<String> _ask() async {
    final key = await ApiKeyStore.load();
    if (key.isEmpty) {
      throw Exception('اول کلید Groq را در تنظیمات ذخیره کن.');
    }
    final recent = messages.length > 12
        ? messages.sublist(messages.length - 12)
        : messages;
    final body = [
      {'role': 'system', 'content': _kChatSystem},
      for (final m in recent)
        {'role': m.mine ? 'user' : 'assistant', 'content': m.text},
    ];
    var why = '';
    String? fatal;
    for (final model in await _models(key)) {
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
