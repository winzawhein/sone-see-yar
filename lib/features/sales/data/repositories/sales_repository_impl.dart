import 'package:sone_see_yar/shared/models/payload.dart';
import 'package:sone_see_yar/core/network/api_endpoints.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';

import '../../domain/repositories/sales_repository.dart';

class SalesRepositoryImpl implements SalesRepository {
  const SalesRepositoryImpl(this.remote);
  final RemoteSource remote;
  @override
  Future<Payload> status(String conversationId, {Fields query = const {}}) =>
      remote.send(
        ApiEndpoint.salesStatus,
        segments: [conversationId],
        query: query,
      );
  @override
  Future<Payload> request(String conversationId, {Fields body = const {}}) =>
      remote.send(
        ApiEndpoint.salesRequest,
        segments: [conversationId],
        body: body,
      );
  @override
  Future<Payload> confirm(String conversation, {Fields body = const {}}) =>
      remote.send(
        ApiEndpoint.salesConfirm,
        segments: [conversation],
        body: body,
      );
}
