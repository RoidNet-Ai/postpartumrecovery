import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:clock/clock.dart';

import '../../core/l10n/arabic.dart';
import '../../core/l10n/digits.dart';
import '../../core/l10n/strings.dart';
import '../../core/state/app_state.dart';
import '../../core/widgets/record_table.dart';
import '../../data/app_spec.dart';

/// The record as a page for an appointment: the days as rows, the measures as
/// columns, and the average on the last line.
///
/// It used to be one block of stored text with every value joined to its date by
/// " | ", which is not a page anyone can hand to a midwife and has no place in
/// it to end a frame.
class ReportPage extends StatelessWidget {
  const ReportPage({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final lang = state.lang;
    final theme = Theme.of(context);
    final entries = state.entries;
    return Scaffold(
      appBar: AppBar(title: Text(spec.reportTitle(lang), maxLines: 2, overflow: TextOverflow.ellipsis)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(spec.name(lang), style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    lang == 'ar'
                        ? 'أُعدّ في ${readableDate(clock.now(), lang)}'
                        : 'Prepared ${readableDate(clock.now(), lang)}',
                    style: theme.textTheme.bodySmall,
                  ),
                  // The count line is drawn only when there is something to
                  // count. "0 entries" above an empty record is a number over
                  // nothing: it reads as data, and it tells a person their
                  // report is broken before they have logged a single day. The
                  // card below says what is missing and how to fill it.
                  if (entries.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      _span(lang),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (entries.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  lang == 'ar'
                      ? 'لا تسجيلات بعد. سجّلي يوماً من شاشة السجل، وسيتكوّن هذا الملخص من نفسه.'
                      : 'Nothing recorded yet. Log a day from the log screen and this summary builds itself.',
                  style: const TextStyle(height: 1.5),
                ),
              ),
            )
          else
            RecordTable(entries: entries, lang: lang, shortLabels: spec.shortLabels),
          const SizedBox(height: 12),
          Text(spec.disclaimer(lang), style: theme.textTheme.bodySmall),
          if (entries.isNotEmpty) ...[
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: () async {
                await Clipboard.setData(
                    ClipboardData(text: _lines(lang).join('\n')));
                if (!context.mounted) return;
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(t('saved', lang))));
              },
              icon: const Icon(Icons.copy_all_outlined),
              label: Text(t('share_report', lang)),
            ),
          ],
        ],
      ),
    );
  }

  /// "3 entries · 5 Dec to 19 Dec", and a single day where there is one.
  String _span(String lang) {
    final entries = state.entries;
    // Arabic counts by its own rule: one, the dual, the plural to ten, then
    // the singular accusative. "2 تسجيلات" reads as a machine translation.
    final count = countWithUnit(
      entries.length,
      lang,
      one: 'تسجيل واحد',
      two: 'تسجيلان',
      few: 'تسجيلات',
      many: 'تسجيلًا',
      singular: 'entry',
      plural: 'entries',
    );
    if (entries.isEmpty) return count;
    final newest = shortDate(entries.first.date, lang);
    final oldest = shortDate(entries.last.date, lang);
    if (newest == oldest) return '$count · $newest';
    return lang == 'ar'
        ? '$count · من $oldest إلى $newest'
        : '$count · $oldest to $newest';
  }

  /// The same page as text, for pasting into a message to a midwife.
  List<String> _lines(String lang) {
    final entries = state.entries;
    return <String>[
      spec.name(lang),
      spec.reportTitle(lang),
      '${t('sheet_prepared', lang)}: ${readableDate(clock.now(), lang)}',
      _span(lang),
      '',
      ...recordTableLines(entries, lang, shortLabels: spec.shortLabels),
      '',
      spec.disclaimer(lang),
      'RoidNet · roidnet.com',
    ];
  }
}
