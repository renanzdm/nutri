part of '../nutrition_page.dart';

extension _FoodsTabBuilder on _NutritionPageState {
  Widget _buildFoodsTab() => _foodsTabWidget ?? const SizedBox.shrink();
}

class _FoodsTab extends StatefulWidget {
  const _FoodsTab({
    required this.foods,
    required this.controllerFor,
  });

  final List<EditableFood> foods;
  final TextEditingController Function(String key) controllerFor;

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
