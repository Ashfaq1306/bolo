import 'package:bolo_app/features/command/transcript_normalizer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('number words (only before a time or money unit)', () {
    test('Bangla clock times', () {
      expect(numberWordsToDigits('কাল সকাল দশটায় অফিস'), 'কাল সকাল 10টায় অফিস');
      expect(numberWordsToDigits('নয়টায় ক্লাস'), '9টায় ক্লাস');
      expect(numberWordsToDigits('সাড়ে দশটায় মিটিং'), '10:30টায় মিটিং');
      expect(numberWordsToDigits('পৌনে আটটায়'), '7:45টায়');
      expect(numberWordsToDigits('দেড়টায় খাবার'), '1:30টায় খাবার');
      expect(numberWordsToDigits('বারোটা বাজে'), '12টা বাজে');
    });

    test('Bangla amounts, including compounds', () {
      expect(numberWordsToDigits('রিকশা ভাড়া পঞ্চাশ টাকা'), 'রিকশা ভাড়া 50 টাকা');
      expect(numberWordsToDigits('পাঁচশ পঞ্চাশ টাকা'), '550 টাকা');
      expect(numberWordsToDigits('পাঁচ শ টাকা'), '500 টাকা');
      expect(numberWordsToDigits('এক হাজার পাঁচশ টাকা'), '1500 টাকা');
      expect(numberWordsToDigits('দেড় হাজার টাকা'), '1500 টাকা');
      expect(numberWordsToDigits('সাড়ে তিন হাজার টাকা'), '3500 টাকা');
    });

    test('words that only look like numbers are left alone', () {
      expect(numberWordsToDigits('একটা গান চালাও'), 'একটা গান চালাও');
      expect(numberWordsToDigits('দুইটা কাজ আছে'), 'দুইটা কাজ আছে');
      expect(numberWordsToDigits('শুক্রবার ক্লাস'), 'শুক্রবার ক্লাস');
      expect(numberWordsToDigits('দশ মিনিট পরে'), '10 মিনিট পরে');
      // 1.5 would be misread as 5 later: keep the words.
      expect(numberWordsToDigits('দেড় ঘণ্টা পরে'), 'দেড় ঘণ্টা পরে');
      expect(numberWordsToDigits('ami ek kotha boli'), 'ami ek kotha boli');
    });

    test('English and Banglish', () {
      expect(numberWordsToDigits('remind me at ten am'), 'remind me at 10 am');
      expect(numberWordsToDigits('fifty taka for lunch'), '50 taka for lunch');
      expect(numberWordsToDigits('kal dosh tay class'), 'kal 10 tay class');
      expect(numberWordsToDigits('panch sho taka'), '500 taka');
      expect(numberWordsToDigits('one more thing'), 'one more thing');
    });
  });

  test('"10 a.m." as Google writes it', () {
    expect(dottedMeridiem('tomorrow at 10 a.m.'), 'tomorrow at 10 am');
    expect(dottedMeridiem('at 7:30 P.M. today'), 'at 7:30 pm today');
    expect(dottedMeridiem("at 9 o'clock"), 'at 9 oclock');
    expect(dottedMeridiem('a.m.r kotha'), 'a.m.r kotha', reason: 'not a time');
  });

  group('the assistant name said first', () {
    test('removed after a greeting or with a comma', () {
      expect(stripAssistantName('Bolo, remind me to call Rahim'), 'remind me to call Rahim');
      expect(stripAssistantName('hey bolo set an alarm'), 'set an alarm');
      expect(stripAssistantName('বলো, কাল সকালে মনে করিয়ে দিও'), 'কাল সকালে মনে করিয়ে দিও');
      expect(stripAssistantName('Nova, call mom', assistantName: 'Nova'), 'call mom');
    });

    test('"bolo" as the verb "say" is kept', () {
      expect(stripAssistantName('bolo to aaj ki bar'), 'bolo to aaj ki bar');
      expect(stripAssistantName('ekta joke bolo'), 'ekta joke bolo');
      expect(stripAssistantName('Hello, Bolo.'), 'Hello, Bolo.', reason: 'nothing after the name: a greeting');
    });
  });

  group('English heard by the Bangla recognizer', () {
    test('mostly-English sentences get an English reading', () {
      expect(englishFromBanglaScript('রিমাইন্ড মি টু কল রহিম টুমরো অ্যাট টেন এএম'), 'remind me to call রহিম tomorrow at ten am');
      expect(englishFromBanglaScript('হোয়াট ইজ দ্য টাইম'), 'what is the time');
      expect(englishFromBanglaScript('মিটিং অ্যাট টু পিএম'), 'meeting at 2 pm');
    });

    test('Bangla sentences with a few English loanwords are left alone', () {
      expect(englishFromBanglaScript('আমার কালকে সকাল ৯ টায় ক্লাস আছে আমাকে মনে করিয়ে দিও'), isNull);
      expect(englishFromBanglaScript('রহিমকে কল দাও'), isNull);
      expect(englishFromBanglaScript('remind me to call rahim'), isNull, reason: 'already English');
    });
  });

  test('prepareTranscript keeps the original and combines the steps', () {
    final p = prepareTranscript('  Bolo,  রিমাইন্ড মি টু কল রহিম টুমরো অ্যাট টেন এএম ');
    expect(p.original, 'Bolo, রিমাইন্ড মি টু কল রহিম টুমরো অ্যাট টেন এএম');
    expect(p.text, 'রিমাইন্ড মি টু কল রহিম টুমরো অ্যাট টেন এএম');
    expect(p.englishReading, 'remind me to call রহিম tomorrow at 10 am');

    final bn = prepareTranscript('কাল সকাল দশটায় মনে করিয়ে দিও');
    expect(bn.text, 'কাল সকাল 10টায় মনে করিয়ে দিও');
    expect(bn.englishReading, isNull);
  });
}
