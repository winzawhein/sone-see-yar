import '../../../../shared/models/payload.dart';

typedef SaleKey = ({String chat, String listing});
typedef SaleItem = ({
  String id,
  String title,
  String? price,
  String? role,
  bool sold,
});

Map<String, Fields> conversationListings(Fields details) {
  final cards = <String, Fields>{};
  void add(Object? raw) {
    if (raw is! Fields) return;
    final card = raw['listing'] ?? raw;
    if (card is! Fields) return;
    final id = card['id']?.toString();
    if (id == null ||
        id.isEmpty ||
        card['title'] is! String ||
        (card['title'] as String).trim().isEmpty) {
      return;
    }
    final sale = raw['sale'];
    final seller = card['seller'];
    final sellerId =
        card['seller_id'] ?? (seller is Fields ? seller['id'] : null);
    final other = details['other'];
    final peer = other is Fields ? other['id'] : null;
    final role =
        raw['role'] ?? card['role'] ?? (sale is Fields ? sale['role'] : null);
    cards[id] = {
      ...?cards[id],
      ...card,
      if (role == 'seller' || role == 'buyer')
        'role': role
      else if (raw['is_seller'] is bool)
        'role': raw['is_seller'] == true ? 'seller' : 'buyer'
      else if (peer != null && sellerId != null)
        'role': sellerId == peer ? 'buyer' : 'seller'
      else if (sale is Fields && sale['can_request'] == true)
        'role': 'seller'
      else if (sale is Fields && sale['can_confirm'] == true)
        'role': 'buyer',
      if (sale is Fields && sale['status'] == 'confirmed') 'is_sold': true,
    };
  }

  add(details['listing']);
  add(details['last_shared_listing']);
  add(details['last_opened_listing']);
  if (details['listings'] case final List rows) {
    for (final row in rows) {
      add(row);
    }
  }
  return cards;
}

List<SaleItem> conversationItems(Fields details) {
  return [
    for (final entry in conversationListings(details).entries)
      (
        id: entry.key,
        role: entry.value['role']?.toString(),
        sold: entry.value['is_sold'] == true || entry.value['status'] == 'sold',
        title: entry.value['title'] as String,
        price: entry.value['price_display']?.toString(),
      ),
  ];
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
