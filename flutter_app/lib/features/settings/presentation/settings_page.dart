import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/models/chat_models.dart';
import '../../chat/presentation/chat_controller.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});
  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  late GenerationSettings value;
  @override
  void initState() {
    super.initState();
    value = ref.read(chatControllerProvider).settings;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('إعدادات التوليد')),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        _slider(
          'Temperature',
          value.temperature,
          0,
          2,
          (v) => setState(
            () => value = GenerationSettings(
              topP: value.topP,
              topK: value.topK,
              maxTokens: value.maxTokens,
              repetitionPenalty: value.repetitionPenalty,
              contextLength: value.contextLength,
              temperature: v,
            ),
          ),
        ),
        _slider(
          'Top P',
          value.topP,
          0,
          1,
          (v) => setState(
            () => value = GenerationSettings(
              temperature: value.temperature,
              topK: value.topK,
              maxTokens: value.maxTokens,
              repetitionPenalty: value.repetitionPenalty,
              contextLength: value.contextLength,
              topP: v,
            ),
          ),
        ),
        _integer(
          'Top K',
          value.topK,
          (v) => setState(() => value = _copy(topK: v)),
        ),
        _integer(
          'Max Tokens',
          value.maxTokens,
          (v) => setState(() => value = _copy(maxTokens: v)),
        ),
        _slider(
          'Repetition Penalty',
          value.repetitionPenalty,
          1,
          2,
          (v) => setState(() => value = _copy(repetitionPenalty: v)),
        ),
        _integer(
          'Context Length',
          value.contextLength,
          (v) => setState(() => value = _copy(contextLength: v)),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: () async {
            await ref.read(chatControllerProvider).updateSettings(value);
            if (!context.mounted) {
              return;
            }
            context.pop();
          },
          child: const Text('حفظ الإعدادات'),
        ),
      ],
    ),
  );
  GenerationSettings _copy({
    int? topK,
    int? maxTokens,
    double? repetitionPenalty,
    int? contextLength,
  }) => GenerationSettings(
    temperature: value.temperature,
    topP: value.topP,
    topK: topK ?? value.topK,
    maxTokens: maxTokens ?? value.maxTokens,
    repetitionPenalty: repetitionPenalty ?? value.repetitionPenalty,
    contextLength: contextLength ?? value.contextLength,
  );
  Widget _slider(
    String title,
    double value,
    double min,
    double max,
    ValueChanged<double> change,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('$title: ${value.toStringAsFixed(2)}'),
      Slider(value: value, min: min, max: max, onChanged: change),
    ],
  );
  Widget _integer(String title, int value, ValueChanged<int> change) {
    final input = TextEditingController(text: '$value');
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: input,
        keyboardType: TextInputType.number,
        onChanged: (v) => change(int.tryParse(v) ?? value),
        decoration: InputDecoration(labelText: title),
      ),
    );
  }
}
