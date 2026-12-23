import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../core/app_strings.dart';

Future<int?> showAutoDisconnectTimerSheet(
  BuildContext context, {
  required AppStrings strings,
  required int currentMinutes,
}) {
  return showModalBottomSheet<int>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => _TimerSheetBody(
      strings: strings,
      currentMinutes: currentMinutes,
    ),
  );
}

class _TimerSheetBody extends StatefulWidget {
  final AppStrings strings;
  final int currentMinutes;

  const _TimerSheetBody({
    required this.strings,
    required this.currentMinutes,
  });

  @override
  State<_TimerSheetBody> createState() => _TimerSheetBodyState();
}

class _TimerSheetBodyState extends State<_TimerSheetBody> {
  static const _presets = [0, 15, 30, 60, 120, 240];
  late final TextEditingController _customCtrl;

  @override
  void initState() {
    super.initState();
    final isPreset = _presets.contains(widget.currentMinutes);
    _customCtrl = TextEditingController(
      text: (!isPreset && widget.currentMinutes > 0)
          ? widget.currentMinutes.toString()
          : '',
    );
  }

  @override
  void dispose() {
    _customCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final cs = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 24 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.timer_outlined, color: cs.primary),
              const SizedBox(width: 10),
              Text(
                s.timerDialogTitle,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            s.defaultTimerSubtitle,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: cs.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final minutes in _presets)
                ChoiceChip(
                  label: Text(s.formatTimerMinutes(minutes)),
                  selected: widget.currentMinutes == minutes,
                  onSelected: (_) => Navigator.of(context).pop(minutes),
                ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _customCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: s.customMinutes,
                    prefixIcon: const Icon(Icons.edit_outlined),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: () {
                  final parsed = int.tryParse(_customCtrl.text.trim()) ?? 0;
                  Navigator.of(context).pop(parsed.clamp(0, 1440));
                },
                child: Text(s.apply),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
