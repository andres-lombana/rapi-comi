enum MealTime { lunch, dinner }

class MealSlot {
  const MealSlot({required this.date, required this.time});

  final DateTime date;
  final MealTime time;
}

class PlannedMeal {
  const PlannedMeal({
    required this.id,
    required this.recipeIds,
    required this.slots,
  });

  final String id;
  final List<String> recipeIds;

  /// Several slots mean one cooking batch eaten several times.
  final List<MealSlot> slots;
}
