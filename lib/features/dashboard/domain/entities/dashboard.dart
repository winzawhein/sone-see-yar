import '../../../../core/utils/date_format.dart';
import '../../../../core/utils/dto_parse.dart';
import '../../../../shared/models/payload.dart';

class DashboardStatsPeriod {
  const DashboardStatsPeriod({
    required this.views,
    required this.inquiries,
    this.viewsChangePercent,
    this.inquiriesChangePercent,
  });

  final int views;
  final int inquiries;
  final double? viewsChangePercent;
  final double? inquiriesChangePercent;

  static DashboardStatsPeriod fromJson(Object? raw) {
    final map = asMap(raw, 'stats period');
    return DashboardStatsPeriod(
      views: asOptionalInt(map, 'views') ?? 0,
      inquiries: asOptionalInt(map, 'inquiries') ?? 0,
      viewsChangePercent: asOptionalNum(map, 'views_change_percent'),
      inquiriesChangePercent: asOptionalNum(map, 'inquiries_change_percent'),
    );
  }
}

class DashboardStats {
  const DashboardStats({
    required this.last7Days,
    required this.last30Days,
    required this.allTime,
  });

  final DashboardStatsPeriod last7Days;
  final DashboardStatsPeriod last30Days;
  final DashboardStatsPeriod allTime;

  static DashboardStats fromJson(Object? raw) {
    final map = asMap(raw, 'dashboard stats');
    return DashboardStats(
      last7Days: DashboardStatsPeriod.fromJson(map['last_7_days']),
      last30Days: DashboardStatsPeriod.fromJson(map['last_30_days']),
      allTime: DashboardStatsPeriod.fromJson(map['all_time']),
    );
  }
}

class DashboardChartPoint {
  const DashboardChartPoint({
    required this.date,
    required this.views,
    required this.inquiries,
  });

  final DateTime? date;
  final int views;
  final int inquiries;

  static DashboardChartPoint fromJson(Object? raw) {
    final map = asMap(raw, 'chart point');
    return DashboardChartPoint(
      date: parseDateOnly(asOptionalString(map, 'date')),
      views: asOptionalInt(map, 'views') ?? 0,
      inquiries: asOptionalInt(map, 'inquiries') ?? 0,
    );
  }
}

class DashboardListingRow {
  const DashboardListingRow({
    required this.id,
    required this.title,
    required this.status,
    required this.statusLabel,
    required this.viewsCount,
    required this.inquiriesCount,
    required this.favoritesCount,
    required this.viewsLast30Days,
    required this.inquiriesLast30Days,
    required this.isFeatured,
    this.featuredUntil,
  });

  final String id;
  final String title;
  final String status;
  final String statusLabel;
  final int viewsCount;
  final int inquiriesCount;
  final int favoritesCount;
  final int viewsLast30Days;
  final int inquiriesLast30Days;
  final bool isFeatured;
  final DateTime? featuredUntil;

  static DashboardListingRow fromJson(Object? raw) {
    final map = asMap(raw, 'dashboard listing');
    return DashboardListingRow(
      id: asString(map, 'id', label: 'dashboard listing'),
      title: asOptionalString(map, 'title') ?? '',
      status: asOptionalString(map, 'status') ?? '',
      statusLabel: asOptionalString(map, 'status_label') ?? '',
      viewsCount: asOptionalInt(map, 'views_count') ?? 0,
      inquiriesCount: asOptionalInt(map, 'inquiries_count') ?? 0,
      favoritesCount: asOptionalInt(map, 'favorites_count') ?? 0,
      viewsLast30Days: asOptionalInt(map, 'views_last_30_days') ?? 0,
      inquiriesLast30Days: asOptionalInt(map, 'inquiries_last_30_days') ?? 0,
      isFeatured: asBool(map, 'is_featured'),
      featuredUntil: asOptionalDate(map, 'featured_until'),
    );
  }
}

class DashboardSummary {
  const DashboardSummary({
    required this.statsEnabled,
    required this.chartsEnabled,
    required this.listingsByStatus,
    required this.chatConversations,
    required this.chatUnreadMessages,
    required this.pendingAwaitingPayment,
    required this.pendingUnderReview,
    required this.stats,
    required this.listings,
    required this.chart,
  });

  final bool statsEnabled;
  final bool chartsEnabled;
  final Map<String, int> listingsByStatus;
  final int chatConversations;
  final int chatUnreadMessages;
  final int pendingAwaitingPayment;
  final int pendingUnderReview;
  final DashboardStats stats;
  final List<DashboardListingRow> listings;
  final List<DashboardChartPoint> chart;

  int get pendingOrdersTotal =>
      pendingAwaitingPayment + pendingUnderReview;

  static DashboardSummary fromJson(Object? raw) {
    final map = asMap(raw, 'dashboard');
    final features = map['features'] is Fields
        ? map['features'] as Fields
        : const <String, dynamic>{};
    final byStatusRaw = map['listings_by_status'] is Fields
        ? map['listings_by_status'] as Fields
        : const <String, dynamic>{};
    final chat = map['chat'] is Fields
        ? map['chat'] as Fields
        : const <String, dynamic>{};
    final pending = map['pending_orders'] is Fields
        ? map['pending_orders'] as Fields
        : const <String, dynamic>{};
    return DashboardSummary(
      statsEnabled: asBool(features, 'stats', fallback: true),
      chartsEnabled: asBool(features, 'charts', fallback: true),
      listingsByStatus: {
        for (final key in const [
          'active',
          'expired',
          'sold',
          'inactive',
          'removed',
        ])
          key: asOptionalInt(byStatusRaw, key) ?? 0,
      },
      chatConversations: asOptionalInt(chat, 'conversations') ?? 0,
      chatUnreadMessages: asOptionalInt(chat, 'unread_messages') ?? 0,
      pendingAwaitingPayment: asOptionalInt(pending, 'awaiting_payment') ?? 0,
      pendingUnderReview: asOptionalInt(pending, 'under_review') ?? 0,
      stats: DashboardStats.fromJson(map['stats']),
      listings: asMapList(map['listings'], 'dashboard listings')
          .map(DashboardListingRow.fromJson)
          .toList(),
      chart: asMapList(map['chart'], 'dashboard chart')
          .map(DashboardChartPoint.fromJson)
          .toList(),
    );
  }
}

class ListingStats {
  const ListingStats({required this.row, required this.chart});
  final DashboardListingRow row;
  final List<DashboardChartPoint> chart;

  static ListingStats fromJson(Object? raw) {
    final map = asMap(raw, 'listing stats');
    return ListingStats(
      row: DashboardListingRow.fromJson(map),
      chart: asMapList(map['chart'], 'listing chart')
          .map(DashboardChartPoint.fromJson)
          .toList(),
    );
  }
}
