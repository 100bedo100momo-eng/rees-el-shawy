import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/engine/engine.dart';

/// اللي اتختار يتشوي: الصنف + العدد + الاستواء (للستيك واللحمة).
class OrderLine {
  final String itemId;
  final int count;
  final Doneness doneness;
  const OrderLine(this.itemId, {this.count = 1, this.doneness = Doneness.medium});

  OrderLine copyWith({int? count, Doneness? doneness}) => OrderLine(itemId,
      count: count ?? this.count, doneness: doneness ?? this.doneness);
}

class CookOrderController extends Notifier<List<OrderLine>> {
  @override
  List<OrderLine> build() => const [];

  OrderLine? of(String id) {
    for (final l in state) {
      if (l.itemId == id) return l;
    }
    return null;
  }

  void setCount(String id, int count) {
    final cur = of(id);
    if (count <= 0) {
      state = [for (final l in state) if (l.itemId != id) l];
    } else if (cur == null) {
      state = [...state, OrderLine(id, count: count)];
    } else {
      state = [for (final l in state) l.itemId == id ? l.copyWith(count: count) : l];
    }
  }

  void setDoneness(String id, Doneness d) {
    state = [for (final l in state) l.itemId == id ? l.copyWith(doneness: d) : l];
  }

  void clear() => state = const [];
}

final cookOrderProvider =
    NotifierProvider<CookOrderController, List<OrderLine>>(CookOrderController.new);
