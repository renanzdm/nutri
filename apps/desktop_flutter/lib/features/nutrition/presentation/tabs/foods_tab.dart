part of '../nutrition_page.dart';

extension _FoodsTabBuilder on _NutritionPageState {
  Widget _buildFoodsTab() {
    return _SectionCard(
      title: 'Alimentos',
      child: _FoodTable(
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
        rows: _editableFoods
            .map(
              (food) => [
                Text(food.name),
                _CompactNumberField(controller: _controller('${food.key}Tdn')),
                _CompactNumberField(
                  controller: _controller('${food.key}Protein'),
                ),
                _CompactNumberField(
                  controller: _controller('${food.key}RumenProtein'),
                ),
                _CompactNumberField(
                    controller: _controller('${food.key}Fiber')),
                _CompactNumberField(
                  controller: _controller('${food.key}EffectiveFiber'),
                ),
                _CompactNumberField(
                  controller: _controller('${food.key}EtherExtract'),
                ),
                _CompactNumberField(
                  controller: _controller('${food.key}Starch'),
                ),
                _CompactNumberField(
                  controller: _controller('${food.key}Calcium'),
                ),
                _CompactNumberField(
                  controller: _controller('${food.key}Phosphorus'),
                ),
                _CompactNumberField(
                  controller: _controller('${food.key}Potassium'),
                ),
                _CompactNumberField(
                  controller: _controller('${food.key}Sulfur'),
                ),
                _CompactNumberField(
                  controller: _controller('${food.key}Sodium'),
                ),
                _CompactNumberField(
                  controller: _controller('${food.key}Magnesium'),
                ),
                _CompactNumberField(
                  controller: _controller('${food.key}Cobalt'),
                ),
                _CompactNumberField(
                  controller: _controller('${food.key}Copper'),
                ),
                _CompactNumberField(
                  controller: _controller('${food.key}Iodine'),
                ),
                _CompactNumberField(
                  controller: _controller('${food.key}Manganese'),
                ),
                _CompactNumberField(
                  controller: _controller('${food.key}Selenium'),
                ),
                _CompactNumberField(
                  controller: _controller('${food.key}Zinc'),
                ),
                _CompactNumberField(
                  controller: _controller('${food.key}Chromium'),
                ),
                _CompactNumberField(
                  controller: _controller('${food.key}Monensin'),
                ),
                _CompactNumberField(
                  controller: _controller('${food.key}Virginiamycin'),
                ),
                _CompactNumberField(
                  controller: _controller('${food.key}Salinomycin'),
                ),
                _CompactNumberField(
                  controller: _controller('${food.key}VitaminA'),
                ),
              ],
            )
            .toList(growable: false),
      ),
    );
  }
}
