import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/theme/app_theme.dart';
import 'features/chat/presentation/chat_page.dart';
import 'features/settings/presentation/settings_page.dart';
import 'features/status/presentation/status_page.dart';

final routerProvider = Provider<GoRouter>(
  (ref) => GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, _) => const StatusPage()),
      GoRoute(path: '/chat', builder: (_, _) => const ChatPage()),
      GoRoute(path: '/settings', builder: (_, _) => const SettingsPage()),
    ],
  ),
);

void main() => runApp(const ProviderScope(child: AiChatApp()));

class AiChatApp extends ConsumerWidget {
  const AiChatApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    title: 'AI Chat Local',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.dark,
    routerConfig: ref.watch(routerProvider),
  );
}
