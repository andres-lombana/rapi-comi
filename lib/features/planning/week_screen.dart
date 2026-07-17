import 'package:flutter/material.dart';

import '../../data/app_store.dart';
import '../../domain/domain.dart';

class WeekScreen extends StatefulWidget {
  const WeekScreen({super.key, required this.store});

  final AppStore store;

  @override
  State<WeekScreen> createState() => _WeekScreenState();
}

class _WeekScreenState extends State<WeekScreen> {
  late DateTime _weekStart = startOfWeek(DateTime.now());

  @override
  void initState() {
    super.initState();
    widget.store.addListener(_refresh);
  }

  @override
  void dispose() {
    widget.store.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() => setState(() {});

  Future<void> _openPlanner({PlannedMeal? plan, MealSlot? initialSlot}) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _PlanDialog(
        store: widget.store,
        weekStart: _weekStart,
        plan: plan,
        initialSlot: initialSlot,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final days = List.generate(
      7,
      (index) => _weekStart.add(Duration(days: index)),
    );
    return Scaffold(
      body: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                tooltip: 'Semaine précédente',
                onPressed: () => setState(
                  () =>
                      _weekStart = _weekStart.subtract(const Duration(days: 7)),
                ),
                icon: const Icon(Icons.chevron_left),
              ),
              TextButton(
                onPressed: () =>
                    setState(() => _weekStart = startOfWeek(DateTime.now())),
                child: Text(
                  '${formatDate(days.first)} – ${formatDate(days.last)}',
                ),
              ),
              IconButton(
                tooltip: 'Semaine suivante',
                onPressed: () => setState(
                  () => _weekStart = _weekStart.add(const Duration(days: 7)),
                ),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 80),
              child: Table(
                border: TableBorder.all(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
                columnWidths: const {
                  0: FixedColumnWidth(88),
                  1: FlexColumnWidth(),
                  2: FlexColumnWidth(),
                },
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                children: [
                  TableRow(
                    decoration: BoxDecoration(
                      color: Theme.of(
                        context,
                      ).colorScheme.surfaceContainerHighest,
                    ),
                    children: const [
                      SizedBox(height: 44),
                      _TableHeading('Déjeuner'),
                      _TableHeading('Dîner'),
                    ],
                  ),
                  for (final day in days)
                    TableRow(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(8),
                          child: Column(
                            children: [
                              Text(
                                shortWeekdayName(day.weekday),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(formatDate(day)),
                            ],
                          ),
                        ),
                        _SlotCell(
                          slot: MealSlot(date: day, time: MealTime.lunch),
                          store: widget.store,
                          onOpen: _openPlanner,
                        ),
                        _SlotCell(
                          slot: MealSlot(date: day, time: MealTime.dinner),
                          store: widget.store,
                          onOpen: _openPlanner,
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        tooltip: 'Planifier des recettes',
        onPressed: widget.store.recipes.isEmpty ? null : () => _openPlanner(),
        icon: const Icon(Icons.add),
        label: const Text('Planifier'),
      ),
    );
  }
}

class _TableHeading extends StatelessWidget {
  const _TableHeading(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
    );
  }
}

class _SlotCell extends StatelessWidget {
  const _SlotCell({
    required this.slot,
    required this.store,
    required this.onOpen,
  });

  final MealSlot slot;
  final AppStore store;
  final Future<void> Function({PlannedMeal? plan, MealSlot? initialSlot})
  onOpen;

  @override
  Widget build(BuildContext context) {
    PlannedMeal? plan;
    for (final candidate in store.plannedMeals) {
      if (candidate.slots.any((other) => sameSlot(slot, other))) {
        plan = candidate;
        break;
      }
    }
    final names =
        plan?.recipeIds
            .map((id) => store.recipeMap[id]?.name)
            .whereType<String>()
            .join(' + ') ??
        '';

    return InkWell(
      onTap: () => onOpen(plan: plan, initialSlot: plan == null ? slot : null),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: plan == null
              ? const Center(child: Text('＋'))
              : Row(
                  children: [
                    Expanded(child: Text(names, textAlign: TextAlign.center)),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Supprimer la préparation',
                      onPressed: () => store.deletePlannedMeal(plan!.id),
                      icon: const Icon(Icons.close, size: 18),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _PlanDialog extends StatefulWidget {
  const _PlanDialog({
    required this.store,
    required this.weekStart,
    this.plan,
    this.initialSlot,
  });

  final AppStore store;
  final DateTime weekStart;
  final PlannedMeal? plan;
  final MealSlot? initialSlot;

  @override
  State<_PlanDialog> createState() => _PlanDialogState();
}

class _PlanDialogState extends State<_PlanDialog> {
  late final Set<String> _selectedRecipeIds = {...?widget.plan?.recipeIds};
  late final Set<String> _selectedSlots = {
    for (final slot in widget.plan?.slots ?? const <MealSlot>[]) slotKey(slot),
    if (widget.initialSlot != null) slotKey(widget.initialSlot!),
  };
  String? _error;

  void _save() {
    if (_selectedRecipeIds.isEmpty || _selectedSlots.isEmpty) {
      setState(() => _error = 'Choisissez au moins une recette et un créneau.');
      return;
    }
    final slots = <MealSlot>[];
    for (var day = 0; day < 7; day++) {
      final date = widget.weekStart.add(Duration(days: day));
      for (final time in MealTime.values) {
        final slot = MealSlot(date: date, time: time);
        if (_selectedSlots.contains(slotKey(slot))) slots.add(slot);
      }
    }
    widget.store.savePlannedMeal(
      PlannedMeal(
        id: widget.plan?.id ?? widget.store.newPlannedMealId(),
        recipeIds: _selectedRecipeIds.toList(),
        slots: slots,
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Planifier une préparation'),
      content: SizedBox(
        width: 520,
        height: MediaQuery.sizeOf(context).height * 0.65,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Recettes', style: Theme.of(context).textTheme.titleMedium),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final recipe in widget.store.recipes)
                    CheckboxListTile(
                      dense: true,
                      title: Text(recipe.name),
                      value: _selectedRecipeIds.contains(recipe.id),
                      onChanged: (selected) => setState(() {
                        selected == true
                            ? _selectedRecipeIds.add(recipe.id)
                            : _selectedRecipeIds.remove(recipe.id);
                      }),
                    ),
                ],
              ),
            ),
            const Divider(),
            Text('Créneaux', style: Theme.of(context).textTheme.titleMedium),
            const Text('Plusieurs créneaux = une seule préparation.'),
            Expanded(
              flex: 2,
              child: ListView(
                children: [
                  for (var day = 0; day < 7; day++)
                    for (final time in MealTime.values)
                      _SlotCheckbox(
                        slot: MealSlot(
                          date: widget.weekStart.add(Duration(days: day)),
                          time: time,
                        ),
                        selectedSlots: _selectedSlots,
                        onChanged: () => setState(() {}),
                      ),
                ],
              ),
            ),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        FilledButton(onPressed: _save, child: const Text('Enregistrer')),
      ],
    );
  }
}

class _SlotCheckbox extends StatelessWidget {
  const _SlotCheckbox({
    required this.slot,
    required this.selectedSlots,
    required this.onChanged,
  });

  final MealSlot slot;
  final Set<String> selectedSlots;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final key = slotKey(slot);
    return CheckboxListTile(
      dense: true,
      title: Text(
        '${weekdayName(slot.date.weekday)} — '
        '${slot.time == MealTime.lunch ? 'déjeuner' : 'dîner'}',
      ),
      value: selectedSlots.contains(key),
      onChanged: (selected) {
        selected == true ? selectedSlots.add(key) : selectedSlots.remove(key);
        onChanged();
      },
    );
  }
}

DateTime startOfWeek(DateTime date) {
  final day = DateTime(date.year, date.month, date.day);
  final daysSinceSaturday = (day.weekday - DateTime.saturday + 7) % 7;
  return day.subtract(Duration(days: daysSinceSaturday));
}

String formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';

String weekdayName(int weekday) => const [
  'Lundi',
  'Mardi',
  'Mercredi',
  'Jeudi',
  'Vendredi',
  'Samedi',
  'Dimanche',
][weekday - 1];

String shortWeekdayName(int weekday) =>
    const ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'][weekday - 1];

String slotKey(MealSlot slot) =>
    '${slot.date.year}-${slot.date.month}-${slot.date.day}-${slot.time.name}';

bool sameSlot(MealSlot first, MealSlot second) =>
    slotKey(first) == slotKey(second);
