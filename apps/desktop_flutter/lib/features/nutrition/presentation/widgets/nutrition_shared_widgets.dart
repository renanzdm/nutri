part of '../nutrition_page.dart';

class BovineIcon extends StatelessWidget {
  const BovineIcon({
    this.size = 24,
    this.color = AppTheme.accentStrong,
    super.key,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _BovineIconPainter(color),
      ),
    );
  }
}

class _BovineIconPainter extends CustomPainter {
  const _BovineIconPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 24;
    canvas.scale(scale, scale);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final head = Path()
      ..moveTo(7.2, 8.3)
      ..cubicTo(6.4, 10.6, 6.6, 16.6, 9.2, 19.0)
      ..cubicTo(11.3, 21.0, 12.7, 21.0, 14.8, 19.0)
      ..cubicTo(17.4, 16.6, 17.6, 10.6, 16.8, 8.3)
      ..cubicTo(14.8, 6.3, 9.2, 6.3, 7.2, 8.3);
    canvas.drawPath(head, paint);

    final leftHorn = Path()
      ..moveTo(8.0, 8.4)
      ..cubicTo(5.3, 8.7, 3.6, 7.5, 3.1, 5.1)
      ..cubicTo(4.9, 6.2, 6.3, 6.3, 7.7, 5.8);
    final rightHorn = Path()
      ..moveTo(16.0, 8.4)
      ..cubicTo(18.7, 8.7, 20.4, 7.5, 20.9, 5.1)
      ..cubicTo(19.1, 6.2, 17.7, 6.3, 16.3, 5.8);
    canvas.drawPath(leftHorn, paint);
    canvas.drawPath(rightHorn, paint);

    final leftEar = Path()
      ..moveTo(7.4, 9.2)
      ..cubicTo(4.7, 8.2, 2.8, 9.1, 2.2, 10.8)
      ..cubicTo(4.2, 11.8, 5.9, 11.5, 7.0, 10.4);
    final rightEar = Path()
      ..moveTo(16.6, 9.2)
      ..cubicTo(19.3, 8.2, 21.2, 9.1, 21.8, 10.8)
      ..cubicTo(19.8, 11.8, 18.1, 11.5, 17.0, 10.4);
    canvas.drawPath(leftEar, paint);
    canvas.drawPath(rightEar, paint);

    canvas.drawCircle(const Offset(10, 12.2), 0.7, paint);
    canvas.drawCircle(const Offset(14, 12.2), 0.7, paint);

    final muzzle = Path()
      ..moveTo(9.0, 16.3)
      ..cubicTo(10.2, 15.3, 13.8, 15.3, 15.0, 16.3)
      ..cubicTo(15.3, 18.2, 13.7, 19.0, 12.0, 19.0)
      ..cubicTo(10.3, 19.0, 8.7, 18.2, 9.0, 16.3);
    canvas.drawPath(muzzle, paint);
    canvas.drawCircle(const Offset(10.8, 17.1), 0.45, paint);
    canvas.drawCircle(const Offset(13.2, 17.1), 0.45, paint);
  }

  @override
  bool shouldRepaint(_BovineIconPainter oldDelegate) =>
      oldDelegate.color != color;
}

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
    required this.onReset,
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
  final VoidCallback onReset;
  final VoidCallback onLoad;
  final VoidCallback onSave;
  final VoidCallback onToggleCollapsed;

  @override
  Widget build(BuildContext context) {
    if (collapsed) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              const FaIcon(
                FontAwesomeIcons.cow,
                color: AppTheme.soil,
                size: 20,
              ),
              const SizedBox(width: 10),
              Text(
                'Nutrição bovina',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Spacer(),
              IconButton(
                onPressed: onToggleCollapsed,
                tooltip: 'Expandir cabeçalho',
                icon: const Icon(Icons.expand_more),
              ),
            ],
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportHeight = MediaQuery.sizeOf(context).height;
        final compact = constraints.maxWidth < 1100 || viewportHeight < 760;
        final title = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Nutrição de precisão para bovinos de corte',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontSize: compact ? 30 : 36,
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Formule dietas, projete a rentabilidade, o desempenho e exporte relatórios.',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppTheme.foreground.withOpacity(0.72),
                  ),
            ),
            const SizedBox(height: 18),
          ],
        );
        final actions = Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.end,
          children: [
            IconButton(
              onPressed: onToggleCollapsed,
              tooltip: 'Recolher cabeçalho',
              icon: const Icon(Icons.expand_less),
            ),
            OutlinedButton.icon(
              onPressed: onReset,
              icon: const Icon(Icons.restart_alt_outlined),
              label: const Text('Restaurar padrões'),
            ),
          ],
        );

        return Card(
          child: Padding(
            padding: EdgeInsets.all(compact ? 20 : 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (compact) ...[
                  title,
                  const SizedBox(height: 14),
                  actions,
                ] else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: title),
                      const SizedBox(width: 20),
                      actions,
                    ],
                  ),
                if (result != null && !compact) ...[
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
              title.toUpperCase(),
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: AppTheme.accent,
                    letterSpacing: 2.0,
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

class _HeaderChip extends StatelessWidget {
  const _HeaderChip({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.cardAlt,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppTheme.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppTheme.soil),
          const SizedBox(width: 8),
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.foreground,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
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
      width: 220,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppTheme.cardAlt, AppTheme.card],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: AppTheme.line),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 34,
                width: 34,
                decoration: BoxDecoration(
                  color: AppTheme.accentSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: AppTheme.accentStrong),
              ),
              const SizedBox(height: 12),
              Text(
                label.toUpperCase(),
                style: Theme.of(context).textTheme.labelSmall,
              ),
              const SizedBox(height: 6),
              Text(
                '$displayValue $suffix',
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

class _TabStep extends StatelessWidget {
  const _TabStep({
    required this.index,
    required this.icon,
    required this.label,
  });

  final String index;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final tabController = DefaultTabController.of(context);
    final tabIndex = int.parse(index) - 1;

    return AnimatedBuilder(
      animation: tabController,
      builder: (context, child) {
        final selected = tabController.index == tabIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          decoration: BoxDecoration(
            color: selected ? AppTheme.accentSoft : AppTheme.cardAlt,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppTheme.gold : AppTheme.line,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? AppTheme.goldStrong : AppTheme.muted,
              fontWeight: FontWeight.w800,
            ),
          ),
        );
      },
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
    final columnWidths = List<double>.generate(
      columns.length,
      (index) => index == 0 ? 220 : (index == 1 ? 150 : 140),
      growable: false,
    );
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
              width: columnWidths[index],
              child: columns[index].label,
            ),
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
                    width: columnWidths[index],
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
                    headingRowHeight: 46,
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
                        columns: fixedColumns,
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
          gradient: const LinearGradient(
            colors: [AppTheme.card, AppTheme.cardAlt],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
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
                '$displayValue $suffix',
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
        style: const TextStyle(fontSize: 13, color: AppTheme.foreground),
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
            fontSize: 13,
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
    final text = value == null
        ? '--'
        : '${(value! * multiplier).toStringAsFixed(3).replaceAll('.', ',')} $suffix';

    return SizedBox(
      width: 120,
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 13,
          color: AppTheme.foreground,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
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
