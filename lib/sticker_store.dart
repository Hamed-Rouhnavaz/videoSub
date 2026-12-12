import 'package:flutter/foundation.dart';

import 'sticker_item.dart';

class StickerStore extends ChangeNotifier {
  final List<StickerItem> items = [];
  StickerItem? selected;

  void add(StickerItem s) {
    items.add(s);
    selected = s;
    notifyListeners();
  }

  void select(StickerItem? s) {
    selected = s;
    notifyListeners();
  }

  void remove(StickerItem s) {
    items.remove(s);
    if (selected == s) selected = null;
    notifyListeners();
  }

  void clear() {
    items.clear();
    selected = null;
    notifyListeners();
  }

  void update(VoidCallback change) {
    change();
    notifyListeners();
  }
}
