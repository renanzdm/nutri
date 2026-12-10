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
    final foodsWithoutParticipation = selectedFoods
        .where(
          (food) =>
              (_optionalPercent(_controller('${food.key}DietDryMatter').text) ??
                  0) <=
              0,
        )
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
            _DietParticipationSummary(formulation: formulation),
            if (foodsWithoutParticipation.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  'Informe a participação MS antes de usar no Misturador: '
                  '${foodsWithoutParticipation.map((food) => food.name).join(', ')}.',
                  style: TextStyle(color: Colors.orange.shade800),
                ),
              ),
            const SizedBox(height: 16),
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
            _FormulationResultsPanel(
              formulation: formulation,
              isFinalDiet: _isFinalDiet,
              customColumns: _customFoodColumns,
            ),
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

  String _differenceLabel(double difference) {
    if (difference.abs() < 0.0001) {
      return 'Dieta completa';
    }
    return difference < 0 ? 'Excedente da dieta' : 'Falta para 100%';
  }

  List<Widget> _formulationDifferenceRow(double difference) => [
        const Text(
          'Diferença da dieta',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        Text(_differenceLabel(difference)),
        const SizedBox.shrink(),
        const SizedBox.shrink(),
        _ReadOnlyValueCell(
            value: difference.abs(), suffix: '%', multiplier: 100),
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

class _DietParticipationSummary extends StatelessWidget {
  const _DietParticipationSummary({required this.formulation});

  final FormulationSnapshot? formulation;

  @override
  Widget build(BuildContext context) {
    final total = formulation?.totalDietDryMatterPct;
    final difference = formulation?.dietDifferencePct;
    final complete = difference != null && difference.abs() < 0.0001;
    final hasDifference = difference != null && !complete;
    final statusColor = complete
        ? Colors.green.shade700
        : hasDifference
            ? Colors.deepOrange.shade700
            : AppTheme.muted;
    final statusLabel = complete
        ? 'Dieta completa'
        : difference == null
            ? 'Aguardando cálculo'
            : difference < 0
                ? 'Excedente da dieta'
                : 'Falta para 100%';

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 700;
        final cards = [
          _ParticipationCard(
            icon: Icons.percent,
            label: 'Participação total da dieta',
            value: total == null ? '--' : _formatPercent(total),
            helper: 'Meta: 100%',
            color: AppTheme.gold,
          ),
          _ParticipationCard(
            icon: complete
                ? Icons.check_circle_outline
                : Icons.warning_amber_outlined,
            label: 'Diferença da dieta',
            value: difference == null ? '--' : _formatPercent(difference.abs()),
            helper: statusLabel,
            color: statusColor,
          ),
        ];

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: cards
              .map((card) => SizedBox(
                    width: compact
                        ? constraints.maxWidth
                        : (constraints.maxWidth - 12) / 2,
                    child: card,
                  ))
              .toList(growable: false),
        );
      },
    );
  }

  static String _formatPercent(double value) =>
      '${(value * 100).toStringAsFixed(1).replaceAll('.', ',')}%';
}

class _ParticipationCard extends StatelessWidget {
  const _ParticipationCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.helper,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final String helper;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        border: Border.all(color: color.withOpacity(0.35), width: 1.2),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 25),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    color: color,
                    fontSize: 27,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(helper,
                    style:
                        TextStyle(color: color, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FormulationResultsPanel extends StatelessWidget {
  const _FormulationResultsPanel({
    required this.formulation,
    required this.isFinalDiet,
    required this.customColumns,
  });

  final FormulationSnapshot? formulation;
  final bool isFinalDiet;
  final List<FoodCustomColumn> customColumns;

  @override
  Widget build(BuildContext context) {
    if (formulation == null) {
      return const SizedBox.shrink();
    }

    final rows = _nutritionReferences.where((reference) {
      final level = _currentValue(formulation!, reference);
      return level != null && (level != 0 || reference.showWhenZero);
    }).map((reference) {
      final level = _currentValue(formulation!, reference);
      final target = reference.targetFor(formulation!, isFinal: isFinalDiet);
      final status = reference.showStatus ? _statusFor(level, target) : null;

      return [
        Text(reference.label),
        _ReadOnlyValueCell(
          value: level,
          suffix: reference.unit,
          multiplier: reference.multiplier,
        ),
        _ReferenceValueCell(
          target: target,
          unit: reference.unit,
          multiplier: reference.multiplier,
        ),
        _ReferenceValueCell(
          target: target,
          unit: reference.unit,
          multiplier: reference.multiplier,
        ),
        if (status == null)
          const SizedBox.shrink()
        else
          _StatusCell(status: status),
      ];
    }).toList(growable: false);

    final customRows = customColumns.map((column) {
      final level = formulation!['customFoodColumn.${column.key}'];
      return [
        Text(column.header),
        _ReadOnlyValueCell(
          value: level == 0 ? null : level,
          suffix: column.unit,
        ),
        const SizedBox.shrink(),
        const SizedBox.shrink(),
        const SizedBox.shrink(),
      ];
    }).toList(growable: false);
    final allRows = [...rows, ...customRows];

    return _SectionCard(
      title: 'Resultados nutricionais',
      subtitle:
          'Compare o nível da dieta com as referências de final e adaptação para enxergar desequilíbrios rapidamente.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _FoodTable(
            columns: const [
              'Nutriente',
              'Nivel da dieta',
              'Final',
              'Adaptação',
              'Status',
            ],
            hiddenColumnIndices: {isFinalDiet ? 3 : 2},
            rows: allRows,
          ),
        ],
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

  _NutritionStatus _statusFor(double? level, _NutritionTarget? target) {
    if (level == null || target == null) {
      return _NutritionStatus.attention;
    }

    if (target.matches(level)) {
      return _NutritionStatus.withinTarget;
    }

    final lowerBound = target.min ?? target.exact;
    final upperBound = target.max ?? target.exact;
    if (lowerBound != null && level < lowerBound) {
      return _NutritionStatus.belowTarget;
    }

    if (upperBound != null && level > upperBound) {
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
          background: const Color(0xFF1D3B25),
          foreground: const Color(0xFFAED6A7),
          label: 'Dentro',
        ),
      _NutritionStatus.withinAdaptation => (
          background: AppTheme.soilSoft,
          foreground: const Color(0xFFE2C98D),
          label: 'Dentro da adaptação',
        ),
      _NutritionStatus.belowTarget => (
          background: const Color(0xFF4A211E),
          foreground: const Color(0xFFFFB4AB),
          label: 'Abaixo',
        ),
      _NutritionStatus.aboveTarget => (
          background: const Color(0xFF4A3817),
          foreground: const Color(0xFFFFD978),
          label: 'Acima',
        ),
      _NutritionStatus.attention => (
          background: const Color(0xFF4A3817),
          foreground: const Color(0xFFFFD978),
          label: 'Atenção',
        ),
      _NutritionStatus.notApplicable => (
          background: const Color(0xFF26302A),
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
        _statusLabel(status),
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
    this.showStatus = true,
    this.showWhenZero = false,
  });

  final String label;
  final String valueKey;
  final String unit;
  final double multiplier;
  final _NutritionTarget? finalTarget;
  final _NutritionTarget? adaptationTarget;
  final String? finalValueKey;
  final String? adaptationValueKey;
  final bool showStatus;
  final bool showWhenZero;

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

String _statusLabel(_NutritionStatus status) => switch (status) {
      _NutritionStatus.withinTarget => 'Dentro',
      _NutritionStatus.belowTarget => 'Abaixo',
      _NutritionStatus.aboveTarget => 'Acima',
      _NutritionStatus.attention => 'Aten\u00e7\u00e3o',
      _ => 'Aten\u00e7\u00e3o',
    };

const _nutritionReferences = [
  _NutritionReference(
    label: 'Amido',
    valueKey: 'starchPct',
    unit: '%',
    multiplier: 100,
    finalTarget: _NutritionTarget(max: 0.40),
    adaptationTarget: _NutritionTarget(max: 0.25),
  ),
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
    showStatus: false,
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
    label: 'NPP',
    valueKey: 'nnpEquivalentProteinGKg',
    unit: 'g/kg',
    showStatus: false,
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
    finalTarget: _NutritionTarget(max: 0.06),
    adaptationTarget: _NutritionTarget(max: 0.05),
    showStatus: false,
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
