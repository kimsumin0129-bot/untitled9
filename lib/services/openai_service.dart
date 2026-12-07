import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/ai_config.dart';

/// OpenAI에 요청하고 JSON(Map)으로 받아오는 공용 함수
Future<Map<String, dynamic>> callOpenAiJson(
    List<Map<String, dynamic>> content) async {
  final res = await http
      .post(
    Uri.parse(kOpenAiEndpoint),
    headers: {
      'Authorization': 'Bearer $openAiKey',
      'Content-Type': 'application/json',
    },
    body: jsonEncode({
      'model': kOpenAiModel,
      'temperature': kOpenAiTemperature,
      'response_format': {'type': 'json_object'},
      'messages': [
        {'role': 'user', 'content': content},
      ],
    }),
  )
      .timeout(kOpenAiTimeout);

  if (res.statusCode != 200) {
    throw Exception('OpenAI ${res.statusCode}: ${utf8.decode(res.bodyBytes)}');
  }

  final body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  final String? text = body['choices']?[0]?['message']?['content'] as String?;
  if (text == null) throw Exception('AI 응답이 비어 있습니다.');

  String cleanJson = text.trim();
  if (cleanJson.startsWith('```')) {
    cleanJson =
        cleanJson.replaceAll(RegExp(r'^```json\s*|^```\s*|```$'), '').trim();
  }
  return jsonDecode(cleanJson) as Map<String, dynamic>;
}
