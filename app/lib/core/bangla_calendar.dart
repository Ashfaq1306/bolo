import 'bangla_digits.dart';
import 'dhaka_time.dart';

/// A date in the Bangla calendar (বঙ্গাব্দ) as used in Bangladesh since the
/// 2019 revision: the year starts on 14 April (পহেলা বৈশাখ); বৈশাখ–আশ্বিন
/// have 31 days, কার্তিক–মাঘ and চৈত্র 30, ফাল্গুন 29 (30 when that
/// February is in a Gregorian leap year).
class BanglaDate {
  const BanglaDate(this.year, this.month, this.day);

  /// বঙ্গাব্দ year, e.g. 1433.
  final int year;

  /// 1 = বৈশাখ … 12 = চৈত্র.
  final int month;
  final int day;

  static const monthsBn = ['বৈশাখ', 'জ্যৈষ্ঠ', 'আষাঢ়', 'শ্রাবণ', 'ভাদ্র', 'আশ্বিন', 'কার্তিক', 'অগ্রহায়ণ', 'পৌষ', 'মাঘ', 'ফাল্গুন', 'চৈত্র'];
  static const monthsEn = ['Boishakh', 'Joishtho', 'Asharh', 'Srabon', 'Bhadro', 'Ashwin', 'Kartik', 'Agrahayan', 'Poush', 'Magh', 'Falgun', 'Chaitra'];

  /// Two months per season: গ্রীষ্ম, বর্ষা, শরৎ, হেমন্ত, শীত, বসন্ত.
  static const seasonsBn = ['গ্রীষ্মকাল', 'বর্ষাকাল', 'শরৎকাল', 'হেমন্তকাল', 'শীতকাল', 'বসন্তকাল'];
  static const seasonsEn = ['summer', 'monsoon', 'autumn', 'late autumn (Hemanta)', 'winter', 'spring'];

  /// The Bangla date of [instant], by the date in Dhaka.
  factory BanglaDate.of(DateTime instant) {
    final d = DhakaTime.toDhaka(instant);
    return BanglaDate.fromGregorian(d.year, d.month, d.day);
  }

  factory BanglaDate.fromGregorian(int y, int m, int d) {
    final date = DateTime.utc(y, m, d);
    final startYear = (m > 4 || (m == 4 && d >= 14)) ? y : y - 1;
    var days = date.difference(DateTime.utc(startYear, 4, 14)).inDays;
    // ফাল্গুন falls in February/March of startYear + 1.
    final next = startYear + 1;
    final leap = (next % 4 == 0 && next % 100 != 0) || next % 400 == 0;
    final lengths = [31, 31, 31, 31, 31, 31, 30, 30, 30, 30, leap ? 30 : 29, 30];
    var month = 0;
    while (month < 11 && days >= lengths[month]) {
      days -= lengths[month];
      month++;
    }
    return BanglaDate(startYear - 593, month + 1, days + 1);
  }

  String season(String lang) => (lang == 'en' ? seasonsEn : seasonsBn)[(month - 1) ~/ 2];

  /// "১৬ অগ্রহায়ণ ১৪৩৩" / "16 Agrahayan 1433".
  String format(String lang) => lang == 'en'
      ? '$day ${monthsEn[month - 1]} $year'
      : toBanglaDigits('$day ${monthsBn[month - 1]} $year');

  @override
  bool operator ==(Object other) => other is BanglaDate && other.year == year && other.month == month && other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => 'BanglaDate($year-$month-$day)';
}
