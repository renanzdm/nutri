import 'dart:async';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../core/formatters/br_decimal_formatter.dart';
import '../../../shared/theme/app_theme.dart';
import '../data/generated_report_store.dart';
import '../data/nutrition_catalog_loader.dart';
import '../data/nutrition_local_store.dart';
import '../data/saved_formulation_repository.dart';
import '../domain/editable_food.dart';
import '../domain/mixer_batch_calculator.dart';
import '../domain/nutrition_inputs.dart';
import '../domain/nutrition_snapshot.dart';
import '../services/nutrition_pdf_report.dart';
import 'nutrition_controller.dart';

part 'tabs/entrada_tab.dart';
part 'tabs/foods_tab.dart';
part 'tabs/formulation_tab.dart';
part 'tabs/mixer_tab.dart';
part 'tabs/rentability_tab.dart';
part 'widgets/nutrition_shared_widgets.dart';

class NutritionPageActions {
  Future<bool> Function()? saveBeforeUpdate;
}

class NutritionPage extends StatefulWidget {
  const NutritionPage({
    this.repository,
    this.navigationTab,
    this.resetRequest,
    this.savedFormulationsRequest,
    this.saveFormulationRequest,
    this.actions,
    super.key,
  });

  final NutritionRepository? repository;
  final ValueNotifier<int>? navigationTab;
  final ValueNotifier<int>? resetRequest;
  final ValueNotifier<int>? savedFormulationsRequest;
  final ValueNotifier<int>? saveFormulationRequest;
  final NutritionPageActions? actions;

  @override
  State<NutritionPage> createState() => _NutritionPageState();
}

class _NutritionPageState extends State<NutritionPage> {
  static const _pdfReport = NutritionPdfReport();
  static final _generatedReportStore = GeneratedReportStore.defaultStore();
  static const _formatter = BrDecimalFormatter();
  final _store = NutritionLocalStore.defaultStore();
  late final NutritionRepository _formulationRepository;
  late final NutritionController _nutritionController;
  final _catalogLoader = const NutritionCatalogLoader();
  final List<EditableFood> _editableFoods = [];
  final List<FoodCustomColumn> _customFoodColumns = [];
  final Set<String> _formulationFoodKeys = {};
  final Set<String> _mixerFoodKeys = {};

  Set<String> get _effectiveMixerFoodKeys => {..._formulationFoodKeys};
  Widget? _foodsTabWidget;

  final _initialWeightController = TextEditingController(text: '400');
  final _finalWeightController = TextEditingController(text: '550');
  final _dailyGainController = TextEditingController(text: '1,3');
  final _consumptionAdjustmentController = TextEditingController(text: '5');
  final _carcassYieldController = TextEditingController(text: '53');
  final _leanPriceController = TextEditingController(text: '360');
  final _fatPriceController = TextEditingController(text: '340');
  final _operationalCostController = TextEditingController(text: '2,5');

  final Map<String, TextEditingController> _parameterControllers = {};
  Timer? _calculationDebounce;
  Timer? _profileSaveDebounce;
  bool _restoringProfile = false;

  int? _loadedFormulationId;
  String? _loadedClientName;
  String? _loadedFormulationName;
  String? _feedbackMessage;
  bool _feedbackIsError = false;
  bool _headerCollapsed = false;
  bool _exportingPdf = false;
  bool _catalogLoading = true;
  String? _catalogError;
  int _mixerFormulationStage = 1;
  bool _syncingFormulationAndMixer = false;

  @override
  void initState() {
    super.initState();
    _nutritionController = NutritionController();
    _nutritionController.addListener(_onControllerChanged);
    widget.resetRequest?.addListener(_onResetRequested);
    widget.savedFormulationsRequest?.addListener(_onSavedFormulationsRequested);
    widget.saveFormulationRequest?.addListener(_onSaveFormulationRequested);
    widget.actions?.saveBeforeUpdate = _saveCurrentFormulation;
    _formulationRepository =
        widget.repository ?? SavedFormulationRepository.defaultRepository();
    for (final controller in [
      _initialWeightController,
      _finalWeightController,
      _dailyGainController,
      _consumptionAdjustmentController,
      _carcassYieldController,
      _leanPriceController,
      _fatPriceController,
      _operationalCostController,
    ]) {
      controller.addListener(_scheduleCalculation);
    }
    _controller('mixer1CapacityKg', '800');
    _controller('mixer2CapacityKg', '1000');
    _controller('mixer3CapacityKg', '1000');
    _loadCatalog();
  }

  NutritionBreed get _breed => _nutritionController.breed;
  NutritionPurpose get _purpose => _nutritionController.purpose;
  NutritionCategory get _category => _nutritionController.category;
  NutritionProductionSystem get _productionSystem =>
      _nutritionController.productionSystem;
  bool get _isFinalDiet => _nutritionController.isFinalDiet;
  NutritionCalculationResult? get _result => _nutritionController.result;

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  void _onResetRequested() {
    _confirmResetDefaults();
  }

  void _onSavedFormulationsRequested() {
    unawaited(_showSavedFormulations());
  }

  void _onSaveFormulationRequested() {
    unawaited(_saveCurrentFormulation());
  }

  Future<void> _confirmResetDefaults() async {
    final shouldReset = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Restaurar padrões?'),
        content: const Text(
          'Tem certeza que deseja restaurar os padrões? '
          'Esta ação excluirá permanentemente as informações da formulação atual, '
          'salve as alterações.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Restaurar padrões'),
          ),
        ],
      ),
    );

    if (shouldReset == true && mounted) {
      _resetDefaults();
    }
  }

  Future<void> _loadCatalog() async {
    try {
      final baseFoods = await _catalogLoader.load();
      final customFoods = await _formulationRepository.listCustomFoods();
      final baseKeys = baseFoods.map((food) => food.key).toSet();
      if (customFoods.any((food) => baseKeys.contains(food.key))) {
        throw const FormatException(
          'Um alimento personalizado possui identificação duplicada.',
        );
      }
      final foods = [...baseFoods, ...customFoods];
      if (!mounted) {
        return;
      }
      _editableFoods.addAll(foods);
      for (final food in _editableFoods) {
        _initializeFoodControllers(food);
      }
      _refreshFoodsTab();
      _catalogLoading = false;
      _calculate();
      unawaited(_loadProfile());
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _catalogLoading = false;
        _catalogError = error.toString();
      });
    }
  }

  Future<void> _loadCustomFoodMetadata() async {
    final profile = await _store.loadProfile();
    if (!mounted || profile.isEmpty) {
      return;
    }

    _applyCustomFoodColumns(profile);
    for (final food in _editableFoods) {
      _initializeFoodControllers(food);
    }
    _applyCustomFoodValues(profile);
    setState(_refreshFoodsTab);
  }

  void _initializeFoodControllers(EditableFood food) {
    _controller('${food.key}Price', food.price);
    _controller('${food.key}DryMatter', food.dryMatterPct);
    _controller('${food.key}DietDryMatter', '');
    _controller('${food.key}Tdn', food.tdnPct);
    _controller('${food.key}Protein', food.proteinPct);
    _controller(
      '${food.key}NnpEquivalentProtein',
      food.nnpEquivalentProteinGKg,
    );
    _controller('${food.key}RumenProtein', food.rumenProteinPct);
    _controller('${food.key}Fiber', food.fiberPct);
    _controller('${food.key}EffectiveFiber', food.effectiveFiberPct);
    _controller('${food.key}EtherExtract', food.etherExtractPct);
    _controller('${food.key}Calcium', food.calciumGKg);
    _controller('${food.key}Phosphorus', food.phosphorusGKg);
    _controller('${food.key}Potassium', food.potassiumGKg);
    _controller('${food.key}Sulfur', food.sulfurGKg);
    _controller('${food.key}Sodium', food.sodiumGKg);
    _controller('${food.key}Magnesium', food.magnesiumGKg);
    _controller('${food.key}Cobalt', food.cobaltMgKg);
    _controller('${food.key}Copper', food.copperMgKg);
    _controller('${food.key}Iodine', food.iodineMgKg);
    _controller('${food.key}Manganese', food.manganeseMgKg);
    _controller('${food.key}Selenium', food.seleniumMgKg);
    _controller('${food.key}Zinc', food.zincMgKg);
    _controller('${food.key}Chromium', food.chromiumMgKg);
    _controller('${food.key}Monensin', food.monensinMgKg);
    _controller('${food.key}Virginiamycin', food.virginiamycinMgKg);
    _controller('${food.key}Salinomycin', food.salinomycinMgKg);
    _controller('${food.key}Starch', food.starchPct);
    _controller('${food.key}VitaminA', food.vitaminAUiKg);
    _controller('${food.key}Mixer1DailyKg', '');
    _controller('${food.key}Mixer2DailyKg', '');
    _controller('${food.key}Mixer3DailyKg', '');
    _controller('${food.key}Mixer1BatchKg', '');
    _controller('${food.key}Mixer2BatchKg', '');
    _controller('${food.key}Mixer3BatchKg', '');
    for (final column in _customFoodColumns) {
      _controller(
        _customFoodControllerKey(food.key, column.key),
        food.customValues[column.key] ?? '',
      );
    }
  }

  void _refreshFoodsTab() {
    _foodsTabWidget = _FoodsTab(
      foods: List.unmodifiable(_editableFoods),
      customColumns: List.unmodifiable(_customFoodColumns),
      controllerFor: (key) => _controller(key),
      onAddFood: _showAddCustomFoodDialog,
      onAddColumn: _showAddCustomFoodColumnDialog,
      onRemoveColumn: _removeCustomFoodColumn,
    );
  }

  Future<void> _showAddCustomFoodDialog() async {
    final food = await showDialog<EditableFood>(
      context: context,
      builder: (context) => _NewFoodDialog(
        categories: _editableFoods.map((food) => food.category).toSet().toList()
          ..sort(),
        customColumns: List.unmodifiable(_customFoodColumns),
      ),
    );
    if (food == null || !mounted) {
      return;
    }

    try {
      await _formulationRepository.addCustomFood(food);
      if (!mounted) {
        return;
      }
      setState(() {
        _editableFoods.add(food);
        _initializeFoodControllers(food);
        _refreshFoodsTab();
        _feedbackMessage = 'Alimento "${food.name}" adicionado.';
        _feedbackIsError = false;
      });
      await _persistCustomFoodMetadata();
      _calculate(showValidationError: false);
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _feedbackMessage = 'Não foi possível adicionar o alimento: $error';
        _feedbackIsError = true;
      });
    }
  }

  Future<void> _showAddCustomFoodColumnDialog() async {
    final column = await showDialog<FoodCustomColumn>(
      context: context,
      builder: (context) => const _NewFoodColumnDialog(),
    );
    if (column == null || !mounted) {
      return;
    }

    final normalizedName = column.name.trim().toLowerCase();
    final alreadyExists = _customFoodColumns.any(
      (existing) => existing.name.trim().toLowerCase() == normalizedName,
    );
    if (alreadyExists) {
      setState(() {
        _feedbackMessage = 'Já existe uma coluna com esse nome.';
        _feedbackIsError = true;
      });
      return;
    }

    setState(() {
      _customFoodColumns.add(column);
      for (final food in _editableFoods) {
        _controller(_customFoodControllerKey(food.key, column.key), '');
      }
      _refreshFoodsTab();
      _feedbackMessage =
          'Coluna informativa adicionada para todos os alimentos.';
      _feedbackIsError = false;
    });
    await _persistCustomFoodMetadata();
  }

  Future<void> _removeCustomFoodColumn(FoodCustomColumn column) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remover coluna'),
        content: Text(
          'A coluna "${column.header}" e seus valores serao removidos de todos os alimentos.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remover'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }

    setState(() {
      _customFoodColumns.removeWhere((existing) => existing.key == column.key);
      for (final food in _editableFoods) {
        _parameterControllers
            .remove(_customFoodControllerKey(food.key, column.key))
            ?.dispose();
      }
      _refreshFoodsTab();
      _feedbackMessage = 'Coluna removida.';
      _feedbackIsError = false;
    });
    await _persistCustomFoodMetadata();
  }

  String _customFoodControllerKey(String foodKey, String columnKey) {
    return 'customFood.$foodKey.$columnKey';
  }

  void _applyCustomFoodColumns(Map<String, Object?> profile) {
    final rawColumns = profile['customFoodColumns'];
    if (rawColumns is! List) {
      return;
    }

    final columns = <FoodCustomColumn>[];
    final keys = <String>{};
    for (final rawColumn in rawColumns) {
      if (rawColumn is! Map) {
        continue;
      }
      final column = FoodCustomColumn.fromJson(
        Map<String, Object?>.from(rawColumn),
      );
      if (column.key.trim().isEmpty ||
          column.name.trim().isEmpty ||
          !keys.add(column.key)) {
        continue;
      }
      columns.add(column);
    }
    _customFoodColumns
      ..clear()
      ..addAll(columns);
  }

  void _applyCustomFoodValues(Map<String, Object?> profile) {
    final rawValues = profile['customFoodValues'];
    if (rawValues is! Map) {
      return;
    }

    for (final food in _editableFoods) {
      final foodValues = rawValues[food.key];
      if (foodValues is! Map) {
        continue;
      }
      for (final column in _customFoodColumns) {
        final value = foodValues[column.key];
        if (value != null) {
          _controller(_customFoodControllerKey(food.key, column.key)).text =
              value.toString();
        }
      }
    }
  }

  Map<String, Object?> _buildCustomFoodValues() => {
        for (final food in _editableFoods)
          food.key: {
            for (final column in _customFoodColumns)
              column.key: _controller(
                _customFoodControllerKey(food.key, column.key),
              ).text,
          },
      };

  Future<void> _persistCustomFoodMetadata() async {
    final profile = await _store.loadProfile();
    profile['customFoodColumns'] =
        _customFoodColumns.map((column) => column.toJson()).toList();
    profile['customFoodValues'] = _buildCustomFoodValues();
    await _store.saveProfile(profile);
  }

  @override
  void dispose() {
    _nutritionController
      ..removeListener(_onControllerChanged)
      ..dispose();
    widget.resetRequest?.removeListener(_onResetRequested);
    widget.savedFormulationsRequest
        ?.removeListener(_onSavedFormulationsRequested);
    widget.saveFormulationRequest?.removeListener(_onSaveFormulationRequested);
    widget.actions?.saveBeforeUpdate = null;
    _calculationDebounce?.cancel();
    _initialWeightController.dispose();
    _finalWeightController.dispose();
    _dailyGainController.dispose();
    _consumptionAdjustmentController.dispose();
    _carcassYieldController.dispose();
    _leanPriceController.dispose();
    _fatPriceController.dispose();
    _operationalCostController.dispose();
    for (final controller in _parameterControllers.values) {
      controller.dispose();
    }
    unawaited(_formulationRepository.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_catalogLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_catalogError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Não foi possível carregar o catálogo nutricional.\n$_catalogError',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return Stack(
      children: [
        Positioned(
          right: 100,
          child: Image.asset(
            'assets/branding/boi888_cattle_header.png',
            fit: BoxFit.contain,
            alignment: Alignment.bottomRight,
            height: 400.0,
          ),
        ),
        Material(
          color: Colors.transparent,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                child: _NutritionHeader(
                  breedLabel: _breedLabel(_breed),
                  categoryLabel: _categoryLabel(_category),
                  systemLabel: _systemLabel(_productionSystem),
                  result: _result,
                  feedbackMessage: _feedbackMessage,
                  feedbackIsError: _feedbackIsError,
                  collapsed: _headerCollapsed,
                  onLoad: _loadProfile,
                  onSave: _saveProfile,
                  onToggleCollapsed: () {
                    setState(() => _headerCollapsed = !_headerCollapsed);
                  },
                ),
              ),
              Expanded(child: _buildNavigationTabs()),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNavigationTabs() {
    final tabs = [
      _TabBody(child: _buildEntradaTab()),
      _TabBody(child: _buildFoodsTab()),
      _TabBody(child: _buildFormulationTab()),
      _TabBody(child: _buildMixerTab()),
      _TabBody(child: _buildRentabilityTab()),
    ];
    final navigationTab = widget.navigationTab;
    if (navigationTab == null) {
      return IndexedStack(index: 0, children: tabs);
    }
    return ValueListenableBuilder<int>(
      valueListenable: navigationTab,
      builder: (_, index, __) => IndexedStack(
        index: index.clamp(0, tabs.length - 1),
        children: tabs,
      ),
    );
  }

  TextEditingController _controller(String key, [String? initialValue]) {
    return _parameterControllers.putIfAbsent(
      key,
      () => TextEditingController(text: initialValue ?? '')
        ..addListener(() {
          if (!_syncingFormulationAndMixer && !_restoringProfile) {
            _onParameterChanged(key);
          }
          _scheduleCalculation();
          _scheduleProfileSave();
        }),
    );
  }

  void _onParameterChanged(String key) {
    final isParticipation = key.endsWith('DietDryMatter');
    final isCapacity = RegExp(r'^mixer[123]CapacityKg$').hasMatch(key);
    final batchMatch = RegExp(r'^(.+)Mixer([123])BatchKg$').firstMatch(key);

    if (batchMatch != null) {
      _clearMixerDailyOverrides(int.parse(batchMatch.group(2)!));
    }

    if (isParticipation || isCapacity) {
      _syncBatchFromFormulation();
    }
  }

  void _scheduleCalculation() {
    if (_catalogLoading || _catalogError != null) {
      return;
    }

    _calculationDebounce?.cancel();
    _calculationDebounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) {
        _calculate(showValidationError: false);
      }
    });
  }

  void _scheduleProfileSave() {
    if (_catalogLoading || _catalogError != null || _restoringProfile) {
      return;
    }

    _profileSaveDebounce?.cancel();
    _profileSaveDebounce = Timer(const Duration(milliseconds: 800), () {
      if (mounted) {
        unawaited(_persistProfile());
      }
    });
  }

  void _changeBreed(NutritionBreed value) {
    _nutritionController.setBreed(value);
    _calculate(showValidationError: false);
  }

  void _changePurpose(NutritionPurpose value) {
    _nutritionController.setPurpose(value);
    _scheduleCalculation();
  }

  void _changeCategory(NutritionCategory value) {
    _nutritionController.setCategory(value);
    _scheduleCalculation();
  }

  void _changeProductionSystem(NutritionProductionSystem value) {
    _nutritionController.setProductionSystem(value);
    _scheduleCalculation();
  }

  void _changeDietStage(bool isFinal) {
    _nutritionController.setDietStage(isFinal);
  }

  double _effectiveDryMatterFraction(String foodKey) {
    final value = _optionalPercent(_controller('${foodKey}DryMatter').text);
    return value != null && value > 0 ? value : 0.01;
  }

  double _effectiveDryMatterPercent(String foodKey) {
    return _effectiveDryMatterFraction(foodKey) * 100;
  }

  void _syncBatchFromFormulation() {
    if (_catalogLoading || _restoringProfile || _formulationFoodKeys.isEmpty) {
      return;
    }
    final capacity = _optionalDecimal(
          _controller('mixer${_mixerFormulationStage}CapacityKg').text,
        ) ??
        0;
    if (capacity <= 0) {
      return;
    }

    final foods = _formulationFoodKeys.map(
      (foodKey) => MixerBatchFoodInput(
        foodKey: foodKey,
        batchKg: 0,
        dryMatterPct: _effectiveDryMatterPercent(foodKey),
      ),
    );
    final participationByFood = <String, double>{};
    for (final foodKey in _formulationFoodKeys) {
      final participation = _optionalPercent(
            _controller('${foodKey}DietDryMatter').text,
          ) ??
          0;
      final dryMatter = _effectiveDryMatterFraction(foodKey);
      if (participation > 0) {
        participationByFood[foodKey] = participation / dryMatter;
      }
    }
    final ratioTotal = participationByFood.values.fold<double>(
      0,
      (sum, value) => sum + value,
    );
    if (ratioTotal <= 0) {
      _syncingFormulationAndMixer = true;
      try {
        for (final foodKey in _formulationFoodKeys) {
          _controller(
            '${foodKey}Mixer${_mixerFormulationStage}BatchKg',
          ).text = '0';
        }
      } finally {
        _syncingFormulationAndMixer = false;
      }
      return;
    }

    _syncingFormulationAndMixer = true;
    try {
      for (final food in foods) {
        final ratio = participationByFood[food.foodKey] ?? 0;
        final batchKg = ratioTotal > 0 ? capacity * ratio / ratioTotal : 0.0;
        _controller(
          '${food.foodKey}Mixer${_mixerFormulationStage}BatchKg',
        ).text = _formatSyncNumber(batchKg);
      }
    } finally {
      _syncingFormulationAndMixer = false;
    }
  }

  bool _syncFormulationFromBatch() {
    if (_catalogLoading || _restoringProfile || _formulationFoodKeys.isEmpty) {
      return false;
    }
    final selectedStage = switch (_mixerFormulationStage) {
      1 => _result?.snapshot.mixer.stage1,
      2 => _result?.snapshot.mixer.stage2,
      _ => _result?.snapshot.mixer.stage3,
    };
    final foods = _formulationFoodKeys.map(
      (foodKey) {
        final controller =
            _controller('${foodKey}Mixer${_mixerFormulationStage}BatchKg');
        final calculatedBatchKg = selectedStage?.rows
            .where((row) => row.key == foodKey)
            .firstOrNull
            ?.batchKg;
        return MixerBatchFoodInput(
          foodKey: foodKey,
          batchKg: _optionalDecimal(
                controller.text,
              ) ??
              calculatedBatchKg ??
              0,
          dryMatterPct: _effectiveDryMatterPercent(foodKey),
        );
      },
    );
    final calculation = const MixerBatchCalculator().calculate(
      foods: foods,
      capacityKg: _optionalDecimal(
            _controller('mixer${_mixerFormulationStage}CapacityKg').text,
          ) ??
          0,
    );
    if (calculation.totalDryMatterKg <= 0) {
      return false;
    }

    _syncingFormulationAndMixer = true;
    try {
      for (final foodKey in _formulationFoodKeys) {
        final participation = calculation.participationByFood[foodKey] ?? 0;
        _controller('${foodKey}DietDryMatter').text =
            _formatSyncNumber(participation * 100);
      }
    } finally {
      _syncingFormulationAndMixer = false;
    }
    return true;
  }

  void _applyBatchToFormulation() {
    _clearMixerDailyOverrides(_mixerFormulationStage);
    final updated = _syncFormulationFromBatch();
    _calculate(showValidationError: false);
    if (!mounted) {
      return;
    }
    setState(() {
      _feedbackMessage = updated
          ? 'Formulação atualizada a partir da batelada do misturador '
              '$_mixerFormulationStage.'
          : 'Não foi possível atualizar: informe uma batelada válida e a '
              'matéria seca dos alimentos.';
      _feedbackIsError = !updated;
    });
  }

  void _clearMixerDailyOverrides(int stage) {
    _syncingFormulationAndMixer = true;
    try {
      for (final food in _editableFoods) {
        _controller('${food.key}Mixer${stage}DailyKg').clear();
      }
    } finally {
      _syncingFormulationAndMixer = false;
    }
  }

  String _formatSyncNumber(double value) {
    if (!value.isFinite || value.abs() < 0.000001) {
      return '0';
    }
    return value
        .toStringAsFixed(4)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '')
        .replaceAll('.', ',');
  }

  void _addFormulationFoods(Iterable<String> foodKeys) {
    setState(() {
      _formulationFoodKeys.addAll(foodKeys);
      _mixerFoodKeys.addAll(foodKeys);
    });
    _calculate(showValidationError: false);
  }

  void _removeFoodFromFormulation(String foodKey) {
    setState(() {
      _formulationFoodKeys.remove(foodKey);
      _mixerFoodKeys.remove(foodKey);
    });
    for (var stage = 1; stage <= 3; stage += 1) {
      _controller('${foodKey}Mixer${stage}BatchKg').clear();
    }
    _calculate(showValidationError: false);
  }

  void _setMixerFoodKeys(Object? rawKeys) {
    final catalogKeys = _editableFoods.map((food) => food.key).toSet();
    _mixerFoodKeys
      ..clear()
      ..addAll(
        rawKeys is List
            ? rawKeys.whereType<String>().where(catalogKeys.contains)
            : const <String>[],
      )
      ..addAll(_formulationFoodKeys);
  }

  Future<bool> _saveCurrentFormulation() async {
    if (_formulationFoodKeys.isEmpty) {
      return true;
    }
    final clientNames = <String, String>{};
    try {
      final savedFormulations = await _formulationRepository.list();
      for (final formulation in savedFormulations) {
        final client = formulation.clientName.trim();
        if (client.isNotEmpty && client != 'Sem cliente') {
          clientNames.putIfAbsent(client.toLowerCase(), () => client);
        }
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _feedbackMessage = 'Não foi possível carregar os clientes: $error';
          _feedbackIsError = true;
        });
      }
      return false;
    }
    if (!mounted) {
      return false;
    }
    final existingClients = clientNames.values.toList()..sort();
    var clientName = _loadedClientName ?? '';
    var name = _loadedFormulationName ?? '';
    final savedData = await showDialog<(String, String)>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Salvar formulação'),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Autocomplete<String>(
                  initialValue: TextEditingValue(text: clientName),
                  optionsBuilder: (value) {
                    final query = value.text.trim().toLowerCase();
                    if (query.isEmpty) {
                      return existingClients;
                    }
                    return existingClients.where(
                      (client) => client.toLowerCase().contains(query),
                    );
                  },
                  onSelected: (value) {
                    setDialogState(() => clientName = value);
                  },
                  optionsViewBuilder: (context, onSelected, options) {
                    return Align(
                      alignment: Alignment.topLeft,
                      child: Material(
                        elevation: 4,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 180),
                          child: ListView.builder(
                            padding: EdgeInsets.zero,
                            shrinkWrap: true,
                            itemCount: options.length,
                            itemBuilder: (context, index) {
                              final option = options.elementAt(index);
                              return ListTile(
                                dense: true,
                                leading: const Icon(Icons.person_outline),
                                title: Text(option),
                                onTap: () => onSelected(option),
                              );
                            },
                          ),
                        ),
                      ),
                    );
                  },
                  fieldViewBuilder:
                      (context, controller, focusNode, onFieldSubmitted) {
                    return TextFormField(
                      controller: controller,
                      focusNode: focusNode,
                      autofocus: true,
                      maxLength: 80,
                      decoration: InputDecoration(
                        labelText: 'Cliente',
                        hintText: 'Digite ou escolha um cliente já criado',
                        suffixIcon: IconButton(
                          tooltip: 'Escolher cliente',
                          icon: const Icon(Icons.arrow_drop_down),
                          onPressed: () {
                            // The current client is prefilled when editing a
                            // formulation. Clear the query so the dropdown
                            // shows every existing client, not only matches
                            // for the current one.
                            controller.clear();
                            setDialogState(() => clientName = '');
                            if (focusNode.hasFocus) {
                              focusNode.unfocus();
                            }
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (focusNode.canRequestFocus) {
                                focusNode.requestFocus();
                              }
                            });
                          },
                        ),
                      ),
                      onChanged: (value) =>
                          setDialogState(() => clientName = value),
                      onFieldSubmitted: (_) => onFieldSubmitted(),
                    );
                  },
                ),
                TextFormField(
                  initialValue: name,
                  maxLength: 80,
                  decoration: const InputDecoration(
                    labelText: 'Nome da formulação',
                    hintText: 'Ex.: Dieta de confinamento - lote 01',
                  ),
                  onChanged: (value) => setDialogState(() => name = value),
                  onFieldSubmitted: (value) {
                    if (clientName.trim().isNotEmpty &&
                        value.trim().isNotEmpty) {
                      Navigator.of(dialogContext).pop(
                        (clientName.trim(), value.trim()),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: clientName.trim().isEmpty || name.trim().isEmpty
                  ? null
                  : () => Navigator.of(dialogContext).pop(
                        (clientName.trim(), name.trim()),
                      ),
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );
    if (savedData == null || !mounted) {
      return false;
    }
    final selectedClient = savedData.$1;
    final selectedName = savedData.$2;

    try {
      final loadedId = _loadedFormulationId;
      if (loadedId == null) {
        _loadedFormulationId = await _formulationRepository.save(
          clientName: selectedClient,
          name: selectedName,
          payload: _buildFormulationProfile(),
        );
      } else {
        await _formulationRepository.update(
          id: loadedId,
          clientName: selectedClient,
          name: selectedName,
          payload: _buildFormulationProfile(),
        );
      }
      if (mounted) {
        setState(() {
          _loadedClientName = selectedClient;
          _loadedFormulationName = selectedName;
          _feedbackMessage = 'Formulação "$selectedName" salva.';
          _feedbackIsError = false;
        });
      }
      unawaited(_persistProfile());
      return true;
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _feedbackMessage = 'Não foi possível salvar a formulação: $error';
          _feedbackIsError = true;
        });
      }
      return false;
    }
  }

  Future<void> _showSavedFormulations() async {
    List<SavedFormulation> formulations;
    try {
      formulations = await _formulationRepository.list();
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _feedbackMessage = 'Não foi possível abrir as formulações: $error';
          _feedbackIsError = true;
        });
      }
      return;
    }
    if (!mounted) return;

    Map<String, List<SavedFormulation>> groupedFormulations() {
      final groups = <String, List<SavedFormulation>>{};
      for (final formulation in formulations) {
        groups
            .putIfAbsent(formulation.clientName, () => <SavedFormulation>[])
            .add(formulation);
      }
      return groups;
    }

    final selected = await showDialog<SavedFormulation>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680, maxHeight: 600),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Formulações salvas',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        tooltip: 'Fechar',
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Selecione uma formulação para carregar todos os dados do cenário.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.muted,
                        ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: formulations.isEmpty
                        ? const Center(
                            child: Text('Nenhuma formulação salva.'),
                          )
                        : ListView.builder(
                            itemCount: groupedFormulations().length,
                            itemBuilder: (context, index) {
                              final groups = groupedFormulations();
                              final client = groups.keys.elementAt(index);
                              final clientFormulations = groups[client]!;
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ExpansionTile(
                                  leading: const Icon(Icons.folder_outlined),
                                  title: Text(client),
                                  subtitle: Text(
                                    '${clientFormulations.length} formulação${clientFormulations.length == 1 ? '' : 'ões'}',
                                  ),
                                  children:
                                      clientFormulations.map((formulation) {
                                    return ListTile(
                                      contentPadding: const EdgeInsets.only(
                                        left: 24,
                                        right: 12,
                                      ),
                                      leading: const Icon(
                                        Icons.pie_chart_outline,
                                      ),
                                      title: Text(formulation.name),
                                      subtitle: Text(
                                        'Salva em ${_formatSavedDate(formulation.updatedAt)}',
                                      ),
                                      onTap: () => Navigator.of(dialogContext)
                                          .pop(formulation),
                                      trailing: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            tooltip:
                                                'Duplicar ${formulation.name}',
                                            icon: const Icon(
                                              Icons.content_copy_outlined,
                                            ),
                                            onPressed: () async {
                                              final name =
                                                  await _duplicateNameDialog(
                                                dialogContext,
                                                formulation.name,
                                              );
                                              if (name == null) return;
                                              await _formulationRepository
                                                  .duplicate(
                                                id: formulation.id,
                                                name: name,
                                              );
                                              if (dialogContext.mounted) {
                                                Navigator.of(dialogContext)
                                                    .pop();
                                              }
                                            },
                                          ),
                                          IconButton(
                                            tooltip:
                                                'Excluir ${formulation.name}',
                                            icon: const Icon(
                                              Icons.delete_outline,
                                            ),
                                            onPressed: () async {
                                              final confirmed =
                                                  await _confirmDeleteFormulation(
                                                dialogContext,
                                                formulation.name,
                                              );
                                              if (!confirmed) return;
                                              await _formulationRepository
                                                  .delete(formulation.id);
                                              formulations =
                                                  await _formulationRepository
                                                      .list();
                                              if (dialogContext.mounted) {
                                                setDialogState(() {});
                                              }
                                            },
                                          ),
                                        ],
                                      ),
                                    );
                                  }).toList(growable: false),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (selected == null || !mounted) return;

    _applyFormulationProfile(selected.payload);
    _calculate(showValidationError: false);
    setState(() {
      _loadedClientName = selected.clientName;
      _loadedFormulationId = selected.id;
      _loadedFormulationName = selected.name;
      _feedbackMessage = 'Formulação "${selected.name}" carregada.';
      _feedbackIsError = false;
    });
    unawaited(_persistProfile());
  }

  Future<String?> _duplicateNameDialog(
    BuildContext context,
    String originalName,
  ) async {
    final controller = TextEditingController(text: '$originalName (cópia)');
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Duplicar formulação'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Nome da cópia'),
          onSubmitted: (value) => Navigator.of(dialogContext).pop(value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: const Text('Duplicar'),
          ),
        ],
      ),
    );
    controller.dispose();
    final trimmedName = name?.trim();
    return trimmedName == null || trimmedName.isEmpty ? null : trimmedName;
  }

  Future<bool> _confirmDeleteFormulation(
    BuildContext context,
    String name,
  ) async {
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Excluir formulação?'),
            content: Text(
              'A formulação "$name" será removida permanentemente.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Excluir'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Map<String, Object?> _buildFormulationProfile() => {
        'entrada': _buildEntradaProfile(),
        'parameters': {
          for (final entry in _parameterControllers.entries)
            entry.key: entry.value.text,
        },
        'formulationFoodKeys': _formulationFoodKeys.toList(growable: false),
        'mixerFoodKeys': _effectiveMixerFoodKeys.toList(growable: false),
        'legacyMixerFoodKeys': _mixerFoodKeys.toList(growable: false),
        'mixerFormulationStage': _mixerFormulationStage,
      };

  void _applyFormulationProfile(Map<String, Object?> profile) {
    final entrada = profile['entrada'];
    final parameters = profile['parameters'];
    final formulationFoodKeys = profile['formulationFoodKeys'];
    if (entrada is Map<String, dynamic>) {
      _applyEntradaProfile(entrada);
    }
    if (parameters is Map<String, dynamic>) {
      _applyParameters(parameters);
    }
    _applyMixerSelectedStage(
      profile['mixerFormulationStage'] ?? profile['mixerSelectedStage'],
    );
    _formulationFoodKeys.clear();
    if (formulationFoodKeys is List) {
      final catalogKeys = _editableFoods.map((food) => food.key).toSet();
      _formulationFoodKeys.addAll(
        formulationFoodKeys.whereType<String>().where(catalogKeys.contains),
      );
    }
    _setMixerFoodKeys(
      profile['legacyMixerFoodKeys'] ?? profile['mixerFoodKeys'],
    );
    if (!_hasBatchValues(_mixerFormulationStage)) {
      _syncBatchFromFormulation();
    }
  }

  void _applyMixerSelectedStage(Object? value) {
    final stage = value is num ? value.toInt() : int.tryParse('$value');
    if (stage != null && stage >= 1 && stage <= 3) {
      _mixerFormulationStage = stage;
    }
  }

  String _formatSavedDate(DateTime value) {
    String two(int number) => number.toString().padLeft(2, '0');
    return '${two(value.day)}/${two(value.month)}/${value.year} '
        '${two(value.hour)}:${two(value.minute)}';
  }

  Future<void> _exportPdf() async {
    final result = _result;
    if (result == null || result.snapshot.formulation.foodRows.isEmpty) {
      return;
    }

    setState(() => _exportingPdf = true);
    try {
      final now = DateTime.now();
      final bytes = await _pdfReport.generate(
        inputs: result.inputs as NutritionInputs,
        snapshot: result.snapshot,
        foodNames: _foodNames,
        foodCategories: {
          for (final food in _editableFoods) food.key: food.category,
        },
        customColumns: List.unmodifiable(_customFoodColumns),
        generatedAt: now,
      );
      final fileName = _pdfFileName(
        now,
        clientName: _loadedClientName,
        formulationName: _loadedFormulationName,
      );
      final location = await getSaveLocation(
        suggestedName: fileName,
        acceptedTypeGroups: const [
          XTypeGroup(label: 'Documento PDF', extensions: ['pdf']),
        ],
      );
      if (location == null) {
        return;
      }
      final savePath = Platform.isLinux
          ? '${File(location.path).parent.path}${Platform.pathSeparator}$fileName'
          : location.path;

      await XFile.fromData(
        bytes,
        mimeType: 'application/pdf',
        name: fileName,
      ).saveTo(savePath);

      await _generatedReportStore.add(fileName: fileName, path: savePath);

      if (mounted) {
        setState(() {
          _feedbackMessage = 'Relatório PDF salvo com sucesso.';
          _feedbackIsError = false;
        });
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _feedbackMessage = 'Não foi possível gerar o PDF: $error';
          _feedbackIsError = true;
        });
      }
    } finally {
      if (mounted) {
        setState(() => _exportingPdf = false);
      }
    }
  }

  String _pdfFileName(
    DateTime value, {
    String? clientName,
    String? formulationName,
  }) {
    String two(int number) => number.toString().padLeft(2, '0');
    final parts = [clientName, formulationName]
        .whereType<String>()
        .map((name) => name.trim())
        .where((name) => name.isNotEmpty && name != 'Sem cliente')
        .map((name) => _sanitizeFileNamePart(name))
        .where((name) => name.isNotEmpty)
        .toList(growable: false);
    final namePart = parts.isEmpty ? '' : '${parts.join('_')}_';
    return 'relatorio_nutribovinos_$namePart${value.year}${two(value.month)}'
        '${two(value.day)}_${two(value.hour)}${two(value.minute)}.pdf';
  }

  String _sanitizeFileNamePart(String value) {
    final sanitized = value
        .replaceAll(RegExp(r'[<>:"/\\|?*]'), '_')
        .replaceAll(RegExp(r'\s+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^[_ .]+|[_ .]+$'), '');
    return sanitized.isEmpty ? 'formulacao' : sanitized;
  }

  void _calculate({bool showValidationError = true}) {
    _calculationDebounce?.cancel();
    final input = _buildInputs(showValidationError: showValidationError);

    if (input == null) {
      return;
    }

    _nutritionController.calculate(input);
    setState(() {
      _feedbackMessage = null;
      _feedbackIsError = false;
    });
  }

  Future<void> _saveProfile() async {
    final input = _buildInputs();

    if (input == null) {
      return;
    }

    await _persistProfile();

    if (!mounted) {
      return;
    }

    setState(() {
      _feedbackMessage = 'ConfiguraÃ§Ã£o salva neste computador.';
      _feedbackIsError = false;
    });
  }

  Future<void> _persistProfile({bool showFeedback = false}) async {
    await _store.saveProfile({
      'entrada': _buildEntradaProfile(),
      'parameters': _buildParameters(),
      'formulationFoodKeys': _formulationFoodKeys.toList(growable: false),
      'mixerFoodKeys': _effectiveMixerFoodKeys.toList(growable: false),
      'mixerFormulationStage': _mixerFormulationStage,
      'loadedFormulationId': _loadedFormulationId,
      'loadedClientName': _loadedClientName,
      'loadedFormulationName': _loadedFormulationName,
      'customFoodColumns':
          _customFoodColumns.map((column) => column.toJson()).toList(),
      'customFoodValues': _buildCustomFoodValues(),
    });

    if (!showFeedback || !mounted) {
      return;
    }

    setState(() {
      _feedbackMessage = 'Configuração salva neste computador.';
      _feedbackIsError = false;
    });
  }

  Future<void> _loadProfile() async {
    _restoringProfile = true;
    final profile = await _store.loadProfile();
    final entrada = profile['entrada'];
    final parameters = profile['parameters'];
    final formulationFoodKeys = profile['formulationFoodKeys'];
    final mixerFoodKeys = profile['mixerFoodKeys'];

    _applyCustomFoodColumns(profile);
    for (final food in _editableFoods) {
      _initializeFoodControllers(food);
    }
    _applyCustomFoodValues(profile);
    _refreshFoodsTab();

    if (entrada is Map<String, dynamic>) {
      _applyEntradaProfile(entrada);
    }

    if (parameters is Map<String, dynamic>) {
      _applyParameters(parameters);
    }
    _applyMixerSelectedStage(
      profile['mixerFormulationStage'] ??
          profile['mixerSelectedStage'] ??
          (parameters is Map<String, dynamic>
              ? parameters['mixerFormulationStage'] ??
                  parameters['mixerSelectedStage']
              : null),
    );

    _formulationFoodKeys.clear();
    _loadedFormulationId = int.tryParse(
      profile['loadedFormulationId']?.toString() ?? '',
    );
    _loadedClientName = profile['loadedClientName']?.toString();
    _loadedFormulationName = profile['loadedFormulationName']?.toString();
    if (formulationFoodKeys is List) {
      final catalogKeys = _editableFoods.map((food) => food.key).toSet();
      _formulationFoodKeys.addAll(
        formulationFoodKeys.whereType<String>().where(catalogKeys.contains),
      );
    } else if (parameters is Map<String, dynamic>) {
      for (final food in _editableFoods) {
        final value = parameters['${food.key}DietDryMatter'];
        final parsed = _optionalDecimal(value?.toString() ?? '');
        if (parsed != null && parsed > 0) {
          _formulationFoodKeys.add(food.key);
        }
      }
    }
    _setMixerFoodKeys(
      profile['legacyMixerFoodKeys'] ?? mixerFoodKeys,
    );
    await _restoreSavedFormulationMetadata(formulationFoodKeys);
    _restoringProfile = false;
    if (_loadedFormulationId != null) {
      unawaited(_persistProfile());
    }
    if (!_hasBatchValues(_mixerFormulationStage)) {
      _syncBatchFromFormulation();
    }

    if (!mounted) {
      return;
    }

    _calculate();
    setState(() {
      _feedbackMessage = profile.isEmpty
          ? 'Nenhuma configuração local encontrada.'
          : 'Configuração local carregada.';
      _feedbackIsError = profile.isEmpty;
    });
  }

  Future<void> _restoreSavedFormulationMetadata(Object? rawFoodKeys) async {
    try {
      final formulations = await _formulationRepository.list();
      SavedFormulation? match;
      if (_loadedFormulationId != null) {
        for (final formulation in formulations) {
          if (formulation.id == _loadedFormulationId) {
            match = formulation;
            break;
          }
        }
      }

      if (match == null && rawFoodKeys is List) {
        final currentKeys = rawFoodKeys.whereType<String>().toSet();
        if (currentKeys.isNotEmpty) {
          for (final formulation in formulations) {
            final savedKeys = formulation.payload['formulationFoodKeys'];
            if (savedKeys is List &&
                savedKeys.whereType<String>().toSet().length ==
                    currentKeys.length &&
                savedKeys
                    .whereType<String>()
                    .toSet()
                    .containsAll(currentKeys)) {
              match = formulation;
              break;
            }
          }
        }
      }

      if (match != null) {
        _loadedFormulationId = match.id;
        _loadedClientName = match.clientName;
        _loadedFormulationName = match.name;
      }
    } on Object {
      // A local profile must remain usable even if the saved-formulation
      // database is temporarily unavailable.
    }
  }

  bool _hasBatchValues(int stage) {
    return _formulationFoodKeys.any((foodKey) {
      final value = _optionalDecimal(
        _controller('${foodKey}Mixer${stage}BatchKg').text,
      );
      return value != null && value > 0;
    });
  }

  void _resetDefaults() {
    // Defaults represent a new scenario. Do not keep the identity of the
    // previously loaded formulation, otherwise saving after a reset updates
    // that formulation instead of creating a new one.
    _loadedFormulationId = null;
    _loadedClientName = null;
    _loadedFormulationName = null;
    _nutritionController
      ..setBreed(NutritionBreed.zebuino)
      ..setPurpose(NutritionPurpose.corte)
      ..setCategory(NutritionCategory.maleNotCastrated)
      ..setProductionSystem(NutritionProductionSystem.pasture)
      ..setDietStage(true);
    _initialWeightController.text = '400';
    _finalWeightController.text = '550';
    _dailyGainController.text = '1,3';
    _consumptionAdjustmentController.text = '5';
    _carcassYieldController.text = '53';
    _leanPriceController.text = '360';
    _fatPriceController.text = '340';
    _operationalCostController.text = '2,5';
    _controller('mixer1CapacityKg').text = '800';
    _controller('mixer2CapacityKg').text = '1000';
    _controller('mixer3CapacityKg').text = '1000';
    _mixerFormulationStage = 1;
    _formulationFoodKeys.clear();
    _mixerFoodKeys.clear();
    for (final food in _editableFoods) {
      _controller('${food.key}Price').text = food.price;
      _controller('${food.key}DryMatter').text = food.dryMatterPct;
      _controller('${food.key}DietDryMatter').text = '';
      _controller('${food.key}Tdn').text = food.tdnPct;
      _controller('${food.key}Protein').text = food.proteinPct;
      _controller('${food.key}NnpEquivalentProtein').text =
          food.nnpEquivalentProteinGKg;
      _controller('${food.key}RumenProtein').text = food.rumenProteinPct;
      _controller('${food.key}Fiber').text = food.fiberPct;
      _controller('${food.key}EffectiveFiber').text = food.effectiveFiberPct;
      _controller('${food.key}EtherExtract').text = food.etherExtractPct;
      _controller('${food.key}Calcium').text = food.calciumGKg;
      _controller('${food.key}Phosphorus').text = food.phosphorusGKg;
      _controller('${food.key}Potassium').text = food.potassiumGKg;
      _controller('${food.key}Sulfur').text = food.sulfurGKg;
      _controller('${food.key}Sodium').text = food.sodiumGKg;
      _controller('${food.key}Magnesium').text = food.magnesiumGKg;
      _controller('${food.key}Cobalt').text = food.cobaltMgKg;
      _controller('${food.key}Copper').text = food.copperMgKg;
      _controller('${food.key}Iodine').text = food.iodineMgKg;
      _controller('${food.key}Manganese').text = food.manganeseMgKg;
      _controller('${food.key}Selenium').text = food.seleniumMgKg;
      _controller('${food.key}Zinc').text = food.zincMgKg;
      _controller('${food.key}Chromium').text = food.chromiumMgKg;
      _controller('${food.key}Monensin').text = food.monensinMgKg;
      _controller('${food.key}Virginiamycin').text = food.virginiamycinMgKg;
      _controller('${food.key}Salinomycin').text = food.salinomycinMgKg;
      _controller('${food.key}Starch').text = food.starchPct;
      _controller('${food.key}VitaminA').text = food.vitaminAUiKg;
      _controller('${food.key}Mixer1DailyKg').text = '';
      _controller('${food.key}Mixer2DailyKg').text = '';
      _controller('${food.key}Mixer3DailyKg').text = '';
      _controller('${food.key}Mixer1BatchKg').text = '';
      _controller('${food.key}Mixer2BatchKg').text = '';
      _controller('${food.key}Mixer3BatchKg').text = '';
      for (final column in _customFoodColumns) {
        _controller(_customFoodControllerKey(food.key, column.key)).text =
            food.customValues[column.key] ?? '';
      }
    }
    _calculate();
    setState(() {
      _feedbackMessage = 'Padrões restaurados.';
      _feedbackIsError = false;
    });
  }

  NutritionInputs? _buildInputs({bool showValidationError = true}) {
    final initialWeightKg = _requiredDecimal(_initialWeightController.text);
    final finalWeightKg = _requiredDecimal(_finalWeightController.text);
    final dailyGainKg = _requiredDecimal(_dailyGainController.text);
    final consumptionAdjustmentPct =
        _optionalPercent(_consumptionAdjustmentController.text) ?? 0;
    final carcassYieldPct = _requiredDecimal(_carcassYieldController.text);
    final boiMagroPrice = _requiredDecimal(_leanPriceController.text);
    final boiGordoPrice = _requiredDecimal(_fatPriceController.text);
    final operationalCostPerDay =
        _requiredDecimal(_operationalCostController.text);

    if ([
      initialWeightKg,
      finalWeightKg,
      dailyGainKg,
      carcassYieldPct,
      boiMagroPrice,
      boiGordoPrice,
      operationalCostPerDay,
    ].contains(null)) {
      if (showValidationError) {
        setState(() {
          _feedbackMessage = 'Confira os campos numéricos.';
          _feedbackIsError = true;
        });
      }
      return null;
    }

    return NutritionInputs(
      breed: _breed,
      purpose: _purpose,
      category: _category,
      productionSystem: _productionSystem,
      initialWeightKg: initialWeightKg!,
      finalWeightKg: finalWeightKg!,
      dailyGainKg: dailyGainKg!,
      consumptionAdjustmentPct: consumptionAdjustmentPct,
      carcassYieldPct: carcassYieldPct!,
      boiMagroPrice: boiMagroPrice!,
      boiGordoPrice: boiGordoPrice!,
      operationalCostPerDay: operationalCostPerDay!,
      parameters: _buildParameters(),
    );
  }

  Map<String, Object?> _buildParameters() {
    final parameters = <String, Object?>{
      'mixer1CapacityKg':
          _optionalDecimal(_controller('mixer1CapacityKg').text) ?? 0,
      'mixer2CapacityKg':
          _optionalDecimal(_controller('mixer2CapacityKg').text) ?? 0,
      'mixer3CapacityKg':
          _optionalDecimal(_controller('mixer3CapacityKg').text) ?? 0,
      'mixerFoodKeys': _effectiveMixerFoodKeys.toList(growable: false),
      'legacyMixerFoodKeys': _mixerFoodKeys.toList(growable: false),
      'customFoodValues': _buildCustomFoodValues(),
    };

    for (final food in _editableFoods) {
      parameters['${food.key}Price'] =
          _optionalDecimal(_controller('${food.key}Price').text) ?? 0;
      parameters['${food.key}DryMatter'] =
          _optionalPercent(_controller('${food.key}DryMatter').text) ?? 0;
      parameters['${food.key}DietDryMatter'] =
          _formulationFoodKeys.contains(food.key)
              ? _optionalPercent(
                    _controller('${food.key}DietDryMatter').text,
                  ) ??
                  0
              : 0;
      for (final suffix in percentCompositionSuffixes) {
        parameters['${food.key}$suffix'] =
            _optionalPercent(_controller('${food.key}$suffix').text) ?? 0;
      }
      for (final suffix in directCompositionSuffixes) {
        parameters['${food.key}$suffix'] =
            _optionalDecimal(_controller('${food.key}$suffix').text) ?? 0;
      }
      for (var stage = 1; stage <= 3; stage += 1) {
        parameters['${food.key}Mixer${stage}DailyKg'] = _optionalDecimal(
                _controller('${food.key}Mixer${stage}DailyKg').text) ??
            0;
        parameters['${food.key}Mixer${stage}BatchKg'] = _optionalDecimal(
                _controller('${food.key}Mixer${stage}BatchKg').text) ??
            0;
      }
    }

    parameters['foodKeys'] =
        _editableFoods.map((food) => food.key).toList(growable: false);

    return parameters;
  }

  Map<String, String> get _foodNames => {
        for (final food in _editableFoods) food.key: food.name,
      };

  Map<String, Object?> _buildEntradaProfile() {
    return {
      'breed': _breed.name,
      'purpose': _purpose.name,
      'category': _category.name,
      'productionSystem': _productionSystem.name,
      'dietStage': _isFinalDiet ? 'final' : 'adaptation',
      'initialWeightKg': _initialWeightController.text,
      'finalWeightKg': _finalWeightController.text,
      'dailyGainKg': _dailyGainController.text,
      'consumptionAdjustmentPct': _consumptionAdjustmentController.text,
      'carcassYieldPct': _carcassYieldController.text,
      'boiMagroPrice': _leanPriceController.text,
      'boiGordoPrice': _fatPriceController.text,
      'operationalCostPerDay': _operationalCostController.text,
    };
  }

  void _applyEntradaProfile(Map<String, dynamic> entrada) {
    final breed = _enumByName(NutritionBreed.values, entrada['breed']);
    final purpose = _enumByName(NutritionPurpose.values, entrada['purpose']);
    final category = _enumByName(NutritionCategory.values, entrada['category']);
    final productionSystem = _enumByName(
      NutritionProductionSystem.values,
      entrada['productionSystem'],
    );
    if (breed != null) _nutritionController.setBreed(breed);
    if (purpose != null) _nutritionController.setPurpose(purpose);
    if (category != null) _nutritionController.setCategory(category);
    if (productionSystem != null) {
      _nutritionController.setProductionSystem(productionSystem);
    }
    _nutritionController.setDietStage(entrada['dietStage'] != 'adaptation');
    _setText(_initialWeightController, entrada['initialWeightKg']);
    _setText(_finalWeightController, entrada['finalWeightKg']);
    _setText(_dailyGainController, entrada['dailyGainKg']);
    _setText(
      _consumptionAdjustmentController,
      entrada['consumptionAdjustmentPct'],
    );
    _setText(_carcassYieldController, entrada['carcassYieldPct']);
    _setText(_leanPriceController, entrada['boiMagroPrice']);
    _setText(_fatPriceController, entrada['boiGordoPrice']);
    _setText(_operationalCostController, entrada['operationalCostPerDay']);
  }

  void _applyParameters(Map<String, dynamic> parameters) {
    for (final entry in parameters.entries) {
      if (entry.key == 'mixerFoodKeys' ||
          entry.key == 'legacyMixerFoodKeys' ||
          entry.key == 'foodKeys') {
        continue;
      }
      final value = entry.value is num && _isPercentParameter(entry.key)
          ? (entry.value as num).toDouble() * 100
          : entry.value;
      _controller(entry.key).text = _profileText(value);
    }
  }

  bool _isPercentParameter(String key) {
    return key.endsWith('DryMatter') ||
        percentCompositionSuffixes.any(key.endsWith);
  }

  T? _enumByName<T extends Enum>(List<T> values, Object? name) {
    for (final value in values) {
      if (value.name == name) {
        return value;
      }
    }

    return null;
  }

  void _setText(TextEditingController controller, Object? value) {
    if (value != null) {
      controller.text = _profileText(value);
    }
  }

  String _profileText(Object? value) {
    if (value == null) {
      return '';
    }

    return value.toString().replaceAll('.', ',');
  }

  double? _requiredDecimal(String value) {
    final parsed = _formatter.parseDecimal(value);

    return parsed != null && parsed >= 0 ? parsed : null;
  }

  double? _optionalDecimal(String value) {
    if (value.trim().isEmpty) {
      return null;
    }

    return _formatter.parseDecimal(value);
  }

  double? _optionalPercent(String value) {
    if (value.trim().isEmpty) {
      return null;
    }

    return _formatter.parsePercent(value);
  }

  static double? _number(Object? value) {
    return value is num ? value.toDouble() : null;
  }
}
