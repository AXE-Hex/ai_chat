class ChatMessage {
  const ChatMessage({required this.role, required this.content, this.id = ''});
  final String id;
  final String role;
  final String content;
  ChatMessage copyWith({String? content}) =>
      ChatMessage(id: id, role: role, content: content ?? this.content);
  Map<String, dynamic> toJson() => {'id': id, 'role': role, 'content': content};
  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
    id: json['id'] as String? ?? '',
    role: json['role'] as String,
    content: json['content'] as String,
  );
}

class Conversation {
  const Conversation({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    required this.messages,
    required this.tokenCount,
  });
  final String id, title, createdAt, updatedAt;
  final int tokenCount;
  final List<ChatMessage> messages;
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'created_at': createdAt,
    'updated_at': updatedAt,
    'messages': messages.map((m) => m.toJson()).toList(),
    'token_count': tokenCount,
  };
  factory Conversation.fromJson(Map<String, dynamic> json) => Conversation(
    id: json['id'] as String,
    title: json['title'] as String,
    createdAt: json['created_at'] as String,
    updatedAt: json['updated_at'] as String,
    tokenCount: json['token_count'] as int? ?? 0,
    messages: (json['messages'] as List)
        .map((m) => ChatMessage.fromJson(m as Map<String, dynamic>))
        .toList(),
  );
}

class GenerationSettings {
  const GenerationSettings({
    this.temperature = .7,
    this.topP = .9,
    this.topK = 50,
    this.maxTokens = 1024,
    this.repetitionPenalty = 1.05,
    this.contextLength = 8192,
  });
  final double temperature, topP, repetitionPenalty;
  final int topK, maxTokens, contextLength;
  Map<String, dynamic> toJson() => {
    'temperature': temperature,
    'top_p': topP,
    'top_k': topK,
    'max_tokens': maxTokens,
    'repetition_penalty': repetitionPenalty,
    'context_length': contextLength,
  };
  factory GenerationSettings.fromJson(Map<String, dynamic> json) =>
      GenerationSettings(
        temperature: (json['temperature'] as num?)?.toDouble() ?? .7,
        topP: (json['top_p'] as num?)?.toDouble() ?? .9,
        topK: (json['top_k'] as num?)?.toInt() ?? 50,
        maxTokens: (json['max_tokens'] as num?)?.toInt() ?? 1024,
        repetitionPenalty:
            (json['repetition_penalty'] as num?)?.toDouble() ?? 1.05,
        contextLength: (json['context_length'] as num?)?.toInt() ?? 8192,
      );
}
