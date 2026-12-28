import 'package:flutter_test/flutter_test.dart';
import 'package:agroai_pro/services/speech_commands.dart';

void main() {
  group('parseSpeechCommand', () {
    test('English phone/email/resend/back/otp detection', () {
      expect(
        parseSpeechCommand('please enter my phone number', 'en'),
        SpeechCommandType.phone,
      );
      expect(
        parseSpeechCommand('use my email instead', 'en'),
        SpeechCommandType.email,
      );
      expect(
        parseSpeechCommand('resend the code', 'en'),
        SpeechCommandType.resend,
      );
      expect(parseSpeechCommand('go back', 'en'), SpeechCommandType.back);
      expect(
        parseSpeechCommand('enter OTP now', 'en'),
        SpeechCommandType.focusOtp,
      );
    });

    test('Hindi keywords', () {
      expect(
        parseSpeechCommand('कृपया फोन नंबर डालें', 'hi'),
        SpeechCommandType.phone,
      );
      expect(
        parseSpeechCommand('ईमेल से साइन इन करें', 'hi'),
        SpeechCommandType.email,
      );
      expect(
        parseSpeechCommand('फिर से भेजें', 'hi'),
        SpeechCommandType.resend,
      );
      expect(parseSpeechCommand('वापस जाएँ', 'hi'), SpeechCommandType.back);
      expect(
        parseSpeechCommand('ओटीपी डालो', 'hi'),
        SpeechCommandType.focusOtp,
      );
    });

    test('Kannada keywords', () {
      expect(
        parseSpeechCommand('ದಯವಿಟ್ಟು ಫೋನ್ ಸಂಖ್ಯೆಯನ್ನು ನಮೂದಿಸಿ', 'kn'),
        SpeechCommandType.phone,
      );
      expect(parseSpeechCommand('ಇಮೇಲ್ ಬಳಸಿ', 'kn'), SpeechCommandType.email);
      expect(
        parseSpeechCommand('ಮತ್ತು ಮತ್ತೆ ಕಳುಹಿಸಿ', 'kn'),
        SpeechCommandType.resend,
      );
      expect(parseSpeechCommand('ಹಿಂದಕ್ಕೆ ಹೋಗಿ', 'kn'), SpeechCommandType.back);
      expect(
        parseSpeechCommand('ಒಟಿಪಿ ನಮೂದಿಸಿ', 'kn'),
        SpeechCommandType.focusOtp,
      );
    });

    test('Telugu keywords', () {
      expect(
        parseSpeechCommand('దయచేసి ఫోన్ సంఖ్య నమోదు చేయండి', 'te'),
        SpeechCommandType.phone,
      );
      expect(
        parseSpeechCommand('ఈమెయిల్ ఉపయోగించు', 'te'),
        SpeechCommandType.email,
      );
      expect(
        parseSpeechCommand('మళ్లీ పంపండి', 'te'),
        SpeechCommandType.resend,
      );
      expect(
        parseSpeechCommand('వెనుకకు వెళ్లు', 'te'),
        SpeechCommandType.back,
      );
      expect(
        parseSpeechCommand('ఓటిపి నమోదు చేయండి', 'te'),
        SpeechCommandType.focusOtp,
      );
    });

    test('Tamil keywords', () {
      expect(
        parseSpeechCommand('தொலைபேசி எண்ணை உள்ளிடவும்', 'ta'),
        SpeechCommandType.phone,
      );
      expect(
        parseSpeechCommand('மின்னஞ்சலை பயன்படுத்தவும்', 'ta'),
        SpeechCommandType.email,
      );
      expect(
        parseSpeechCommand('மீண்டும் அனுப்பு', 'ta'),
        SpeechCommandType.resend,
      );
      expect(
        parseSpeechCommand('பின் செல்லுங்கள்', 'ta'),
        SpeechCommandType.back,
      );
      expect(
        parseSpeechCommand('ஓடிபி உள்ளிடவும்', 'ta'),
        SpeechCommandType.focusOtp,
      );
    });

    test('Unknown returns unknown', () {
      expect(
        parseSpeechCommand('i like potatoes', 'en'),
        SpeechCommandType.unknown,
      );
    });
  });
}
