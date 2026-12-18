import 'package:sone_see_yar/shared/models/payload.dart';

abstract interface class SearchRepository {
  Future<Payload> find({Fields query = const {}});
}
