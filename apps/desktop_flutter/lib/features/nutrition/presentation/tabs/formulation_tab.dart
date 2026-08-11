part of '../nutrition_page.dart';

extension _FormulationTabBuilder on _NutritionPageState {
  Widget _buildFormulationTab() {
    final formulation = _result?.snapshot.formulation;
    final formulationRows = {
      for (final row in formulation?.foodRows ?? const <FormulationFoodRow>[]) row.foodKey: row,
    };

    return _SectionCard(
      title: 'Formulacao',
      subtitle: 'Defina a participacao dos alimentos e acompanhe consumo, materia original e custo por linha.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _FoodTable(
            columns: const [
              'Alimento',
              'Grupo',
              'Custo kg MO',
              'Materia seca %',
              'Participacao MS %',
              'Consumo kg MS/dia',
              'Consumo kg IMO/dia',
              '% Dieta IMO',
              'Custo por dia',
            ],
            rows: _editableFoods
                .map(
                  (food) => [
                    Text(food.name),
                    Text(food.category),
                    _CompactNumberField(
                      controller: _controller('${food.key}Price'),
                    ),
                    _CompactNumberField(
                      controller: _controller('${food.key}DryMatter'),
                    ),
                    _CompactNumberField(
                      controller: _controller('${food.key}DietDryMatter'),
                    ),
                    _ReadOnlyValueCell(
                      value: formulationRows[food.key]?.dryMatterIntakeKgPerDay,
                      suffix: 'kg',
                    ),
                    _ReadOnlyValueCell(
                      value: formulationRows[food.key]?.originalMatterIntakeKgPerDay,
                      suffix: 'kg',
                    ),
                    _ReadOnlyValueCell(
                      value: formulationRows[food.key]?.originalMatterSharePct,
                      suffix: '%',
                      multiplier: 100,
                    ),
                    _ReadOnlyValueCell(
                      value: formulationRows[food.key]?.costPerDay,
                      suffix: 'R\$',
                    ),
                  ],
                )
                .toList(growable: false),
          ),
          const SizedBox(height: 16),
          _FormulationResultsPanel(formulation: formulation),
        ],
      ),
    );
  }
}

class _FormulationResultsPanel extends StatelessWidget {
  const _FormulationResultsPanel({required this.formulation});

  final FormulationSnapshot? formulation;

  @override
  Widget build(BuildContext context) {
    if (formulation == null) {
      return const SizedBox.shrink();
    }

    final rows = _nutritionReferences.map((reference) {
      final level = _currentValue(formulation!, reference);
      final status = _statusFor(level, reference.finalTarget, reference.adaptationTarget);

      return [
        Text(reference.label),
        _ReadOnlyValueCell(
          value: level,
          suffix: reference.unit,
          multiplier: reference.multiplier,
        ),
        _ReferenceValueCell(
          target: reference.finalTarget,
          unit: reference.unit,
          multiplier: reference.multiplier,
        ),
        _ReferenceValueCell(
          target: reference.adaptationTarget,
          unit: reference.unit,
          multiplier: reference.multiplier,
        ),
        _StatusCell(status: status),
      ];
    }).toList(growable: false);

    return _SectionCard(
      title: 'Resultados nutricionais',
      subtitle: 'Compare o nivel da dieta com as referencias de final e adaptacao para enxergar desequilibrios rapidamente.',
      child: _FoodTable(
        columns: const [
          'Nutriente',
          'Nivel da dieta',
          'Final',
          'Adaptacao',
          'Status',
        ],
        rows: rows,
      ),
    );
  }

  double? _currentValue(FormulationSnapshot formulation, _NutritionReference reference) {
    if (reference.valueKey == 'dryMatterIntakeKgPerDay') {
      return formulation['targetDryMatterIntakeKg'];
    }

    if (reference.valueKey == 'dietDryMatterPct') {
      return formulation.dietDryMatterPct;
    }

    return formulation[reference.valueKey];
  }

  _NutritionStatus _statusFor(
    double? level,
    _NutritionTarget? finalTarget,
    _NutritionTarget? adaptationTarget,
  ) {
    if (level == null) {
      return _NutritionStatus.notApplicable;
    }

    if (finalTarget != null && finalTarget.matches(level)) {
      return _NutritionStatus.withinTarget;
    }

    if (adaptationTarget != null && adaptationTarget.matches(level)) {
      return _NutritionStatus.withinAdaptation;
    }

    final anchor = finalTarget ?? adaptationTarget;
    if (anchor == null) {
      return _NutritionStatus.notApplicable;
    }

    if (anchor.min != null && level < anchor.min!) {
      return _NutritionStatus.belowTarget;
    }

    if (anchor.max != null && level > anchor.max!) {
      return _NutritionStatus.aboveTarget;
    }

    return _NutritionStatus.attention;
  }
}

class _ReferenceValueCell extends StatelessWidget {
  const _ReferenceValueCell({
    required this.target,
    required this.unit,
    required this.multiplier,
  });

  final _NutritionTarget? target;
  final String unit;
  final double multiplier;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      child: Text(
        target == null ? '--' : target!.format(unit: unit, multiplier: multiplier),
        style: const TextStyle(
          fontSize: 13,
          color: AppTheme.foreground,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _StatusCell extends StatelessWidget {
  const _StatusCell({required this.status});

  final _NutritionStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = switch (status) {
      _NutritionStatus.withinTarget => (
          background: const Color(0xFFDDEFD8),
          foreground: AppTheme.accentStrong,
          label: 'Dentro do final',
        ),
      _NutritionStatus.withinAdaptation => (
          background: AppTheme.soilSoft,
          foreground: AppTheme.soil,
          label: 'Dentro da adaptacao',
        ),
      _NutritionStatus.belowTarget => (
          background: const Color(0xFFF9DEDC),
          foreground: const Color(0xFFB3261E),
          label: 'Abaixo',
        ),
      _NutritionStatus.aboveTarget => (
          background: const Color(0xFFFCE8B2),
          foreground: const Color(0xFF8A5A00),
          label: 'Acima',
        ),
      _NutritionStatus.attention => (
          background: const Color(0xFFFCE8B2),
          foreground: const Color(0xFF8A5A00),
          label: 'Atencao',
        ),
      _NutritionStatus.notApplicable => (
          background: const Color(0xFFE6EAE4),
          foreground: AppTheme.muted,
          label: 'Sem referencia',
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: scheme.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        scheme.label,
        style: TextStyle(
          color: scheme.foreground,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _NutritionReference {
  const _NutritionReference({
    required this.label,
    required this.valueKey,
    required this.unit,
    this.multiplier = 1,
    this.finalTarget,
    this.adaptationTarget,
  });

  final String label;
  final String valueKey;
  final String unit;
  final double multiplier;
  final _NutritionTarget? finalTarget;
  final _NutritionTarget? adaptationTarget;
}

class _NutritionTarget {
  const _NutritionTarget({
    this.min,
    this.max,
    this.exact,
  });

  final double? min;
  final double? max;
  final double? exact;

  bool matches(double value) {
    if (exact != null) {
      final tolerance = exact!.abs() * 0.08;
      return (value - exact!).abs() <= (tolerance == 0 ? 0.0001 : tolerance);
    }

    if (min != null && value < min!) {
      return false;
    }

    if (max != null && value > max!) {
      return false;
    }

    return min != null || max != null;
  }

  String format({required String unit, required double multiplier}) {
    String fmt(double value) => (value * multiplier).toStringAsFixed(2).replaceAll('.', ',');

    if (exact != null) {
      return '${fmt(exact!)} $unit';
    }

    if (min != null && max != null) {
      return '${fmt(min!)} a ${fmt(max!)} $unit';
    }

    if (min != null) {
      return '> ${fmt(min!)} $unit';
    }

    if (max != null) {
      return '< ${fmt(max!)} $unit';
    }

    return '--';
  }
}

enum _NutritionStatus {
  withinTarget,
  withinAdaptation,
  belowTarget,
  aboveTarget,
  attention,
  notApplicable,
}

const _nutritionReferences = [
  _NutritionReference(
    label: 'MS da dieta',
    valueKey: 'dietDryMatterPct',
    unit: '%',
    multiplier: 100,
  ),
  _NutritionReference(
    label: 'NDT',
    valueKey: 'tdnPct',
    unit: '%',
    multiplier: 100,
    adaptationTarget: _NutritionTarget(min: 0.60, max: 0.64),
  ),
  _NutritionReference(
    label: 'PB',
    valueKey: 'proteinPct',
    unit: '%',
    multiplier: 100,
    adaptationTarget: _NutritionTarget(exact: 0.12),
  ),
  _NutritionReference(
    label: 'PDR',
    valueKey: 'rumenProteinPct',
    unit: '%',
    multiplier: 100,
    adaptationTarget: _NutritionTarget(exact: 0.08),
  ),
  _NutritionReference(
    label: 'Relacao PDR/NDT',
    valueKey: 'rumenProteinToTdnRatio',
    unit: '',
    finalTarget: _NutritionTarget(min: 0.17),
  ),
  _NutritionReference(
    label: 'FDN',
    valueKey: 'fiberPct',
    unit: '%',
    multiplier: 100,
  ),
  _NutritionReference(
    label: 'FDNfe',
    valueKey: 'effectiveFiberPct',
    unit: '%',
    multiplier: 100,
    finalTarget: _NutritionTarget(min: 0.15),
    adaptationTarget: _NutritionTarget(min: 0.225),
  ),
  _NutritionReference(
    label: 'EE',
    valueKey: 'etherExtractPct',
    unit: '%',
    multiplier: 100,
    finalTarget: _NutritionTarget(max: 0.06),
    adaptationTarget: _NutritionTarget(max: 0.05),
  ),
  _NutritionReference(
    label: 'Ca',
    valueKey: 'calciumPct',
    unit: '%',
    multiplier: 100,
    finalTarget: _NutritionTarget(min: 0.0027),
    adaptationTarget: _NutritionTarget(min: 0.0030),
  ),
  _NutritionReference(
    label: 'P',
    valueKey: 'phosphorusPct',
    unit: '%',
    multiplier: 100,
    finalTarget: _NutritionTarget(min: 0.001838),
    adaptationTarget: _NutritionTarget(min: 0.0023),
  ),
  _NutritionReference(
    label: 'K',
    valueKey: 'potassiumPct',
    unit: '%',
    multiplier: 100,
    finalTarget: _NutritionTarget(min: 0.005826),
    adaptationTarget: _NutritionTarget(min: 0.0060),
  ),
  _NutritionReference(
    label: 'S',
    valueKey: 'sulfurPct',
    unit: '%',
    multiplier: 100,
    finalTarget: _NutritionTarget(min: 0.0015),
    adaptationTarget: _NutritionTarget(min: 0.0015),
  ),
  _NutritionReference(
    label: 'Na',
    valueKey: 'sodiumPct',
    unit: '%',
    multiplier: 100,
    finalTarget: _NutritionTarget(min: 0.0009),
    adaptationTarget: _NutritionTarget(min: 0.0009),
  ),
  _NutritionReference(
    label: 'Mg',
    valueKey: 'magnesiumPct',
    unit: '%',
    multiplier: 100,
    finalTarget: _NutritionTarget(min: 0.000952),
    adaptationTarget: _NutritionTarget(min: 0.0010),
  ),
  _NutritionReference(
    label: 'Co',
    valueKey: 'cobaltPpm',
    unit: 'ppm',
    finalTarget: _NutritionTarget(min: 0.1),
    adaptationTarget: _NutritionTarget(min: 0.1),
  ),
  _NutritionReference(
    label: 'Cu',
    valueKey: 'copperPpm',
    unit: 'ppm',
    finalTarget: _NutritionTarget(min: 10),
    adaptationTarget: _NutritionTarget(min: 10),
  ),
  _NutritionReference(
    label: 'I',
    valueKey: 'iodinePpm',
    unit: 'ppm',
    finalTarget: _NutritionTarget(min: 0.3),
    adaptationTarget: _NutritionTarget(min: 0.3),
  ),
  _NutritionReference(
    label: 'Mn',
    valueKey: 'manganesePpm',
    unit: 'ppm',
    finalTarget: _NutritionTarget(min: 20),
    adaptationTarget: _NutritionTarget(min: 20),
  ),
  _NutritionReference(
    label: 'Se',
    valueKey: 'seleniumMgKg',
    unit: 'mg/kg',
    finalTarget: _NutritionTarget(min: 0.1),
    adaptationTarget: _NutritionTarget(min: 0.1),
  ),
  _NutritionReference(
    label: 'Zn',
    valueKey: 'zincPpm',
    unit: 'ppm',
    finalTarget: _NutritionTarget(min: 30),
    adaptationTarget: _NutritionTarget(min: 30),
  ),
  _NutritionReference(
    label: 'Cr',
    valueKey: 'chromiumPpm',
    unit: 'ppm',
    finalTarget: _NutritionTarget(min: 0.3),
    adaptationTarget: _NutritionTarget(min: 0.3),
  ),
  _NutritionReference(
    label: 'Monensina',
    valueKey: 'monensinPpm',
    unit: 'ppm',
    finalTarget: _NutritionTarget(min: 25, max: 30),
    adaptationTarget: _NutritionTarget(min: 10, max: 20),
  ),
  _NutritionReference(
    label: 'Virginiamicina',
    valueKey: 'virginiamycinPpm',
    unit: 'ppm',
    finalTarget: _NutritionTarget(min: 15, max: 25),
    adaptationTarget: _NutritionTarget(min: 15, max: 25),
  ),
  _NutritionReference(
    label: 'Salinomicina',
    valueKey: 'salinomycinPpm',
    unit: 'ppm',
    finalTarget: _NutritionTarget(min: 12, max: 15),
    adaptationTarget: _NutritionTarget(min: 12, max: 15),
  ),
  _NutritionReference(
    label: 'Amido',
    valueKey: 'starchPct',
    unit: '%',
    multiplier: 100,
    finalTarget: _NutritionTarget(max: 0.40),
    adaptationTarget: _NutritionTarget(max: 0.25),
  ),
  _NutritionReference(
    label: 'Vitamina A',
    valueKey: 'vitaminAUiKg',
    unit: 'UI/kg',
  ),
  _NutritionReference(
    label: 'Ingestao de MS (% PV)',
    valueKey: 'dryMatterIntakeBodyWeightPct',
    unit: '%',
    multiplier: 100,
  ),
  _NutritionReference(
    label: 'Ingestao de MS',
    valueKey: 'dryMatterIntakeKgPerDay',
    unit: 'kg/dia',
  ),
];
