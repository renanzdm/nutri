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
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              const Text('Etapa editável:'),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: _applyBatchToFormulation,
                icon: const Icon(Icons.sync_alt),
                label: const Text('Atualizar formulação com a batelada'),
              ),
            ],
          ),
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
          else
            _MixerSpreadsheetLayout(
              foods: mixerFoods,
              formulationRows: formulationRows,
              allocations: allocations,
              mixer: mixer,
              controllerFor: (key) => _controller(key),
              selectedStage: _mixerSelectedStage,
            ),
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
    required this.selectedStage,
  });

  final List<EditableFood> foods;
  final Map<String, FormulationFoodRow> formulationRows;
  final Map<String, MixerFoodAllocation> allocations;
  final MixerSnapshot? mixer;
  final TextEditingController Function(String key) controllerFor;
  final int selectedStage;

  @override
  State<_MixerSpreadsheetLayout> createState() =>
      _MixerSpreadsheetLayoutState();
}

class _MixerSpreadsheetLayoutState extends State<_MixerSpreadsheetLayout> {
  late final ScrollController _horizontalScrollController;

  static const _gap = 16.0;
  static const _rowHeight = 36.0;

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
              previousStages: const [],
              capacityController: widget.controllerFor('mixer1CapacityKg'),
              controllerFor: widget.controllerFor,
              rowHeight: _rowHeight,
              selectedStage: widget.selectedStage,
            ),
            const SizedBox(width: _gap),
            _MixerStageTable(
              title: 'MISTURADOR 2',
              stageNumber: 2,
              foods: widget.foods,
              formulationRows: widget.formulationRows,
              allocations: widget.allocations,
              stage: widget.mixer?.stage2,
              previousStages: [
                _PreviousMixerData(
                  label: 'Misturador 1',
                  dailyKg: widget.mixer?.stage1.totalDailyKg ?? 0,
                ),
              ],
              capacityController: widget.controllerFor('mixer2CapacityKg'),
              controllerFor: widget.controllerFor,
              rowHeight: _rowHeight,
              selectedStage: widget.selectedStage,
            ),
            const SizedBox(width: _gap),
            _MixerStageTable(
              title: 'MISTURADOR 3',
              stageNumber: 3,
              foods: widget.foods,
              formulationRows: widget.formulationRows,
              allocations: widget.allocations,
              stage: widget.mixer?.stage3,
              previousStages: [
                _PreviousMixerData(
                  label: 'Misturador 2',
                  dailyKg: widget.mixer?.stage2.totalDailyKg ?? 0,
                ),
              ],
              capacityController: widget.controllerFor('mixer3CapacityKg'),
              controllerFor: widget.controllerFor,
              rowHeight: _rowHeight,
              selectedStage: widget.selectedStage,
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
                label: 'IMO (kg/dia) - Média',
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
    required this.previousStages,
    required this.capacityController,
    required this.controllerFor,
    required this.rowHeight,
    required this.selectedStage,
  });

  final String title;
  final int stageNumber;
  final List<EditableFood> foods;
  final Map<String, FormulationFoodRow> formulationRows;
  final Map<String, MixerFoodAllocation> allocations;
  final MixerStageSnapshot? stage;
  final List<_PreviousMixerData> previousStages;
  final TextEditingController capacityController;
  final TextEditingController Function(String key) controllerFor;
  final double rowHeight;
  final int selectedStage;

  static const _foodWidth = 228.0;
  static const _dailyWidth = 146.0;
  static const _batchWidth = 108.0;
  static const _shareWidth = 86.0;

  double get _tableWidth =>
      _foodWidth + _dailyWidth + _batchWidth + _shareWidth;

  @override
  Widget build(BuildContext context) {
    final isSelectedStage = stageNumber == selectedStage;
    final capacity =
        stage?.capacityKg ?? _parseMixerNumber(capacityController.text);
    final dailyTotal = isSelectedStage
        ? foods.fold<double>(
            0,
            (sum, food) =>
                sum +
                (formulationRows[food.key]?.originalMatterIntakeKgPerDay ?? 0),
          )
        : stage?.totalDailyKg ?? 0;
    final batchTotal = isSelectedStage ? _enteredBatchTotal() : capacity;

    return SizedBox(
      width: _tableWidth,
      child: Column(
        children: [
          _MixerTitleRow(title: title, width: _tableWidth),
          _MixerGridHeaderRow(
            height: 54,
            cells: [
              const _MixerHeaderCellData(
                label: 'Alimentos',
                width: _foodWidth,
              ),
              const _MixerHeaderCellData(
                label: 'IMO (kg/dia) - Média',
                width: _dailyWidth,
              ),
              _MixerHeaderCellData(
                label: 'Batelada (kg)',
                width: _batchWidth,
                child: _MixerCapacityField(controller: capacityController),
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
              isSelectedStage: isSelectedStage,
            ),
          if (stageNumber == 1)
            const _MixerSpacerRow(
              widths: [_foodWidth, _dailyWidth, _batchWidth, _shareWidth],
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
              _MixerCellData(
                text: _formatMixerPercent(
                  dailyTotal > 0 && capacity != 0 ? batchTotal / capacity : 0,
                ),
                width: _shareWidth,
                align: Alignment.center,
              ),
            ],
          ),
          if (isSelectedStage) _buildBatchStatus(batchTotal, capacity),
        ],
      ),
    );
  }

  Widget _buildFoodRow({
    required EditableFood food,
    required int index,
    required double capacity,
    required double dailyTotal,
    required bool isSelectedStage,
  }) {
    final allocation = allocations[food.key];
    final dailyKg = isSelectedStage
        ? formulationRows[food.key]?.originalMatterIntakeKgPerDay ?? 0
        : _dailyAllocation(allocation);
    final hasParticipation =
        _parseMixerNumber(controllerFor('${food.key}DietDryMatter').text) > 0;
    final batchKg = isSelectedStage
        ? _parseMixerNumber(
            controllerFor('${food.key}Mixer${stageNumber}BatchKg').text,
          )
        : dailyTotal > 0
            ? dailyKg / dailyTotal * capacity
            : null;
    final batchTotal = isSelectedStage
        ? _enteredBatchTotal()
        : dailyTotal > 0
            ? capacity
            : 0.0;
    final share = batchKg == null || batchTotal == 0
        ? null
        : isSelectedStage
            ? batchKg / (capacity == 0 ? batchTotal : capacity)
            : batchKg / batchTotal;

    return _MixerGridDataRow(
      height: rowHeight,
      color: _rowColor(index),
      cells: [
        _MixerCellData(text: food.name, width: _foodWidth),
        _MixerCellData(
          width: _dailyWidth,
          child: isSelectedStage
              ? Text(
                  _formatMixerNumber(dailyKg, decimals: 3),
                  textAlign: TextAlign.center,
                )
              : _MixerInputField(
                  controller: controllerFor(
                    '${food.key}Mixer${stageNumber}DailyKg',
                  ),
                  readOnly: stageNumber != 1,
                ),
        ),
        _MixerCellData(
          width: _batchWidth,
          child: isSelectedStage
              ? _MixerInputField(
                  controller: controllerFor(
                    '${food.key}Mixer${stageNumber}BatchKg',
                  ),
                  readOnly: !hasParticipation,
                )
              : _MixerBatchField(
                  value: batchKg,
                  readOnly: stageNumber != 1,
                  onChanged: (value) {
                    if (stageNumber != 1) {
                      return;
                    }
                    if (capacity <= 0 || dailyTotal <= 0) {
                      return;
                    }
                    final dailyKg = value / capacity * dailyTotal;
                    controllerFor('${food.key}Mixer${stageNumber}DailyKg')
                        .text = _formatMixerNumber(dailyKg, decimals: 3);
                  },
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
    final batchTotal = dailyTotal > 0 ? capacity : 0.0;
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

  double _enteredBatchTotal() {
    return foods.fold<double>(
      0,
      (sum, food) =>
          sum +
          _parseMixerNumber(
            controllerFor('${food.key}Mixer${stageNumber}BatchKg').text,
          ),
    );
  }

  Widget _buildBatchStatus(double total, double capacity) {
    if (capacity <= 0) {
      return const SizedBox.shrink();
    }
    final difference = capacity - total;
    final isOver = difference < -0.0001;
    final isComplete = difference.abs() < 0.0001;
    final color = isOver
        ? Colors.red.shade700
        : isComplete
            ? Colors.green.shade700
            : Colors.orange.shade800;
    final progress = (total / capacity).clamp(0.0, 1.0);
    final headline = isOver
        ? 'Batelada acima da capacidade'
        : isComplete
            ? 'Batelada completa'
            : 'Ainda falta completar';
    final detail = isOver
        ? 'Excedente de ${_formatMixerNumber(-difference, decimals: 1)} kg'
        : isComplete
            ? 'Capacidade preenchida corretamente'
            : '${_formatMixerNumber(difference, decimals: 1)} kg restantes';
    return Align(
      alignment: Alignment.center,
      child: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withValues(alpha: 0.28)),
          ),
          child: Row(
            children: [
              Icon(
                isOver
                    ? Icons.warning_amber_rounded
                    : isComplete
                        ? Icons.check_circle_outline
                        : Icons.hourglass_bottom_rounded,
                color: color,
                size: 24,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      headline,
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      detail,
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 7),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 7,
                        backgroundColor: color.withValues(alpha: 0.14),
                        valueColor: AlwaysStoppedAnimation<Color>(color),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PreviousMixerData {
  const _PreviousMixerData({required this.label, required this.dailyKg});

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

class _MixerInputField extends StatelessWidget {
  const _MixerInputField({required this.controller, this.readOnly = false});

  final TextEditingController controller;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      readOnly: readOnly,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 12, color: AppTheme.foreground),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: readOnly ? AppTheme.cardAlt : Colors.white,
        border: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(4)),
          borderSide: BorderSide(color: AppTheme.line),
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(4)),
          borderSide: BorderSide(color: AppTheme.line),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(4)),
          borderSide: BorderSide(color: AppTheme.accentStrong, width: 1.2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 2, vertical: 7),
      ),
    );
  }
}

class _MixerBatchField extends StatefulWidget {
  const _MixerBatchField({
    required this.value,
    required this.onChanged,
    this.readOnly = false,
  });

  final double? value;
  final ValueChanged<double> onChanged;
  final bool readOnly;

  @override
  State<_MixerBatchField> createState() => _MixerBatchFieldState();
}

class _MixerBatchFieldState extends State<_MixerBatchField> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: _formatMixerNumber(widget.value, decimals: 1),
    );
    _focusNode = FocusNode();
  }

  @override
  void didUpdateWidget(covariant _MixerBatchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && !_focusNode.hasFocus) {
      _controller.text = _formatMixerNumber(widget.value, decimals: 1);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _commit() {
    final value = _parseMixerNumber(_controller.text);
    if (value >= 0) {
      widget.onChanged(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      focusNode: _focusNode,
      readOnly: widget.readOnly,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 12, color: AppTheme.foreground),
      onChanged: (text) {
        if (text.trim().isNotEmpty) {
          _commit();
        }
      },
      onSubmitted: (_) => _commit(),
      onEditingComplete: _commit,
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
  static const group = Color(0xFF263B28);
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
