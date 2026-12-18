import 'package:sone_see_yar/shared/models/payload.dart';

abstract interface class SystemRepository {
  Future<Payload> configuration({Fields query = const {}});
}
