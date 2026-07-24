import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/models/chat_models.dart';
import 'chat_controller.dart';
import 'message_bubble.dart';

class ChatPage extends ConsumerStatefulWidget {
  const ChatPage({super.key});
  @override
  ConsumerState<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends ConsumerState<ChatPage> {
  final input = TextEditingController();
  final scroll = ScrollController();
  final search = TextEditingController();
  @override
  void dispose() {
    input.dispose();
    scroll.dispose();
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chat = ref.watch(chatControllerProvider);
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final side = _Sidebar(controller: chat, search: search);
    return Scaffold(
      drawer: wide ? null : Drawer(child: side),
      appBar: AppBar(
        title: Text(chat.current?.title ?? 'محادثة جديدة'),
        actions: [
          IconButton(
            tooltip: 'مسح المحادثة',
            onPressed: chat.clear,
            icon: const Icon(Icons.cleaning_services_outlined),
          ),
          IconButton(
            tooltip: 'الإعدادات',
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.tune),
          ),
        ],
      ),
      body: Row(
        children: [
          if (wide) SizedBox(width: 300, child: side),
          Expanded(
            child: Column(
              children: [
                Expanded(
                  child: _Messages(controller: chat, scroll: scroll),
                ),
                _Composer(controller: chat, input: input),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.controller, required this.search});
  final ChatController controller;
  final TextEditingController search;
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xff111827),
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton.icon(
            onPressed: controller.newConversation,
            icon: const Icon(Icons.add),
            label: const Text('محادثة جديدة'),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: TextField(
            controller: search,
            onChanged: controller.refresh,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'البحث في المحادثات',
              isDense: true,
            ),
          ),
        ),
        Expanded(
          child: ListView(
            children: controller.conversations
                .map(
                  (c) => ListTile(
                    selected: controller.current?.id == c.id,
                    title: Text(
                      c.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text('${c.tokenCount} tokens'),
                    onTap: () {
                      controller.select(c);
                      Navigator.maybePop(context);
                    },
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        controller.select(c);
                        await controller.removeCurrent();
                      },
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.memory),
          title: const Text('معلومات النموذج'),
          onTap: () => _modelDialog(context),
        ),
        ListTile(
          leading: const Icon(Icons.settings_outlined),
          title: const Text('الإعدادات'),
          onTap: () => context.push('/settings'),
        ),
      ],
    ),
  );
  Future<void> _modelDialog(BuildContext context) async {
    // The status page exposes live model metrics; this keeps navigation lightweight.
    showDialog(
      context: context,
      builder: (_) => const AlertDialog(
        title: Text('معلومات النموذج'),
        content: Text(
          'ارجع إلى شاشة البداية لعرض الحالة والذاكرة وسرعة التوليد.',
        ),
      ),
    );
  }
}

class _Messages extends StatelessWidget {
  const _Messages({required this.controller, required this.scroll});
  final ChatController controller;
  final ScrollController scroll;
  @override
  Widget build(BuildContext context) {
    final messages = controller.current?.messages ?? [];
    if (messages.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_awesome, size: 50),
            SizedBox(height: 12),
            Text('كيف يمكنني مساعدتك؟'),
          ],
        ),
      );
    }
    return ListView.builder(
      controller: scroll,
      padding: const EdgeInsets.all(18),
      itemCount: messages.length + (controller.error == null ? 0 : 1),
      itemBuilder: (context, index) {
        if (index == messages.length) {
          return Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              controller.error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          );
        }
        final message = messages[index];
        return MessageBubble(
          message: message,
          onDelete: () => controller.deleteMessage(index),
          onRegenerate: controller.regenerate,
          onEdit: () => _edit(context, controller, index, message),
        );
      },
    );
  }

  void _edit(
    BuildContext context,
    ChatController controller,
    int index,
    ChatMessage message,
  ) {
    final text = TextEditingController(text: message.content);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('تعديل الرسالة'),
        content: TextField(controller: text, maxLines: 8),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () {
              controller.editMessage(index, text.text);
              Navigator.pop(context);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({required this.controller, required this.input});
  final ChatController controller;
  final TextEditingController input;
  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: input,
              minLines: 1,
              maxLines: 7,
              onSubmitted: (_) => _send(),
              decoration: const InputDecoration(hintText: 'اكتب رسالتك…'),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            tooltip: controller.generating ? 'إيقاف' : 'إرسال',
            icon: Icon(controller.generating ? Icons.stop : Icons.send),
            onPressed: controller.generating ? controller.stop : _send,
          ),
        ],
      ),
    ),
  );
  void _send() {
    controller.send(input.text);
    input.clear();
  }
}
