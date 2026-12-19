import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/extensions/payload_summary.dart';

import '../../domain/entities/dashboard.dart';
import '../../domain/repositories/dashboard_repository.dart';
import '../providers/dashboard_providers.dart';

/// Legacy summary provider kept for older pages/invalidation targets.
final dashboardOverviewProvider = FutureProvider.autoDispose((ref) async {
  final result = await ref.watch(dashboardRepositoryProvider).overview();
  return result.metrics();
}, retry: (_, _) => null);

final dashboardControllerProvider =
    FutureProvider.autoDispose<DashboardSummary>((ref) async {
      return ref.watch(dashboardRepositoryProvider).fetchDashboard();
    }, retry: (_, _) => null);

final listingStatsProvider = FutureProvider.autoDispose
    .family<ListingStats, String>((ref, listingId) async {
      return ref
          .watch(dashboardRepositoryProvider)
          .fetchListingStats(listingId);
    }, retry: (_, _) => null);
