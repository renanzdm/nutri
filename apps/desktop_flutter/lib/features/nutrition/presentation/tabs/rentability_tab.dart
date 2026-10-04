part of '../nutrition_page.dart';

extension _RentabilityTabBuilder on _NutritionPageState {
  Widget _buildRentabilityTab() {
    final result = _result;

    if (result == null) {
      return const _SectionCard(
        title: 'Resultados',
        child: Text('Preencha os dados e calcule.'),
      );
    }

    final rentability = result.snapshot.rentability;
    double? value(String key) => _NutritionPageState._number(rentability[key]);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed:
                result.snapshot.formulation.foodRows.isEmpty || _exportingPdf
                    ? null
                    : _exportPdf,
            icon: _exportingPdf
                ? const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.picture_as_pdf_outlined),
            label: Text(_exportingPdf ? 'Gerando PDF...' : 'Gerar PDF'),
          ),
        ),
        const SizedBox(height: 12),
        _SectionCard(
          title: 'Desempenho do lote',
          subtitle:
              'Pesos, rendimento e duração usados no resultado econômico.',
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _MetricCard(
                label: 'Peso de entrada vivo',
                value: value('pesoEntradaVKg'),
                suffix: 'kg',
              ),
              _MetricCard(
                label: 'Peso de entrada',
                value: value('pesoEntradaMA'),
                suffix: '@',
              ),
              _MetricCard(
                label: 'Peso de saída vivo',
                value: value('pesoSaidaVKg'),
                suffix: 'kg',
              ),
              _MetricCard(
                label: 'Rendimento de carcaça',
                value: value('rendimentoCarcacaPct'),
                suffix: '%',
              ),
              _MetricCard(
                label: 'Peso de saída',
                value: value('pesoSaidaMA'),
                suffix: '@',
              ),
              _MetricCard(
                label: 'Dias de engorda',
                value: value('diasEngorda'),
                suffix: 'dias',
              ),
              _MetricCard(
                label: 'Ganho médio diário',
                value: value('ganhoMedioDiarioKg'),
                suffix: 'kg/dia',
              ),
              _MetricCard(
                label: 'Ganho de arroba',
                value: value('ganhoArroba'),
                suffix: '@',
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _SectionCard(
          title: 'Custos',
          subtitle:
              'Os valores diários são projetados para todo o período de engorda.',
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _MetricCard(
                label: 'Custo alimentar',
                value: value('custoAlimentar'),
                suffix: 'R\$/dia',
              ),
              _MetricCard(
                label: 'Custo operacional',
                value: value('custoOperacional'),
                suffix: 'R\$/dia',
              ),
              _MetricCard(
                label: 'Custo arroba engordada',
                value: value('custoArrobaEngordada'),
                suffix: 'R\$/@',
              ),
              _MetricCard(
                label: 'Preço do boi magro',
                value: value('precoBoiMagro'),
                suffix: 'R\$/@',
              ),
              _MetricCard(
                label: 'Preço boi magro',
                value: value('custoBoiMagro'),
                suffix: 'R\$',
              ),
              _MetricCard(
                label: 'Custo no período',
                value: value('custoNoPeriodo'),
                suffix: 'R\$',
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _SectionCard(
          title: 'Resultado econômico',
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _MetricCard(
                label: 'Preço do boi gordo',
                value: value('precoBoiGordo'),
                suffix: 'R\$/@',
              ),
              _MetricCard(
                label: 'Receita boi gordo',
                value: value('receitaBoiGordo'),
                suffix: 'R\$',
              ),
              _MetricCard(
                label: 'Receita líquida',
                value: value('receitaLiquida'),
                suffix: 'R\$',
              ),
              _MetricCard(
                label: 'Rentabilidade no período',
                value: value('rentabilidadePeriodoPct'),
                multiplier: 100,
                suffix: '%',
              ),
              _MetricCard(
                label: 'Rentabilidade ao mês',
                value: value('rentabilidadeMesPct'),
                multiplier: 100,
                suffix: '%',
              ),
            ],
          ),
        ),
      ],
    );
  }
}
