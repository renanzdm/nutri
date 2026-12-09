part of '../nutrition_page.dart';

extension _EntradaTabBuilder on _NutritionPageState {
  Widget _buildEntradaTab() {
    return _SectionCard(
      title: 'Entrada do lote',
      subtitle: 'Parâmetros do animal, desempenho esperado e referências de mercado.',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              _EntradaGroup(
                icon: const FaIcon(
                  FontAwesomeIcons.cow,
                ),
                title: 'Animal',
                description: 'Defina o perfil básico do lote e o sistema de produção.',
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: 300,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Estágio da dieta'),
                          const SizedBox(height: 6),
                          SegmentedButton<bool>(
                            segments: const [
                              ButtonSegment<bool>(
                                value: false,
                                label: Text('Adaptação'),
                              ),
                              ButtonSegment<bool>(
                                value: true,
                                label: Text('Final'),
                              ),
                            ],
                            selected: {_isFinalDiet},
                            onSelectionChanged: (selection) {
                              if (selection.isNotEmpty) {
                                _changeDietStage(selection.first);
                              }
                            },
                            style: const ButtonStyle(
                              visualDensity: VisualDensity.compact,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _DropdownField<NutritionBreed>(
                      label: 'Raça',
                      value: _breed,
                      values: NutritionBreed.values,
                      labelBuilder: _breedLabel,
                      onChanged: _changeBreed,
                    ),
                    if (_breed == NutritionBreed.cruzado)
                      _DropdownField<NutritionPurpose>(
                        label: 'Aptidão',
                        value: _purpose,
                        values: NutritionPurpose.values,
                        labelBuilder: _purposeLabel,
                        onChanged: _changePurpose,
                      ),
                    _DropdownField<NutritionCategory>(
                      label: 'Categoria',
                      value: _category,
                      values: NutritionCategory.values,
                      labelBuilder: _categoryLabel,
                      onChanged: _changeCategory,
                    ),
                    _DropdownField<NutritionProductionSystem>(
                      label: 'Sistema',
                      value: _productionSystem,
                      values: NutritionProductionSystem.values,
                      labelBuilder: _systemLabel,
                      onChanged: _changeProductionSystem,
                    ),
                  ],
                ),
              ),
              _EntradaGroup(
                icon: const Icon(Icons.pie_chart_outline),
                title: 'Peso e ganho',
                description: 'Metas biológicas da dieta para o período de engorda.',
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _NumberField(
                      label: 'Peso inicial kg',
                      controller: _initialWeightController,
                    ),
                    _NumberField(
                      label: 'Peso final kg',
                      controller: _finalWeightController,
                    ),
                    _NumberField(
                      label: 'Ganho diário kg',
                      controller: _dailyGainController,
                    ),
                    _NumberField(
                      label: 'Rendimento de carcaça %',
                      controller: _carcassYieldController,
                    ),
                  ],
                ),
              ),
              _EntradaGroup(
                icon: const Icon(Icons.attach_money_outlined),
                title: 'Mercado e custo',
                description: 'Premissas economicas para calcular margem e resultado.',
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _NumberField(
                      label: 'Boi magro R\$/@',
                      controller: _leanPriceController,
                    ),
                    _NumberField(
                      label: 'Boi gordo R\$/@',
                      controller: _fatPriceController,
                    ),
                    _NumberField(
                      label: 'Custo operacional dia',
                      controller: _operationalCostController,
                    ),
                    _NumberField(
                      label: 'Ajuste de consumo %',
                      controller: _consumptionAdjustmentController,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DropdownField<T> extends StatelessWidget {
  const _DropdownField({
    required this.label,
    required this.value,
    required this.values,
    required this.labelBuilder,
    required this.onChanged,
    this.width = 220,
  });

  final String label;
  final T value;
  final List<T> values;
  final String Function(T value) labelBuilder;
  final ValueChanged<T> onChanged;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: DropdownButtonFormField<T>(
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: values
            .map(
              (value) => DropdownMenuItem(
                value: value,
                child: Text(
                  labelBuilder(value),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            )
            .toList(growable: false),
        onChanged: (value) {
          if (value != null) {
            onChanged(value);
          }
        },
      ),
    );
  }
}

class _EntradaGroup extends StatelessWidget {
  const _EntradaGroup({
    required this.icon,
    required this.title,
    required this.description,
    required this.child,
  });

  final Widget icon;
  final String title;
  final String description;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 360,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppTheme.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.line),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: 38,
                    width: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppTheme.soilSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: IconTheme(
                      data: const IconThemeData(
                        color: AppTheme.background,
                        size: 20,
                      ),
                      child: icon,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          description,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              child,
            ],
          ),
        ),
      ),
    );
  }
}
