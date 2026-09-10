part of '../nutrition_page.dart';

extension _FormulationTabBuilder on _NutritionPageState {
  Widget _buildFormulationTab() {
    final formulation = _result?.snapshot.formulation;
    final formulationRows = {
      for (final row in formulation?.foodRows ?? const <FormulationFoodRow>[])
        row.foodKey: row,
    };
    final selectedFoods = _editableFoods
        .where((food) => _formulationFoodKeys.contains(food.key))
        .toList(growable: false);

    return _SectionCard(
      title: 'Formulação',
      subtitle:
          'Defina a participação dos alimentos e acompanhe consumo, matéria original e custo por linha.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _showSavedFormulations,
                  icon: const Icon(Icons.folder_open_outlined),
                  label: const Text('Formulações salvas'),
                ),
                OutlinedButton.icon(
                  onPressed: _formulationFoodKeys.isEmpty
                      ? null
                      : _saveCurrentFormulation,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(
                    _loadedFormulationId == null
                        ? 'Salvar formulação'
                        : 'Salvar alterações',
                  ),
                ),
                FilledButton.icon(
                  onPressed: _showAddFoodsDialog,
                  icon: const Icon(Icons.add),
                  label: const Text('Adicionar alimentos'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (selectedFoods.isEmpty)
            const _EmptyFormulation()
          else ...[
            _FoodTable(
              columns: const [
                'Alimento',
                'Grupo',
                'Custo kg MO',
                'Matéria seca %',
                'Participação MS %',
                'PDR %',
                'FDNfe %',
                'Consumo kg MS/dia',
                'Consumo kg IMO/dia',
                '% Dieta IMO',
                'Custo por dia',
                'Acoes',
              ],
              rows: _buildFormulationRows(
                selectedFoods,
                formulationRows,
              ),
            ),
            const SizedBox(height: 16),
            _FormulationResultsPanel(formulation: formulation),
          ],
        ],
      ),
    );
  }

  List<List<Widget>> _buildFormulationRows(
    List<EditableFood> foods,
    Map<String, FormulationFoodRow> formulationRows,
  ) {
    final rows = <List<Widget>>[];
    rows.addAll(
      foods.map(
        (food) => [
          Text(food.name),
          Text(food.category),
          _ReadOnlyControllerCell(
            controller: _controller('${food.key}Price'),
          ),
          _ReadOnlyControllerCell(
            controller: _controller('${food.key}DryMatter'),
          ),
          _CompactNumberField(
            controller: _controller('${food.key}DietDryMatter'),
          ),
          _ReadOnlyValueCell(
            value: formulationRows[food.key]?['rumenProteinPct'],
            suffix: '%',
            multiplier: 100,
          ),
          _ReadOnlyValueCell(
            value: formulationRows[food.key]?['effectiveFiberPct'],
            suffix: '%',
            multiplier: 100,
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
          IconButton(
            onPressed: () => _removeFoodFromFormulation(food.key),
            tooltip: 'Remover ${food.name}',
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
    );
    rows.add(_formulationTotalRow(foods, formulationRows));

    final totalParticipation = foods.fold<double>(
      0,
      (total, food) =>
          total + (formulationRows[food.key]?.dietDryMatterPct ?? 0),
    );
    if (totalParticipation > 1) {
      rows.add(_formulationDifferenceRow(totalParticipation - 1));
    }
    return rows;
  }

  List<Widget> _formulationTotalRow(
    List<EditableFood> foods,
    Map<String, FormulationFoodRow> formulationRows,
  ) {
    double sum(double Function(FormulationFoodRow row) value) => foods.fold(
          0,
          (total, food) =>
              total +
              (formulationRows[food.key] == null
                  ? 0
                  : value(formulationRows[food.key]!)),
        );

    double sumNullable(double? Function(FormulationFoodRow row) value) =>
        foods.fold(0, (total, food) {
          final row = formulationRows[food.key];
          return total + (row == null ? 0 : value(row) ?? 0);
        });

    return [
      const Text(
        'Total geral',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
      const SizedBox.shrink(),
      const Text('--'),
      const Text('--'),
      _ReadOnlyValueCell(
          value: sum((row) => row.dietDryMatterPct),
          suffix: '%',
          multiplier: 100),
      const SizedBox.shrink(),
      const SizedBox.shrink(),
      _ReadOnlyValueCell(
          value: sum((row) => row.dryMatterIntakeKgPerDay), suffix: 'kg'),
      _ReadOnlyValueCell(
          value: sumNullable((row) => row.originalMatterIntakeKgPerDay),
          suffix: 'kg'),
      const SizedBox.shrink(),
      _ReadOnlyValueCell(
          value: sumNullable((row) => row.costPerDay), suffix: 'R\$'),
      const SizedBox.shrink(),
    ];
  }

  List<Widget> _formulationDifferenceRow(double difference) => [
        const Text(
          'Diferença da dieta',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        const Text('Acima de 100%'),
        const SizedBox.shrink(),
        const SizedBox.shrink(),
        _ReadOnlyValueCell(value: difference, suffix: '%', multiplier: 100),
        const SizedBox.shrink(),
        const SizedBox.shrink(),
        const SizedBox.shrink(),
        const SizedBox.shrink(),
        const SizedBox.shrink(),
        const SizedBox.shrink(),
        const SizedBox.shrink(),
      ];

  Future<void> _showAddFoodsDialog() async {
    final availableFoods = _editableFoods
        .where((food) => !_formulationFoodKeys.contains(food.key))
        .toList(growable: false);
    final selectedKeys = <String>{};
    var query = '';

    final foodsToAdd = await showDialog<List<String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final filteredFoods = availableFoods.where((food) {
            final normalizedQuery = query.trim().toLowerCase();
            return normalizedQuery.isEmpty ||
                food.name.toLowerCase().contains(normalizedQuery) ||
                food.category.toLowerCase().contains(normalizedQuery);
          }).toList(growable: false);

          return Dialog(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680, maxHeight: 620),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Adicionar alimentos',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Selecione os ingredientes que serão usados nesta formulação.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppTheme.muted,
                          ),
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      autofocus: true,
                      onChanged: (value) => setDialogState(() => query = value),
                      decoration: const InputDecoration(
                        labelText: 'Buscar alimento ou grupo',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: filteredFoods.isEmpty
                          ? Center(
                              child: Text(
                                availableFoods.isEmpty
                                    ? 'Todos os alimentos já foram adicionados.'
                                    : 'Nenhum alimento encontrado.',
                              ),
                            )
                          : ListView.separated(
                              itemCount: filteredFoods.length,
                              separatorBuilder: (_, __) =>
                                  const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final food = filteredFoods[index];
                                return CheckboxListTile(
                                  value: selectedKeys.contains(food.key),
                                  title: Text(food.name),
                                  subtitle: Text(food.category),
                                  controlAffinity:
                                      ListTileControlAffinity.leading,
                                  onChanged: (selected) {
                                    setDialogState(() {
                                      if (selected ?? false) {
                                        selectedKeys.add(food.key);
                                      } else {
                                        selectedKeys.remove(food.key);
                                      }
                                    });
                                  },
                                );
                              },
                            ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.of(dialogContext).pop(),
                          child: const Text('Cancelar'),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: selectedKeys.isEmpty
                              ? null
                              : () => Navigator.of(dialogContext).pop(
                                    selectedKeys.toList(growable: false),
                                  ),
                          child: Text('Adicionar (${selectedKeys.length})'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    if (foodsToAdd == null || foodsToAdd.isEmpty || !mounted) {
      return;
    }

    _addFormulationFoods(foodsToAdd);
  }
}

class _EmptyFormulation extends StatelessWidget {
  const _EmptyFormulation();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 42),
      decoration: BoxDecoration(
        color: AppTheme.cardAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.line),
      ),
      child: Column(
        children: [
          const Icon(Icons.grass_outlined, size: 42, color: AppTheme.accent),
          const SizedBox(height: 12),
          Text(
            'Nenhum alimento adicionado',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(
            'Use o botão Adicionar alimentos para montar a dieta.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.muted,
                ),
          ),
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
      final finalTarget = reference.targetFor(formulation!, isFinal: true);
      final adaptationTarget =
          reference.targetFor(formulation!, isFinal: false);
      final status = _statusFor(level, finalTarget, adaptationTarget);

      return [
        Text(reference.label),
        _ReadOnlyValueCell(
          value: level,
          suffix: reference.unit,
          multiplier: reference.multiplier,
        ),
        _ReferenceValueCell(
          target: finalTarget,
          unit: reference.unit,
          multiplier: reference.multiplier,
        ),
        _ReferenceValueCell(
          target: adaptationTarget,
          unit: reference.unit,
          multiplier: reference.multiplier,
        ),
        _StatusCell(status: status),
      ];
    }).toList(growable: false);

    return _SectionCard(
      title: 'Resultados nutricionais',
      subtitle:
          'Compare o nível da dieta com as referências de final e adaptação para enxergar desequilíbrios rapidamente.',
      child: _FoodTable(
        columns: const [
          'Nutriente',
          'Nivel da dieta',
          'Final',
          'Adaptação',
          'Status',
        ],
        rows: rows,
      ),
    );
  }

  double? _currentValue(
      FormulationSnapshot formulation, _NutritionReference reference) {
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
        target == null
            ? '--'
            : target!.format(unit: unit, multiplier: multiplier),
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
          label: 'Dentro da adaptação',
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
          label: 'Atenção',
        ),
      _NutritionStatus.notApplicable => (
          background: const Color(0xFFE6EAE4),
          foreground: AppTheme.muted,
          label: 'Sem referência',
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
    this.finalValueKey,
    this.adaptationValueKey,
  });

  final String label;
  final String valueKey;
  final String unit;
  final double multiplier;
  final _NutritionTarget? finalTarget;
  final _NutritionTarget? adaptationTarget;
  final String? finalValueKey;
  final String? adaptationValueKey;

  _NutritionTarget? targetFor(
    FormulationSnapshot formulation, {
    required bool isFinal,
  }) {
    final valueKey = isFinal ? finalValueKey : adaptationValueKey;
    if (valueKey != null) {
      final value = formulation[valueKey];
      if (value == null) {
        return null;
      }
      return _NutritionTarget(exact: value);
    }
    return isFinal ? finalTarget : adaptationTarget;
  }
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
    String fmt(double value) =>
        (value * multiplier).toStringAsFixed(2).replaceAll('.', ',');

    if (exact != null) {
      return '${fmt(exact!)} $unit';
    }

    if (min != null && max != null) {
      return '> ${fmt(min!)} $unit < ${fmt(max!)} $unit';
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
    finalValueKey: 'targetTdnPct',
  ),
  _NutritionReference(
    label: 'PB',
    valueKey: 'proteinPct',
    unit: '%',
    multiplier: 100,
    finalValueKey: 'targetProteinPct',
    adaptationValueKey: 'adaptationProteinPct',
  ),
  _NutritionReference(
    label: 'PDR',
    valueKey: 'rumenProteinPct',
    unit: '%',
    multiplier: 100,
    finalValueKey: 'targetRumenProteinPct',
    adaptationValueKey: 'adaptationRumenProteinPct',
  ),
  _NutritionReference(
    label: 'Relação PDR/NDT',
    valueKey: 'rumenProteinToTdnRatio',
    unit: '%',
    multiplier: 100,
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
    finalTarget: _NutritionTarget(min: 0.06),
    adaptationTarget: _NutritionTarget(max: 0.05),
  ),
  _NutritionReference(
    label: 'Cálcio (Ca)',
    valueKey: 'calciumPct',
    unit: '%',
    multiplier: 100,
    finalValueKey: 'targetCalciumPct',
    adaptationTarget: _NutritionTarget(min: 0.003),
  ),
  _NutritionReference(
    label: 'Fósforo (P)',
    valueKey: 'phosphorusPct',
    unit: '%',
    multiplier: 100,
    finalValueKey: 'targetPhosphorusPct',
    adaptationTarget: _NutritionTarget(min: 0.0023),
  ),
  _NutritionReference(
    label: 'Potássio (K)',
    valueKey: 'potassiumPct',
    unit: '%',
    multiplier: 100,
    finalValueKey: 'targetPotassiumPct',
    adaptationTarget: _NutritionTarget(min: 0.006),
  ),
  _NutritionReference(
    label: 'Enxofre (S)',
    valueKey: 'sulfurPct',
    unit: '%',
    multiplier: 100,
    finalValueKey: 'targetSulfurPct',
    adaptationTarget: _NutritionTarget(min: 0.0015),
  ),
  _NutritionReference(
    label: 'Sódio (Na)',
    valueKey: 'sodiumPct',
    unit: '%',
    multiplier: 100,
    finalValueKey: 'targetSodiumPct',
    adaptationTarget: _NutritionTarget(min: 0.0009),
  ),
  _NutritionReference(
    label: 'Magnésio (Mg)',
    valueKey: 'magnesiumPct',
    unit: '%',
    multiplier: 100,
    finalValueKey: 'targetMagnesiumPct',
    adaptationTarget: _NutritionTarget(min: 0.001),
  ),
  _NutritionReference(
    label: 'Cobalto (Co)',
    valueKey: 'cobaltPpm',
    unit: 'ppm',
    finalTarget: _NutritionTarget(min: 0.1),
    adaptationTarget: _NutritionTarget(min: 0.1),
  ),
  _NutritionReference(
    label: 'Cobre (Cu)',
    valueKey: 'copperPpm',
    unit: 'ppm',
    finalTarget: _NutritionTarget(min: 10),
    adaptationTarget: _NutritionTarget(min: 10),
  ),
  _NutritionReference(
    label: 'Iodo (I)',
    valueKey: 'iodinePpm',
    unit: 'ppm',
    finalTarget: _NutritionTarget(min: 0.3),
    adaptationTarget: _NutritionTarget(min: 0.3),
  ),
  _NutritionReference(
    label: 'Manganês (Mn)',
    valueKey: 'manganesePpm',
    unit: 'ppm',
    finalTarget: _NutritionTarget(min: 20),
    adaptationTarget: _NutritionTarget(min: 20),
  ),
  _NutritionReference(
    label: 'Selênio (Se)',
    valueKey: 'seleniumMgKg',
    unit: 'mg/kg',
    finalTarget: _NutritionTarget(min: 0.1),
    adaptationTarget: _NutritionTarget(min: 0.1),
  ),
  _NutritionReference(
    label: 'Zinco (Zn)',
    valueKey: 'zincPpm',
    unit: 'ppm',
    finalTarget: _NutritionTarget(min: 30),
    adaptationTarget: _NutritionTarget(min: 30),
  ),
  _NutritionReference(
    label: 'Cromo (Cr)',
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
    label: 'Ingestão de MS (% PV)',
    valueKey: 'dryMatterIntakeBodyWeightPct',
    unit: '%',
    multiplier: 100,
    finalTarget: _NutritionTarget(min: 0.021, max: 0.024),
    adaptationTarget: _NutritionTarget(min: 0.017, max: 0.020),
  ),
  _NutritionReference(
    label: 'Ingestão de MS',
    valueKey: 'dryMatterIntakeKgPerDay',
    unit: 'kg/dia',
  ),
];
