abstract final class NotificationTypes {
  static const listingRemoved = 'listing.removed';
  static const listingExpiring = 'listing.expiring';
  static const listingExpired = 'listing.expired';
  static const featuredStarted = 'featured.started';
  static const featuredEnded = 'featured.ended';
  static const orderPaid = 'order.paid';
  static const orderRejected = 'order.rejected';
  static const announcement = 'announcement';
  static const accountSuspended = 'account.suspended';
  static const chatMessage = 'chat.message';

  static bool isOrder(String? type) =>
      type == orderPaid || type == orderRejected;
  static bool isFeatured(String? type) =>
      type == featuredStarted || type == featuredEnded;
  static bool isListing(String? type) => type?.startsWith('listing.') ?? false;
}

class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    this.targetId,
    this.url,
    this.isRead = false,
    this.readAt,
    this.createdAt,
  });

  final String id;
  final String type;
  final String title;
  final String body;

  /// `data.id` — listing or order target ID.
  final String? targetId;

  /// `data.url` — announcement link.
  final String? url;
  final bool isRead;
  final DateTime? readAt;
  final DateTime? createdAt;

  NotificationItem copyWith({
    bool? isRead,
    DateTime? readAt,
    String? title,
    String? body,
  }) => NotificationItem(
    id: id,
    type: type,
    title: title ?? this.title,
    body: body ?? this.body,
    targetId: targetId,
    url: url,
    isRead: isRead ?? this.isRead,
    readAt: readAt ?? this.readAt,
    createdAt: createdAt,
  );
}
