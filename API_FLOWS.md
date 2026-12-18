# API v1 flow inventory

[API documentation](https://www.soneseeyar.com/docs) · Paths are relative to /api/v1/. Each link opens its domain interface. All 88 operations have request builders. See README for UI and live test coverage.

## System

Method | Path | Access | Repository method
--- | --- | --- | ---
GET | `config` | Public | [`system.configuration`](lib/features/system/domain/repositories/system_repository.dart)
GET | `categories` | Public | [`categories.all`](lib/features/categories/domain/repositories/categories_repository.dart)
GET | `categories/{id}` | Public | [`categories.details`](lib/features/categories/domain/repositories/categories_repository.dart)
GET | `regions` | Public | [`locations.regions`](lib/features/locations/domain/repositories/locations_repository.dart)
GET | `locations/search` | Public | [`locations.search`](lib/features/locations/domain/repositories/locations_repository.dart)
GET | `home` | Public | [`home.feed`](lib/features/home/domain/repositories/home_repository.dart)

## Listings

Method | Path | Access | Repository method
--- | --- | --- | ---
GET | `listings` | Public | [`search.find`](lib/features/search/domain/repositories/search_repository.dart)
GET | `listings/featured` | Public | [`listings.featured`](lib/features/listings/domain/repositories/listings_repository.dart)
GET | `listings/{id}` | Public | [`listings.details`](lib/features/listings/domain/repositories/listings_repository.dart)
GET | `listings/{listing}/similar` | Public | [`listings.similar`](lib/features/listings/domain/repositories/listings_repository.dart)
POST | `listings/{listing}/contact` | Bearer | [`listings.contact`](lib/features/listings/domain/repositories/listings_repository.dart)
GET | `sellers/{id}` | Public | [`sellers.details`](lib/features/sellers/domain/repositories/sellers_repository.dart)
GET | `sellers/{seller}/listings` | Public | [`sellers.listings`](lib/features/sellers/domain/repositories/sellers_repository.dart)
GET | `shops/{id}` | Public | [`shop.details`](lib/features/shop/domain/repositories/shop_repository.dart)
GET | `shops/{shop}/listings` | Public | [`shop.listings`](lib/features/shop/domain/repositories/shop_repository.dart)
POST | `listings/{listing}/favorite` | Bearer | [`favorites.add`](lib/features/favorites/domain/repositories/favorites_repository.dart)
DELETE | `listings/{listing}/favorite` | Bearer | [`favorites.remove`](lib/features/favorites/domain/repositories/favorites_repository.dart)
GET | `me/favorites` | Bearer | [`favorites.mine`](lib/features/favorites/domain/repositories/favorites_repository.dart)

## Authentication

Method | Path | Access | Repository method
--- | --- | --- | ---
POST | `auth/register/send-otp` | Public | [`auth.sendRegistrationOtp`](lib/features/auth/domain/repositories/auth_repository.dart)
POST | `auth/register/verify-otp` | Public | [`auth.verifyRegistrationOtp`](lib/features/auth/domain/repositories/auth_repository.dart)
POST | `auth/register` | Public | [`auth.register`](lib/features/auth/domain/repositories/auth_repository.dart)
POST | `auth/login` | Public | [`auth.login`](lib/features/auth/domain/repositories/auth_repository.dart)
POST | `auth/password/send-otp` | Public | [`auth.sendResetOtp`](lib/features/auth/domain/repositories/auth_repository.dart)
POST | `auth/password/verify-otp` | Public | [`auth.verifyResetOtp`](lib/features/auth/domain/repositories/auth_repository.dart)
POST | `auth/password/reset` | Public | [`auth.resetPassword`](lib/features/auth/domain/repositories/auth_repository.dart)
POST | `auth/logout` | Bearer | [`auth.logout`](lib/features/auth/domain/repositories/auth_repository.dart)
POST | `auth/logout-all` | Bearer | [`auth.logoutAll`](lib/features/auth/domain/repositories/auth_repository.dart)

## Current User

Method | Path | Access | Repository method
--- | --- | --- | ---
GET | `me` | Bearer | [`profile.me`](lib/features/profile/domain/repositories/profile_repository.dart)
PATCH | `me` | Bearer | [`profile.update`](lib/features/profile/domain/repositories/profile_repository.dart)
DELETE | `me` | Bearer | [`profile.deleteAccount`](lib/features/profile/domain/repositories/profile_repository.dart)
PUT | `me/password` | Bearer | [`profile.changePassword`](lib/features/profile/domain/repositories/profile_repository.dart)
POST | `me/phone/send-otp` | Bearer | [`profile.sendPhoneOtp`](lib/features/profile/domain/repositories/profile_repository.dart)
POST | `me/phone/verify` | Bearer | [`profile.verifyPhone`](lib/features/profile/domain/repositories/profile_repository.dart)
POST | `me/avatar` | Bearer | [`profile.uploadAvatar`](lib/features/profile/domain/repositories/profile_repository.dart)
GET | `me/devices` | Bearer | [`devices.mine`](lib/features/devices/domain/repositories/devices_repository.dart)
POST | `me/devices` | Bearer | [`devices.register`](lib/features/devices/domain/repositories/devices_repository.dart)
DELETE | `me/devices/{id}` | Bearer | [`devices.remove`](lib/features/devices/domain/repositories/devices_repository.dart)

## My Listings

Method | Path | Access | Repository method
--- | --- | --- | ---
GET | `me/listings` | Bearer | [`my_listings.mine`](lib/features/my_listings/domain/repositories/my_listings_repository.dart)
POST | `me/listings/publish` | Bearer | [`my_listings.publish`](lib/features/my_listings/domain/repositories/my_listings_repository.dart)
GET | `me/listings/{id}` | Bearer | [`my_listings.details`](lib/features/my_listings/domain/repositories/my_listings_repository.dart)
PATCH | `me/listings/{id}` | Bearer | [`my_listings.update`](lib/features/my_listings/domain/repositories/my_listings_repository.dart)
DELETE | `me/listings/{id}` | Bearer | [`my_listings.remove`](lib/features/my_listings/domain/repositories/my_listings_repository.dart)
POST | `me/listings/{listing_id}/images` | Bearer | [`my_listings.uploadImage`](lib/features/my_listings/domain/repositories/my_listings_repository.dart)
PUT | `me/listings/{listing}/images/order` | Bearer | [`my_listings.reorderImages`](lib/features/my_listings/domain/repositories/my_listings_repository.dart)
DELETE | `me/listings/{listing_id}/images/{id}` | Bearer | [`my_listings.deleteImage`](lib/features/my_listings/domain/repositories/my_listings_repository.dart)
POST | `me/listings/{listing}/submit` | Bearer | [`my_listings.submit`](lib/features/my_listings/domain/repositories/my_listings_repository.dart)
POST | `me/listings/{listing}/mark-sold` | Bearer | [`my_listings.markSold`](lib/features/my_listings/domain/repositories/my_listings_repository.dart)
POST | `me/listings/{listing}/deactivate` | Bearer | [`my_listings.deactivate`](lib/features/my_listings/domain/repositories/my_listings_repository.dart)
POST | `me/listings/{listing}/activate` | Bearer | [`my_listings.activate`](lib/features/my_listings/domain/repositories/my_listings_repository.dart)

## Chat

Method | Path | Access | Repository method
--- | --- | --- | ---
POST | `broadcasting/auth` | Bearer | [`chat.authorize`](lib/features/chat/domain/repositories/chat_repository.dart)
GET | `me/conversations` | Bearer | [`chat.conversations`](lib/features/chat/domain/repositories/chat_repository.dart)
GET | `me/conversations/unread-count` | Bearer | [`chat.unreadCount`](lib/features/chat/domain/repositories/chat_repository.dart)
POST | `listings/{listing}/conversations` | Bearer | [`chat.start`](lib/features/chat/domain/repositories/chat_repository.dart)
GET | `conversations/{id}` | Bearer | [`chat.details`](lib/features/chat/domain/repositories/chat_repository.dart)
DELETE | `conversations/{id}` | Bearer | [`chat.hide`](lib/features/chat/domain/repositories/chat_repository.dart)
GET | `conversations/{conversation_id}/messages` | Bearer | [`chat.messages`](lib/features/chat/domain/repositories/chat_repository.dart)
POST | `conversations/{conversation_id}/messages` | Bearer | [`chat.sendText`](lib/features/chat/domain/repositories/chat_repository.dart)
POST | `conversations/{conversation}/messages/image` | Bearer | [`chat.sendPhoto`](lib/features/chat/domain/repositories/chat_repository.dart)
POST | `conversations/{conversation}/read` | Bearer | [`chat.markRead`](lib/features/chat/domain/repositories/chat_repository.dart)
POST | `conversations/{conversation}/typing` | Bearer | [`chat.typing`](lib/features/chat/domain/repositories/chat_repository.dart)
GET | `me/blocked-users` | Bearer | [`chat.blocked`](lib/features/chat/domain/repositories/chat_repository.dart)
POST | `users/{user}/block` | Bearer | [`chat.block`](lib/features/chat/domain/repositories/chat_repository.dart)
DELETE | `users/{user}/block` | Bearer | [`chat.unblock`](lib/features/chat/domain/repositories/chat_repository.dart)

## Featured Packages & Orders

Method | Path | Access | Repository method
--- | --- | --- | ---
GET | `me/orders` | Bearer | [`orders.mine`](lib/features/orders/domain/repositories/orders_repository.dart)
GET | `me/orders/{id}` | Bearer | [`orders.details`](lib/features/orders/domain/repositories/orders_repository.dart)
POST | `me/orders/{order}/payment-proof` | Bearer | [`orders.paymentProof`](lib/features/orders/domain/repositories/orders_repository.dart)
POST | `me/orders/{order}/cancel` | Bearer | [`orders.cancel`](lib/features/orders/domain/repositories/orders_repository.dart)
POST | `orders` | Bearer | [`orders.create`](lib/features/orders/domain/repositories/orders_repository.dart)

## Seller Dashboard & Shop

Method | Path | Access | Repository method
--- | --- | --- | ---
GET | `me/listings/{listing}/stats` | Bearer | [`dashboard.stats`](lib/features/dashboard/domain/repositories/dashboard_repository.dart)
GET | `me/dashboard` | Bearer | [`dashboard.overview`](lib/features/dashboard/domain/repositories/dashboard_repository.dart)
GET | `me/shop` | Bearer | [`shop.mine`](lib/features/shop/domain/repositories/shop_repository.dart)
PUT | `me/shop` | Bearer | [`shop.update`](lib/features/shop/domain/repositories/shop_repository.dart)
POST | `me/shop/logo` | Bearer | [`shop.uploadLogo`](lib/features/shop/domain/repositories/shop_repository.dart)
POST | `me/shop/cover` | Bearer | [`shop.uploadCover`](lib/features/shop/domain/repositories/shop_repository.dart)

## Notifications

Method | Path | Access | Repository method
--- | --- | --- | ---
GET | `me/notifications` | Bearer | [`notifications.mine`](lib/features/notifications/domain/repositories/notifications_repository.dart)
GET | `me/notifications/unread-count` | Bearer | [`notifications.unreadCount`](lib/features/notifications/domain/repositories/notifications_repository.dart)
POST | `me/notifications/read-all` | Bearer | [`notifications.readAll`](lib/features/notifications/domain/repositories/notifications_repository.dart)
POST | `me/notifications/{notification}/read` | Bearer | [`notifications.markRead`](lib/features/notifications/domain/repositories/notifications_repository.dart)
GET | `me/notification-settings` | Bearer | [`settings.preferences`](lib/features/settings/domain/repositories/settings_repository.dart)
PUT | `me/notification-settings` | Bearer | [`settings.update`](lib/features/settings/domain/repositories/settings_repository.dart)

## Featured Listings

Method | Path | Access | Repository method
--- | --- | --- | ---
GET | `featured-packages` | Public | [`featured.packages`](lib/features/featured/domain/repositories/featured_repository.dart)
POST | `me/listings/{listing}/feature` | Bearer | [`featured.promote`](lib/features/featured/domain/repositories/featured_repository.dart)
GET | `me/featured` | Bearer | [`featured.mine`](lib/features/featured/domain/repositories/featured_repository.dart)
GET | `me/featured/offer` | Bearer | [`featured.offer`](lib/features/featured/domain/repositories/featured_repository.dart)

## Sale Confirmations

Method | Path | Access | Repository method
--- | --- | --- | ---
GET | `conversations/{conversation_id}/sale` | Bearer | [`sales.status`](lib/features/sales/domain/repositories/sales_repository.dart)
PUT | `conversations/{conversation_id}/sale` | Bearer | [`sales.request`](lib/features/sales/domain/repositories/sales_repository.dart)
PUT | `conversations/{conversation}/sale/confirm` | Bearer | [`sales.confirm`](lib/features/sales/domain/repositories/sales_repository.dart)

## Static pages

Method | Path | Access | Repository method
--- | --- | --- | ---
GET | `pages/{slug}` | Public | [`pages.details`](lib/features/pages/domain/repositories/pages_repository.dart)
