import 'package:flutter_riverpod/flutter_riverpod.dart';

class CategoryFilter extends Notifier<String?> {
  @override
  String? build() => null;
  void select(String? slug) => state = slug;
}
