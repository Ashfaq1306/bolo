// Text for the phone-access screens (v1.4), in the app language.
// Kept beside the screens, like ToolPhrases, so each item's purpose is
// written once in both languages.

class PhoneText {
  const PhoneText(this.en);
  factory PhoneText.of(String languageCode) => PhoneText(languageCode == 'en');
  final bool en;

  String t(String bn, String english) => en ? english : bn;

  // ---- Phone access screen ----
  String get title => t('ফোনের অনুমতি', 'Phone access');
  String get intro => t(
        'বলো শুধু সেটুকুই ব্যবহার করে যা আপনি এখানে দেন। সব তথ্য এই ফোনেই পড়া হয়, কোথাও আপলোড হয় না। যেকোনোটা পরে অ্যান্ড্রয়েড সেটিংস থেকে বন্ধ করা যায়।',
        'Bolo uses only what you allow here. Everything is read on this phone and nothing is uploaded. You can turn any of it off later in Android settings.',
      );
  String get sectionAsk => t('কথা বলে ব্যবহার করুন', 'Ask Bolo by voice');
  String get sectionControl => t('ফোন চালানো', 'Phone control');
  String get sectionBackground => t('ব্যাকগ্রাউন্ডে', 'In the background');
  String get allowed => t('চালু', 'Allowed');
  String get notAllowed => t('বন্ধ', 'Off');
  String get allow => t('অনুমতি দিন', 'Allow');
  String get openSettings => t('সেটিংস খুলুন', 'Open settings');
  String get deniedHint => t(
        'অ্যান্ড্রয়েড আর জিজ্ঞেস করছে না। অ্যাপ ইনফো → অনুমতি থেকে চালু করুন।',
        "Android won't ask again. Turn it on in App info → Permissions.",
      );
  String get restrictedTitle => t('“Restricted setting” দেখালে', 'If Android says “Restricted setting”');
  String get restrictedText => t(
        'বলো লিংক থেকে ইনস্টল হয়েছে বলে অ্যান্ড্রয়েড স্ক্রিন কন্ট্রোল আর নোটিফিকেশন পড়ার অনুমতি আটকে রাখতে পারে। অ্যাপ ইনফো খুলে ওপরে ডানে ⋮ চাপুন → “Allow restricted settings”, তারপর আবার চেষ্টা করুন।',
        'Because Bolo was installed from a link, Android may block Screen control and Read notifications. Open App info, tap ⋮ (top right) → “Allow restricted settings”, then try again.',
      );
  String get openAppInfo => t('অ্যাপ ইনফো খুলুন', 'Open App info');
  String get noTelephony => t('এই ডিভাইসে ফোন/সিম নেই', 'This device has no phone/SIM');

  // Runtime permissions: name, purpose.
  String name(String id) => switch (id) {
        'microphone' => t('মাইক্রোফোন', 'Microphone'),
        'notifications' => t('নোটিফিকেশন', 'Notifications'),
        'contacts' => t('কন্টাক্ট', 'Contacts'),
        'phone' => t('ফোন কল', 'Phone calls'),
        'location' => t('লোকেশন (আনুমানিক)', 'Location (approximate)'),
        'calendar' => t('ক্যালেন্ডার', 'Calendar'),
        'sms' => t('এসএমএস', 'SMS'),
        'call_log' => t('কল হিস্ট্রি', 'Call history'),
        'accessibility' => t('স্ক্রিন কন্ট্রোল', 'Screen control'),
        'notification_access' => t('নোটিফিকেশন পড়া', 'Read notifications'),
        'write_settings' => t('উজ্জ্বলতা', 'Brightness'),
        'dnd_access' => t('সাইলেন্ট মোড', 'Silent mode'),
        'overlay' => t('অন্য অ্যাপের ওপরে আসা', 'Appear over other apps'),
        'full_screen' => t('লক স্ক্রিনে আসা', 'Show over the lock screen'),
        'battery_unrestricted' => t('ব্যাকগ্রাউন্ডে চালু থাকা', 'Keep running in the background'),
        'exact_alarms' => t('ঠিক সময়ে রিমাইন্ডার', 'Reminders on time'),
        'money_sms_alerts' => t('লেনদেনের এসএমএস এলে জানানো', 'Tell me about transaction SMS'),
        'tile' => t('কুইক সেটিংসে “বলোকে বলুন”', '“Ask Bolo” in quick settings'),
        'hands_free' => t('হ্যান্ডস-ফ্রি (নাম ধরে ডাকা)', 'Hands-free (call Bolo by name)'),
        _ => id,
      };

  String purpose(String id) => switch (id) {
        'microphone' => t('কথা বলে আদেশ দিতে। অডিও কখনো রেকর্ড হয় না।', 'To talk to Bolo. Audio is never recorded.'),
        'notifications' => t('রিমাইন্ডার, সারাংশ আর ব্যাকগ্রাউন্ডের খবর।', 'Reminders, summaries and background alerts.'),
        'contacts' => t('“আম্মুকে কল দাও”: নাম দিয়ে নম্বর খোঁজা।', '“Call mom”: find the number by name.'),
        'phone' => t('আপনি হ্যাঁ বললে সরাসরি কল করা।', 'Place the call after you say yes.'),
        'location' => t('“আমি কোথায়”, লোকেশন শেয়ার, আপনার এলাকার আবহাওয়া। আবহাওয়ার জন্য শুধু আনুমানিক জায়গা (প্রায় ১০ কিমি) যায়।', '“Where am I”, share your location, weather where you are. For weather only a rough area (about 10 km) is sent.'),
        'calendar' => t('“আজ ক্যালেন্ডারে কী আছে”, আর সকালের ব্রিফিংয়ে আজকের ইভেন্ট।', '“What’s on my calendar today”, and today’s events in the morning briefing.'),
        'sms' => t('বিকাশ/নগদ/ব্যাংকের এসএমএস থেকে খরচ-আয় খুঁজে কার্ড দেখানো (আপনি নিশ্চিত করলে তবেই সেভ), আর “শেষ এসএমএস পড়ো”। OTP/পিন কখনো পড়া হয় না।', 'Find expenses and income in bKash/Nagad/bank SMS as cards you confirm, and “read my latest SMS”. OTPs and PINs are never read.'),
        'call_log' => t('“কে ফোন করেছিল”, মিসড কল, “শেষ কলারকে কল ব্যাক”।', '“Who called me”, missed calls, “call back the last caller”.'),
        'accessibility' => t('মুখে বলে পেছনে/হোম, স্ক্রিনশট, ফোন লক, স্ক্রল, সামনের অ্যাপের লেখা পড়া, নাম ধরে বোতাম চাপা। আপনি নিশ্চিত করলে WhatsApp মেসেজ বা SMS-এর Send চাপা। পাসওয়ার্ড, ব্যাংকিং অ্যাপ বা পেমেন্ট বোতাম কখনো নয়।', 'Back/home, screenshot, lock, scroll, read the app in front, tap a button by name, and press Send for a WhatsApp message or SMS you confirmed. Never passwords, banking apps or pay buttons.'),
        'notification_access' => t('“নোটিফিকেশন পড়ে শোনাও”, “হোয়াটসঅ্যাপে কে মেসেজ দিয়েছে”। শুধু আপনি জিজ্ঞেস করলে পড়া হয়, কিছু রাখা হয় না।', '“Read my notifications”, “who messaged me on WhatsApp”. Read only when you ask; nothing is kept.'),
        'write_settings' => t('“ব্রাইটনেস বাড়াও/কমাও/৫০%”।', '“Brightness up/down/50%”.'),
        'dnd_access' => t('“ফোন সাইলেন্ট করো”।', '“Put the phone on silent”.'),
        'overlay' => t('স্ক্রিন বন্ধ বা লক থাকলে ডাক শুনে বলোর খুলে আসা। অন্য অ্যাপ চালানোর সময় বলো নিজে থেকে আসে না, শুধু নোটিফিকেশন দেয়।', 'Lets Bolo open when you call it with the screen off or locked. While you use another app Bolo never opens by itself; it only shows a notification.'),
        'full_screen' => t('লক থাকা ফোনে ডাকলে স্ক্রিনে আসা (ব্যক্তিগত তথ্য লুকানো থাকে)।', 'Appear when the phone is locked (personal data stays hidden).'),
        'battery_unrestricted' => t('ব্যাটারি সেভার যেন হ্যান্ডস-ফ্রি আর লেনদেনের এসএমএস-এর খবর বন্ধ না করে।', 'So battery saving doesn’t stop hands-free and transaction alerts.'),
        'exact_alarms' => t('রিমাইন্ডার যেন এক মিনিটও দেরি না করে।', 'So reminders ring at the exact minute.'),
        'money_sms_alerts' => t('বিকাশ/নগদ/ব্যাংকের লেনদেনের এসএমএস এলে একটা নোটিফিকেশন; ট্যাপ করলে কার্ড। নোটিফিকেশনে টাকার অঙ্ক দেখানো হয় না।', 'A notification when a bKash/Nagad/bank transaction SMS arrives; tap it to see the card. The amount isn’t shown on the notification.'),
        'tile' => t('নোটিফিকেশন বার দুবার নামিয়ে ✎ চাপুন, “বলোকে বলুন” টেনে আনুন। যেকোনো জায়গা থেকে এক চাপে বলো শুনবে।', 'Pull down the notification bar twice, tap ✎ and drag “Ask Bolo” in. One tap from anywhere and Bolo listens.'),
        'hands_free' => t('“আপনি” ট্যাবের সহকারী কার্ডে চালু করুন। ফোন রিস্টার্ট বা আপডেটের পর বলো একটা নোটিফিকেশন দেবে; ট্যাপ করলেই আবার চালু।', 'Turn it on in the You tab’s assistant card. After a restart or an update Bolo posts a notification; tap it to switch back on.'),
        _ => '',
      };

  // ---- Money SMS screen ----
  String get moneyTitle => t('লেনদেনের এসএমএস', 'Money SMS');
  String get moneyIntro => t(
        'গত ৩০ দিনের বিকাশ, নগদ, রকেট ও ব্যাংকের এসএমএস থেকে পাওয়া লেনদেন। “যোগ করুন” চাপলে কার্ড খুলবে; নিশ্চিত করলে তবেই হিসাবে উঠবে। এসএমএস কোথাও পাঠানো বা রাখা হয় না।',
        'Transactions found in the last 30 days of bKash, Nagad, Rocket and bank SMS. “Add” opens the card; it’s saved only when you confirm. SMS are never sent or kept.',
      );
  String get moneyNeedPermission => t('এসএমএস পড়ার অনুমতি দিলে বলো লেনদেনগুলো খুঁজে দেবে।', 'Allow SMS and Bolo will find the transactions.');
  String get moneyNone => t('নতুন কোনো লেনদেনের এসএমএস পাইনি।', 'No new transaction SMS found.');
  String get moneyAdd => t('যোগ করুন', 'Add');
  String get moneyIgnore => t('বাদ দিন', 'Ignore');
  String get moneyAlerts => t('নতুন লেনদেনের এসএমএস এলে জানাও', 'Tell me when a transaction SMS arrives');
  String moneyLine(bool income) => income ? t('আয়', 'Income') : t('খরচ', 'Expense');
  String get moneyUndoIgnore => t('ফিরিয়ে আনুন', 'Undo');
  String get moneyIgnored => t('বাদ দেওয়া হলো।', 'Ignored.');
}
