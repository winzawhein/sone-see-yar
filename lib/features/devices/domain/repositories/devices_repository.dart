import 'package:sone_see_yar/shared/models/payload.dart';

import '../entities/device.dart';

abstract interface class DevicesRepository {
  Future<Payload> mine({Fields query = const {}});
  Future<Payload> register({Fields body = const {}});
  Future<Payload> remove(String id, {Fields body = const {}});
}

extension DevicesRepositoryTyped on DevicesRepository {
  Future<List<Device>> fetchDevices() async {
    final payload = await mine();
    return [for (final row in payload.rows) Device.fromJson(row)];
  }

  Future<String?> removeDevice(String id) async {
    final payload = await remove(id);
    return payload.message;
  }
}
