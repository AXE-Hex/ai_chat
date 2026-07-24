import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_highlight/themes/atom-one-dark.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:highlight/highlight.dart' as highlight;
import '../../../core/models/chat_models.dart';

class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    required this.onEdit,
    required this.onDelete,
    required this.onRegenerate,
  });
  final ChatMessage message;
  final VoidCallback onEdit, onDelete, onRegenerate;
  @override
  Widget build(BuildContext context) {
    final user = message.role == 'user';
    return Align(
      alignment: user ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 850),
        child: Card(
          color: user ? Theme.of(context).colorScheme.primaryContainer : null,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user ? 'أنت' : 'Qwen3',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 7),
                MarkdownBody(
                  data: message.content,
                  selectable: true,
                  styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)),
                  syntaxHighlighter: _Syntax(),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 2,
                  children: [
                    IconButton(
                      tooltip: 'نسخ',
                      icon: const Icon(Icons.copy_outlined, size: 18),
                      onPressed: () => Clipboard.setData(
                        ClipboardData(text: message.content),
                      ),
                    ),
                    if (user)
                      IconButton(
                        tooltip: 'تعديل',
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        onPressed: onEdit,
                      ),
                    IconButton(
                      tooltip: 'حذف',
                      icon: const Icon(Icons.delete_outline, size: 18),
                      onPressed: onDelete,
                    ),
                    if (!user)
                      IconButton(
                        tooltip: 'إعادة التوليد',
                        icon: const Icon(Icons.refresh, size: 18),
                        onPressed: onRegenerate,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Syntax extends SyntaxHighlighter {
  @override
  TextSpan format(String source) => TextSpan(
    style: atomOneDarkTheme['root']?.copyWith(fontFamily: 'monospace'),
    children: _spans(highlight.highlight.parse(source).nodes ?? []),
  );

  List<TextSpan> _spans(List<highlight.Node> nodes) => nodes.map((node) {
    final children = node.children == null ? null : _spans(node.children!);
    return TextSpan(
      text: node.value,
      style: node.className == null ? null : atomOneDarkTheme[node.className!],
      children: children,
    );
  }).toList();
}
