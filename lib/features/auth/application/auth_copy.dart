import 'package:sone_see_yar/l10n/strings.dart';

const _copy = <String, (String, String)>{
  'phone_invalid': (
    'Enter a valid Myanmar mobile number.',
    'မှန်ကန်သော ဖုန်းနံပါတ် ဖြည့်ပါ။',
  ),
  'email_required': ('Enter your email address.', 'အီးမေးလ် ထည့်ပါ။'),
  'email_invalid': (
    'Enter a valid email address.',
    'မှန်ကန်သော အီးမေးလ် ထည့်ပါ။',
  ),
  'email_already_registered': (
    'This email already has an account. Sign in or reset its password.',
    'ဤအီးမေးလ်ဖြင့် အကောင့်ရှိပြီးသားပါ။ Login ဝင်ပါ သို့မဟုတ် Password ပြန်သတ်မှတ်ပါ။',
  ),
  'google_failed': (
    'Google sign-in could not be completed. Please try again.',
    'Google ဖြင့် ဝင်၍မရပါ။ ပြန်ကြိုးစားပါ။',
  ),
  'auth_method_disabled': (
    'This sign-in method is currently disabled.',
    'ဤအကောင့်ဝင်နည်းကို လက်ရှိ ပိတ်ထားပါသည်။',
  ),
  'email_not_verified': (
    'Verify your email in Settings before signing in with it. Use an existing sign-in method to access your account.',
    'ဤအီးမေးလ်ဖြင့် မဝင်မီ မူလအကောင့်ဝင်နည်းဖြင့် Login ဝင်ပြီး Settings မှ အီးမေးလ်ကို အတည်ပြုပါ။',
  ),
  'google_unavailable': (
    'Google sign-in is not available on this device.',
    'ဤစက်တွင် Google အကောင့်ဝင်ခြင်း မရနိုင်ပါ။',
  ),
  'password_required': ('Enter your password.', 'စကားဝှက် ထည့်ပါ။'),
  'password_min': ('Use at least 8 characters.', 'အနည်းဆုံး ၈ လုံး ထည့်ပါ။'),
  'password_mismatch': ('Passwords don’t match.', 'စကားဝှက်များ မတူပါ။'),
  'confirm_required': ('Confirm your password.', 'စကားဝှက်ကို ထပ်ထည့်ပါ။'),
  'name': ('Enter your name (2–100 characters).', 'အမည် (၂–၁၀၀ လုံး) ထည့်ပါ။'),
  'address': ('Enter your shop address.', 'ဆိုင်လိပ်စာ ထည့်ပါ။'),
  'address_max': (
    'Address must be 255 characters or fewer.',
    'လိပ်စာသည် စာလုံး ၂၅၅ လုံးထက် မပိုရပါ။',
  ),
  'opening_hours_max': (
    'Opening hours must be 255 characters or fewer.',
    'ဖွင့်ချိန်သည် စာလုံး ၂၅၅ လုံးထက် မပိုရပါ။',
  ),
  'description_max': (
    'About the business must be 2,000 characters or fewer.',
    'လုပ်ငန်းအကြောင်း စာလုံး ၂၀၀၀ ထက် မပိုရပါ။',
  ),
  'account_type': ('Choose an account type.', 'အကောင့်အမျိုးအစား ရွေးပါ။'),
  'code_format': ('Enter the 6-digit code.', 'ကုဒ် ၆ လုံး ထည့်ပါ။'),
  'otp_invalid': (
    'The verification code is incorrect.',
    'အတည်ပြုကုဒ် မှားယွင်းပါသည်။',
  ),
  'token_invalid': (
    'This session has expired or was already used. Start again.',
    'သက်တမ်းကုန်သွားပါပြီ သို့မဟုတ် အသုံးပြုပြီးဖြစ်ပါသည်။ အစမှ ပြန်စပါ။',
  ),
  'offline': (
    'Could not connect. Check your connection and try again.',
    'ချိတ်ဆက်၍ မရပါ။ အင်တာနက်စစ်ပြီး ထပ်မံကြိုးစားပါ။',
  ),
  'unknown': (
    'Something went wrong. Please try again.',
    'တစ်ခုခု မှားယွင်းသွားပါသည်။ ထပ်မံကြိုးစားပါ။',
  ),
  'server': (
    'Server error. Please try again.',
    'ဆာဗာ အမှားဖြစ်ပါသည်။ ထပ်မံကြိုးစားပါ။',
  ),
  'invalid_response': (
    'Unexpected response. Please try again.',
    'မမျှော်လင့်သော တုံ့ပြန်မှုဖြစ်ပါသည်။ ထပ်မံကြိုးစားပါ။',
  ),
  'rate_limited': (
    'Too many requests. Please wait and try again.',
    'တောင်းဆိုမှု များလွန်းပါသည်။ ခဏစောင့်ပြီး ထပ်စမ်းပါ။',
  ),
  'otp_sent': (
    'A verification code has been sent.',
    'အတည်ပြုကုဒ် ပို့ပြီးပါပြီ။',
  ),
  'otp_too_many': (
    'Too many incorrect attempts. Please request a new code.',
    'မှားယွင်းစွာ ထည့်သွင်းမှု များလွန်းပါသည်။ ကုဒ်အသစ် တောင်းပါ။',
  ),
  'shop_extras_notice': (
    'Your account was created. Add your shop details in Shop settings.',
    'အကောင့်ဖန်တီးပြီးပါပြီ။ ဆိုင်အချက်အလက်များကို ဆိုင်ဆက်တင်များတွင် ဖြည့်ပါ။',
  ),
  'suspended': (
    'Your account has been suspended. Please contact support.',
    'သင့်အကောင့်ကို ရပ်ဆိုင်းထားပါသည်။ ပံ့ပိုးကူညီရေးအဖွဲ့ကို ဆက်သွယ်ပါ။',
  ),
};

String authText(String locale, String key) {
  final pair = _copy[key];
  if (pair == null) return key;
  return localizedText(locale, pair.$1, pair.$2);
}

String authAttemptsRemaining(String locale, int attempts) => locale == 'zh'
    ? '还可尝试 $attempts 次'
    : locale == 'my'
    ? 'နောက်ထပ် $attempts ကြိမ် ကြိုးစားနိုင်ပါသည်။'
    : '$attempts attempts remaining.';
