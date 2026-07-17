enum MeasurementUnit {
  gram('g', 'weight', 1),
  kilogram('kg', 'weight', 1000),
  milliliter('ml', 'volume', 1),
  liter('l', 'volume', 1000),
  piece('unité', 'count', 1);

  const MeasurementUnit(this.symbol, this.dimension, this.toBaseFactor);

  final String symbol;
  final String dimension;
  final double toBaseFactor;

  MeasurementUnit get baseUnit => switch (dimension) {
    'weight' => MeasurementUnit.gram,
    'volume' => MeasurementUnit.milliliter,
    _ => MeasurementUnit.piece,
  };
}

class Quantity {
  const Quantity(this.amount, this.unit) : assert(amount > 0);

  final double amount;
  final MeasurementUnit unit;

  Quantity normalized() => Quantity(amount * unit.toBaseFactor, unit.baseUnit);
}
