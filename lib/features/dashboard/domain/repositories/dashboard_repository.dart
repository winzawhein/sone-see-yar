import 'package:sone_see_yar/shared/models/payload.dart';

abstract interface class DashboardRepository {
  Future<Payload> stats(String listing, {Fields query = const {}});
  Future<Payload> overview({Fields query = const {}});
}
