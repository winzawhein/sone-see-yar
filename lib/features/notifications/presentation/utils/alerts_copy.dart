import 'package:sone_see_yar/l10n/strings.dart';
import 'package:flutter/widgets.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/utils/date_format.dart';

const _copy = <String, (String, String)>{
  'alerts.title': ('Alerts', 'အသိပေးချက်'),
  'nav.alerts': ('Alerts', 'အသိပေးချက်'),
  'alerts.mark_all_read': ('Mark all as read', 'အားလုံး ဖတ်ပြီးအဖြစ် မှတ်မည်'),
  'alerts.settings_title': ('Alert settings', 'အသိပေးချက် ဆက်တင်များ'),
  'alerts.empty_title': ('No notifications yet.', 'အသိပေးအချက် မရှိသေးပါ။'),
  'alerts.empty_body': (
    'Alerts about your listings, orders and announcements will appear here.',
    'သင်၏ ကြော်ငြာများ၊ အော်ဒါများနှင့် ကြေညာချက်များဆိုင်ရာ အသိပေးချက်များ ဤနေရာတွင် ပေါ်လာပါမည်။',
  ),
  'alerts.loading': ('Loading alerts…', 'အသိပေးချက်များ ဖတ်နေသည်…'),
  'alerts.error_load': (
    'Could not load alerts. Check your connection and try again.',
    'အသိပေးချက်များ ဖတ်၍ မရပါ။ ချိတ်ဆက်မှုစစ်ပြီး ထပ်မံကြိုးစားပါ။',
  ),
  'alerts.error_refresh': (
    'Could not refresh. Pull down to try again.',
    'ပြန်လည်စစ်ဆေး၍ မရပါ။ ပြန်ဆွဲပြီး ထပ်စမ်းပါ။',
  ),
  'alerts.retry': ('Retry', 'ထပ်မံကြိုးစားပါ'),
  'alerts.load_more_failed': ('Could not load more.', 'နောက်ထပ် ဖတ်၍ မရပါ။'),
  'alerts.unread': ('Unread', 'မဖတ်ရသေး'),
  'alerts.read': ('Read', 'ဖတ်ပြီး'),
  'alerts.not_found': (
    'This notification is no longer available.',
    'ဤအသိပေးချက်ကို ရှာမတွေ့တော့ပါ။',
  ),
  'alerts.mark_all_failed': (
    'Could not mark all as read. Try again.',
    'အားလုံးကို ဖတ်ပြီးအဖြစ် မမှတ်နိုင်ပါ။ ထပ်စမ်းပါ။',
  ),
  'alerts.mark_all_success': (
    'All notifications marked as read.',
    'အသိပေးချက်အားလုံးကို ဖတ်ပြီးအဖြစ် မှတ်ပြီးပါပြီ။',
  ),
  'alerts.mark_read_failed': (
    'Could not mark as read. Check your connection.',
    'ဖတ်ပြီးအဖြစ် မမှတ်နိုင်ပါ။ ချိတ်ဆက်မှုစစ်ပါ။',
  ),
  'alerts.orders_unavailable': (
    'Orders are not available right now.',
    'အော်ဒါများကို ယခုအချိန်တွင် အသုံးပြု၍ မရပါ။',
  ),
  'alerts.chat_unavailable': (
    'Chat is temporarily unavailable.',
    'စကားပြောဝန်ဆောင်မှုကို ခေတ္တရပ်ထားပါသည်။',
  ),
  'alerts.view': ('View', 'ကြည့်ရန်'),
  'alerts.dismiss': ('Dismiss', 'ပိတ်ရန်'),
  'alerts.banner_new': ('New alert', 'အသိပေးချက်အသစ်'),
  'alerts.offline': (
    'You are offline. Some actions need a connection.',
    'အင်တာနက်မရှိပါ။ အချို့လုပ်ဆောင်ချက်များအတွက် အင်တာနက်လိုအပ်သည်။',
  ),
  'alerts.open_link_title': ('Open link', 'လင့်ခ်ဖွင့်ရန်'),
  'alerts.copy': ('Copy', 'ကူးယူရန်'),
  'alerts.close': ('Close', 'ပိတ်ရန်'),
  'alerts.copied': ('Copied', 'ကူးယူပြီး'),
  'alerts.something_wrong': (
    'Something went wrong. Please try again.',
    'တစ်ခုခု မှားယွင်းသွားပါသည်။ ထပ်မံကြိုးစားပါ။',
  ),
  'settings.marketing_title': (
    'News and promotions',
    'သတင်းနှင့် ပရိုမိုးရှင်းများ',
  ),
  'settings.marketing_help': (
    'Announcements from our team. Notifications about your listings, payments and account are always sent.',
    'ကျွန်ုပ်တို့အဖွဲ့၏ ကြေညာချက်များ။ သင်၏ Listing၊ ငွေပေးချေမှုနှင့် အကောင့်ဆိုင်ရာ အသိပေးချက်များကို အမြဲပို့ပါမည်။',
  ),
  'settings.always_on': ('Always on', 'အမြဲပို့ပေးမည့်အရာများ'),
  'settings.always_listings': ('Listings', 'ကြော်ငြာများ'),
  'settings.always_orders': (
    'Orders and payments',
    'အော်ဒါနှင့် ငွေပေးချေမှုများ',
  ),
  'settings.always_account': (
    'Account and security',
    'အကောင့်နှင့် လုံခြုံရေး',
  ),
  'settings.always_help': (
    'These notifications are always sent and cannot be turned off.',
    'ဤအသိပေးချက်များကို အမြဲပို့ပေးမည်ဖြစ်ပြီး ပိတ်၍ မရပါ။',
  ),
  'settings.push_title': ('Device notifications', 'စက်မှ အသိပေးချက်များ'),
  'settings.push_row_title': ('Push notifications', 'Push အသိပေးချက်များ'),
  'settings.push_allowed': ('Allowed', 'ခွင့်ပြုထားသည်'),
  'settings.push_denied': ('Not allowed', 'ခွင့်မပြုထားပါ'),
  'settings.push_not_determined': ('Not enabled yet', 'မဖွင့်ရသေးပါ'),
  'settings.push_allow': ('Allow notifications', 'အသိပေးချက်များ ခွင့်ပြုရန်'),
  'settings.push_denied_help': (
    'Enable notifications for Sone See Yar in your device Settings.',
    'စက်၏ Settings တွင် Sone See Yar အတွက် အသိပေးချက်များကို ဖွင့်ပါ။',
  ),
  'settings.push_unavailable': (
    'Push notifications are not available in this build.',
    'ဤ build တွင် push အသိပေးချက်များ မရနိုင်ပါ။',
  ),
  'settings.saved': (
    'Notification settings saved.',
    'အသိပေးချက် ဆက်တင်များ သိမ်းပြီးပါပြီ။',
  ),
  'settings.save_failed': (
    'Could not save settings. Try again.',
    'ဆက်တင်များ သိမ်း၍ မရပါ။ ထပ်စမ်းပါ။',
  ),
  'settings.load_failed': (
    'Could not load settings. Check your connection and try again.',
    'ဆက်တင်များကို ဖတ်၍ မရပါ။ ချိတ်ဆက်မှုစစ်ပြီး ထပ်စမ်းပါ။',
  ),
};

String alertsLocale(BuildContext context) =>
    Localizations.localeOf(context).languageCode;

String alertsCopy(BuildContext context, String key) =>
    alertsText(alertsLocale(context), key);

String alertsText(String locale, String key) {
  final pair = _copy[key];
  if (pair == null) return key;
  return localizedText(locale, pair.$1, pair.$2);
}

String formatUnreadBadge(int count) => count > 99 ? '99+' : '$count';

String formatAlertTimestamp(DateTime? utc, String locale) =>
    formatYangonLocalized(utc, locale: locale, pattern: 'd MMM yyyy, HH:mm');

String alertsFailureMessage(
  BuildContext context,
  Object? error, {
  String fallbackKey = 'alerts.error_load',
}) {
  final fallback = alertsCopy(context, fallbackKey);
  if (error is AppFailure) {
    final server = error.message;
    if (server != null && server.isNotEmpty) return server;
    final field = error.fieldMessage;
    if (field != null && field.isNotEmpty) return field;
  }
  return fallback;
}
