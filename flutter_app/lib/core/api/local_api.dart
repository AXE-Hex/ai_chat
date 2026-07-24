import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/chat_models.dart';

class LocalApi {
  LocalApi({http.Client? client, this.baseUrl = 'http://127.0.0.1:8000'})
    : _client = client ?? http.Client();
  final http.Client _client;
  final String baseUrl;
  Uri _uri(String path) => Uri.parse('$baseUrl$path');
  Future<Map<String, dynamic>> _get(String path) async =>
      jsonDecode((await _client.get(_uri(path))).body) as Map<String, dynamic>;
  Future<Map<String, dynamic>> status() => _get('/status');
  Future<Map<String, dynamic>> model() => _get('/model');
  Future<Map<String, dynamic>> metrics() => _get('/metrics');
  Future<void> start() async {
    await _client.post(_uri('/start'));
  }

  Future<void> stop() async {
    await _client.post(_uri('/stop'));
  }

  Future<GenerationSettings> settings() async =>
      GenerationSettings.fromJson(await _get('/settings'));
  Future<void> saveSettings(GenerationSettings value) async => _client.post(
    _uri('/settings'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode(value.toJson()),
  );
  Future<List<Conversation>> conversations([String search = '']) async {
    final response = await _client.get(
      _uri('/conversations?q=${Uri.encodeQueryComponent(search)}'),
    );
    return (jsonDecode(response.body) as List)
        .map((e) => Conversation.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveConversation(Conversation value) async => _client.post(
    _uri('/conversation'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode(value.toJson()),
  );
  Future<void> deleteConversation(String id) async {
    await _client.delete(_uri('/conversation/$id'));
  }

  Stream<String> generate(
    List<ChatMessage> messages,
    GenerationSettings settings,
  ) async* {
    final request = http.Request('POST', _uri('/generate'))
      ..headers['Content-Type'] = 'application/json'
      ..body = jsonEncode({
        'messages': messages.map((m) => m.toJson()).toList(),
        'settings': settings.toJson(),
      });
    final response = await _client.send(request);
    await for (final line
        in response.stream
            .transform(utf8.decoder)
            .transform(const LineSplitter())) {
      if (!line.startsWith('data: ') || line == 'data: [DONE]') {
        continue;
      }
      final payload = jsonDecode(line.substring(6)) as Map<String, dynamic>;
      if (payload['error'] != null) {
        throw StateError(payload['error'] as String);
      }
      yield payload['token'] as String;
    }
  }
}

final api = LocalApi();
