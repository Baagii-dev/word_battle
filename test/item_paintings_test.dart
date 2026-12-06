import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:word_game/game/data.dart';
import 'package:word_game/ui/screens/shop_screen.dart';

void main() {
  test('every painted item has its picture on disk', () {
    final ids = items.map((item) => item.id).toSet();
    for (final id in paintedItems) {
      expect(ids, contains(id), reason: 'no item with id $id');
      final item = itemById(id);
      expect(
        File(itemPaintingAsset(item)).existsSync(),
        isTrue,
        reason: itemPaintingAsset(item),
      );
    }
  });
}
