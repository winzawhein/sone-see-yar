import '../../../../shared/models/payload.dart';

typedef SaleKey = ({String chat, String listing});
typedef SaleItem = ({String id, String title, String? price});

List<SaleItem> conversationItems(Fields details) {
  final items = <String, SaleItem>{};
  void add(Object? raw) {
    if (raw is! Fields) return;
    final value = raw.containsKey('listing') ? raw['listing'] : raw;
    if (value is! Fields) return;
    final id = value['id']?.toString();
    final title = value['title'];
    if (id == null || id.isEmpty || title is! String || title.trim().isEmpty) {
      return;
    }
    items[id] = (
      id: id,
      title: title,
      price: value['price_display']?.toString(),
    );
  }

  add(details['listing']);
  add(details['last_shared_listing']);
  add(details['last_opened_listing']);
  if (details['listings'] case final List rows) {
    for (final row in rows) {
      add(row);
    }
  }
  return items.values.toList(growable: false);
}

enum SalePhase { request, confirm, pending, confirmed, unavailable }

class ChatSale {
  const ChatSale(this.phase, this.points);
  final SalePhase phase;
  final int? points;

  factory ChatSale.parse(Fields data) {
    final phase = switch (data['status']) {
      'confirmed' => SalePhase.confirmed,
      _ when data['can_confirm'] == true => SalePhase.confirm,
      'pending' => SalePhase.pending,
      _ when data['can_request'] == true => SalePhase.request,
      _ => SalePhase.unavailable,
    };
    return ChatSale(phase, int.tryParse('${data["points_awarded"]}'));
  }
}
