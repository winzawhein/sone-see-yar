import 'package:sone_see_yar/shared/models/payload.dart';
import 'package:sone_see_yar/core/network/api_endpoints.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';

import '../../domain/repositories/dashboard_repository.dart';

class DashboardRepositoryImpl implements DashboardRepository {
  const DashboardRepositoryImpl(this.remote);
  final RemoteSource remote;
  @override
  Future<Payload> stats(String listing, {Fields query = const {}}) => remote
      .send(ApiEndpoint.dashboardStats, segments: [listing], query: query);
  @override
  Future<Payload> overview({Fields query = const {}}) =>
      remote.send(ApiEndpoint.dashboardOverview, segments: [], query: query);
}
