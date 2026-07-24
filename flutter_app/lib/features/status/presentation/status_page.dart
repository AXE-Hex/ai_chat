import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/api/local_api.dart';

class StatusPage extends StatefulWidget {
  const StatusPage({super.key});
  @override
  State<StatusPage> createState() => _StatusPageState();
}

class _StatusPageState extends State<StatusPage> {
  Map<String, dynamic>? status, model, metrics;
  String? error;
  bool starting = false;
  Timer? timer;
  @override
  void initState() {
    super.initState();
    _refresh();
    timer = Timer.periodic(const Duration(seconds: 3), (_) => _refresh());
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      final results = await Future.wait([
        api.status(),
        api.model(),
        api.metrics(),
      ]);
      if (mounted) {
        setState(() {
          status = results[0];
          model = results[1];
          metrics = results[2];
          error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
  }

  Future<void> _start() async {
    setState(() => starting = true);
    try {
      await api.start();
      await _refresh();
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ready = status?['model'] == 'ready';
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(32),
            shrinkWrap: true,
            children: [
              const Icon(Icons.auto_awesome, size: 74),
              const SizedBox(height: 12),
              Text(
                'AI Chat Local',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 28),
              _card('الخادم', status?['server'] ?? 'غير متصل', status != null),
              _card('النموذج', status?['model'] ?? 'متوقف', ready),
              if (model != null)
                _card(
                  'الجهاز',
                  '${model!['device']} • ${model!['tokens_per_second']?.toStringAsFixed(1) ?? 0} tokens/sec',
                  ready,
                ),
              if (metrics != null)
                _card(
                  'الموارد',
                  '${metrics!['ram_mb']} MB RAM • ${metrics!['cpu_percent']}% CPU',
                  true,
                ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              const SizedBox(height: 18),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 12,
                children: [
                  FilledButton.icon(
                    onPressed: starting || ready ? null : _start,
                    icon: starting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.play_arrow),
                    label: const Text('Start Model'),
                  ),
                  OutlinedButton.icon(
                    onPressed: ready
                        ? () async {
                            await api.stop();
                            await _refresh();
                          }
                        : null,
                    icon: const Icon(Icons.stop),
                    label: const Text('Stop Model'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: ready ? () => context.go('/chat') : null,
                    icon: const Icon(Icons.chat),
                    label: const Text('فتح المحادثة'),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _events(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card(String label, String value, bool good) => Card(
    child: ListTile(
      leading: Icon(
        good ? Icons.check_circle : Icons.info_outline,
        color: good ? Colors.greenAccent : Colors.orangeAccent,
      ),
      title: Text(label),
      subtitle: Text(value),
    ),
  );
  Widget _events() {
    final entries = (metrics?['events'] as List? ?? []);
    return ExpansionTile(
      title: const Text('سجل الأحداث'),
      children: entries
          .map(
            (e) => ListTile(
              dense: true,
              title: Text(e['message'] as String),
              subtitle: Text(e['time'] as String),
            ),
          )
          .toList(),
    );
  }
}
