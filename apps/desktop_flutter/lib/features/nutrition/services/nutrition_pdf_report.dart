import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../domain/editable_food.dart';
import '../domain/nutrition_inputs.dart';
import '../domain/nutrition_snapshot.dart';

class NutritionPdfReport {
  const NutritionPdfReport();

  Future<Uint8List> generate({
    required NutritionInputs inputs,
    required NutritionSnapshot snapshot,
    required Map<String, String> foodNames,
    required Map<String, String> foodCategories,
    List<FoodCustomColumn> customColumns = const [],
    DateTime? generatedAt,
  }) async {
    final date = generatedAt ?? DateTime.now();
    final formulation = snapshot.formulation;
    final rentability = snapshot.rentability;
    final document = pw.Document(
      title: 'Relatório Boi 888',
      author: 'Boi 888',
      subject: 'Resumo de formulação e rentabilidade',
    );

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(30, 34, 30, 34),
        theme: pw.ThemeData.withFont(
          base: pw.Font.helvetica(),
          bold: pw.Font.helveticaBold(),
        ),
        header: (context) =>
            context.pageNumber == 1 ? pw.SizedBox.shrink() : _pageHeader(),
        footer: (context) => pw.Container(
          margin: const pw.EdgeInsets.only(top: 14),
          padding: const pw.EdgeInsets.only(top: 8),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              top: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
            ),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Boi 888 - Relatório gerado em ${_dateTime(date)}',
                style:
                    const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
              ),
              pw.Text(
                'Página ${context.pageNumber} de ${context.pagesCount}',
                style:
                    const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
              ),
            ],
          ),
        ),
        build: (context) => [
          _coverHeader(date),
          pw.SizedBox(height: 18),
          _sectionTitle('Dados do lote'),
          _summaryGrid([
            ('Raça', _breedLabel(inputs.breed)),
            if (inputs.breed == NutritionBreed.cruzado)
              ('Aptidão', _purposeLabel(inputs.purpose)),
            ('Categoria', _categoryLabel(inputs.category)),
            ('Sistema', _systemLabel(inputs.productionSystem)),
            ('Peso inicial', _measure(inputs.initialWeightKg, 'kg')),
            ('Peso final', _measure(inputs.finalWeightKg, 'kg')),
            ('Ganho médio diário', _measure(inputs.dailyGainKg, 'kg/dia')),
            ('Rendimento de carcaça', _measure(inputs.carcassYieldPct, '%')),
            (
              'Ajuste de consumo',
              _measure((inputs.consumptionAdjustmentPct ?? 0) * 100, '%'),
            ),
          ]),
          pw.SizedBox(height: 20),
          _sectionTitle('Composição da dieta'),
          _summaryGrid([
            (
              'Total da dieta em MS',
              _percent(formulation.totalDietDryMatterPct),
            ),
            ..._dietDifferenceSummary(formulation.dietDifferencePct),
            (
              'Consumo de matéria seca',
              _nullableMeasure(formulation.dryMatterIntakeKg, 'kg/dia'),
            ),
            (
              'Consumo de matéria original',
              _nullableMeasure(formulation.originalMatterIntakeKg, 'kg/dia'),
            ),
            ('Custo alimentar', _currency(formulation.costPerDay, '/dia')),
            (
              'Custo por kg de MS',
              _currency(formulation.costPerKgDryMatter, '/kg MS'),
            ),
          ]),
          pw.SizedBox(height: 14),
          _formulationTable(
            formulation,
            foodNames: foodNames,
            foodCategories: foodCategories,
          ),
          pw.SizedBox(height: 20),
          _sectionTitle('Previsão de consumo de ingredientes'),
          _consumptionTable(
            formulation,
            foodNames: foodNames,
            foodCategories: foodCategories,
          ),
          pw.SizedBox(height: 20),
          _sectionTitle('Níveis nutricionais'),
          _nutritionTable(
            formulation,
            customColumns: customColumns,
          ),
          pw.SizedBox(height: 20),
          _sectionTitle('Composição por misturador'),
          _mixerTable(
            snapshot.mixer,
            foodNames: foodNames,
          ),
          pw.SizedBox(height: 20),
          _sectionTitle('Desempenho'),
          _summaryGrid([
            (
              'Dias de engorda',
              _mapMeasure(rentability, 'diasEngorda', 'dias')
            ),
            ('Ganho de arroba', _mapMeasure(rentability, 'ganhoArroba', '@')),
            (
              'Custo alimentar',
              _mapCurrency(rentability, 'custoAlimentar', '/dia')
            ),
            (
              'Custo operacional',
              _mapCurrency(rentability, 'custoOperacional', '/dia'),
            ),
            (
              'Custo da arroba engordada',
              _mapCurrency(rentability, 'custoArrobaEngordada', '/@'),
            ),
            ('Custo do boi magro', _mapCurrency(rentability, 'custoBoiMagro')),
            ('Custo no período', _mapCurrency(rentability, 'custoNoPeriodo')),
            (
              'Receita do boi gordo',
              _mapCurrency(rentability, 'receitaBoiGordo')
            ),
            ('Receita líquida', _mapCurrency(rentability, 'receitaLiquida')),
            (
              'Rentabilidade no período',
              _mapPercent(rentability, 'rentabilidadePeriodoPct'),
            ),
            (
              'Rentabilidade ao mês',
              _mapPercent(rentability, 'rentabilidadeMesPct'),
            ),
          ]),
          pw.SizedBox(height: 16),
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(10),
            decoration: const pw.BoxDecoration(
              color: PdfColor.fromInt(0xff3a3019),
              borderRadius: pw.BorderRadius.all(pw.Radius.circular(5)),
            ),
            child: pw.Text(
              'Este relatório resume os parâmetros informados e os cálculos do cenário atual. Revise a formulação antes de utilizá-la na operação.',
              style:
                  const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey300),
            ),
          ),
        ],
      ),
    );

    return document.save();
  }

  pw.Widget _coverHeader(DateTime date) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(18),
      decoration: const pw.BoxDecoration(
        color: PdfColor.fromInt(0xffb88a2c),
        borderRadius: pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'BOI 888',
                style: pw.TextStyle(
                  color: PdfColors.white,
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
              pw.SizedBox(height: 7),
              pw.Text(
                'Relatório de formulação e rentabilidade',
                style: pw.TextStyle(
                  color: PdfColors.white,
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ],
          ),
          pw.Text(
            _dateTime(date),
            style: const pw.TextStyle(color: PdfColors.white, fontSize: 9),
          ),
        ],
      ),
    );
  }

  pw.Widget _pageHeader() {
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 12),
      padding: const pw.EdgeInsets.only(bottom: 7),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
        ),
      ),
      child: pw.Text(
        'BOI 888 - FORMULAÇÃO E RENTABILIDADE',
        style: pw.TextStyle(
          color: const PdfColor.fromInt(0xffb88a2c),
          fontSize: 8,
          fontWeight: pw.FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  pw.Widget _sectionTitle(String title) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 8),
      child: pw.Text(
        title.toUpperCase(),
        style: pw.TextStyle(
          color: const PdfColor.fromInt(0xffb88a2c),
          fontSize: 11,
          fontWeight: pw.FontWeight.bold,
          letterSpacing: 1.1,
        ),
      ),
    );
  }

  pw.Widget _summaryGrid(List<(String, String)> values) {
    return pw.Wrap(
      spacing: 7,
      runSpacing: 7,
      children: values
          .map(
            (entry) => pw.Container(
              width: 168,
              padding: const pw.EdgeInsets.all(9),
              decoration: pw.BoxDecoration(
                color: const PdfColor.fromInt(0xff3a3019),
                border: pw.Border.all(color: PdfColors.grey300, width: 0.5),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    entry.$1,
                    style: const pw.TextStyle(
                      fontSize: 7.5,
                      color: PdfColors.grey300,
                    ),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    entry.$2,
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(growable: false),
    );
  }

  pw.Widget _formulationTable(
    FormulationSnapshot formulation, {
    required Map<String, String> foodNames,
    required Map<String, String> foodCategories,
  }) {
    return _table(
      const [
        'Alimento',
        'Grupo',
        'Part. MS',
        'kg MS/dia',
        'kg MO/dia',
        'Custo/dia',
      ],
      formulation.foodRows
          .map(
            (row) => [
              foodNames[row.foodKey] ?? row.foodKey,
              foodCategories[row.foodKey] ?? '--',
              _percent(row.dietDryMatterPct),
              _nullableNumber(row.dryMatterIntakeKgPerDay),
              _nullableNumber(row.originalMatterIntakeKgPerDay),
              _currency(row.costPerDay),
            ],
          )
          .toList(growable: false),
      columnWidths: const {
        0: pw.FlexColumnWidth(2.1),
        1: pw.FlexColumnWidth(1.2),
      },
    );
  }

  pw.Widget _nutritionTable(
    FormulationSnapshot formulation, {
    required List<FoodCustomColumn> customColumns,
  }) {
    const nutrients = [
      ('NDT', 'tdnPct', '%', 100.0),
      ('Proteína bruta', 'proteinPct', '%', 100.0),
      ('NPP', 'nnpEquivalentProteinGKg', 'g/kg', 1.0),
      ('PDR', 'rumenProteinPct', '%', 100.0),
      ('FDN', 'fiberPct', '%', 100.0),
      ('FDN efetiva', 'effectiveFiberPct', '%', 100.0),
      ('Extrato etéreo', 'etherExtractPct', '%', 100.0),
      ('Cálcio (Ca)', 'calciumPct', '%', 100.0),
      ('Fósforo (P)', 'phosphorusPct', '%', 100.0),
      ('Sódio (Na)', 'sodiumPct', '%', 100.0),
      ('Amido', 'starchPct', '%', 100.0),
      ('Monensina', 'monensinPpm', 'ppm', 1.0),
      ('Vitamina A', 'vitaminAUiKg', 'UI/kg', 1.0),
    ];

    final rows = nutrients
        .map(
          (nutrient) => [
            nutrient.$1,
            _nullableMeasure(
              formulation[nutrient.$2] == null
                  ? null
                  : formulation[nutrient.$2]! * nutrient.$4,
              nutrient.$3,
            ),
          ],
        )
        .toList(growable: true);

    rows.addAll(
      customColumns.map(
        (column) => [
          column.header,
          _customMeasure(
            formulation['customFoodColumn.${column.key}'],
            column.unit,
          ),
        ],
      ),
    );

    return _table(
      const ['Indicador', 'Nível da dieta'],
      rows,
      columnWidths: const {0: pw.FlexColumnWidth(2)},
    );
  }

  pw.Widget _consumptionTable(
    FormulationSnapshot formulation, {
    required Map<String, String> foodNames,
    required Map<String, String> foodCategories,
  }) {
    return _table(
      const ['Ingrediente', 'Grupo', 'Consumo kg MS/dia', 'Consumo kg MO/dia'],
      formulation.foodRows
          .map(
            (row) => [
              foodNames[row.foodKey] ?? row.foodKey,
              foodCategories[row.foodKey] ?? '--',
              _nullableNumber(row.dryMatterIntakeKgPerDay),
              _nullableNumber(row.originalMatterIntakeKgPerDay),
            ],
          )
          .toList(growable: false),
      columnWidths: const {
        0: pw.FlexColumnWidth(2.1),
        1: pw.FlexColumnWidth(1.2),
      },
    );
  }

  pw.Widget _mixerTable(
    MixerSnapshot mixer, {
    required Map<String, String> foodNames,
  }) {
    final rows = <List<String>>[];
    final selectedBatch = mixer.selectedBatch;
    if (selectedBatch != null) {
      rows.add([
        'Etapa ${mixer.selectedStage}',
        'Resumo da matéria seca',
        _measure(selectedBatch.totalBatchKg, 'kg MO'),
        _measure(selectedBatch.totalDryMatterKg, 'kg MS'),
        selectedBatch.totalBatchKg > 0
            ? _percent(
                selectedBatch.totalDryMatterKg / selectedBatch.totalBatchKg)
            : '',
      ]);
    }
    for (final stage in [mixer.stage1, mixer.stage2, mixer.stage3]) {
      for (final row in stage.rows) {
        rows.add([
          stage.name,
          row.isPreviousMix ? row.label : (foodNames[row.key] ?? row.label),
          _measure(row.dailyKg, 'kg/dia'),
          _measure(row.batchKg, 'kg'),
          _percent(row.batchShare),
        ]);
      }
    }

    if (rows.isEmpty) {
      return pw.Text(
        'Nenhuma composição de misturador informada.',
        style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
      );
    }

    return _table(
      const ['Misturador', 'Ingrediente', 'Consumo diário', 'Lote', 'Part.'],
      rows,
      columnWidths: const {
        0: pw.FlexColumnWidth(1.6),
        1: pw.FlexColumnWidth(1.7),
      },
    );
  }

  pw.Widget _table(
    List<String> headers,
    List<List<String>> rows, {
    Map<int, pw.TableColumnWidth>? columnWidths,
  }) {
    pw.Widget cell(String value, {bool header = false}) => pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          child: pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 7.7,
              color: header ? PdfColors.white : PdfColors.grey800,
              fontWeight: header ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        );

    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      columnWidths: columnWidths,
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(
            color: PdfColor.fromInt(0xffb88a2c),
          ),
          children:
              headers.map((header) => cell(header, header: true)).toList(),
        ),
        ...rows.asMap().entries.map(
              (entry) => pw.TableRow(
                decoration: pw.BoxDecoration(
                  color: entry.key.isEven
                      ? PdfColors.white
                      : const PdfColor.fromInt(0xfffaf7ef),
                ),
                children: entry.value.map(cell).toList(),
              ),
            ),
      ],
    );
  }

  static String _breedLabel(NutritionBreed value) => switch (value) {
        NutritionBreed.zebuino => 'Zebuíno',
        NutritionBreed.cruzado => 'Cruzado',
      };

  static String _categoryLabel(NutritionCategory value) => switch (value) {
        NutritionCategory.maleNotCastrated => 'Macho não castrado',
        NutritionCategory.castratedMale => 'Macho castrado',
        NutritionCategory.female => 'Fêmea',
      };

  static String _purposeLabel(NutritionPurpose value) => switch (value) {
        NutritionPurpose.corte => 'Corte',
        NutritionPurpose.leite => 'Leite',
      };

  static String _systemLabel(NutritionProductionSystem value) =>
      switch (value) {
        NutritionProductionSystem.pasture => 'Pasto',
        NutritionProductionSystem.confinement => 'Confinamento',
      };

  static String _mapMeasure(
    Map<String, Object?> values,
    String key,
    String suffix,
  ) =>
      _nullableMeasure(_asDouble(values[key]), suffix);

  static String _mapCurrency(
    Map<String, Object?> values,
    String key, [
    String suffix = '',
  ]) =>
      _currency(_asDouble(values[key]), suffix);

  static String _mapPercent(Map<String, Object?> values, String key) =>
      _percent(_asDouble(values[key]));

  static List<(String, String)> _dietDifferenceSummary(double? difference) {
    if (difference == null) {
      return [('Situação da dieta', '--')];
    }
    if (difference.abs() < 0.0001) {
      return [('Situação da dieta', 'Dieta completa')];
    }

    final label = difference > 0 ? 'Falta para 100%' : 'Excedente da dieta';
    return [(label, _percent(difference.abs()))];
  }

  static double? _asDouble(Object? value) =>
      value is num ? value.toDouble() : null;

  static String _percent(double? value) =>
      value == null ? '--' : _measure(value * 100, '%');

  static String _currency(double? value, [String suffix = '']) => value == null
      ? '--'
      : 'R\$ ${_formatNumber(value)}${suffix.isEmpty ? '' : ' $suffix'}';

  static String _nullableMeasure(double? value, String suffix) =>
      value == null ? '--' : _measure(value, suffix);

  static String _measure(double value, String suffix) =>
      '${_formatNumber(value)} $suffix';

  static String _nullableNumber(double? value) =>
      value == null ? '--' : _formatNumber(value);

  static String _customMeasure(double? value, String unit) {
    if (value == null) return '--';
    return unit.trim().isEmpty ? _formatNumber(value) : _measure(value, unit);
  }

  static String _formatNumber(double value, {int decimals = 2}) {
    final negative = value < 0;
    final parts = value.abs().toStringAsFixed(decimals).split('.');
    final digits = parts.first;
    final grouped = StringBuffer();
    for (var index = 0; index < digits.length; index += 1) {
      if (index > 0 && (digits.length - index) % 3 == 0) {
        grouped.write('.');
      }
      grouped.write(digits[index]);
    }
    return '${negative ? '-' : ''}$grouped,${parts.last}';
  }

  static String _dateTime(DateTime value) {
    String two(int number) => number.toString().padLeft(2, '0');
    return '${two(value.day)}/${two(value.month)}/${value.year} '
        '${two(value.hour)}:${two(value.minute)}';
  }
}
