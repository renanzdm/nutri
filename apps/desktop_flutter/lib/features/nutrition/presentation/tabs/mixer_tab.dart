part of '../nutrition_page.dart';

extension _MixerTabBuilder on _NutritionPageState {
  void _updateFormulationDryMatterFromMixer() {
    final batch = _result?.snapshot.mixer.selectedBatch;
    if (batch == null || batch.participationByFood.isEmpty) {
      return;
    }

    for (final entry in batch.participationByFood.entries) {
      _controller('${entry.key}DietDryMatter').text =
          (entry.value * 100).toStringAsFixed(3).replaceAll('.', ',');
    }
    _calculate(showValidationError: false);
    unawaited(_persistProfile());
  }

  void _useMixerStage(int stage) {
    _nutritionInputMode = 'mixer';
    _selectedMixerStage = stage;
    _onControllerChanged();
    _scheduleCalculation();
    unawaited(_persistProfile());
  }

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
    final mixerFoods = _editableFoods
        .where((food) => _formulationFoodKeys.contains(food.key))
        .toList(growable: false);
    final missingParticipation = mixerFoods
        .where(
          (food) =>
              (_optionalPercent(_controller('${food.key}DietDryMatter').text) ??
                  0) <=
              0,
        )
        .toList(growable: false);

    return _SectionCard(
      title: 'Misturador',
      subtitle:
          'Distribua o consumo médio de cada alimento entre as etapas de mistura. '
          'As colunas de batelada e participação são calculadas automaticamente.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (missingParticipation.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Informe a participação na Formulação antes de montar a batelada: '
                '${missingParticipation.map((food) => food.name).join(', ')}.',
                style: TextStyle(color: Colors.orange.shade800),
              ),
            ),
          const SizedBox(height: 8),
          if (mixerFoods.isEmpty)
            const _EmptyMixerSelection()
          else ...[
            if (mixer?.selectedBatch case final batch?)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Etapa ${mixer?.selectedStage}: ${_formatMixerNumber(batch.totalBatchKg, decimals: 1)} kg de matéria original | '
                        '${_formatMixerNumber(batch.totalDryMatterKg, decimals: 1)} kg de MS | '
                        '${_formatMixerPercent(batch.totalBatchKg > 0 ? batch.totalDryMatterKg / batch.totalBatchKg : 0)} de MS',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _updateFormulationDryMatterFromMixer,
                      icon: const Icon(Icons.sync, size: 18),
                      label: const Text('Atualizar MS da formulação'),
                    ),
                  ],
                ),
              ),
            _MixerSpreadsheetLayout(
              foods: mixerFoods,
              formulationRows: formulationRows,
              allocations: allocations,
              mixer: mixer,
              controllerFor: (key) => _controller(key),
              onUseStage: _useMixerStage,
            ),
          ],
        ],
      ),
    );
  }
}

class _EmptyMixerSelection extends StatelessWidget {
  const _EmptyMixerSelection();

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
          const Icon(
            Icons.precision_manufacturing_outlined,
            size: 42,
            color: AppTheme.accent,
          ),
          const SizedBox(height: 12),
          Text(
            'Nenhum alimento selecionado',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(
            'Adicione alimentos à formulação ou use o botão acima para incluir um ingrediente no misturador.',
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

class _MixerSpreadsheetLayout extends StatefulWidget {
  const _MixerSpreadsheetLayout({
    required this.foods,
    required this.formulationRows,
    required this.allocations,
    required this.mixer,
    required this.controllerFor,
    required this.onUseStage,
  });

  final List<EditableFood> foods;
  final Map<String, FormulationFoodRow> formulationRows;
  final Map<String, MixerFoodAllocation> allocations;
  final MixerSnapshot? mixer;
  final TextEditingController Function(String key) controllerFor;
  final void Function(int stage) onUseStage;

  @override
  State<_MixerSpreadsheetLayout> createState() =>
      _MixerSpreadsheetLayoutState();
}

class _MixerSpreadsheetLayoutState extends State<_MixerSpreadsheetLayout> {
  late final ScrollController _horizontalScrollController;

  static const _gap = 16.0;
  static const _rowHeight = 48.0;

  @override
  void initState() {
    super.initState();
    _horizontalScrollController = ScrollController();
  }

  @override
  void dispose() {
    _horizontalScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scrollbar(
      controller: _horizontalScrollController,
      thumbVisibility: true,
      notificationPredicate: (notification) =>
          notification.metrics.axis == Axis.horizontal,
      child: SingleChildScrollView(
        controller: _horizontalScrollController,
        scrollDirection: Axis.horizontal,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _MixerReferenceTable(
              foods: widget.foods,
              formulationRows: widget.formulationRows,
              total: widget.mixer?.referenceOriginalMatterKg,
              rowHeight: _rowHeight,
            ),
            const SizedBox(width: _gap),
            _MixerStageTable(
              title: 'MISTURADOR 1',
              stageNumber: 1,
              foods: widget.foods,
              formulationRows: widget.formulationRows,
              allocations: widget.allocations,
              stage: widget.mixer?.stage1,
              allStages: [
                widget.mixer?.stage1,
                widget.mixer?.stage2,
                widget.mixer?.stage3,
              ],
              previousStages: const [],
              capacityController: widget.controllerFor('mixer1CapacityKg'),
              controllerFor: widget.controllerFor,
              rowHeight: _rowHeight,
              selected: widget.mixer?.selectedStage == 1,
              onUseForFormulation: () => widget.onUseStage(1),
            ),
            const SizedBox(width: _gap),
            _MixerStageTable(
              title: 'MISTURADOR 2',
              stageNumber: 2,
              foods: widget.foods,
              formulationRows: widget.formulationRows,
              allocations: widget.allocations,
              stage: widget.mixer?.stage2,
              allStages: [
                widget.mixer?.stage1,
                widget.mixer?.stage2,
                widget.mixer?.stage3,
              ],
              previousStages: [
                _PreviousMixerData(
                  label: 'Misturador 1',
                  dailyKg: widget.mixer?.stage1.totalDailyKg ?? 0,
                ),
              ],
              capacityController: widget.controllerFor('mixer2CapacityKg'),
              controllerFor: widget.controllerFor,
              rowHeight: _rowHeight,
              selected: widget.mixer?.selectedStage == 2,
              onUseForFormulation: () => widget.onUseStage(2),
            ),
            const SizedBox(width: _gap),
            _MixerStageTable(
              title: 'MISTURADOR 3',
              stageNumber: 3,
              foods: widget.foods,
              formulationRows: widget.formulationRows,
              allocations: widget.allocations,
              stage: widget.mixer?.stage3,
              allStages: [
                widget.mixer?.stage1,
                widget.mixer?.stage2,
                widget.mixer?.stage3,
              ],
              previousStages: [
                _PreviousMixerData(
                  label: 'Misturador 2',
                  dailyKg: widget.mixer?.stage2.totalDailyKg ?? 0,
                ),
              ],
              capacityController: widget.controllerFor('mixer3CapacityKg'),
              controllerFor: widget.controllerFor,
              rowHeight: _rowHeight,
              selected: widget.mixer?.selectedStage == 3,
              onUseForFormulation: () => widget.onUseStage(3),
            ),
          ],
        ),
      ),
    );
  }
}

class _MixerReferenceTable extends StatelessWidget {
  const _MixerReferenceTable({
    required this.foods,
    required this.formulationRows,
    required this.total,
    required this.rowHeight,
  });

  final List<EditableFood> foods;
  final Map<String, FormulationFoodRow> formulationRows;
  final double? total;
  final double rowHeight;

  static const _typeWidth = 116.0;
  static const _foodWidth = 228.0;
  static const _valueWidth = 136.0;

  @override
  Widget build(BuildContext context) {
    final groups = _groupFoods(foods);

    return SizedBox(
      width: _typeWidth + _foodWidth + _valueWidth,
      child: Column(
        children: [
          const SizedBox(height: 44),
          const _MixerGridHeaderRow(
            height: 54,
            cells: [
              _MixerHeaderCellData(label: 'Tipo', width: _typeWidth),
              _MixerHeaderCellData(label: 'Alimentos', width: _foodWidth),
              _MixerHeaderCellData(
                label: 'Matéria original (kg/dia)',
                width: _valueWidth,
              ),
            ],
          ),
          SizedBox(
            height: foods.length * rowHeight,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: _typeWidth,
                  child: Column(
                    children: [
                      for (final group in groups)
                        _MixerBodyCell(
                          width: _typeWidth,
                          height: group.foods.length * rowHeight,
                          text: group.name,
                          align: Alignment.center,
                          textAlign: TextAlign.center,
                          bold: true,
                          color: _MixerSpreadsheetColors.title,
                        ),
                    ],
                  ),
                ),
                SizedBox(
                  width: _foodWidth,
                  child: Column(
                    children: [
                      for (var index = 0; index < foods.length; index++)
                        _MixerBodyCell(
                          width: _foodWidth,
                          height: rowHeight,
                          text: foods[index].name,
                          color: _rowColor(index),
                        ),
                    ],
                  ),
                ),
                SizedBox(
                  width: _valueWidth,
                  child: Column(
                    children: [
                      for (var index = 0; index < foods.length; index++)
                        _MixerBodyCell(
                          width: _valueWidth,
                          height: rowHeight,
                          text: _formatMixerNumber(
                            formulationRows[foods[index].key]
                                ?.originalMatterIntakeKgPerDay,
                            decimals: 3,
                          ),
                          align: Alignment.center,
                          textAlign: TextAlign.center,
                          color: _rowColor(index),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const _MixerSpacerRow(
            widths: [_typeWidth, _foodWidth, _valueWidth],
            height: 18,
          ),
          _MixerGridDataRow(
            height: 40,
            cells: [
              const _MixerCellData(
                text: 'TOTAL',
                width: _typeWidth,
                bold: true,
                align: Alignment.center,
              ),
              const _MixerCellData(text: '', width: _foodWidth),
              _MixerCellData(
                text: _formatMixerNumber(total, decimals: 3),
                width: _valueWidth,
                align: Alignment.center,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MixerStageTable extends StatelessWidget {
  const _MixerStageTable({
    required this.title,
    required this.stageNumber,
    required this.foods,
    required this.formulationRows,
    required this.allocations,
    required this.stage,
    required this.allStages,
    required this.previousStages,
    required this.capacityController,
    required this.controllerFor,
    required this.rowHeight,
    required this.selected,
    required this.onUseForFormulation,
  });

  final String title;
  final int stageNumber;
  final List<EditableFood> foods;
  final Map<String, FormulationFoodRow> formulationRows;
  final Map<String, MixerFoodAllocation> allocations;
  final MixerStageSnapshot? stage;
  final List<MixerStageSnapshot?> allStages;
  final List<_PreviousMixerData> previousStages;
  final TextEditingController capacityController;
  final TextEditingController Function(String key) controllerFor;
  final double rowHeight;
  final bool selected;
  final VoidCallback onUseForFormulation;

  static const _foodWidth = 228.0;
  static const _dailyWidth = 146.0;
  static const _batchWidth = 108.0;
  static const _adjustmentWidth = 122.0;
  static const _shareWidth = 86.0;

  double get _tableWidth =>
      _foodWidth +
      _dailyWidth +
      _batchWidth +
      (selected ? _adjustmentWidth : 0) +
      _shareWidth;

  @override
  Widget build(BuildContext context) {
    final capacity =
        stage?.capacityKg ?? _parseMixerNumber(capacityController.text);
    final dailyTotal = stage?.totalDailyKg ??
        foods.fold<double>(
          0,
          (sum, food) =>
              sum +
              (formulationRows[food.key]?.originalMatterIntakeKgPerDay ?? 0),
        );
    final batchTotal = stage?.batchTotalKg ?? 0;

    return SizedBox(
      width: _tableWidth,
      child: Column(
        children: [
          Row(
            children: [
              _MixerTitleRow(title: title, width: _tableWidth - 42),
              Tooltip(
                message: 'Usar esta etapa na formulação',
                child: IconButton(
                  onPressed: onUseForFormulation,
                  icon: Icon(
                    selected ? Icons.check_circle : Icons.play_circle_outline,
                    color: selected ? Colors.green : AppTheme.accent,
                  ),
                ),
              ),
            ],
          ),
          _MixerGridHeaderRow(
            height: 54,
            cells: [
              const _MixerHeaderCellData(
                label: 'Alimentos',
                width: _foodWidth,
              ),
              const _MixerHeaderCellData(
                label: 'Matéria original (kg/dia)',
                width: _dailyWidth,
              ),
              _MixerHeaderCellData(
                label: 'Batelada calculada (kg)',
                width: _batchWidth,
                child: _MixerCapacityField(controller: capacityController),
              ),
              if (selected)
                const _MixerHeaderCellData(
                  label: 'Ajuste da batelada (kg)',
                  width: _adjustmentWidth,
                ),
              const _MixerHeaderCellData(label: '%', width: _shareWidth),
            ],
          ),
          for (var index = 0; index < foods.length; index++)
            _buildFoodRow(
              food: foods[index],
              index: index,
              capacity: capacity,
              dailyTotal: dailyTotal,
            ),
          if (stageNumber == 1)
            _MixerSpacerRow(
              widths: [
                _foodWidth,
                _dailyWidth,
                _batchWidth,
                if (selected) _adjustmentWidth,
                _shareWidth,
              ],
              height: 18,
            ),
          for (final previous in previousStages)
            _buildPreviousRow(
              previous,
              capacity: capacity,
              dailyTotal: dailyTotal,
            ),
          _MixerGridDataRow(
            height: 40,
            cells: [
              const _MixerCellData(
                text: 'TOTAL',
                width: _foodWidth,
                bold: true,
                align: Alignment.center,
              ),
              _MixerCellData(
                text: _formatMixerNumber(dailyTotal, decimals: 3),
                width: _dailyWidth,
                align: Alignment.center,
              ),
              _MixerCellData(
                text: _formatMixerNumber(
                  stage == null || dailyTotal <= 0 ? 0 : batchTotal,
                  decimals: 1,
                ),
                width: _batchWidth,
                align: Alignment.center,
              ),
              if (selected)
                const _MixerCellData(
                  text: '',
                  width: _adjustmentWidth,
                ),
              _MixerCellData(
                text: _formatMixerPercent(
                  dailyTotal > 0 && capacity != 0 ? batchTotal / capacity : 0,
                ),
                width: _shareWidth,
                align: Alignment.center,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFoodRow({
    required EditableFood food,
    required int index,
    required double capacity,
    required double dailyTotal,
  }) {
    final allocation = allocations[food.key];
    final dailyKg = _stageDailyAllocation(food.key, allocation);
    final dailyController =
        controllerFor('${food.key}Mixer${stageNumber}DailyKg');
    final batchKg =
        stage?.rows.where((row) => row.key == food.key).firstOrNull?.batchKg;
    final share = capacity == 0 || batchKg == null ? null : batchKg / capacity;
    final filledElsewhere = [
      for (var otherStage = 1; otherStage <= 3; otherStage += 1)
        if (otherStage != stageNumber &&
            _isFoodFilledInStage(food.key, otherStage))
          otherStage,
    ];
    final hasBatchAdjustment = _parseMixerNumber(
          controllerFor('${food.key}Mixer${stageNumber}BatchKg').text,
        ) >
        0;
    final filledStages = [
      for (var stage = 1; stage <= 3; stage += 1)
        if (stage != stageNumber && _isFoodFilledInStage(food.key, stage))
          stage,
    ];

    return _MixerGridDataRow(
      height: rowHeight,
      color: _rowColor(index),
      cells: [
        _MixerCellData(
          width: _foodWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(food.name),
              if (filledStages.isNotEmpty)
                Text(
                  'Preenchido no Misturador ${filledStages.join(', ')}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.green.shade700,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ),
        _MixerCellData(
          width: _dailyWidth,
          child: _MixerEditableNumberField(
            controller: dailyController,
            fallbackValue: dailyKg,
            decimals: 3,
            enabled: filledElsewhere.isEmpty,
            preferFallback: selected && hasBatchAdjustment,
          ),
        ),
        _MixerCellData(
          text: _formatMixerNumber(batchKg, decimals: 3),
          width: _batchWidth,
          align: Alignment.center,
        ),
        if (selected)
          _MixerCellData(
            width: _adjustmentWidth,
            child: _MixerEditableNumberField(
              controller: controllerFor(
                '${food.key}Mixer${stageNumber}BatchKg',
              ),
              fallbackValue: null,
              decimals: 3,
              enabled: filledElsewhere.isEmpty,
            ),
          ),
        _MixerCellData(
          text: _formatMixerPercent(share),
          width: _shareWidth,
          align: Alignment.center,
        ),
      ],
    );
  }

  Widget _buildPreviousRow(
    _PreviousMixerData previous, {
    required double capacity,
    required double dailyTotal,
  }) {
    final batchKg =
        dailyTotal > 0 ? previous.dailyKg / dailyTotal * capacity : null;
    final batchTotal = capacity;
    final share =
        batchKg == null || batchTotal == 0 ? null : batchKg / batchTotal;

    return _MixerGridDataRow(
      height: rowHeight,
      color: _MixerSpreadsheetColors.title,
      cells: [
        _MixerCellData(
          text: previous.label,
          width: _foodWidth,
          bold: true,
        ),
        _MixerCellData(
          text: _formatMixerNumber(previous.dailyKg, decimals: 3),
          width: _dailyWidth,
          align: Alignment.center,
        ),
        _MixerCellData(
          text: _formatMixerNumber(batchKg, decimals: 1),
          width: _batchWidth,
          align: Alignment.center,
        ),
        if (selected)
          const _MixerCellData(
            text: '',
            width: _adjustmentWidth,
          ),
        _MixerCellData(
          text: _formatMixerPercent(share),
          width: _shareWidth,
          align: Alignment.center,
        ),
      ],
    );
  }

  double _dailyAllocation(MixerFoodAllocation? allocation) {
    if (allocation == null) {
      return 0;
    }

    return switch (stageNumber) {
      1 => allocation.stage1DailyKg,
      2 => allocation.stage2DailyKg,
      _ => allocation.stage3DailyKg,
    };
  }

  double _stageDailyAllocation(
    String foodKey,
    MixerFoodAllocation? allocation,
  ) {
    final row = stage?.rows.where((row) => row.key == foodKey).firstOrNull;
    return row?.dailyKg ?? _dailyAllocation(allocation);
  }

  bool _isFoodFilledInStage(String foodKey, int stageNumber) {
    final enteredBatch = _parseMixerNumber(
      controllerFor('${foodKey}Mixer${stageNumber}BatchKg').text,
    );
    if (enteredBatch > 0) {
      return true;
    }

    final stageSnapshot = allStages[stageNumber - 1];
    final row = stageSnapshot?.rows
        .where((row) => row.key == foodKey)
        .firstOrNull;
    return row != null && row.dailyKg > 0 && row.batchKg > 0;
  }
}

class _PreviousMixerData {
  const _PreviousMixerData({
    required this.label,
    required this.dailyKg,
  });

  final String label;
  final double dailyKg;
}

class _MixerTitleRow extends StatelessWidget {
  const _MixerTitleRow({required this.title, required this.width});

  final String title;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: 44,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: _MixerSpreadsheetColors.title,
        border: Border.all(color: AppTheme.line),
      ),
      child: Text(
        title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
            ),
      ),
    );
  }
}

class _MixerGridHeaderRow extends StatelessWidget {
  const _MixerGridHeaderRow({required this.cells, required this.height});

  final List<_MixerHeaderCellData> cells;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final cell in cells)
          _MixerHeaderCell(
            data: cell,
            height: height,
          ),
      ],
    );
  }
}

class _MixerHeaderCellData {
  const _MixerHeaderCellData({
    required this.label,
    required this.width,
    this.child,
  });

  final String label;
  final double width;
  final Widget? child;
}

class _MixerHeaderCell extends StatelessWidget {
  const _MixerHeaderCell({required this.data, required this.height});

  final _MixerHeaderCellData data;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: data.width,
      height: height,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: _MixerSpreadsheetColors.header,
        border: Border.all(color: AppTheme.line),
      ),
      child: data.child == null
          ? Text(
              data.label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
            )
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  data.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 2),
                data.child!,
              ],
            ),
    );
  }
}

class _MixerGridDataRow extends StatelessWidget {
  const _MixerGridDataRow({
    required this.cells,
    required this.height,
    this.color,
  });

  final List<_MixerCellData> cells;
  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final cell in cells)
          _MixerDataCell(
            data: cell,
            height: height,
            color: color,
          ),
      ],
    );
  }
}

class _MixerCellData {
  const _MixerCellData({
    required this.width,
    this.text = '',
    this.child,
    this.align = Alignment.centerLeft,
    this.bold = false,
  });

  final double width;
  final String text;
  final Widget? child;
  final Alignment align;
  final bool bold;
}

class _MixerDataCell extends StatelessWidget {
  const _MixerDataCell({
    required this.data,
    required this.height,
    this.color,
  });

  final _MixerCellData data;
  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: data.width,
      height: height,
      alignment: data.align,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: color ?? AppTheme.card,
        border: Border.all(color: AppTheme.line),
      ),
      child: data.child ??
          Text(
            data.text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: data.align == Alignment.center
                ? TextAlign.center
                : TextAlign.left,
            style: TextStyle(
              fontSize: 12,
              fontWeight: data.bold ? FontWeight.w800 : FontWeight.w500,
              color: const Color.fromARGB(255, 12, 12, 12),
            ),
          ),
    );
  }
}

class _MixerBodyCell extends StatelessWidget {
  const _MixerBodyCell({
    required this.width,
    required this.height,
    required this.text,
    this.align = Alignment.centerLeft,
    this.textAlign = TextAlign.left,
    this.bold = false,
    this.color,
  });

  final double width;
  final double height;
  final String text;
  final Alignment align;
  final TextAlign textAlign;
  final bool bold;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      alignment: align,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: color ?? AppTheme.card,
        border: Border.all(color: AppTheme.line),
      ),
      child: Text(
        text,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: textAlign,
        style: TextStyle(
          fontSize: 12,
          fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
          color: AppTheme.foreground,
        ),
      ),
    );
  }
}

class _MixerEditableNumberField extends StatefulWidget {
  const _MixerEditableNumberField({
    required this.controller,
    required this.fallbackValue,
    required this.decimals,
    this.enabled = true,
    this.preferFallback = false,
  });

  final TextEditingController controller;
  final double? fallbackValue;
  final int decimals;
  final bool enabled;
  final bool preferFallback;

  @override
  State<_MixerEditableNumberField> createState() =>
      _MixerEditableNumberFieldState();
}

class _MixerEditableNumberFieldState extends State<_MixerEditableNumberField> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: _displayValue(),
    );
    _focusNode = FocusNode();
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(covariant _MixerEditableNumberField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_focusNode.hasFocus) {
      _syncFromSource();
    }
  }

  String _displayValue() {
    final source = widget.controller.text.trim();
    return !widget.preferFallback && source.isNotEmpty
        ? source
        : _formatMixerNumber(widget.fallbackValue, decimals: widget.decimals);
  }

  void _syncFromSource() {
    final nextValue = _displayValue();
    if (_controller.text != nextValue) {
      _controller.value = TextEditingValue(
        text: nextValue,
        selection: TextSelection.collapsed(offset: nextValue.length),
      );
    }
  }

  void _handleFocusChange() {
    if (!_focusNode.hasFocus) {
      _syncFromSource();
    }
  }

  void _selectValueForEditing() {
    _controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _controller.text.length,
    );
  }

  void _writeToSource() {
    if (widget.controller.text != _controller.text) {
      widget.controller.value = _controller.value;
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      focusNode: _focusNode,
      enabled: widget.enabled,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 12, color: AppTheme.foreground),
      onTap: _selectValueForEditing,
      onChanged: (_) => _writeToSource(),
      onSubmitted: (_) => _writeToSource(),
      onEditingComplete: _writeToSource,
      decoration: const InputDecoration(
        isDense: true,
        filled: true,
        fillColor: AppTheme.cardAlt,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(4)),
          borderSide: BorderSide(color: AppTheme.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(4)),
          borderSide: BorderSide(color: AppTheme.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(4)),
          borderSide: BorderSide(color: AppTheme.accentStrong, width: 1.2),
        ),
        contentPadding: EdgeInsets.symmetric(horizontal: 2, vertical: 7),
      ),
    );
  }
}

class _MixerCapacityField extends StatelessWidget {
  const _MixerCapacityField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 78,
      height: 27,
      child: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: AppTheme.cardAlt,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 4,
            vertical: 5,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(4),
            borderSide: const BorderSide(color: AppTheme.line),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(4),
            borderSide: const BorderSide(color: AppTheme.line),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(4),
            borderSide: const BorderSide(color: AppTheme.accentStrong),
          ),
        ),
      ),
    );
  }
}

class _MixerSpacerRow extends StatelessWidget {
  const _MixerSpacerRow({required this.widths, required this.height});

  final List<double> widths;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final width in widths) SizedBox(width: width, height: height),
      ],
    );
  }
}

class _MixerSpreadsheetColors {
  static const title = AppTheme.accentSoft;
  static const header = AppTheme.cardAlt;
}

class _MixerFoodGroup {
  const _MixerFoodGroup({required this.name, required this.foods});

  final String name;
  final List<EditableFood> foods;
}

List<_MixerFoodGroup> _groupFoods(List<EditableFood> foods) {
  final groups = <String, List<EditableFood>>{};
  for (final food in foods) {
    groups.putIfAbsent(food.category, () => <EditableFood>[]).add(food);
  }
  return groups.entries
      .map((entry) => _MixerFoodGroup(name: entry.key, foods: entry.value))
      .toList(growable: false);
}

Color _rowColor(int index) =>
    index.isEven ? AppTheme.card : _MixerSpreadsheetColors.header;

double _parseMixerNumber(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) {
    return 0;
  }

  final normalized = trimmed.contains(',')
      ? trimmed.replaceAll('.', '').replaceAll(',', '.')
      : trimmed;
  return double.tryParse(normalized) ?? 0;
}

String _formatMixerNumber(double? value, {required int decimals}) {
  if (value == null) {
    return '';
  }
  return value.toStringAsFixed(decimals).replaceAll('.', ',');
}

String _formatMixerPercent(double? value) {
  if (value == null) {
    return '';
  }

  return '${(value * 100).toStringAsFixed(1).replaceAll('.', ',')}%';
}
