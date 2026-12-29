import '../../../../core/utils/dto_parse.dart';
import '../../../../shared/models/payload.dart';

class StaticPage {
  const StaticPage({
    required this.slug,
    required this.title,
    required this.content,
    this.metaDescription,
    this.updatedAt,
  });

  final String slug;
  final String title;
  final String content;
  final String? metaDescription;
  final DateTime? updatedAt;

  static StaticPage fromJson(Object? raw) {
    final map = asMap(raw, 'static page');
    return StaticPage(
      slug: asString(map, 'slug', label: 'static page'),
      title: asString(map, 'title', label: 'static page'),
      content: asString(map, 'content', label: 'static page'),
      metaDescription: asOptionalString(map, 'meta_description'),
      updatedAt: asOptionalDate(map, 'updated_at'),
    );
  }
}

class AppFeatures {
  const AppFeatures({
    this.chatEnabled = true,
    this.billingEnabled = false,
    this.requireLoginToCall = true,
  });
  final bool chatEnabled;
  final bool billingEnabled;
  final bool requireLoginToCall;
}

class AppSupport {
  const AppSupport({this.phone, this.email, this.facebookUrl});
  final String? phone;
  final String? email;
  final String? facebookUrl;
}

class AppLinks {
  const AppLinks({this.termsUrl, this.privacyUrl, this.accountDeletionUrl});
  final String? termsUrl;
  final String? privacyUrl;
  final String? accountDeletionUrl;
}

class UploadConfig {
  const UploadConfig({
    this.maxListingImages = 10,
    this.maxImageSizeKb = 10240,
    this.allowedImageTypes = const ['jpg', 'jpeg', 'png', 'webp', 'heic'],
  });
  final int maxListingImages;
  final int maxImageSizeKb;
  final List<String> allowedImageTypes;
}

class AppMaintenance {
  const AppMaintenance({this.enabled = false, this.message, this.endsAt});
  final bool enabled;
  final String? message;
  final DateTime? endsAt;
}

class AuthenticationConfig {
  const AuthenticationConfig({
    this.phoneEnabled = false,
    this.emailEnabled = true,
    this.googleEnabled = false,
  });

  final bool phoneEnabled;
  final bool emailEnabled;
  final bool googleEnabled;

  bool get hasPasswordLogin => phoneEnabled || emailEnabled;
  bool get hasAnyMethod => hasPasswordLogin || googleEnabled;
}

DateTime? _optionalDate(Object? raw) {
  if (raw is! String || raw.trim().isEmpty) return null;
  return DateTime.tryParse(raw.trim());
}

class AppConfig {
  const AppConfig({
    this.appName = 'Sone See Yar',
    this.logoUrl,
    this.maintenance = const AppMaintenance(),
    this.features = const AppFeatures(),
    this.authentication = const AuthenticationConfig(),
    this.support = const AppSupport(),
    this.links = const AppLinks(),
    this.uploads = const UploadConfig(),
  });

  final String appName;
  final String? logoUrl;
  final AppMaintenance maintenance;
  final AppFeatures features;
  final AuthenticationConfig authentication;
  final AppSupport support;
  final AppLinks links;
  final UploadConfig uploads;

  static AppConfig fromJson(Object? raw) {
    final map = asMap(raw, 'config');
    final app = map['app'] is Fields
        ? map['app'] as Fields
        : const <String, dynamic>{};
    final maintenance = map['maintenance'] is Fields
        ? map['maintenance'] as Fields
        : const <String, dynamic>{};
    final features = map['features'] is Fields
        ? map['features'] as Fields
        : const <String, dynamic>{};
    final authentication = map['authentication'] is Fields
        ? map['authentication'] as Fields
        : const <String, dynamic>{};
    final support = map['support'] is Fields
        ? map['support'] as Fields
        : const <String, dynamic>{};
    final links = map['links'] is Fields
        ? map['links'] as Fields
        : const <String, dynamic>{};
    final uploads = map['uploads'] is Fields
        ? map['uploads'] as Fields
        : const <String, dynamic>{};
    final allowed = uploads['allowed_image_types'];
    return AppConfig(
      appName: asOptionalString(app, 'name') ?? 'Sone See Yar',
      logoUrl: asOptionalString(app, 'logo_url'),
      maintenance: AppMaintenance(
        enabled: asBool(maintenance, 'enabled', fallback: false),
        message: asOptionalString(maintenance, 'message'),
        endsAt: _optionalDate(maintenance['ends_at']),
      ),
      features: AppFeatures(
        chatEnabled: asBool(features, 'chat_enabled', fallback: true),
        billingEnabled: asBool(features, 'billing_enabled', fallback: false),
        requireLoginToCall: asBool(
          features,
          'require_login_to_call',
          fallback: true,
        ),
      ),
      authentication: AuthenticationConfig(
        phoneEnabled: asBool(authentication, 'phone_enabled', fallback: false),
        emailEnabled: asBool(authentication, 'email_enabled', fallback: true),
        googleEnabled: asBool(
          authentication,
          'google_enabled',
          fallback: false,
        ),
      ),
      support: AppSupport(
        phone: asOptionalString(support, 'phone'),
        email: asOptionalString(support, 'email'),
        facebookUrl: asOptionalString(support, 'facebook_url'),
      ),
      links: AppLinks(
        termsUrl: asOptionalString(links, 'terms_url'),
        privacyUrl: asOptionalString(links, 'privacy_url'),
        accountDeletionUrl: asOptionalString(links, 'account_deletion_url'),
      ),
      uploads: UploadConfig(
        maxListingImages: asOptionalInt(uploads, 'max_listing_images') ?? 10,
        maxImageSizeKb: asOptionalInt(uploads, 'max_image_size_kb') ?? 10240,
        allowedImageTypes: allowed is List
            ? [
                for (final item in allowed)
                  if (item is String) item.toLowerCase(),
              ]
            : const ['jpg', 'jpeg', 'png', 'webp', 'heic'],
      ),
    );
  }
}
