import 'conversions.dart';
import 'records_query.dart';
import 'records_period.dart';
import 'router_v15.dart';
import 'tool_types.dart';

/// Every action Bolo can take on the phone. The same list is the contract
/// for the AI later (it may only propose these tools, with these arguments).
/// Keep CAPABILITY_MATRIX.md in sync when you add or change a tool.
abstract final class Tools {
  static const flashlight = 'flashlight';
  static const volume = 'volume';
  static const ringerMode = 'ringer_mode';
  static const deviceStatus = 'device_status';
  static const timeDate = 'time_date';
  static const calculate = 'calculate';
  static const setAlarm = 'set_alarm';
  static const setTimer = 'set_timer';

  /// Stop Bolo's timer, or say how long it still runs (v1.9.4).
  static const timerControl = 'timer_control';
  static const openSettings = 'open_settings';
  static const navigate = 'navigate';
  static const webSearch = 'web_search';
  static const mediaControl = 'media_control';
  static const openCamera = 'open_camera';
  static const openApp = 'open_app';
  static const playMedia = 'play_media';
  static const call = 'call';
  static const sendMessage = 'send_message';
  static const sendEmail = 'send_email';
  static const saveContact = 'save_contact';
  static const rememberContact = 'remember_contact';
  static const showAlarms = 'show_alarms';

  /// "Good morning": greeting, date (also the Bangla date), today's plan and
  /// spending from local records (only when unlocked), battery, weather
  /// (only if online answers are allowed).
  static const briefing = 'briefing';

  /// Weather from Open-Meteo for a city (online answers must be allowed).
  static const weather = 'weather';

  /// A short answer from Wikipedia ("who is …", "… সম্পর্কে বলো"); only
  /// the topic is sent, and only if online answers are allowed.
  static const lookup = 'lookup';

  /// The name Bolo calls the user ("my name is Rafi", "what's my name").
  static const userName = 'user_name';

  /// Coin toss, dice, a random number.
  static const fun = 'fun';

  /// Questions about the user's own records ("how much did I spend this
  /// month?"). Read-only, answered on the phone from local data.
  static const queryRecords = 'query_records';

  /// A reply written by the conversational AI (when one is connected; see
  /// conversation/conversational_ai.dart). Only says text; never produced
  /// by the on-device router, never claims an action.
  static const assistantReply = 'assistant_reply';

  /// Hello, how are you, who are you, thanks, "I didn't understand"…: Bolo
  /// answers itself; nothing on the phone changes.
  static const chat = 'chat';

  /// Money transfers, passwords, OTPs: recognised only so Bolo can say no.
  static const sensitiveRequest = 'sensitive_request';

  /// Plan v2: "take a note: …". The user reviews the text and taps Save.
  static const addNote = 'add_note';

  /// Plan v2: "show my notes" opens Plan → Notes.
  static const showNotes = 'show_notes';

  /// "set a food budget of 6000 taka" / "show my budgets": opens Budgets,
  /// with the editor pre-filled when a category or amount was said. The
  /// user's Save writes it.
  static const showBudgets = 'show_budgets';

  /// "show my savings goals" / "I want to save for a laptop": opens Savings.
  static const showSavings = 'show_savings';

  // ---- phone access (v1.4): each needs a permission the user granted ----
  /// "Where am I": the nearest town from the phone's approximate location.
  static const whereAmI = 'where_am_i';

  /// "Share my location": Android's share sheet with a map link; the user picks who.
  static const shareLocation = 'share_location';

  /// "What's on my calendar today": events from the phone's calendars.
  static const calendarEvents = 'calendar_events';

  /// "Who called me", missed calls, "call back the last caller".
  static const callHistory = 'call_history';

  /// "Read my notifications", "who messaged me on WhatsApp".
  static const readNotifications = 'read_notifications';

  /// "Read my latest SMS" (OTPs and PINs are never read).
  static const readSms = 'read_sms';

  /// "Add my bKash SMS": transaction SMS become cards the user confirms.
  static const moneySms = 'money_sms';

  /// Screen control (accessibility): back, home, screenshot, lock, read, scroll, tap.
  static const screenControl = 'screen_control';
  static const brightness = 'brightness';

  /// Opens You → Phone access ("give Bolo access", "permissions").
  static const phoneAccess = 'phone_access';

  // ---- v1.5 ----
  /// Unit conversion on the phone ("৫ কাঠা কত বর্গফুট", "10 kg to pounds").
  static const convert = 'convert';

  /// A number in words, the way cheques are written ("১২৫০০ কথায় লেখো").
  static const numberWords = 'number_words';

  /// A routine: several phone settings at once ("ghumate jacchi").
  static const routine = 'routine';

  /// Several phone actions said in one sentence ("torch jalao tarpor volume
  /// barao"); the steps are routed again from the transcript and each one
  /// goes through the registry, unlock and confirmation rules on its own.
  static const sequence = 'sequence';

  /// "Where is my phone?": rings loudly (alarm sound) until the user taps "Found it".
  static const findPhone = 'find_phone';

  /// Backup / restore of the records on this phone (opens You → Backup).
  static const dataBackup = 'data_backup';
}

/// Expense categories by wire name (`query_records` `category`).
const expenseCategoryWires = {'food', 'transport', 'bills', 'shopping', 'health', 'education', 'mobile_recharge', 'family', 'other'};

const chatKinds = {
  'greeting', 'salam', 'how_are_you', 'fine', 'who', 'help', 'thanks', 'bye', 'ok', 'compliment', 'joke', 'bored',
  'screenshot', 'unclear', 'overwhelmed', 'debt_negated', 'reminder_negated', 'reminder_off', 'action_negated', 'creator', 'doing', 'story',
  // "that's planned" (docs/16 § 16.6), with the capability in 'feature'.
  'planned',
  // v1.9: "start over" cleared the conversation (docs/20 Phase 3).
  'new_conversation',
};

/// Apps "read my notifications" can be narrowed to, by the names people say.
const notificationApps = <String, List<String>>{
  'whatsapp': ['com.whatsapp', 'com.whatsapp.w4b'],
  'messenger': ['com.facebook.orca', 'com.facebook.mlite'],
  'facebook': ['com.facebook.katana', 'com.facebook.lite'],
  'telegram': ['org.telegram.messenger', 'org.telegram.messenger.web'],
  'imo': ['com.imo.android.imoim', 'com.imo.android.imoimbeta'],
  'viber': ['com.viber.voip'],
  'signal': ['org.thoughtcrime.securesms'],
  'gmail': ['com.google.android.gm'],
  'instagram': ['com.instagram.android'],
  'messages': ['com.google.android.apps.messaging', 'com.samsung.android.messaging'],
};

const notificationAppNames = {
  'whatsapp', 'messenger', 'facebook', 'telegram', 'imo', 'viber', 'signal', 'gmail', 'instagram', 'messages',
};

const screenActions = {
  'back', 'home', 'recents', 'notifications', 'quick_settings', 'screenshot', 'lock', 'read', 'scroll_down',
  'scroll_up', 'tap', 'power_menu',
  // v1.5: write text into the box in front (confirmed first; never presses Send).
  'type',
};

/// Tools that may be steps of a [Tools.sequence]: phone settings and
/// answers that keep Bolo on screen. People-facing tools (calls, messages),
/// screen control and anything that asks for a page never are.
const sequenceTools = {
  Tools.flashlight, Tools.volume, Tools.ringerMode, Tools.brightness, Tools.setAlarm, Tools.setTimer, Tools.timerControl,
  Tools.mediaControl, Tools.deviceStatus, Tools.timeDate, Tools.calculate, Tools.weather, Tools.queryRecords,
  Tools.fun, Tools.convert, Tools.numberWords,
};

/// These take Bolo off the screen, so they may only be the last step.
const sequenceLastTools = {
  Tools.openSettings, Tools.openApp, Tools.playMedia, Tools.navigate, Tools.openCamera, Tools.showAlarms,
};

const settingsTargets = {
  'wifi', 'internet', 'bluetooth', 'volume', 'sound', 'display', 'location', 'airplane', 'hotspot',
  'battery_saver', 'nfc', 'dnd', 'assistant', 'app', 'settings',
};

const toolSpecs = <ToolSpec>[
  ToolSpec(
    id: Tools.flashlight,
    description: 'Turn the flashlight (torch) on or off.',
    risk: RiskLevel.low,
    args: {'on': ArgSpec(ArgType.boolean, required: true)},
  ),
  ToolSpec(
    id: Tools.volume,
    description: 'Change the media volume.',
    risk: RiskLevel.low,
    args: {
      'action': ArgSpec(ArgType.string, required: true, allowed: {'up', 'down', 'mute', 'unmute', 'max', 'set'}),
      'percent': ArgSpec(ArgType.integer, min: 0, max: 100),
    },
  ),
  ToolSpec(
    id: Tools.ringerMode,
    description: 'Switch the phone to silent, vibrate or normal ring.',
    risk: RiskLevel.low,
    args: {'mode': ArgSpec(ArgType.string, required: true, allowed: {'silent', 'vibrate', 'normal'})},
    permissions: ['Do Not Disturb access (only for silent)'],
  ),
  ToolSpec(
    id: Tools.deviceStatus,
    description: 'Battery level and charging, or free storage.',
    risk: RiskLevel.low,
    args: {'what': ArgSpec(ArgType.string, required: true, allowed: {'battery', 'storage'})},
  ),
  ToolSpec(
    id: Tools.timeDate,
    description: 'Tell the time, date, day of the week, or the Bangla calendar date.',
    risk: RiskLevel.low,
    args: {'what': ArgSpec(ArgType.string, required: true, allowed: {'time', 'date', 'day', 'bangla_date'})},
  ),
  ToolSpec(
    id: Tools.calculate,
    description: 'Simple arithmetic: + − × ÷ and percentages.',
    risk: RiskLevel.low,
    args: {'expression': ArgSpec(ArgType.string, required: true, maxLength: 80)},
  ),
  ToolSpec(
    id: Tools.setAlarm,
    description: 'Set an alarm in the Clock app for the next HH:MM.',
    risk: RiskLevel.low,
    args: {
      'hour': ArgSpec(ArgType.integer, required: true, min: 0, max: 23),
      'minute': ArgSpec(ArgType.integer, required: true, min: 0, max: 59),
      'label': ArgSpec(ArgType.string, maxLength: 60),
    },
    permissions: ['SET_ALARM (normal, granted at install)'],
  ),
  ToolSpec(
    id: Tools.setTimer,
    description: 'Start a countdown timer in the Clock app.',
    risk: RiskLevel.low,
    args: {
      'seconds': ArgSpec(ArgType.integer, required: true, min: 1, max: 86400),
      'label': ArgSpec(ArgType.string, maxLength: 60),
    },
    permissions: ['SET_ALARM (normal, granted at install)'],
  ),
  ToolSpec(
    id: Tools.timerControl,
    description: "Stop Bolo's running timer, or say how long is left.",
    risk: RiskLevel.low,
    args: {
      'action': ArgSpec(ArgType.string, required: true, allowed: {'off', 'left', 'pause'}),
      'seconds': ArgSpec(ArgType.integer, min: 1, max: 86400),
    },
  ),
  ToolSpec(
    id: Tools.openSettings,
    description: 'Open a settings screen or quick panel (Android 10+ apps cannot switch Wi-Fi, Bluetooth, data or location themselves).',
    risk: RiskLevel.low,
    needsUnlock: true,
    args: {
      'target': ArgSpec(ArgType.string, required: true, allowed: settingsTargets),
      'state': ArgSpec(ArgType.string, allowed: {'on', 'off'}),
    },
  ),
  ToolSpec(
    id: Tools.navigate,
    description: 'Directions to a place in Google Maps.',
    risk: RiskLevel.low,
    needsUnlock: true,
    needsInternet: true,
    args: {'query': ArgSpec(ArgType.string, required: true, maxLength: 120)},
  ),
  ToolSpec(
    id: Tools.webSearch,
    description: 'Search the web. The query leaves the phone (to Google or the chosen browser), so the user must approve it first.',
    risk: RiskLevel.low,
    // Consent before any text leaves the phone (docs/14 § 14.12).
    confirm: ConfirmPolicy.always,
    needsUnlock: true,
    needsInternet: true,
    args: {
      'query': ArgSpec(ArgType.string, required: true, maxLength: 200),
      // True when Bolo suggests the search because it couldn't answer itself.
      'implicit': ArgSpec(ArgType.boolean),
    },
  ),
  ToolSpec(
    id: Tools.mediaControl,
    description: 'Pause, resume, next or previous track in the app that is playing.',
    risk: RiskLevel.low,
    args: {'action': ArgSpec(ArgType.string, required: true, allowed: {'pause', 'play', 'next', 'previous'})},
  ),
  ToolSpec(
    id: Tools.openCamera,
    description: 'Open the camera for a photo or video.',
    risk: RiskLevel.low,
    needsUnlock: true,
    args: {'video': ArgSpec(ArgType.boolean)},
  ),
  ToolSpec(
    id: Tools.openApp,
    description: 'Open an installed app by name.',
    risk: RiskLevel.low,
    needsUnlock: true,
    args: {'name': ArgSpec(ArgType.string, required: true, maxLength: 60)},
  ),
  ToolSpec(
    id: Tools.playMedia,
    description: 'Play a song or artist in a music app, or search YouTube.',
    risk: RiskLevel.low,
    needsUnlock: true,
    args: {
      'query': ArgSpec(ArgType.string, maxLength: 120),
      // "youtube e … chalao": search YouTube instead of asking music apps.
      'where': ArgSpec(ArgType.string, allowed: {'youtube'}),
    },
  ),
  ToolSpec(
    id: Tools.call,
    description: 'Phone a contact or number (always confirmed).',
    risk: RiskLevel.communication,
    confirm: ConfirmPolicy.always,
    needsUnlock: true,
    args: {'person': ArgSpec(ArgType.string, required: true, maxLength: 60)},
    permissions: ['READ_CONTACTS', 'CALL_PHONE (otherwise the dialer opens)'],
  ),
  ToolSpec(
    id: Tools.sendMessage,
    description: 'Prepare a WhatsApp or SMS message to a contact and, once the user confirmed it, send it (or leave Send to the user).',
    risk: RiskLevel.communication,
    confirm: ConfirmPolicy.always,
    needsUnlock: true,
    args: {
      'person': ArgSpec(ArgType.string, required: true, maxLength: 60),
      'text': ArgSpec(ArgType.string, required: true, maxLength: 1000),
      'channel': ArgSpec(ArgType.string, required: true, allowed: {'whatsapp', 'sms'}),
    },
    permissions: ['READ_CONTACTS'],
  ),
  ToolSpec(
    id: Tools.sendEmail,
    description: 'Draft an email for review; it opens in the email app where the user taps Send.',
    risk: RiskLevel.communication,
    confirm: ConfirmPolicy.always,
    needsUnlock: true,
    args: {
      'recipient': ArgSpec(ArgType.string, required: true, maxLength: 80),
      'about': ArgSpec(ArgType.string, required: true, maxLength: 1000),
    },
    permissions: ['READ_CONTACTS (to find the email address)'],
  ),
  ToolSpec(
    id: Tools.saveContact,
    description: 'Open the new-contact screen with the name and number filled in.',
    risk: RiskLevel.low,
    needsUnlock: true,
    args: {
      'name': ArgSpec(ArgType.string, maxLength: 60),
      'phone': ArgSpec(ArgType.string, required: true, maxLength: 20),
    },
  ),
  ToolSpec(
    id: Tools.rememberContact,
    description: 'Remember which contact a word like "Mom" means (user-controlled memory).',
    risk: RiskLevel.low,
    needsUnlock: true,
    args: {'alias': ArgSpec(ArgType.string, required: true, maxLength: 30)},
    permissions: ['READ_CONTACTS'],
  ),
  ToolSpec(
    id: Tools.showAlarms,
    description: "Open the Clock app's alarm list (to turn an alarm off or see them; apps can't delete alarms).",
    risk: RiskLevel.low,
    needsUnlock: true,
    args: {'reason': ArgSpec(ArgType.string, allowed: {'off', 'show'})},
  ),
  ToolSpec(
    id: Tools.queryRecords,
    description: "Answer a question about the user's own reminders, tasks, expenses or money owed, from the records on this phone. Read-only.",
    risk: RiskLevel.low,
    // Personal data: never over the lock screen.
    needsUnlock: true,
    args: {
      'what': ArgSpec(ArgType.string, required: true, allowed: RecordQueries.all),
      // docs/20 Phase 2: the period asked ("last month", "month:2026-10"),
      // and for spending, one category. Validated here; the executor
      // declines periods it can't read.
      'period': ArgSpec(ArgType.string, pattern: RecordPeriods.patternSource, maxLength: 20),
      'category': ArgSpec(ArgType.string, allowed: expenseCategoryWires),
    },
  ),
  ToolSpec(
    id: Tools.briefing,
    description: "A short daily briefing: greeting, date and Bangla date; when unlocked, today's plan and spending from the phone; battery; weather if online answers are allowed.",
    risk: RiskLevel.low,
    // Records are read only after a verified unlock, inside the executor.
  ),
  ToolSpec(
    id: Tools.weather,
    description: "Current weather and today's or tomorrow's forecast for a city (Open-Meteo). Only the city's coordinates are sent, and only if the user allowed online answers.",
    risk: RiskLevel.low,
    needsInternet: true,
    args: {
      'city': ArgSpec(ArgType.string, maxLength: 40),
      'day': ArgSpec(ArgType.string, allowed: {'today', 'tomorrow'}),
    },
  ),
  ToolSpec(
    id: Tools.lookup,
    description: "A short encyclopedia answer from Wikipedia. Only the topic is sent, and only if the user allowed online answers; otherwise or if nothing matches, a web search is offered.",
    risk: RiskLevel.low,
    needsInternet: true,
    args: {'topic': ArgSpec(ArgType.string, required: true, maxLength: 100)},
  ),
  ToolSpec(
    id: Tools.userName,
    description: 'Remember the name Bolo calls the user (confirmed first), say it, or forget it. Stored only on this phone.',
    risk: RiskLevel.low,
    needsUnlock: true,
    args: {
      'action': ArgSpec(ArgType.string, required: true, allowed: {'set', 'get', 'forget'}),
      'name': ArgSpec(ArgType.string, maxLength: 30),
    },
  ),
  ToolSpec(
    id: Tools.fun,
    description: 'Toss a coin, roll a dice, or pick a random number.',
    risk: RiskLevel.low,
    args: {
      'kind': ArgSpec(ArgType.string, required: true, allowed: {'coin', 'dice', 'number'}),
      'min': ArgSpec(ArgType.integer, min: -1000000, max: 1000000),
      'max': ArgSpec(ArgType.integer, min: -1000000, max: 1000000),
    },
  ),
  ToolSpec(
    id: Tools.assistantReply,
    description: 'Say a short text reply written by the AI. Nothing on the phone changes.',
    risk: RiskLevel.low,
    args: {
      // maxAiReplyChars (docs/20 G7).
      'text': ArgSpec(ArgType.string, required: true, maxLength: 4000),
      'kind': ArgSpec(ArgType.string, allowed: {'answer', 'suggestion', 'clarify'}),
    },
  ),
  ToolSpec(
    id: Tools.chat,
    description: 'A spoken reply only: greetings, how are you, who are you, help, thanks, a joke, or "I didn\'t understand".',
    risk: RiskLevel.low,
    args: {
      'kind': ArgSpec(ArgType.string, required: true, allowed: chatKinds),
      'feature': ArgSpec(ArgType.string, maxLength: 40),
    },
  ),
  ToolSpec(
    id: Tools.addNote,
    description: "Write a note on this phone. The user sees and can edit the text, and it's saved only when they tap Save.",
    risk: RiskLevel.low,
    // A personal record: never written over the lock screen.
    needsUnlock: true,
    args: {'text': ArgSpec(ArgType.string, required: true, maxLength: 1000)},
  ),
  ToolSpec(
    id: Tools.showNotes,
    description: "Open the user's notes (Plan → Notes).",
    risk: RiskLevel.low,
    needsUnlock: true,
  ),
  ToolSpec(
    id: Tools.showBudgets,
    description: 'Open Finance → Budgets. With a category and/or a monthly amount in taka, the budget editor opens pre-filled; nothing is saved until the user taps Save.',
    risk: RiskLevel.low,
    needsUnlock: true,
    args: {
      'category': ArgSpec(ArgType.string, allowed: {'all', 'food', 'transport', 'bills', 'shopping', 'health', 'education', 'mobile_recharge', 'family', 'other'}),
      'amount': ArgSpec(ArgType.integer, min: 1, max: 1000000000),
    },
  ),
  ToolSpec(
    id: Tools.showSavings,
    description: 'Open Finance → Savings goals.',
    risk: RiskLevel.low,
    needsUnlock: true,
  ),
  // ---- phone access (v1.4). Personal data: never over the lock screen. ----
  ToolSpec(
    id: Tools.whereAmI,
    description: "Say roughly where the phone is (nearest town), from the approximate location. Nothing is sent anywhere.",
    risk: RiskLevel.low,
    needsUnlock: true,
    permissions: ['ACCESS_COARSE_LOCATION'],
  ),
  ToolSpec(
    id: Tools.shareLocation,
    description: "Open Android's share sheet with a map link to the current location; the user picks the app and the person and sends it.",
    risk: RiskLevel.communication,
    confirm: ConfirmPolicy.always,
    needsUnlock: true,
    permissions: ['ACCESS_COARSE_LOCATION'],
  ),
  ToolSpec(
    id: Tools.calendarEvents,
    description: "Read today's, tomorrow's or this week's events from the phone's calendars.",
    risk: RiskLevel.low,
    needsUnlock: true,
    args: {'day': ArgSpec(ArgType.string, allowed: {'today', 'tomorrow', 'week'})},
    permissions: ['READ_CALENDAR'],
  ),
  ToolSpec(
    id: Tools.callHistory,
    description: 'Say who called recently or the missed calls; or call back the last caller (always confirmed).',
    risk: RiskLevel.communication,
    needsUnlock: true,
    args: {'action': ArgSpec(ArgType.string, required: true, allowed: {'list', 'missed', 'call_back'})},
    permissions: ['READ_CALL_LOG', 'CALL_PHONE (otherwise the dialer opens)'],
  ),
  ToolSpec(
    id: Tools.readNotifications,
    description: "Read the phone's current notifications aloud (optionally one app's). Never banking apps, OTPs or excluded contacts.",
    risk: RiskLevel.low,
    needsUnlock: true,
    args: {'app': ArgSpec(ArgType.string, allowed: notificationAppNames)},
    permissions: ['Notification access (user-granted)'],
  ),
  ToolSpec(
    id: Tools.readSms,
    description: 'Read the latest received SMS aloud. OTPs, PINs, passwords and card numbers are never read.',
    risk: RiskLevel.low,
    needsUnlock: true,
    permissions: ['READ_SMS'],
  ),
  ToolSpec(
    id: Tools.moneySms,
    description: 'Find bKash/Nagad/bank transaction SMS from the last 30 days and show them as expense/income cards the user confirms.',
    risk: RiskLevel.low,
    needsUnlock: true,
    permissions: ['READ_SMS'],
  ),
  ToolSpec(
    id: Tools.screenControl,
    description: 'Control the phone with the accessibility service the user switched on: back, home, recent apps, notifications, quick settings, screenshot, lock, read the app in front, scroll, tap a button by its label, or type text into the box in front (both asked first). Never passwords, banking apps or send/pay/confirm buttons.',
    risk: RiskLevel.low,
    needsUnlock: true,
    args: {
      'action': ArgSpec(ArgType.string, required: true, allowed: screenActions),
      'label': ArgSpec(ArgType.string, maxLength: 60),
      // For 'type': what to write into the box in front.
      'text': ArgSpec(ArgType.string, maxLength: 500),
    },
    permissions: ['Accessibility service (user-granted)'],
  ),
  ToolSpec(
    id: Tools.brightness,
    description: 'Change the screen brightness (up, down, a percentage, max, min, auto).',
    risk: RiskLevel.low,
    args: {
      'action': ArgSpec(ArgType.string, required: true, allowed: {'up', 'down', 'set', 'max', 'min', 'auto'}),
      'percent': ArgSpec(ArgType.integer, min: 1, max: 100),
    },
    permissions: ['Modify system settings (user-granted)'],
  ),
  ToolSpec(
    id: Tools.phoneAccess,
    description: 'Open You → Phone access, where the user allows or checks each permission.',
    risk: RiskLevel.low,
    needsUnlock: true,
  ),
  // ---- v1.5 ----
  ToolSpec(
    id: Tools.convert,
    description: 'Convert a number between units of the same kind: land (katha, bigha, decimal, acre, square feet), weight (maund, seer, tola/bhori, kg, pound), length, volume, temperature, data.',
    risk: RiskLevel.low,
    args: {
      'value': ArgSpec(ArgType.string, required: true, maxLength: 20),
      'from': ArgSpec(ArgType.string, required: true, allowed: unitIds),
      'to': ArgSpec(ArgType.string, required: true, allowed: unitIds),
    },
  ),
  ToolSpec(
    id: Tools.numberWords,
    description: 'Write a number in words (Bangla or English, lakh/crore), e.g. for a cheque.',
    risk: RiskLevel.low,
    args: {
      'value': ArgSpec(ArgType.string, required: true, maxLength: 15),
      'taka': ArgSpec(ArgType.boolean),
    },
  ),
  ToolSpec(
    id: Tools.routine,
    description: "Run one of the user's routines (night, morning, meeting/class, focus, back to normal): ringer, brightness, music, torch, alarm, timer and briefing steps the user set in Plan → Routines.",
    risk: RiskLevel.low,
    args: {'name': ArgSpec(ArgType.string, required: true, allowed: routineNames)},
  ),
  ToolSpec(
    id: Tools.sequence,
    description: 'Several phone actions said in one sentence (2–3), run one after another.',
    risk: RiskLevel.low,
    args: {'count': ArgSpec(ArgType.integer, min: 2, max: 3)},
  ),
  ToolSpec(
    id: Tools.findPhone,
    description: 'Ring the phone loudly with the alarm sound (also in silent mode) until the user taps "Found it" or 30 seconds pass.',
    risk: RiskLevel.low,
  ),
  ToolSpec(
    id: Tools.dataBackup,
    description: "Open You → Backup to save the records on this phone to a file the user picks, or restore them from one.",
    risk: RiskLevel.low,
    needsUnlock: true,
    args: {'action': ArgSpec(ArgType.string, allowed: {'backup', 'restore'})},
  ),
  ToolSpec(
    id: Tools.sensitiveRequest,
    description: 'Money transfers, passwords, OTPs. Never executed.',
    risk: RiskLevel.sensitive,
  ),
];

final toolRegistry = ToolRegistry(toolSpecs);

/// The only tools a model may **propose** (docs/14 F12). Everything else
/// (unknown tools, money/passwords, memory writes, Bolo's own small talk,
/// AI-written replies as a "tool") is rejected, whatever the model says.
/// Proposing a tool authorises nothing: the registry, unlock, confirmation
/// and the executor apply exactly as for the user's own requests.
const aiProposableTools = <String>{
  Tools.flashlight, Tools.volume, Tools.ringerMode, Tools.deviceStatus, Tools.timeDate, Tools.calculate,
  Tools.setAlarm, Tools.setTimer, Tools.showAlarms, Tools.openSettings, Tools.navigate, Tools.mediaControl,
  Tools.openCamera, Tools.openApp, Tools.playMedia, Tools.queryRecords, Tools.briefing, Tools.fun,
  Tools.brightness, Tools.convert, Tools.numberWords, Tools.routine, Tools.findPhone,
  // People-facing: always confirmed by the user, then handed to another app.
  Tools.call, Tools.sendMessage, Tools.sendEmail, Tools.saveContact,
  // Needs the user's explicit consent before any text leaves the phone.
  Tools.webSearch, Tools.weather, Tools.lookup,
};
