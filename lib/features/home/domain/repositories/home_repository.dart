import 'package:sone_see_yar/shared/models/payload.dart';

abstract interface class HomeRepository {
  Future<Payload> feed({Fields query = const {}});
}
