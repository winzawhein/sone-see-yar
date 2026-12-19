import 'package:url_launcher/url_launcher.dart';

abstract interface class UrlLauncherService {
  /// Opens an external `https://` URL. Returns false when unavailable.
  Future<bool> openExternal(String url);
}

class UrlLauncherServiceImpl implements UrlLauncherService {
  const UrlLauncherServiceImpl();

  @override
  Future<bool> openExternal(String url) async {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return false;
    }
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}

class NoopUrlLauncherService implements UrlLauncherService {
  const NoopUrlLauncherService();

  @override
  Future<bool> openExternal(String url) async => false;
}
