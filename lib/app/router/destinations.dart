import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/categories/presentation/pages/categories_page.dart';
import '../../features/locations/presentation/pages/locations_page.dart';
import '../../features/listings/presentation/pages/listings_page.dart';
import '../../features/pages/presentation/pages/pages_page.dart';
import '../../features/system/presentation/pages/system_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/favorites/presentation/pages/favorites_page.dart';
import '../../features/my_listings/presentation/pages/my_listings_page.dart';
import '../../features/chat/presentation/pages/chat_page.dart';
import '../../features/notifications/presentation/pages/notifications_page.dart';
import '../../features/orders/presentation/pages/orders_page.dart';
import '../../features/shop/presentation/pages/shop_page.dart';
import '../../features/devices/presentation/pages/devices_page.dart';
import '../../features/featured/presentation/pages/featured_page.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../../features/sellers/presentation/pages/sellers_page.dart';
import '../../features/sales/presentation/pages/sales_page.dart';

class Destination {
  const Destination(
    this.path,
    this.en,
    this.my,
    this.icon,
    this.private,
    this.page,
  );
  final String path, en, my;
  final IconData icon;
  final bool private;
  final Widget Function(String, String?) page;
  String label(BuildContext context) => context.tr(en, my);
}

final destinations = [
  Destination(
    '/home',
    'Discover',
    'ရှာဖွေပါ',
    Icons.explore,
    false,
    (title, id) => HomePage(title: title),
  ),
  Destination(
    '/categories',
    'Categories',
    'အမျိုးအစားများ',
    Icons.grid_view,
    false,
    (title, id) => CategoriesPage(title: title),
  ),
  Destination(
    '/locations',
    'Regions',
    'တိုင်းနှင့်ပြည်နယ်များ',
    Icons.map_outlined,
    false,
    (title, id) => LocationsPage(title: title),
  ),
  Destination(
    '/listings',
    'Featured listings',
    'အထူးကြော်ငြာများ',
    Icons.stars_outlined,
    false,
    (title, id) => ListingsPage(title: title),
  ),
  Destination(
    '/pages',
    'Privacy policy',
    'ကိုယ်ရေးအချက်အလက် မူဝါဒ',
    Icons.policy_outlined,
    false,
    (title, id) => PagesPage(title: title),
  ),
  Destination(
    '/system',
    'App information',
    'အက်ပ်အကြောင်း',
    Icons.info_outline,
    false,
    (title, id) => SystemPage(title: title),
  ),
  Destination(
    '/profile',
    'My profile',
    'ကိုယ်ရေးအချက်အလက်',
    Icons.person_outline,
    true,
    (title, id) => ProfilePage(title: title),
  ),
  Destination(
    '/favorites',
    'Favorites',
    'အကြိုက်ဆုံးများ',
    Icons.favorite_border,
    true,
    (title, id) => FavoritesPage(title: title),
  ),
  Destination(
    '/my_listings',
    'My listings',
    'ကျွန်ုပ်၏ကြော်ငြာများ',
    Icons.inventory_2_outlined,
    true,
    (title, id) => MyListingsPage(title: title),
  ),
  Destination(
    '/chat',
    'Messages',
    'မက်ဆေ့ချ်များ',
    Icons.chat_outlined,
    true,
    (title, id) => ChatPage(title: title),
  ),
  Destination(
    '/notifications',
    'Notifications',
    'အသိပေးချက်များ',
    Icons.notifications_none,
    true,
    (title, id) => NotificationsPage(title: title),
  ),
  Destination(
    '/orders',
    'Orders',
    'အော်ဒါများ',
    Icons.receipt_long,
    true,
    (title, id) => OrdersPage(title: title),
  ),
  Destination(
    '/shop',
    'My shop',
    'ကျွန်ုပ်၏ဆိုင်',
    Icons.storefront,
    true,
    (title, id) => ShopPage(title: title),
  ),
  Destination(
    '/devices',
    'Devices',
    'စက်များ',
    Icons.devices,
    true,
    (title, id) => DevicesPage(title: title),
  ),
  Destination(
    '/featured',
    'My promotions',
    'အထူးကြော်ငြာများ',
    Icons.campaign_outlined,
    true,
    (title, id) => FeaturedPage(title: title),
  ),
  Destination(
    '/dashboard',
    'Dashboard',
    'အနှစ်ချုပ်',
    Icons.analytics_outlined,
    true,
    (title, id) => DashboardPage(title: title),
  ),
  Destination(
    '/settings',
    'Notification settings',
    'အသိပေးချက် ဆက်တင်များ',
    Icons.settings_outlined,
    true,
    (title, id) => SettingsPage(title: title),
  ),
  Destination(
    '/sellers/:id',
    'Seller',
    'ရောင်းသူ',
    Icons.person_outline,
    true,
    (title, id) => SellersPage(title: title, id: id!),
  ),
  Destination(
    '/sales/:id',
    'Sale',
    'အရောင်း',
    Icons.sell_outlined,
    true,
    (title, id) => SalesPage(title: title, id: id!),
  ),
];
