import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';
import '../../core/state/app_state.dart';
import '../../data/app_spec.dart';

/// A searchable food list: one row per food, its FODMAP group, and the portion
/// note that makes it useful in a kitchen. Built for a phone held in one hand
/// at a shop shelf, so search sits at the top and nothing else competes.
class FoodsPage extends StatefulWidget {
  const FoodsPage({super.key, required this.state});

  final AppState state;

  @override
  State<FoodsPage> createState() => _FoodsPageState();
}

class _FoodsPageState extends State<FoodsPage> {
  String _query = '';
  String _group = 'all';

  static const _groupLabels = <String, List<String>>{
    'fructans': ['Fructans', 'فركتانات'],
    'gos': ['GOS', 'GOS'],
    'lactose': ['Lactose', 'لاكتوز'],
    'fructose': ['Fructose', 'فركتوز'],
    'sorbitol': ['Sorbitol', 'سوربيتول'],
    'mannitol': ['Mannitol', 'مانيتول'],
    'free': ['Low FODMAP', 'منخفض'],
  };

  Color _tone(String group, ColorScheme scheme) {
    switch (group) {
      case 'free':
        return const Color(0xFF1B7F5A);
      case 'lactose':
        return const Color(0xFF7A5C9E);
      case 'fructose':
        return const Color(0xFF9A6B12);
      case 'sorbitol':
        return const Color(0xFF2C6E9B);
      case 'mannitol':
        return const Color(0xFF6B4E9B);
      default:
        return scheme.error;
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.state.lang;
    final scheme = Theme.of(context).colorScheme;
    final query = _query.trim().toLowerCase();
    final foods = spec.foods.where((food) {
      final matchesGroup = _group == 'all' || food.group == _group;
      final matchesQuery = query.isEmpty ||
          food.nameEn.toLowerCase().contains(query) ||
          food.nameAr.contains(query) ||
          food.noteEn.toLowerCase().contains(query);
      return matchesGroup && matchesQuery;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: Text(spec.foodTitle(lang))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: lang == 'ar' ? 'ابحث عن طعام' : 'Search a food',
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: FilterChip(
                    label: Text(lang == 'ar' ? 'الكل' : 'All'),
                    selected: _group == 'all',
                    onSelected: (_) => setState(() => _group = 'all'),
                  ),
                ),
                for (final entry in _groupLabels.entries)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: FilterChip(
                      label: Text(lang == 'ar' ? entry.value[1] : entry.value[0]),
                      selected: _group == entry.key,
                      onSelected: (_) => setState(() => _group = entry.key),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: foods.isEmpty
                ? Center(
                    child: Text(
                      lang == 'ar' ? 'لا نتيجة. جرّب كلمة أخرى.' : 'Nothing found. Try another word.',
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: foods.length,
                    separatorBuilder: (context, index) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final food = foods[index];
                      final tone = _tone(food.group, scheme);
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(vertical: 6),
                        leading: Container(
                          width: 10,
                          height: 34,
                          decoration: BoxDecoration(
                            color: tone,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        title: Text(food.name(lang),
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(food.note(lang)),
                        trailing: Text(
                          lang == 'ar'
                              ? (_groupLabels[food.group]?[1] ?? '')
                              : (_groupLabels[food.group]?[0] ?? ''),
                          style: TextStyle(color: tone, fontSize: 12),
                        ),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Text(
              t('offline_note', lang),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
