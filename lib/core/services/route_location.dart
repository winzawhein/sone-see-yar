import 'package:flutter_riverpod/flutter_riverpod.dart';

class RouteLocation {
  String value = '/';
}

final routeLocationProvider = Provider<RouteLocation>((ref) => RouteLocation());
