part of '../nutrition_page.dart';

class _TabBody extends StatelessWidget {
  const _TabBody({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
      children: [child],
    );
  }
}

class _NutritionHeader extends StatelessWidget {
  const _NutritionHeader({
    required this.breedLabel,
    required this.categoryLabel,
    required this.systemLabel,
    required this.result,
    required this.feedbackMessage,
    required this.feedbackIsError,
    required this.collapsed,
    required this.onLoad,
    required this.onSave,
    required this.onToggleCollapsed,
  });

  final String breedLabel;
  final String categoryLabel;
  final String systemLabel;
  final NutritionCalculationResult? result;
  final String? feedbackMessage;
  final bool feedbackIsError;
  final bool collapsed;
  final VoidCallback onLoad;
  final VoidCallback onSave;
  final VoidCallback onToggleCollapsed;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportHeight = MediaQuery.sizeOf(context).height;
        final compact = constraints.maxWidth < 1100 || viewportHeight < 760;
        final title = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Nutrição de precisão',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontSize: compact ? 30 : 38,
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Formulação para bovinos de corte.',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppTheme.foreground.withOpacity(0.72),
                  ),
            ),
            const SizedBox(height: 18),
          ],
        );

        return Padding(
          padding: EdgeInsets.all(compact ? 20 : 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ...[title],
              if (result != null) ...[
                const SizedBox(height: 22),
                _SummaryStrip(result: result!),
              ],
              if (feedbackMessage != null) ...[
                const SizedBox(height: 14),
                _FeedbackBanner(
                  message: feedbackMessage!,
                  isError: feedbackIsError,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    this.subtitle,
    required this.child,
  });

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: AppTheme.foreground,
                    fontWeight: FontWeight.w800,
                  ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                subtitle!,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
            const SizedBox(height: 18),
            child,
          ],
        ),
      ),
    );
  }
}

class _SummaryStrip extends StatelessWidget {
  const _SummaryStrip({required this.result});

  final NutritionCalculationResult result;

  @override
  Widget build(BuildContext context) {
    final entrada = result.snapshot.entrada;
    final formulation = result.snapshot.formulation;
    final rentability = result.snapshot.rentability;

    final items = [
      _SummaryItem(
        icon: Icons.grass_outlined,
        label: 'Consumo MS',
        value: _number(entrada['cmsKg']),
        suffix: 'kg/dia',
      ),
      _SummaryItem(
        icon: Icons.pie_chart_outline,
        label: 'Dieta fechada',
        value: formulation.totalDietDryMatterPct,
        multiplier: 100,
        suffix: '%',
      ),
      _SummaryItem(
        icon: Icons.sell_outlined,
        label: 'Custo por cabeça',
        value: formulation.costPerDay,
        suffix: 'R\$/dia',
      ),
      _SummaryItem(
        icon: Icons.trending_up_outlined,
        label: 'Resultado estimado',
        value: _number(rentability['receitaLiquida']),
        suffix: 'R\$',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 960) {
          return SizedBox(
            height: 126,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              separatorBuilder: (context, index) => const SizedBox(width: 12),
              itemBuilder: (context, index) => items[index],
            ),
          );
        }

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: items,
        );
      },
    );
  }

  static double? _number(Object? value) {
    return value is num ? value.toDouble() : null;
  }
}

class _SummaryItem extends StatelessWidget {
  const _SummaryItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.suffix,
    this.multiplier = 1,
  });

  final IconData icon;
  final String label;
  final double? value;
  final String suffix;
  final double multiplier;

  @override
  Widget build(BuildContext context) {
    final displayValue = value == null
        ? '--'
        : (value! * multiplier).toStringAsFixed(2).replaceAll('.', ',');

    return SizedBox(
      width: 250,
      height: 94,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppTheme.background,
          border: Border.all(color: AppTheme.line),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                height: 34,
                width: 34,
                decoration: BoxDecoration(
                  color: AppTheme.foreground,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: AppTheme.background),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _formatValueWithSuffix(displayValue, suffix),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800, fontSize: 28.0),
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

class _FeedbackBanner extends StatelessWidget {
  const _FeedbackBanner({
    required this.message,
    required this.isError,
  });

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final foreground = isError ? colorScheme.error : colorScheme.primary;
    final background =
        isError ? colorScheme.errorContainer : colorScheme.primaryContainer;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.check_circle_outline,
            color: foreground,
            size: 18,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              message,
              style: TextStyle(color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}

class _FoodTable extends StatefulWidget {
  const _FoodTable({
    this.columns = const [],
    this.dataColumns,
    this.hiddenColumnIndices = const {},
    required this.rows,
  });

  final List<String> columns;
  final List<DataColumn>? dataColumns;
  final Set<int> hiddenColumnIndices;
  final List<List<Widget>> rows;

  @override
  State<_FoodTable> createState() => _FoodTableState();
}

class _FoodTableState extends State<_FoodTable> {
  late final ScrollController _horizontalController;
  late final ScrollController _verticalController;

  @override
  void initState() {
    super.initState();
    _horizontalController = ScrollController();
    _verticalController = ScrollController();
  }

  @override
  void dispose() {
    _horizontalController.dispose();
    _verticalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final columns = widget.dataColumns ??
        widget.columns
            .map((column) => DataColumn(label: Text(column)))
            .toList(growable: false);
    final visibleColumnIndices = List<int>.generate(
      columns.length,
      (index) => index,
      growable: false,
    ).where((index) => !widget.hiddenColumnIndices.contains(index)).toList();
    final fixedColumns = visibleColumnIndices
        .map(
          (index) => DataColumn(
            numeric: columns[index].numeric,
            label: SizedBox(
              width: _columnWidth(context, columns[index], index),
              child: _headerLabel(columns[index].label),
            ),
          ),
        )
        .toList(growable: false);
    final bodyColumns = fixedColumns
        .map(
          (column) => DataColumn(
            numeric: column.numeric,
            label: const SizedBox.shrink(),
          ),
        )
        .toList(growable: false);
    final rows = widget.rows
        .asMap()
        .entries
        .map(
          (entry) => DataRow(
            color: WidgetStatePropertyAll(
              entry.key.isEven ? AppTheme.card : AppTheme.cardAlt,
            ),
            cells: visibleColumnIndices.map(
              (index) {
                final cell = entry.value[index];
                final editable = cell is _CompactNumberField;
                return DataCell(
                  SizedBox(
                    width: _columnWidth(context, columns[index], index),
                    child: cell,
                  ),
                  onTap: editable
                      ? () => _editNumberCell(
                            context,
                            cell.controller,
                          )
                      : null,
                );
              },
            ).toList(growable: false),
          ),
        )
        .toList(growable: false);
    final bodyHeight = (rows.length * 64.0).clamp(64.0, 420.0);

    return Scrollbar(
      controller: _horizontalController,
      thumbVisibility: true,
      child: SingleChildScrollView(
        controller: _horizontalController,
        scrollDirection: Axis.horizontal,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppTheme.card,
            border: Border.all(color: AppTheme.line),
            borderRadius: BorderRadius.circular(10),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DecoratedBox(
                  decoration: const BoxDecoration(color: AppTheme.cardAlt),
                  child: DataTable(
                    headingRowHeight: 64,
                    dataRowMinHeight: 0,
                    dataRowMaxHeight: 0,
                    horizontalMargin: 14,
                    columnSpacing: 18,
                    columns: fixedColumns,
                    rows: const [],
                  ),
                ),
                SizedBox(
                  height: bodyHeight,
                  child: Scrollbar(
                    controller: _verticalController,
                    thumbVisibility: true,
                    child: SingleChildScrollView(
                      controller: _verticalController,
                      child: DataTable(
                        headingRowHeight: 0,
                        dataRowMinHeight: 52,
                        dataRowMaxHeight: 64,
                        horizontalMargin: 14,
                        columnSpacing: 18,
                        columns: bodyColumns,
                        rows: rows,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  double _columnWidth(BuildContext context, DataColumn column, int index) {
    final baseWidth = index == 0 ? 220.0 : (index == 1 ? 150.0 : 112.0);
    final headerWidth = _measureHeader(context, column.label);
    return (baseWidth < headerWidth + 28 ? headerWidth + 28 : baseWidth)
        .clamp(100.0, index == 0 ? 260.0 : 220.0);
  }

  Widget _headerLabel(Widget label) {
    if (label is Text && label.data != null) {
      return Text(
        label.data!,
        style: label.style,
        textAlign: label.textAlign,
        maxLines: 2,
        softWrap: true,
        overflow: TextOverflow.visible,
      );
    }
    if (label is Row) {
      return Row(
        mainAxisSize: label.mainAxisSize,
        mainAxisAlignment: label.mainAxisAlignment,
        crossAxisAlignment: label.crossAxisAlignment,
        children: label.children.map(_headerLabel).toList(growable: false),
      );
    }
    return label;
  }

  double _measureHeader(BuildContext context, Widget widget) {
    final textStyle = DefaultTextStyle.of(context).style;
    if (widget is Text && widget.data != null) {
      final painter = TextPainter(
        text: TextSpan(text: widget.data, style: textStyle),
        textDirection: Directionality.of(context),
      )..layout();
      return painter.width;
    }
    if (widget is Row) {
      return widget.children.fold<double>(0, (total, child) {
        return total + _measureHeader(context, child);
      });
    }
    if (widget is IconButton) {
      return widget.constraints?.minWidth ?? 35;
    }
    return 0;
  }

  Future<void> _editNumberCell(
    BuildContext context,
    TextEditingController controller,
  ) async {
    final draftController = TextEditingController(text: controller.text);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Editar participação'),
        content: TextField(
          controller: draftController,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Participação MS (%)',
          ),
          onSubmitted: (value) => Navigator.of(context).pop(value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(draftController.text),
            child: const Text('Aplicar'),
          ),
        ],
      ),
    );
    draftController.dispose();
    if (result != null) {
      controller.text = result;
    }
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.suffix,
    this.multiplier = 1,
  });

  final String label;
  final double? value;
  final String suffix;
  final double multiplier;

  @override
  Widget build(BuildContext context) {
    final displayValue = value == null
        ? '--'
        : (value! * multiplier).toStringAsFixed(2).replaceAll('.', ',');

    return SizedBox(
      width: 220,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppTheme.background,
          border: Border.all(color: AppTheme.line),
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14483A1F),
              blurRadius: 16,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label.toUpperCase(),
                style: Theme.of(context).textTheme.labelSmall,
              ),
              const SizedBox(height: 10),
              Text(
                _formatValueWithSuffix(displayValue, suffix),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.label,
    required this.controller,
  });

  final String label;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 190,
      child: TextField(
        controller: controller,
        decoration: InputDecoration(labelText: label),
        keyboardType: TextInputType.number,
        style: const TextStyle(color: AppTheme.foreground),
      ),
    );
  }
}

class _CompactNumberField extends StatelessWidget {
  const _CompactNumberField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 112,
      child: TextField(
        controller: controller,
        readOnly: false,
        showCursor: true,
        enableInteractiveSelection: true,
        onTap: () {
          controller.selection = TextSelection(
            baseOffset: 0,
            extentOffset: controller.text.length,
          );
        },
        keyboardType: TextInputType.number,
        style: const TextStyle(fontSize: 15, color: AppTheme.foreground),
        decoration: const InputDecoration(
          isDense: true,
          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        ),
      ),
    );
  }
}

class _CompactTextField extends StatelessWidget {
  const _CompactTextField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      child: TextField(
        controller: controller,
        style: const TextStyle(fontSize: 13, color: AppTheme.foreground),
        decoration: const InputDecoration(
          isDense: true,
          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        ),
      ),
    );
  }
}

class _ReadOnlyControllerCell extends StatelessWidget {
  const _ReadOnlyControllerCell({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) => SizedBox(
        width: 112,
        child: Text(
          value.text.trim().isEmpty ? '--' : value.text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 15,
            color: AppTheme.foreground,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _ReadOnlyValueCell extends StatelessWidget {
  const _ReadOnlyValueCell({
    required this.value,
    required this.suffix,
    this.multiplier = 1,
  });

  final double? value;
  final String suffix;
  final double multiplier;

  @override
  Widget build(BuildContext context) {
    final displayValue = value == null
        ? '--'
        : (value! * multiplier).toStringAsFixed(3).replaceAll('.', ',');
    final text = _formatValueWithSuffix(displayValue, suffix);

    return SizedBox(
      width: 120,
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 15,
          color: AppTheme.foreground,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

String _formatValueWithSuffix(String displayValue, String suffix) {
  if (displayValue == '--') {
    return displayValue;
  }
  if (suffix == 'R\$') {
    return 'R\$ $displayValue';
  }
  if (suffix.startsWith('R\$/')) {
    return 'R\$ $displayValue/${suffix.substring(3)}';
  }
  return '$displayValue $suffix';
}

String _breedLabel(NutritionBreed value) {
  return switch (value) {
    NutritionBreed.zebuino => 'Zebuíno',
    NutritionBreed.cruzado => 'Cruzado',
  };
}

String _purposeLabel(NutritionPurpose value) {
  return switch (value) {
    NutritionPurpose.corte => 'Corte',
    NutritionPurpose.leite => 'Leite',
  };
}

String _categoryLabel(NutritionCategory value) {
  return switch (value) {
    NutritionCategory.maleNotCastrated => 'Macho não castrado',
    NutritionCategory.castratedMale => 'Macho castrado',
    NutritionCategory.female => 'Fêmea',
  };
}

String _systemLabel(NutritionProductionSystem value) {
  return switch (value) {
    NutritionProductionSystem.pasture => 'Pasto',
    NutritionProductionSystem.confinement => 'Confinamento',
  };
}
