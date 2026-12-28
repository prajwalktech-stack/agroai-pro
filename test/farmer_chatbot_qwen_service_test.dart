import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:agroai_pro/config/api_keys.dart';
import 'package:agroai_pro/features/farmer/chatbot/services/gemini_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

class _CapturingQwenClient extends http.BaseClient {
  final List<Map<String, dynamic>> capturedRequests = [];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final body = request is http.Request ? request.body : '';
    capturedRequests.add({
      'method': request.method,
      'url': request.url.toString(),
      'headers': Map<String, String>.from(request.headers),
      'body': body.isNotEmpty
          ? jsonDecode(body) as Map<String, dynamic>
          : <String, dynamic>{},
    });

    final bytes = utf8.encode(
      jsonEncode({
        'choices': [
          {
            'message': {'content': 'Mock Qwen response: irrigate every 3 days.'}
          }
        ]
      }),
    );

    return http.StreamedResponse(
      Stream<List<int>>.value(Uint8List.fromList(bytes)),
      200,
      headers: {'content-type': 'application/json'},
      request: request,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Farmer chatbot Qwen service', () {
    test('returns safe fallback when QWEN_API_BASE_URL is not configured', () async {
      if (ApiKeys.hasQwenBaseUrl) {
        return;
      }

      final service = GeminiService();
      final answer = await service.sendChatMessage('How to control aphids?');

      expect(answer.trim().isNotEmpty, isTrue);
      expect(answer.toLowerCase(), contains('pest'));
    });

    test('sends OpenAI-compatible request to Qwen and parses response', () async {
      final client = _CapturingQwenClient();

      final service = GeminiService(
        client: client,
        qwenBaseUrl: 'http://localhost/v1',
        qwenModel: ApiKeys.qwenModel,
        skipQuotaChecks: true,
      );
      final answer = await service.sendTextQuery(
        'Give irrigation advice for tomato in summer',
      );

      expect(answer, contains('Mock Qwen response'));
      expect(client.capturedRequests, hasLength(1));
      expect(client.capturedRequests.first['method'], equals('POST'));
      expect(
        client.capturedRequests.first['url'],
        contains('/chat/completions'),
      );

      final body = client.capturedRequests.first['body'] as Map<String, dynamic>;
      expect(body['model'], equals(ApiKeys.qwenModel));
      expect(body['messages'], isA<List>());
      expect((body['messages'] as List).last, isA<Map>());
    });
  });
}
