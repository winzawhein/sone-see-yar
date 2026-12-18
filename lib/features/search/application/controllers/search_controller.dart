import 'package:flutter_riverpod/flutter_riverpod.dart';

final searchTermProvider = NotifierProvider<SearchTerm, String>(SearchTerm.new);

class SearchTerm extends Notifier<String> {
  @override
  String build() => '';
  void submit(String term) => state = term.trim();
}
