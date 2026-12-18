typedef Fields = Map<String, dynamic>;
typedef Upload = ({String name, List<int> bytes});

class Payload {
  const Payload(this.data, {this.meta = const {}, this.message});
  final Object? data;
  final Fields meta;
  final String? message;
  Fields get object => data as Fields;
  Iterable<Fields> get rows => (data as List).cast<Fields>();
}

typedef StreamUpload = ({
  String name,
  int length,
  Stream<List<int>> Function() open,
});
