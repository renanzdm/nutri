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
              const Icon(
                Icons.agriculture_outlined,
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
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.66),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppTheme.line),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.agriculture_outlined,
                    color: AppTheme.soil,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'NUTRIÇÃO BOVINA',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: AppTheme.accent,
                          letterSpacing: 2.4,
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Nutrição de vacas e bois',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontSize: compact ? 30 : 36,
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Formule a dieta, projete o custo por cabeça e acompanhe o desempenho do lote em ambiente off-line.',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppTheme.foreground.withOpacity(0.72),
                  ),
            ),
            const SizedBox(height: 18),
            if (compact)
              _HeaderChip(
                icon: Icons.fence_outlined,
                label: '$breedLabel  •  $categoryLabel  •  $systemLabel',
              )
            else
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _HeaderChip(
                    icon: Icons.pets_outlined,
                    label: breedLabel,
                  ),
                  _HeaderChip(
                    icon: Icons.badge_outlined,
                    label: categoryLabel,
                  ),
                  _HeaderChip(
                    icon: Icons.park_outlined,
                    label: systemLabel,
                  ),
                ],
              ),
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
        color: Colors.white.withOpacity(0.7),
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
            colors: [Colors.white, AppTheme.cardAlt],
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
    final style = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.72),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              index,
              style: style.labelSmall?.copyWith(
                color: AppTheme.soil,
                letterSpacing: 1.4,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Icon(icon, size: 18),
          const SizedBox(width: 8),
          Text(
            label,
            style: style.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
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
    required this.columns,
    required this.rows,
  });

  final List<String> columns;
  final List<List<Widget>> rows;

  @override
  State<_FoodTable> createState() => _FoodTableState();
}

class _FoodTableState extends State<_FoodTable> {
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scrollbar(
      controller: _scrollController,
      child: SingleChildScrollView(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: AppTheme.line),
            borderRadius: BorderRadius.circular(10),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: DataTable(
              headingRowHeight: 46,
              dataRowMinHeight: 52,
              dataRowMaxHeight: 64,
              horizontalMargin: 14,
              columnSpacing: 18,
              columns: widget.columns
                  .map((column) => DataColumn(label: Text(column)))
                  .toList(growable: false),
              rows: widget.rows
                  .asMap()
                  .entries
                  .map(
                    (entry) => DataRow(
                      color: WidgetStatePropertyAll(
                        entry.key.isEven ? Colors.white : AppTheme.card,
                      ),
                      cells: entry.value
                          .map((cell) => DataCell(cell))
                          .toList(growable: false),
                    ),
                  )
                  .toList(growable: false),
            ),
          ),
        ),
      ),
    );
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
