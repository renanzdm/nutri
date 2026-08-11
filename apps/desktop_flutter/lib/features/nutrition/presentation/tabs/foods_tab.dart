part of '../nutrition_page.dart';

extension _FoodsTabBuilder on _NutritionPageState {
  Widget _buildFoodsTab() => _foodsTabWidget ?? const SizedBox.shrink();
}

class _FoodsTab extends StatefulWidget {
  const _FoodsTab({
    required this.foods,
    required this.controllerFor,
    required this.onAddFood,
  });

  final List<EditableFood> foods;
  final TextEditingController Function(String key) controllerFor;
  final Future<void> Function() onAddFood;

  @override
  State<_FoodsTab> createState() => _FoodsTabState();
}

class _FoodsTabState extends State<_FoodsTab> {
  static const _pageSize = 8;

  final _searchController = TextEditingController();
  String _query = '';
  String? _category;
  int _page = 0;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
          'Consulte e edite a composicao nutricional por grupos de alimentos.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
              columns: const [
                'Alimento',
                'NDT %',
                'PB %',
                'PDR % PB',
                'FDN %',
                'FDNfe % FDN',
                'EE %',
                'Amido %',
                'Ca g/kg',
                'P g/kg',
                'K g/kg',
                'S g/kg',
                'Na g/kg',
                'Mg g/kg',
                'Co mg/kg',
                'Cu mg/kg',
                'I mg/kg',
                'Mn mg/kg',
                'Se mg/kg',
                'Zn mg/kg',
                'Cr mg/kg',
                'Monensina',
                'Virginiamicina',
                'Salinomicina',
                'Vit A',
              ],
              rows: visibleFoods.map(_buildFoodRow).toList(growable: false),
            ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text(
                'Pagina ${_page + 1} de $pageCount',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const Spacer(),
              IconButton.outlined(
                onPressed: _page == 0 ? null : () => setState(() => _page -= 1),
                tooltip: 'Pagina anterior',
                icon: const Icon(Icons.chevron_left),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _page >= pageCount - 1
                    ? null
                    : () => setState(() => _page += 1),
                tooltip: 'Proxima pagina',
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _buildFoodRow(EditableFood food) => [
        Text(food.name),
        _field(food, 'Tdn'),
        _field(food, 'Protein'),
        _field(food, 'RumenProtein'),
        _field(food, 'Fiber'),
        _field(food, 'EffectiveFiber'),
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
      ];

  Widget _field(EditableFood food, String suffix) => _CompactNumberField(
        controller: widget.controllerFor('${food.key}$suffix'),
      );
}

class _NewFoodDialog extends StatefulWidget {
  const _NewFoodDialog();

  @override
  State<_NewFoodDialog> createState() => _NewFoodDialogState();
}

class _NewFoodDialogState extends State<_NewFoodDialog> {
  static const _fields = <(String, String)>[
    ('price', 'Custo por kg de matéria original (R\$)'),
    ('dryMatterPct', 'Matéria seca (%)'),
    ('tdnPct', 'NDT (%)'),
    ('proteinPct', 'Proteína bruta (%)'),
    ('rumenProteinPct', 'PDR (% da PB)'),
    ('fiberPct', 'FDN (%)'),
    ('effectiveFiberPct', 'FDN efetiva (% da FDN)'),
    ('etherExtractPct', 'Extrato etéreo (%)'),
    ('starchPct', 'Amido (%)'),
    ('calciumGKg', 'Cálcio (g/kg)'),
    ('phosphorusGKg', 'Fósforo (g/kg)'),
    ('potassiumGKg', 'Potássio (g/kg)'),
    ('sulfurGKg', 'Enxofre (g/kg)'),
    ('sodiumGKg', 'Sódio (g/kg)'),
    ('magnesiumGKg', 'Magnésio (g/kg)'),
    ('cobaltMgKg', 'Cobalto (mg/kg)'),
    ('copperMgKg', 'Cobre (mg/kg)'),
    ('iodineMgKg', 'Iodo (mg/kg)'),
    ('manganeseMgKg', 'Manganês (mg/kg)'),
    ('seleniumMgKg', 'Selênio (mg/kg)'),
    ('zincMgKg', 'Zinco (mg/kg)'),
    ('chromiumMgKg', 'Cromo (mg/kg)'),
    ('monensinMgKg', 'Monensina (mg/kg)'),
    ('virginiamycinMgKg', 'Virginiamicina (mg/kg)'),
    ('salinomycinMgKg', 'Salinomicina (mg/kg)'),
    ('vitaminAUiKg', 'Vitamina A (UI/kg)'),
  ];

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _categoryController = TextEditingController();
  late final Map<String, TextEditingController> _controllers = {
    for (final field in _fields) field.$1: TextEditingController(),
  };

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    for (final controller in _controllers.values) {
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
                      child: _requiredField(
                        controller: _categoryController,
                        label: 'Grupo',
                        hint: 'Ex.: Volumoso, Concentrado ou Mineral',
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
      'category': _categoryController.text.trim(),
      'dietPct': '',
      'mixer1DailyKg': '',
      'mixer2DailyKg': '',
      'mixer3DailyKg': '',
      for (final entry in _controllers.entries)
        entry.key:
            entry.value.text.trim().isEmpty ? '0' : entry.value.text.trim(),
    };
    Navigator.of(context).pop(EditableFood.fromJson(values));
  }
}
