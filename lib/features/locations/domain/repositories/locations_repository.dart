import 'package:sone_see_yar/shared/models/payload.dart';

abstract interface class LocationsRepository {
  Future<Payload> regions({Fields query = const {}});
  Future<Payload> search({Fields query = const {}});
}
