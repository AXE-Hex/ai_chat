import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../../core/api/local_api.dart';
import '../../../core/models/chat_models.dart';

final chatControllerProvider = ChangeNotifierProvider(
  (ref) => ChatController(),
);

class ChatController extends ChangeNotifier {
  ChatController() {
    refresh();
    _loadSettings();
  }
  final List<Conversation> conversations = [];
  Conversation? current;
  GenerationSettings settings = const GenerationSettings();
  bool generating = false;
  String? error;

  Future<void> refresh([String query = '']) async {
    try {
      conversations
        ..clear()
        ..addAll(await api.conversations(query));
      if (current != null) {
        final matches = conversations.where((c) => c.id == current!.id);
        current = matches.isEmpty ? current : matches.first;
      }
      notifyListeners();
    } catch (e) {
      error = '$e';
      notifyListeners();
    }
  }

  Future<void> _loadSettings() async {
    try {
      settings = await api.settings();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> updateSettings(GenerationSettings value) async {
    settings = value;
    notifyListeners();
    await api.saveSettings(value);
  }

  void select(Conversation value) {
    current = value;
    error = null;
    notifyListeners();
  }

  void newConversation() {
    current = null;
    error = null;
    notifyListeners();
  }

  Future<void> send(String text) async {
    if (text.trim().isEmpty || generating) return;
    final now = DateTime.now().toUtc().toIso8601String();
    final user = ChatMessage(id: _id(), role: 'user', content: text.trim());
    final existing = current;
    current = Conversation(
      id: existing?.id ?? _id(),
      title: existing?.title ?? _title(text),
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
      messages: [...?existing?.messages, user],
      tokenCount: (existing?.tokenCount ?? 0) + _tokens(text),
    );
    await _streamResponse();
  }

  Future<void> _streamResponse() async {
    if (current == null) return;
    generating = true;
    error = null;
    notifyListeners();
    var reply = '';
    try {
      await for (final token in api.generate(current!.messages, settings)) {
        reply += token;
        current = _replaceMessages([
          ...current!.messages.where(
            (m) => m.role != 'assistant' || m != current!.messages.last,
          ),
          ChatMessage(id: 'streaming', role: 'assistant', content: reply),
        ]);
        notifyListeners();
      }
      final messages = [...current!.messages];
      if (messages.isNotEmpty && messages.last.id == 'streaming') {
        messages[messages.length - 1] = ChatMessage(
          id: _id(),
          role: 'assistant',
          content: reply,
        );
      }
      current = _replaceMessages(messages);
      await _persist();
    } catch (e) {
      error = 'تعذر إنشاء الرد: $e';
    } finally {
      generating = false;
      notifyListeners();
    }
  }

  Future<void> regenerate() async {
    final value = current;
    if (value == null || generating) return;
    final messages = [...value.messages];
    if (messages.isNotEmpty && messages.last.role == 'assistant') {
      messages.removeLast();
    }
    current = _replaceMessages(messages);
    await _streamResponse();
  }

  Future<void> deleteMessage(int index) async {
    if (current == null) return;
    final messages = [...current!.messages]..removeAt(index);
    current = _replaceMessages(messages);
    await _persist();
    notifyListeners();
  }

  Future<void> editMessage(int index, String text) async {
    if (current == null || text.trim().isEmpty) return;
    final messages = [...current!.messages];
    messages[index] = messages[index].copyWith(content: text.trim());
    if (index + 1 < messages.length &&
        messages[index + 1].role == 'assistant') {
      messages.removeAt(index + 1);
    }
    current = _replaceMessages(messages);
    await _persist();
    notifyListeners();
  }

  Future<void> clear() async {
    if (current == null) return;
    current = _replaceMessages([]);
    await _persist();
    notifyListeners();
  }

  Future<void> removeCurrent() async {
    if (current == null) return;
    await api.deleteConversation(current!.id);
    current = null;
    await refresh();
  }

  Future<void> stop() async {
    await api.stop();
    generating = false;
    notifyListeners();
  }

  Conversation _replaceMessages(List<ChatMessage> messages) => Conversation(
    id: current!.id,
    title: current!.title,
    createdAt: current!.createdAt,
    updatedAt: DateTime.now().toUtc().toIso8601String(),
    messages: messages,
    tokenCount: messages.fold(0, (sum, m) => sum + _tokens(m.content)),
  );
  Future<void> _persist() async {
    if (current != null) {
      await api.saveConversation(current!);
      await refresh();
    }
  }

  int _tokens(String text) => (text.length / 4).ceil();
  String _title(String text) =>
      text.length > 42 ? '${text.substring(0, 42)}…' : text;
  String _id() => DateTime.now().microsecondsSinceEpoch.toRadixString(36);
}
