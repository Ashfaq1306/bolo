import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'weather.dart';
import 'wiki.dart';

enum OnlineFailure { offline, server }

class OnlineError implements Exception {
  const OnlineError(this.failure);
  final OnlineFailure failure;
  @override
  String toString() => 'OnlineError($failure)';
}

/// Answers Bolo fetches from the internet, only after the user agreed
/// (Settings → Online answers, or "yes" the first time they ask).
///
/// What leaves the phone, and nothing else:
/// - weather: the coordinates of the city asked about (from a fixed list);
/// - lookup: the topic of the question ("Padma Bridge"), not the sentence.
/// No account, records, contacts, location or history. Nothing is logged.
abstract class OnlineAnswers {
  Future<WeatherReport> weather(City city);

  /// The article that answers [topic], in [lang] when Wikipedia has it in
  /// that language; null when no article clearly matches.
  Future<WikiAnswer?> lookup(String topic, {required String lang});
}

class HttpOnlineAnswers implements OnlineAnswers {
  HttpOnlineAnswers({HttpClient Function()? client}) : _newClient = client ?? HttpClient.new;

  final HttpClient Function() _newClient;

  /// Wikimedia asks API users to identify themselves; this names the app,
  /// never the user.
  static const userAgent = 'BoloAssistant/1.3 (https://github.com/Ashfaq1306/bolo)';
  static const _timeout = Duration(seconds: 8);

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    final client = _newClient()
      ..connectionTimeout = const Duration(seconds: 6)
      ..userAgent = userAgent;
    try {
      final req = await client.getUrl(uri).timeout(_timeout);
      req.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final res = await req.close().timeout(_timeout);
      if (res.statusCode != 200) {
        await res.drain<void>();
        throw const OnlineError(OnlineFailure.server);
      }
      final body = await res.transform(utf8.decoder).join().timeout(_timeout);
      final json = jsonDecode(body);
      if (json is! Map<String, dynamic>) throw const OnlineError(OnlineFailure.server);
      return json;
    } on OnlineError {
      rethrow;
    } on SocketException {
      throw const OnlineError(OnlineFailure.offline);
    } on TimeoutException {
      throw const OnlineError(OnlineFailure.offline);
    } on HandshakeException {
      throw const OnlineError(OnlineFailure.offline);
    } on HttpException {
      throw const OnlineError(OnlineFailure.server);
    } on FormatException {
      throw const OnlineError(OnlineFailure.server);
    } finally {
      client.close(force: true);
    }
  }

  @override
  Future<WeatherReport> weather(City city) async {
    final json = await _getJson(Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': city.lat.toStringAsFixed(2),
      'longitude': city.lon.toStringAsFixed(2),
      'current': 'temperature_2m,apparent_temperature,relative_humidity_2m,weather_code',
      'daily': 'weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max',
      'timezone': 'auto',
      'forecast_days': '2',
    }));
    try {
      return parseOpenMeteo(json);
    } on FormatException {
      throw const OnlineError(OnlineFailure.server);
    }
  }

  Future<List<WikiPage>> _search(String site, String topic) async {
    final json = await _getJson(Uri.https('$site.wikipedia.org', '/w/api.php', {
      'action': 'query',
      'format': 'json',
      'formatversion': '2',
      'generator': 'search',
      'gsrsearch': topic,
      'gsrlimit': '3',
      'gsrnamespace': '0',
      'prop': 'extracts|langlinks|pageprops',
      'exintro': '1',
      'explaintext': '1',
      'exlimit': '3',
      'lllang': site == 'en' ? 'bn' : 'en',
      'ppprop': 'disambiguation',
      'redirects': '1',
    }));
    return _pages(json);
  }

  List<WikiPage> _pages(Map<String, dynamic> json) {
    final pages = (json['query'] is Map ? (json['query'] as Map)['pages'] : null);
    if (pages is! List) return const [];
    return [
      for (final p in pages.whereType<Map>())
        WikiPage(
          title: '${p['title'] ?? ''}',
          extract: '${p['extract'] ?? ''}',
          rank: p['index'] is int ? p['index'] as int : 99,
          disambiguation: p['pageprops'] is Map && (p['pageprops'] as Map).containsKey('disambiguation'),
          otherLangTitle: p['langlinks'] is List && (p['langlinks'] as List).isNotEmpty && (p['langlinks'] as List).first is Map
              ? '${((p['langlinks'] as List).first as Map)['title'] ?? ''}'
              : null,
        ),
    ];
  }

  Future<String> _extract(String site, String title) async {
    final json = await _getJson(Uri.https('$site.wikipedia.org', '/w/api.php', {
      'action': 'query',
      'format': 'json',
      'formatversion': '2',
      'prop': 'extracts',
      'exintro': '1',
      'explaintext': '1',
      'titles': title,
      'redirects': '1',
    }));
    final pages = _pages(json);
    return pages.isEmpty ? '' : pages.first.extract;
  }

  @override
  Future<WikiAnswer?> lookup(String topic, {required String lang}) async {
    final bangla = RegExp(r'[ঀ-৿]').hasMatch(topic);
    final site = bangla ? 'bn' : 'en';
    final page = bestPage(topic, await _search(site, topic));
    if (page == null) return null;
    // Banglish question, English article: read the Bangla article if there is one.
    if (site == 'en' && lang == 'bn' && (page.otherLangTitle ?? '').isNotEmpty) {
      final bn = await _extract('bn', page.otherLangTitle!).catchError((_) => '');
      final text = firstSentences(bn, 2);
      if (text.isNotEmpty) return WikiAnswer(title: page.otherLangTitle!, text: text, lang: 'bn');
    }
    return WikiAnswer(title: page.title, text: firstSentences(page.extract, 2), lang: site);
  }
}
