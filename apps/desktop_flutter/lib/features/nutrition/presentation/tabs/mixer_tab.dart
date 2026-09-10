part of '../nutrition_page.dart';

extension _MixerTabBuilder on _NutritionPageState {
  Widget _buildMixerTab() {
    final snapshot = _result?.snapshot;
    final formulation = snapshot?.formulation;
    final mixer = snapshot?.mixer;
    final formulationRows = {
      for (final row in formulation?.foodRows ?? const <FormulationFoodRow>[])
        row.foodKey: row,
    };
    final allocations = {
      for (final row in mixer?.allocations ?? const <MixerFoodAllocation>[])
        row.foodKey: row,
    };

    return _SectionCard(
      title: 'Misturador',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _NumberField(
                label: 'Capacidade misturador 1',
                controller: _controller('mixer1CapacityKg'),
              ),
              _NumberField(
                label: 'Capacidade misturador 2',
                controller: _controller('mixer2CapacityKg'),
              ),
              _NumberField(
                label: 'Capacidade misturador 3',
                controller: _controller('mixer3CapacityKg'),
              ),
              _MetricCard(
                label: 'Consumo dieta em IMO',
                value: formulation?.originalMatterIntakeKg,
                suffix: 'kg/dia',
              ),
              _MetricCard(
                label: 'Ingredientes alocados',
                value: mixer?.directIngredientsTotalKg,
                suffix: 'kg/dia',
              ),
              _MetricCard(
                label: 'Diferença para a dieta',
                value: mixer?.differenceToDietKg,
                suffix: 'kg/dia',
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Referência da dieta e distribuição por animal',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Informe em qual etapa cada alimento entra. Deixe vazio quando o ingrediente não for adicionado diretamente naquele misturador.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.muted,
                ),
          ),
          const SizedBox(height: 12),
          _FoodTable(
            columns: const [
              'Alimento',
              'Grupo',
              'Dieta kg IMO/dia',
              'M1 concentrado kg/dia',
              'M2 volumoso kg/dia',
              'M3 final kg/dia',
              'Total alocado',
              'Diferença',
            ],
            rows: _editableFoods
                .map(
                  (food) => [
                    Text(food.name),
                    Text(food.category),
                    _ReadOnlyValueCell(
                      value: formulationRows[food.key]
                          ?.originalMatterIntakeKgPerDay,
                      suffix: 'kg',
                    ),
                    _CompactNumberField(
                      controller: _controller('${food.key}Mixer1DailyKg'),
                    ),
                    _CompactNumberField(
                      controller: _controller('${food.key}Mixer2DailyKg'),
                    ),
                    _CompactNumberField(
                      controller: _controller('${food.key}Mixer3DailyKg'),
                    ),
                    _ReadOnlyValueCell(
                      value: allocations[food.key]?.allocatedDailyKg,
                      suffix: 'kg',
                    ),
                    _ReadOnlyValueCell(
                      value: allocations[food.key]?.differenceKg,
                      suffix: 'kg',
                    ),
                  ],
                )
                .toList(growable: false),
          ),
          if (mixer != null) ...[
            const SizedBox(height: 16),
            _MixerStagePanel(
              stage: mixer.stage1,
              foodNames: _foodNames,
            ),
            const SizedBox(height: 16),
            _MixerStagePanel(
              stage: mixer.stage2,
              foodNames: _foodNames,
            ),
            const SizedBox(height: 16),
            _MixerStagePanel(
              stage: mixer.stage3,
              foodNames: _foodNames,
            ),
          ],
        ],
      ),
    );
  }
}

class _MixerStagePanel extends StatelessWidget {
  const _MixerStagePanel({
    required this.stage,
    required this.foodNames,
  });

  final MixerStageSnapshot stage;
  final Map<String, String> foodNames;

  @override
  Widget build(BuildContext context) {
    final rows = stage.rows
        .map(
          (row) => [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (row.isPreviousMix) ...[
                  const Icon(
                    Icons.call_merge_outlined,
                    size: 17,
                    color: AppTheme.accentStrong,
                  ),
                  const SizedBox(width: 7),
                ],
                Text(
                  row.isPreviousMix
                      ? row.label
                      : foodNames[row.key] ?? row.label,
                ),
              ],
            ),
            _ReadOnlyValueCell(value: row.dailyKg, suffix: 'kg'),
            _ReadOnlyValueCell(value: row.batchKg, suffix: 'kg'),
            _ReadOnlyValueCell(
              value: row.batchShare,
              suffix: '%',
              multiplier: 100,
            ),
          ],
        )
        .toList(growable: true);
    if (rows.isNotEmpty) {
      rows.add([
        const Text(
          'TOTAL',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        _ReadOnlyValueCell(value: stage.totalDailyKg, suffix: 'kg'),
        _ReadOnlyValueCell(value: stage.batchTotalKg, suffix: 'kg'),
        _ReadOnlyValueCell(
          value: stage.batchShareTotal,
          suffix: '%',
          multiplier: 100,
        ),
      ]);
    }

    return _SectionCard(
      title: stage.name,
      subtitle: stage.rows.isEmpty
          ? 'Informe ao menos um componente para calcular esta batelada.'
          : 'Carga proporcional para uma capacidade de ${stage.capacityKg.toStringAsFixed(0)} kg.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (rows.isNotEmpty)
            _FoodTable(
              columns: const [
                'Componente',
                'Média kg/dia',
                'Carga por batelada',
                'Participação',
              ],
              rows: rows,
            )
          else
            const Text('Nenhum componente distribuído nesta etapa.'),
        ],
      ),
    );
  }
}
