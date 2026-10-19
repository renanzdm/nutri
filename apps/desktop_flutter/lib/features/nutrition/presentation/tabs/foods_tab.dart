part of '../nutrition_page.dart';

extension _FoodsTabBuilder on _NutritionPageState {
  Widget _buildFoodsTab() => _foodsTabWidget ?? const SizedBox.shrink();
}

class _FoodsTab extends StatefulWidget {
  const _FoodsTab({
    required this.foods,
    required this.customColumns,
    required this.controllerFor,
    required this.onAddFood,
    required this.onAddColumn,
    required this.onRemoveColumn,
  });

  final List<EditableFood> foods;
  final List<FoodCustomColumn> customColumns;
  final TextEditingController Function(String key) controllerFor;
  final Future<void> Function() onAddFood;
  final Future<void> Function() onAddColumn;
  final Future<void> Function(FoodCustomColumn column) onRemoveColumn;

  @override
  State<_FoodsTab> createState() => _FoodsTabState();
}

class _FoodsTabState extends State<_FoodsTab>
    with AutomaticKeepAliveClientMixin<_FoodsTab> {
  static const _pageSize = 8;

  final _searchController = TextEditingController();
  String _query = '';
  String? _category;
  int _page = 0;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final categories = widget.foods
        .map((food) => food.category)
        .toSet()
        .toList(growable: false)
      ..sort();
    final normalizedQuery = _query.trim().toLowerCase();
    final filteredFoods = widget.foods.where((food) {
      final matchesCategory = _category == null || food.category == _category;
      final matchesQuery = normalizedQuery.isEmpty ||
          food.name.toLowerCase().contains(normalizedQuery) ||
          food.category.toLowerCase().contains(normalizedQuery);
      return matchesCategory && matchesQuery;
    }).toList(growable: false);
    final pageCount = filteredFoods.isEmpty
        ? 1
        : ((filteredFoods.length + _pageSize - 1) ~/ _pageSize);
    final start = _page * _pageSize;
    final proposedEnd = start + _pageSize;
    final end =
        proposedEnd > filteredFoods.length ? filteredFoods.length : proposedEnd;
    final visibleFoods = filteredFoods.sublist(start, end);

    return _SectionCard(
      title: 'Alimentos',
      subtitle:
          'Consulte e edite a composição nutricional por grupos de alimentos.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Página ${_page + 1} de $pageCount',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const Spacer(),
              IconButton.outlined(
                onPressed: _page == 0 ? null : () => setState(() => _page -= 1),
                tooltip: 'Página anterior',
                icon: const Icon(Icons.chevron_left),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _page >= pageCount - 1
                    ? null
                    : () => setState(() => _page += 1),
                tooltip: 'Próxima página',
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton.icon(
                onPressed: widget.onAddFood,
                icon: const Icon(Icons.add),
                label: const Text('Adicionar alimento'),
              ),
              OutlinedButton.icon(
                onPressed: widget.onAddColumn,
                icon: const Icon(Icons.view_column_outlined),
                label: const Text('Adicionar coluna'),
              ),
              SizedBox(
                width: 340,
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) {
                    setState(() {
                      _query = value;
                      _page = 0;
                    });
                  },
                  decoration: InputDecoration(
                    labelText: 'Buscar alimento',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _query = '';
                                _page = 0;
                              });
                            },
                            tooltip: 'Limpar busca',
                            icon: const Icon(Icons.close),
                          ),
                  ),
                ),
              ),
              SizedBox(
                width: 250,
                child: DropdownButtonFormField<String?>(
                  isExpanded: true,
                  value: _category,
                  decoration: const InputDecoration(
                    labelText: 'Grupo de alimentos',
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Todos os grupos'),
                    ),
                    ...categories.map(
                      (category) => DropdownMenuItem<String?>(
                        value: category,
                        child: Text(category),
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _category = value;
                      _page = 0;
                    });
                  },
                ),
              ),
              Text(
                '${filteredFoods.length} alimento${filteredFoods.length == 1 ? '' : 's'} encontrado${filteredFoods.length == 1 ? '' : 's'}',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.muted,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (visibleFoods.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 36),
              child: Center(
                child: Text('Nenhum alimento encontrado.'),
              ),
            )
          else
            _FoodTable(
              dataColumns: [
                ...[
                  'Alimento',
                  'Grupo',
                  'Preço kg MO',
                  'MS %',
                  'NDT %',
                  'PB %',
                  'NPP',
                  'PDR % PB',
                  'PDR % MS',
                  'FDN %',
                  'Fator de efetividade % (Penn state)',
                  'FDNfe % MS',
                  'EE %',
                  'Amido %',
                  'Cálcio (Ca) g/kg',
                  'Fósforo (P) g/kg',
                  'Potássio (K) g/kg',
                  'Enxofre (S) g/kg',
                  'Sódio (Na) g/kg',
                  'Magnésio (Mg) g/kg',
                  'Cobalto (Co) mg/kg',
                  'Cobre (Cu) mg/kg',
                  'Iodo (I) mg/kg',
                  'Manganês (Mn) mg/kg',
                  'Selênio (Se) mg/kg',
                  'Zinco (Zn) mg/kg',
                  'Cromo (Cr) mg/kg',
                  'Monensina (mg/kg)',
                  'Virginiamicina (mg/kg)',
                  'Salinomicina (mg/kg)',
                  'Vitamina A (UI/kg)',
                ].map((column) => DataColumn(label: Text(column))),
                ...widget.customColumns.map(
                  (column) => DataColumn(
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(column.header),
                        IconButton(
                          onPressed: () => widget.onRemoveColumn(column),
                          icon: const Icon(
                            Icons.delete_outline,
                            size: 20,
                            color: Colors.red,
                          ),
                          tooltip: 'Remover coluna',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 35,
                            minHeight: 35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              rows: visibleFoods.map(_buildFoodRow).toList(growable: false),
            ),
        ],
      ),
    );
  }

  List<Widget> _buildFoodRow(EditableFood food) => [
        Text(food.name),
        Text(food.category),
        _field(food, 'Price'),
        _field(food, 'DryMatter'),
        _field(food, 'Tdn'),
        _field(food, 'Protein'),
        _field(food, 'NnpEquivalentProtein'),
        _field(food, 'RumenProtein'),
        _derivedPercentageCell(food, 'Protein', 'RumenProtein'),
        _field(food, 'Fiber'),
        _field(food, 'EffectiveFiber'),
        _derivedPercentageCell(food, 'Fiber', 'EffectiveFiber'),
        _field(food, 'EtherExtract'),
        _field(food, 'Starch'),
        _field(food, 'Calcium'),
        _field(food, 'Phosphorus'),
        _field(food, 'Potassium'),
        _field(food, 'Sulfur'),
        _field(food, 'Sodium'),
        _field(food, 'Magnesium'),
        _field(food, 'Cobalt'),
        _field(food, 'Copper'),
        _field(food, 'Iodine'),
        _field(food, 'Manganese'),
        _field(food, 'Selenium'),
        _field(food, 'Zinc'),
        _field(food, 'Chromium'),
        _field(food, 'Monensin'),
        _field(food, 'Virginiamycin'),
        _field(food, 'Salinomycin'),
        _field(food, 'VitaminA'),
        ...widget.customColumns.map(
          (column) => _CompactTextField(
            controller: widget.controllerFor(
              _customFoodControllerKey(food.key, column.key),
            ),
          ),
        ),
      ];

  String _customFoodControllerKey(String foodKey, String columnKey) {
    return 'customFood.$foodKey.$columnKey';
  }

  Widget _field(EditableFood food, String suffix) => _CompactNumberField(
        controller: widget.controllerFor('${food.key}$suffix'),
      );

  Widget _derivedPercentageCell(
    EditableFood food,
    String valueSuffix,
    String factorSuffix,
  ) {
    return _DerivedPercentageCell(
      valueController: widget.controllerFor('${food.key}$valueSuffix'),
      factorController: widget.controllerFor('${food.key}$factorSuffix'),
    );
  }
}

class _DerivedPercentageCell extends StatelessWidget {
  const _DerivedPercentageCell({
    required this.valueController,
    required this.factorController,
  });

  final TextEditingController valueController;
  final TextEditingController factorController;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: valueController,
      builder: (context, _, __) => ValueListenableBuilder<TextEditingValue>(
        valueListenable: factorController,
        builder: (context, _, __) {
          final value = _parsePercent(valueController.text);
          final factor = _parsePercent(factorController.text);
          final derived =
              value == null || factor == null ? null : value * factor / 100;
          final text = derived == null
              ? '--'
              : '${derived.toStringAsFixed(2).replaceAll('.', ',')} %';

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
        },
      ),
    );
  }

  double? _parsePercent(String value) {
    final normalized = value.trim().replaceAll(',', '.');
    final parsed = double.tryParse(normalized);
    return parsed != null && parsed.isFinite ? parsed : null;
  }
}

class _NewFoodDialog extends StatefulWidget {
  const _NewFoodDialog({
    required this.categories,
    required this.customColumns,
  });

  final List<String> categories;
  final List<FoodCustomColumn> customColumns;

  @override
  State<_NewFoodDialog> createState() => _NewFoodDialogState();
}

class _NewFoodDialogState extends State<_NewFoodDialog> {
  static const _fields = <(String, String)>[
    ('price', 'Custo por kg de matéria original (R\$)'),
    ('dryMatterPct', 'Matéria seca (%)'),
    ('tdnPct', 'NDT (%)'),
    ('proteinPct', 'Proteína bruta (%)'),
    ('nnpEquivalentProteinGKg', 'NPP'),
    ('rumenProteinPct', 'PDR (% da PB)'),
    ('fiberPct', 'FDN (%)'),
    ('effectiveFiberPct', 'FDN efetiva (% da FDN)'),
    ('etherExtractPct', 'Extrato etéreo (%)'),
    ('starchPct', 'Amido (%)'),
    ('calciumGKg', 'Cálcio (Ca) g/kg'),
    ('phosphorusGKg', 'Fósforo (P) g/kg'),
    ('potassiumGKg', 'Potássio (K) g/kg'),
    ('sulfurGKg', 'Enxofre (S) g/kg'),
    ('sodiumGKg', 'Sódio (Na) g/kg'),
    ('magnesiumGKg', 'Magnésio (Mg) g/kg'),
    ('cobaltMgKg', 'Cobalto (Co) mg/kg'),
    ('copperMgKg', 'Cobre (Cu) mg/kg'),
    ('iodineMgKg', 'Iodo (I) mg/kg'),
    ('manganeseMgKg', 'Manganês (Mn) mg/kg'),
    ('seleniumMgKg', 'Selênio (Se) mg/kg'),
    ('zincMgKg', 'Zinco (Zn) mg/kg'),
    ('chromiumMgKg', 'Cromo (Cr) mg/kg'),
    ('monensinMgKg', 'Monensina (mg/kg)'),
    ('virginiamycinMgKg', 'Virginiamicina (mg/kg)'),
    ('salinomycinMgKg', 'Salinomicina (mg/kg)'),
    ('vitaminAUiKg', 'Vitamina A (UI/kg)'),
  ];

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  String? _selectedCategory;
  late final Map<String, TextEditingController> _controllers = {
    for (final field in _fields) field.$1: TextEditingController(),
  };
  late final Map<String, TextEditingController> _customControllers = {
    for (final column in widget.customColumns)
      column.key: TextEditingController(),
  };

  @override
  void dispose() {
    _nameController.dispose();
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    for (final controller in _customControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Adicionar alimento'),
      content: SizedBox(
        width: 900,
        height: MediaQuery.sizeOf(context).height * .72,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Identificação',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _requiredField(
                        controller: _nameController,
                        label: 'Nome do alimento',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedCategory,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Grupo'),
                        items: widget.categories
                            .map(
                              (category) => DropdownMenuItem<String>(
                                value: category,
                                child: Text(category),
                              ),
                            )
                            .toList(growable: false),
                        onChanged: (value) =>
                            setState(() => _selectedCategory = value),
                        validator: (value) =>
                            value == null ? 'Selecione um grupo' : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Text(
                  'Composição e preço',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 760 ? 3 : 2;
                    final width =
                        (constraints.maxWidth - (columns - 1) * 12) / columns;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (final field in _fields)
                          SizedBox(
                            width: width,
                            child: TextFormField(
                              controller: _controllers[field.$1],
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'[-0-9,.]'),
                                ),
                              ],
                              decoration: InputDecoration(
                                labelText: field.$2,
                                hintText: '0',
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
                if (widget.customColumns.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  Text(
                    'Informações personalizadas',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = constraints.maxWidth >= 760 ? 3 : 2;
                      final width =
                          (constraints.maxWidth - (columns - 1) * 12) / columns;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          for (final column in widget.customColumns)
                            SizedBox(
                              width: width,
                              child: TextFormField(
                                controller: _customControllers[column.key],
                                decoration: InputDecoration(
                                  labelText: column.header,
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton.icon(
          onPressed: _submit,
          icon: const Icon(Icons.save_outlined),
          label: const Text('Adicionar'),
        ),
      ],
    );
  }

  Widget _requiredField({
    required TextEditingController controller,
    required String label,
    String? hint,
  }) {
    return TextFormField(
      controller: controller,
      maxLength: 80,
      decoration: InputDecoration(labelText: label, hintText: hint),
      validator: (value) =>
          value == null || value.trim().isEmpty ? 'Campo obrigatório' : null,
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final values = <String, Object?>{
      'key': 'custom_${DateTime.now().microsecondsSinceEpoch}',
      'name': _nameController.text.trim(),
      'category': _selectedCategory!,
      'dietPct': '',
      'mixer1DailyKg': '',
      'mixer2DailyKg': '',
      'mixer3DailyKg': '',
      'customValues': {
        for (final column in widget.customColumns)
          column.key: _customControllers[column.key]!.text.trim(),
      },
      for (final entry in _controllers.entries)
        entry.key:
            entry.value.text.trim().isEmpty ? '0' : entry.value.text.trim(),
    };
    Navigator.of(context).pop(EditableFood.fromJson(values));
  }
}

class _NewFoodColumnDialog extends StatefulWidget {
  const _NewFoodColumnDialog();

  @override
  State<_NewFoodColumnDialog> createState() => _NewFoodColumnDialogState();
}

class _NewFoodColumnDialogState extends State<_NewFoodColumnDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _unitController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _unitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Adicionar coluna'),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                autofocus: true,
                maxLength: 60,
                decoration: const InputDecoration(
                  labelText: 'Nome da coluna',
                  hintText: 'Ex.: Fonte, lote ou observação',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Campo obrigatório'
                    : null,
              ),
              TextFormField(
                controller: _unitController,
                maxLength: 20,
                decoration: const InputDecoration(
                  labelText: 'Unidade (opcional)',
                  hintText: 'Ex.: R\$/kg ou %',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton.icon(
          onPressed: _submit,
          icon: const Icon(Icons.add),
          label: const Text('Adicionar'),
        ),
      ],
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    Navigator.of(context).pop(
      FoodCustomColumn(
        key: 'custom_${DateTime.now().microsecondsSinceEpoch}',
        name: _nameController.text.trim(),
        unit: _unitController.text.trim(),
      ),
    );
  }
}
