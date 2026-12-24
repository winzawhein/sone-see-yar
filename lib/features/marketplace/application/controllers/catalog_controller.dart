import 'package:flutter_riverpod/flutter_riverpod.dart';

class CategoryFilter extends Notifier<String?> {
  CategoryFilter([this.initial]);
  final String? initial;

  @override
  String? build() => initial;
  void select(String? slug) => state = slug;
}
