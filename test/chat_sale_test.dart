import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sone_see_yar/app/theme/app_theme.dart';
import 'package:sone_see_yar/core/services/session.dart';
import 'package:sone_see_yar/core/storage/snapshots.dart';
import 'package:sone_see_yar/features/chat/application/controllers/chat_controller.dart';
import 'package:sone_see_yar/features/sales/application/providers/sales_providers.dart';
import 'package:sone_see_yar/features/sales/domain/repositories/sales_repository.dart';
import 'package:sone_see_yar/features/sales/presentation/widgets/chat_sale_panel.dart';
import 'package:sone_see_yar/shared/models/payload.dart';

class _Sales implements SalesRepository {
  _Sales(this.buyer);
  final bool buyer;
  final calls = <String>[];
  @override
  Future<Payload> status(
    String conversationId, {
    Fields query = const {},
  }) async {
    calls.add('GET $conversationId ${query['listing_id']}');
    return Payload({
      'status': buyer ? 'pending' : null,
      'can_request': !buyer,
      'can_confirm': buyer,
    });
  }

  @override
  Future<Payload> request(
    String conversationId, {
    Fields body = const {},
  }) async {
    calls.add('request $conversationId ${body['listing_id']}');
    return const Payload({'status': 'pending'});
  }

  @override
  Future<Payload> confirm(String conversation, {Fields body = const {}}) async {
    calls.add('confirm $conversation ${body['listing_id']}');
    return const Payload({'status': 'confirmed', 'points_awarded': 10});
  }
}

void main() {
  for (final buyer in [false, true]) {
    testWidgets(
      'Explicit listing selection and ${buyer ? "buyer confirmation" : "seller request"}',
      (tester) async {
        final repo = _Sales(buyer);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sessionTokenProvider.overrideWithValue('test'),
              onlineProvider.overrideWith((_) => Stream.value(true)),
              threadProvider.overrideWith((ref, id) => const Stream.empty()),
              salesRepositoryProvider.overrideWithValue(repo),
            ],
            child: MaterialApp(
              theme: buyer ? appDarkTheme : appTheme,
              home: const Scaffold(
                body: ChatSalePanel(
                  chat: 'C',
                  details: {
                    'last_shared_listing': {'id': 'A', 'title': 'Table'},
                    'listings': [
                      {
                        'role': 'buyer',
                        'listing': {'id': 'A', 'title': 'Table'},
                      },
                      {
                        'role': 'seller',
                        'listing': {
                          'id': 'B',
                          'title': 'Chair',
                          'price_display': '35,000 MMK',
                        },
                      },
                    ],
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(repo.calls, isEmpty);
        await tester.tap(find.text('Choose'));
        await tester.pumpAndSettle();
        expect(find.text('Buying (1)'), findsOneWidget);
        expect(find.text('Selling (1)'), findsOneWidget);
        await tester.tap(find.text('Chair'));
        await tester.pumpAndSettle();
        expect(repo.calls, ['GET C B']);
        final action = find.text(
          buyer ? 'Confirm purchase' : 'Request sale confirmation',
        );
        await tester.tap(action);
        await tester.pumpAndSettle();
        expect(find.textContaining('35,000 MMK'), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(repo.calls, ['GET C B']);
        await tester.tap(action);
        await tester.pumpAndSettle();
        await tester.tap(find.text(buyer ? 'Confirm' : 'Request'));
        await tester.pumpAndSettle();
        expect(repo.calls, ['GET C B', buyer ? 'confirm C B' : 'request C B']);
        expect(
          find.text(
            buyer ? 'Purchase confirmed' : 'Awaiting buyer confirmation',
          ),
          findsOneWidget,
        );
        if (buyer) expect(find.text('+10 points'), findsOneWidget);
      },
    );
  }
}
