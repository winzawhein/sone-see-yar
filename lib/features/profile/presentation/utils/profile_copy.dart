import 'package:flutter/material.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../l10n/strings.dart';
import '../../../auth/presentation/utils/auth_messages.dart';

String profileFailureMessage(BuildContext context, AppFailure failure) =>
    authFailureMessage(context, failure);

String profileErrorText(BuildContext context, String? code) {
  if (code == null || code.isEmpty) return '';
  return switch (code) {
    'name' => context.tr(
      'Enter your name (2–100 characters).',
      'အမည် (၂–၁၀၀ လုံး) ထည့်ပါ။',
    ),
    'email' => context.tr(
      'Enter a valid email address.',
      'မှန်ကန်သော အီးမေးလ် ထည့်ပါ။',
    ),
    'current_password_required' => context.tr(
      'Enter your current password.',
      'လက်ရှိစကားဝှက် ထည့်ပါ။',
    ),
    'password_required' => context.tr(
      'Enter your password.',
      'စကားဝှက် ထည့်ပါ။',
    ),
    'password_min' => context.tr(
      'Use at least 8 characters.',
      'အနည်းဆုံး ၈ လုံး ထည့်ပါ။',
    ),
    'password_mismatch' || 'confirm_required' => context.tr(
      'Passwords don’t match.',
      'စကားဝှက်များ မတူပါ။',
    ),
    'password_same' => context.tr(
      'New password must be different from the current password.',
      'စကားဝှက်အသစ်သည် လက်ရှိစကားဝှက်နှင့် မတူရပါ။',
    ),
    'too_long' => context.tr(
      'Address must be 255 characters or fewer.',
      'လိပ်စာသည် စာလုံး ၂၅၅ လုံးထက် မပိုရပါ။',
    ),
    'phone_invalid' || 'phone' => context.tr(
      'Enter a valid Myanmar mobile number.',
      'မှန်ကန်သော ဖုန်းနံပါတ် ဖြည့်ပါ။',
    ),
    'code_format' => context.tr(
      'Enter the 4–8 digit code.',
      'ကုဒ် ၄–၈ လုံး ထည့်ပါ။',
    ),
    'image_type' => context.tr(
      'Unsupported image type. Use JPG, PNG, WebP or HEIC.',
      'ဓာတ်ပုံအမျိုးအစား မကိုက်ညီပါ။ JPG, PNG, WebP သို့မဟုတ် HEIC သုံးပါ။',
    ),
    'image_size' => context.tr(
      'Image is too large. Choose an image under 10 MB.',
      'ဓာတ်ပုံ ကြီးလွန်းပါသည်။ ၁၀ MB အောက် ရွေးပါ။',
    ),
    'image_empty' || 'image' => context.tr(
      'Choose a valid image.',
      'မှန်ကန်သော ဓာတ်ပုံ ရွေးပါ။',
    ),
    'permission_denied' => context.tr(
      'Photo permission denied. Allow access in settings and try again.',
      'ဓာတ်ပုံခွင့်ပြုချက် ငြင်းထားပါသည်။ ဆက်တင်များတွင် ခွင့်ပြုပြီး ထပ်စမ်းပါ။',
    ),
    'picker_failed' => context.tr(
      'Could not pick an image. Try again.',
      'ဓာတ်ပုံ ရွေးမရပါ။ ထပ်စမ်းပါ။',
    ),
    'shop_name' => context.tr(
      'Enter a shop name (2–100 characters).',
      'ဆိုင်အမည် (၂–၁၀၀ လုံး) ထည့်ပါ။',
    ),
    'shop_slug' => context.tr(
      'Use 3–60 lowercase letters, digits or hyphens.',
      'စာလုံးအောက်အတိုလေးများ၊ ဂဏန်းများ၊ မျဉ်းတိုများ ၃–၆၀ လုံး သုံးပါ။',
    ),
    'description_max' => context.tr(
      'About the business must be 2,000 characters or fewer.',
      'လုပ်ငန်းအကြောင်း စာလုံး ၂၀၀၀ ထက် မပိုရပါ။',
    ),
    'address_max' || 'address_required' || 'address' => context.tr(
      'Enter a valid address (required, max 255 characters).',
      'မှန်ကန်သော လိပ်စာ ထည့်ပါ (လိုအပ်သည်၊ စာလုံး ၂၅၅ အများဆုံး)။',
    ),
    'opening_hours_max' => context.tr(
      'Opening hours must be 255 characters or fewer.',
      'ဖွင့်ချိန်သည် စာလုံး ၂၅၅ လုံးထက် မပိုရပါ။',
    ),
    'facebook_url' => context.tr(
      'Enter a valid Facebook page URL starting with https://facebook.com/.',
      'https://facebook.com/ ဖြင့်စသော မှန်ကန်သော Facebook လင့်ခ် ထည့်ပါ။',
    ),
    'phones_max' => context.tr(
      'Add up to 3 phone numbers.',
      'ဖုန်းနံပါတ် ၃ ခုအထိ ထည့်နိုင်သည်။',
    ),
    'transaction_ref' => context.tr(
      'Enter a transaction ID (3–100 characters).',
      'ငွေလွှဲအမှတ် (၃–၁၀၀ လုံး) ထည့်ပါ။',
    ),
    'paid_amount' => context.tr(
      'Enter a valid amount in MMK.',
      'မှန်ကန်သော ငွေပမာဏ (MMK) ထည့်ပါ။',
    ),
    'payment_method' || 'payment_method_id' => context.tr(
      'Choose a payment method.',
      'ငွေပေးချေမှုနည်းလမ်း ရွေးပါ။',
    ),
    _ => code,
  };
}
