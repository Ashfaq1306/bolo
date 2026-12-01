import '../../../core/bangla_digits.dart';

/// A place Bolo knows the coordinates of. Weather requests send only these
/// coordinates (never the user's location, which Bolo doesn't read).
class City {
  const City(this.id, this.bn, this.en, this.lat, this.lon, [this.aliases = const []]);
  final String id;
  final String bn;
  final String en;
  final double lat;
  final double lon;

  /// Other spellings, in lower case (Banglish, old English names).
  final List<String> aliases;

  String name(String lang) => lang == 'en' ? en : bn;

  /// "ঢাকায়", "সিলেটে", "রাজশাহীতে": the Bangla name + the locative ending.
  String get bnIn {
    final last = String.fromCharCode(bn.runes.last);
    if (last == 'া') return '$bnয়';
    if (const {'ি', 'ী', 'ু', 'ূ', 'ে', 'ো', 'ই'}.contains(last)) return '$bnতে';
    return '$bnে';
  }
}

const cities = <City>[
  City('dhaka', 'ঢাকা', 'Dhaka', 23.8103, 90.4125, ['dhaka', 'daka']),
  City('chattogram', 'চট্টগ্রাম', 'Chattogram', 22.3569, 91.7832, ['chattogram', 'chittagong', 'chottogram', 'ctg', 'চিটাগাং']),
  City('sylhet', 'সিলেট', 'Sylhet', 24.8949, 91.8687, ['sylhet', 'silet']),
  City('rajshahi', 'রাজশাহী', 'Rajshahi', 24.3745, 88.6042, ['rajshahi', 'rajshai']),
  City('khulna', 'খুলনা', 'Khulna', 22.8456, 89.5403, ['khulna']),
  City('barishal', 'বরিশাল', 'Barishal', 22.7010, 90.3535, ['barishal', 'barisal']),
  City('rangpur', 'রংপুর', 'Rangpur', 25.7439, 89.2752, ['rangpur']),
  City('mymensingh', 'ময়মনসিংহ', 'Mymensingh', 24.7471, 90.4203, ['mymensingh', 'moymonsingho', 'moymonsingh']),
  City('cumilla', 'কুমিল্লা', 'Cumilla', 23.4607, 91.1809, ['cumilla', 'comilla', 'kumilla']),
  City('coxs_bazar', 'কক্সবাজার', "Cox's Bazar", 21.4272, 92.0058, ['coxs bazar', "cox's bazar", 'cox bazar', 'coxsbazar', 'কক্স বাজার']),
  City('gazipur', 'গাজীপুর', 'Gazipur', 23.9999, 90.4203, ['gazipur']),
  City('narayanganj', 'নারায়ণগঞ্জ', 'Narayanganj', 23.6238, 90.5000, ['narayanganj', 'narayangonj']),
  City('bogura', 'বগুড়া', 'Bogura', 24.8465, 89.3773, ['bogura', 'bogra']),
  City('jashore', 'যশোর', 'Jashore', 23.1664, 89.2081, ['jashore', 'jessore', 'josor']),
  City('dinajpur', 'দিনাজপুর', 'Dinajpur', 25.6217, 88.6355, ['dinajpur']),
  City('tangail', 'টাঙ্গাইল', 'Tangail', 24.2513, 89.9167, ['tangail']),
  City('noakhali', 'নোয়াখালী', 'Noakhali', 22.8724, 91.0973, ['noakhali']),
  City('feni', 'ফেনী', 'Feni', 23.0159, 91.3976, ['feni']),
  City('pabna', 'পাবনা', 'Pabna', 24.0064, 89.2372, ['pabna']),
  City('kushtia', 'কুষ্টিয়া', 'Kushtia', 23.9013, 89.1205, ['kushtia']),
  City('faridpur', 'ফরিদপুর', 'Faridpur', 23.6071, 89.8429, ['faridpur']),
  City('sreemangal', 'শ্রীমঙ্গল', 'Sreemangal', 24.3065, 91.7296, ['sreemangal', 'srimangal']),
  City('kolkata', 'কলকাতা', 'Kolkata', 22.5726, 88.3639, ['kolkata', 'calcutta', 'kolkatá']),
  City('delhi', 'দিল্লি', 'Delhi', 28.6139, 77.2090, ['delhi', 'dilli']),
  City('dubai', 'দুবাই', 'Dubai', 25.2048, 55.2708, ['dubai']),
  City('riyadh', 'রিয়াদ', 'Riyadh', 24.7136, 46.6753, ['riyadh', 'riyad']),
  City('makkah', 'মক্কা', 'Makkah', 21.3891, 39.8579, ['makkah', 'mecca', 'mokka']),
  City('kuala_lumpur', 'কুয়ালালামপুর', 'Kuala Lumpur', 3.1390, 101.6869, ['kuala lumpur', 'malaysia', 'মালয়েশিয়া']),
  City('singapore', 'সিঙ্গাপুর', 'Singapore', 1.3521, 103.8198, ['singapore']),
  City('london', 'লন্ডন', 'London', 51.5074, -0.1278, ['london']),
  City('new_york', 'নিউ ইয়র্ক', 'New York', 40.7128, -74.0060, ['new york', 'newyork']),
  City('toronto', 'টরন্টো', 'Toronto', 43.6532, -79.3832, ['toronto']),
  City('sydney', 'সিডনি', 'Sydney', -33.8688, 151.2093, ['sydney']),
];

City? cityById(String? id) {
  for (final c in cities) {
    if (c.id == id) return c;
  }
  return null;
}

/// The id of a city named in [text] ("sylhete", "চট্টগ্রামের", "in London"),
/// or null. Suffixes like -e/-er/-te and -এ/-ের/-তে are allowed.
String? findCity(String text) {
  final t = normalizeBangla(text).toLowerCase();
  for (final c in cities) {
    for (final name in [c.bn, c.en.toLowerCase(), ...c.aliases]) {
      final n = normalizeBangla(name);
      final latin = RegExp(r'^[a-z]').hasMatch(n);
      final pattern = latin
          ? '(^|[^a-z])${RegExp.escape(n)}(e|er|r|te|y|ay|ey|a)?([^a-z]|\$)'
          : '(^|[^ঀ-৿])${RegExp.escape(n)}(য়|র|ের|এর|তে|ে|এ)?([^ঀ-৿]|\$)';
      if (RegExp(normalizeBangla(pattern)).hasMatch(t)) return c.id;
    }
  }
  return null;
}

class DayForecast {
  const DayForecast({required this.code, required this.max, required this.min, this.rainChance});
  final int code;
  final double max;
  final double min;

  /// Highest chance of rain that day, 0–100 (null if not given).
  final int? rainChance;
}

class WeatherReport {
  const WeatherReport({required this.temp, required this.feelsLike, required this.humidity, required this.code, required this.days});
  final double temp;
  final double feelsLike;
  final int humidity;
  final int code;

  /// [0] = today, [1] = tomorrow (local to the city).
  final List<DayForecast> days;
}

/// Reads an Open-Meteo forecast response. Throws [FormatException] when a
/// field is missing, so a changed API never produces made-up numbers.
WeatherReport parseOpenMeteo(Map<String, dynamic> j) {
  final cur = j['current'];
  final daily = j['daily'];
  if (cur is! Map || daily is! Map) throw const FormatException('no current/daily');
  num n(Object? v) => v is num ? v : throw const FormatException('not a number');
  List<Object?> list(String k) => daily[k] is List ? daily[k] as List<Object?> : throw FormatException('no $k');
  final codes = list('weather_code'), maxs = list('temperature_2m_max'), mins = list('temperature_2m_min');
  final rain = daily['precipitation_probability_max'] is List ? daily['precipitation_probability_max'] as List<Object?> : const <Object?>[];
  final days = <DayForecast>[
    for (var i = 0; i < codes.length && i < maxs.length && i < mins.length; i++)
      DayForecast(
        code: n(codes[i]).toInt(),
        max: n(maxs[i]).toDouble(),
        min: n(mins[i]).toDouble(),
        rainChance: i < rain.length && rain[i] is num ? (rain[i] as num).toInt() : null,
      ),
  ];
  if (days.isEmpty) throw const FormatException('no days');
  return WeatherReport(
    temp: n(cur['temperature_2m']).toDouble(),
    feelsLike: n(cur['apparent_temperature'] ?? cur['temperature_2m']).toDouble(),
    humidity: n(cur['relative_humidity_2m'] ?? 0).toInt(),
    code: n(cur['weather_code']).toInt(),
    days: days,
  );
}

/// WMO weather code → words.
String weatherWords(int code, String lang) {
  final en = lang == 'en';
  return switch (code) {
    0 => en ? 'clear sky' : 'আকাশ পরিষ্কার',
    1 => en ? 'mostly clear' : 'আকাশ প্রায় পরিষ্কার',
    2 => en ? 'partly cloudy' : 'আকাশ আংশিক মেঘলা',
    3 => en ? 'overcast' : 'আকাশ মেঘলা',
    45 || 48 => en ? 'foggy' : 'কুয়াশা',
    >= 51 && <= 57 => en ? 'drizzle' : 'গুঁড়ি গুঁড়ি বৃষ্টি',
    65 || 67 => en ? 'heavy rain' : 'ভারী বৃষ্টি',
    >= 61 && <= 67 => en ? 'rain' : 'বৃষ্টি',
    >= 71 && <= 77 || 85 || 86 => en ? 'snow' : 'তুষারপাত',
    >= 80 && <= 82 => en ? 'rain showers' : 'থেমে থেমে বৃষ্টি',
    >= 95 => en ? 'thunderstorms' : 'বজ্রসহ বৃষ্টি',
    _ => en ? 'mixed weather' : 'মিশ্র আবহাওয়া',
  };
}

/// What Bolo says about [r] for [city]. [day]: 'today' or 'tomorrow'.
String describeWeather(WeatherReport r, City city, {required String day, required String lang}) {
  final en = lang == 'en';
  String deg(double v) => en ? '${v.round()}°' : toBanglaDigits('${v.round()}°');
  String pct(int v) => en ? '$v%' : toBanglaDigits('$v%');
  final name = city.name(lang);
  if (day == 'tomorrow' && r.days.length > 1) {
    final d = r.days[1];
    final rain = d.rainChance == null ? '' : (en ? ', ${pct(d.rainChance!)} chance of rain' : ', বৃষ্টির সম্ভাবনা ${pct(d.rainChance!)}');
    return en
        ? 'Tomorrow in $name: ${weatherWords(d.code, lang)}, ${deg(d.min)} to ${deg(d.max)}$rain. (Source: Open-Meteo)'
        : 'কাল ${city.bnIn} ${weatherWords(d.code, lang)}, তাপমাত্রা ${deg(d.min)} থেকে ${deg(d.max)}$rain। (সূত্র: Open-Meteo)';
  }
  final today = r.days.first;
  final feels = (r.feelsLike - r.temp).abs() >= 2 ? (en ? ', feels like ${deg(r.feelsLike)}' : ', অনুভূত হচ্ছে ${deg(r.feelsLike)}') : '';
  final rain = today.rainChance == null ? '' : (en ? ', ${pct(today.rainChance!)} chance of rain' : ', বৃষ্টির সম্ভাবনা ${pct(today.rainChance!)}');
  return en
      ? 'In $name it is ${deg(r.temp)} now$feels, ${weatherWords(r.code, lang)}. Today ${deg(today.min)} to ${deg(today.max)}$rain. (Source: Open-Meteo)'
      : '${city.bnIn} এখন ${deg(r.temp)}$feels, ${weatherWords(r.code, lang)}। আজ ${deg(today.min)} থেকে ${deg(today.max)}$rain। (সূত্র: Open-Meteo)';
}
