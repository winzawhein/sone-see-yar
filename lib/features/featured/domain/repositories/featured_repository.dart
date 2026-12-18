import 'package:sone_see_yar/shared/models/payload.dart';

abstract interface class FeaturedRepository {
  Future<Payload> packages({Fields query = const {}});
  Future<Payload> promote(String listing, {Fields body = const {}});
  Future<Payload> mine({Fields query = const {}});
  Future<Payload> offer({Fields query = const {}});
}
