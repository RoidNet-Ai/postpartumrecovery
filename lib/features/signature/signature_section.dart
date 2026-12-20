import 'package:material_ui/material_ui.dart';

import '../../core/l10n/arabic.dart';
import '../../core/l10n/digits.dart';
import '../../core/state/app_state.dart';

/// The recovery rail: twelve weeks with the mood strip underneath, because the
/// mood is the part that gets missed. Only this app has it.
class SignatureSection extends StatelessWidget {
  const SignatureSection({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final lang = state.lang;
    final done = state.displayDoneSteps;
    final week = (done ~/ 3).clamp(0, 12);
    final scheme = Theme.of(context).colorScheme;
    final moods = state.displayEntries.take(21).toList().reversed.toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 0; i < 12; i++)
              Expanded(
                child: Container(
                  height: 10,
                  margin: const EdgeInsets.symmetric(horizontal: 1.5),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(3),
                    color: i < week ? scheme.primary : scheme.surfaceContainerHighest,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        // Three labels that each have to be readable: at 390 dp in Arabic the
        // middle one alone is longer than the space left over, and the row ran
        // 191 px past the edge. They share the width and wrap inside it.
        Row(
          children: [
            Expanded(
              child: Text(lang == 'ar' ? 'الأسبوع الأول' : 'Week 1',
                  style: Theme.of(context).textTheme.bodySmall),
            ),
            Expanded(
              child: Text(
                lang == 'ar'
                    ? 'أنت في الأسبوع ${arOrdinal(week == 0 ? 1 : week)}'
                    : 'You are in week ${lat(week == 0 ? 1 : week)}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            Expanded(
              child: Text(lang == 'ar' ? '12 أسبوعاً' : '12 weeks',
                  textAlign: TextAlign.end,
                  style: Theme.of(context).textTheme.bodySmall),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          lang == 'ar' ? 'شريط المزاج' : 'Mood strip',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        if (moods.isEmpty)
          Text(
            lang == 'ar'
                ? 'سجّلي مزاجك مساءً ليظهر هنا.'
                : 'Log your mood in the evening to see it here.',
            style: Theme.of(context).textTheme.bodySmall,
          )
        else
          Row(
            children: [
              for (final entry in moods)
                Expanded(
                  child: Container(
                    height: 28,
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      color: scheme.primary.withValues(
                        alpha: (((entry.values['mood'] as num?)?.toDouble() ?? 0) / 10)
                            .clamp(0.1, 1.0),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        const SizedBox(height: 6),
        Text(
          lang == 'ar'
              ? 'كل عمود يوم. الأغمق مزاج أعلى. المزاج المنخفض أسبوعين متتاليين يستحق اتصالاً.'
              : 'One column per day, darker is better. Two flat weeks of low mood is worth a call.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
