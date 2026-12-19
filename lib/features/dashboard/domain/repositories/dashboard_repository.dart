import 'package:sone_see_yar/shared/models/payload.dart';

import '../entities/dashboard.dart';

abstract interface class DashboardRepository {
  Future<Payload> stats(String listing, {Fields query = const {}});
  Future<Payload> overview({Fields query = const {}});
}

extension DashboardRepositoryTyped on DashboardRepository {
  Future<DashboardSummary> fetchDashboard() async {
    final payload = await overview();
    return DashboardSummary.fromJson(payload.data);
  }

  Future<ListingStats> fetchListingStats(String listingId) async {
    final payload = await stats(listingId);
    return ListingStats.fromJson(payload.data);
  }
}
