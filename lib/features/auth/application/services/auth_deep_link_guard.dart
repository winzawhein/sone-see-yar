bool isAuthPath(String path) =>
    path == '/login' || path == '/register' || path == '/forgot-password';

/// Validates a `next` target for post-login/register redirects.
///
/// Returns the normalized internal path + query when safe, otherwise null.
String? safeNext(String? raw) {
  if (raw == null) return null;
  final value = raw.trim();
  if (value.isEmpty) return null;
  if (!value.startsWith('/') || value.startsWith('//')) return null;
  if (value.contains('\\') || value.contains('/../') || value.endsWith('/..') ||
      value.contains('/./') || value.endsWith('/.')) {
    return null;
  }
  final uri = Uri.tryParse(value);
  if (uri == null ||
      uri.hasScheme ||
      uri.hasAuthority ||
      uri.userInfo.isNotEmpty ||
      uri.path.isEmpty) {
    return null;
  }
  if (!_isAllowedPath(uri.path)) return null;
  return uri.hasQuery ? '${uri.path}?${uri.query}' : uri.path;
}

bool _isAllowedPath(String path) {
  if (isAuthPath(path)) return false;
  const exact = {
    '/',
    '/home',
    '/favorites',
    '/alerts',
    '/notifications',
    '/profile',
    '/settings',
    '/sell',
    '/publish',
    '/chat',
    '/messages',
    '/search',
    '/results',
    '/menu',
    '/categories',
    '/locations',
    '/listings',
    '/system',
    '/orders',
    '/devices',
    '/dashboard',
    '/shop',
    '/featured',
    '/my_listings',
    '/pages',
  };
  if (exact.contains(path)) return true;
  const prefixes = [
    '/profile/',
    '/alerts/',
    '/chat/',
    '/messages/',
    '/listings/',
    '/shops/',
    '/pages/',
    '/sellers/',
    '/sales/',
  ];
  return prefixes.any((prefix) => path.startsWith(prefix) && path.length > prefix.length);
}

bool isPrivatePath(String location) {
  final uri = Uri.tryParse(location);
  if (uri == null) return false;
  final path = uri.path;
  if (path == '/publish' || path == '/sell') return true;
  if (path.startsWith('/profile/') && path.length > '/profile/'.length) {
    return true;
  }
  if (path == '/favorites' ||
      path == '/alerts' ||
      path.startsWith('/alerts/') ||
      path == '/notifications' ||
      path == '/settings' ||
      path == '/my_listings' ||
      path == '/orders' ||
      path.startsWith('/orders/') ||
      path == '/devices' ||
      path == '/dashboard' ||
      path == '/shop' ||
      path == '/featured') {
    return true;
  }
  if (path == '/chat' ||
      path.startsWith('/chat/') ||
      path == '/messages' ||
      path.startsWith('/messages/')) {
    return true;
  }
  if (path.startsWith('/sellers/') || path.startsWith('/sales/')) return true;
  return false;
}
