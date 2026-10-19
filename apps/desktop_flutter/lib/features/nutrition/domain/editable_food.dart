class FoodCustomColumn {
  const FoodCustomColumn({
    required this.key,
    required this.name,
    this.unit = '',
  });

  factory FoodCustomColumn.fromJson(Map<String, Object?> json) {
    return FoodCustomColumn(
      key: json['key']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      unit: json['unit']?.toString() ?? '',
    );
  }

  final String key;
  final String name;
  final String unit;

  String get header => unit.trim().isEmpty ? name : '$name (${unit.trim()})';

  Map<String, Object?> toJson() => {
        'key': key,
        'name': name,
        'unit': unit,
      };
}

class EditableFood {
  const EditableFood({
    required this.key,
    required this.name,
    required this.category,
    required this.price,
    required this.dryMatterPct,
    required this.dietPct,
    this.mixer1DailyKg = '',
    this.mixer2DailyKg = '',
    this.mixer3DailyKg = '',
    this.tdnPct = '0',
    this.proteinPct = '0',
    this.nnpEquivalentProteinGKg = '0',
    this.rumenProteinPct = '0',
    this.fiberPct = '0',
    this.effectiveFiberPct = '0',
    this.etherExtractPct = '0',
    this.calciumGKg = '0',
    this.phosphorusGKg = '0',
    this.potassiumGKg = '0',
    this.sulfurGKg = '0',
    this.sodiumGKg = '0',
    this.magnesiumGKg = '0',
    this.cobaltMgKg = '0',
    this.copperMgKg = '0',
    this.iodineMgKg = '0',
    this.manganeseMgKg = '0',
    this.seleniumMgKg = '0',
    this.zincMgKg = '0',
    this.chromiumMgKg = '0',
    this.monensinMgKg = '0',
    this.virginiamycinMgKg = '0',
    this.salinomycinMgKg = '0',
    this.starchPct = '0',
    this.vitaminAUiKg = '0',
    this.customValues = const {},
  });

  factory EditableFood.fromJson(Map<String, Object?> json) {
    String value(String key, [String fallback = '0']) {
      final raw = json[key];
      return raw == null ? fallback : raw.toString();
    }

    return EditableFood(
      key: value('key', ''),
      name: value('name', ''),
      category: value('category', ''),
      price: value('price', ''),
      dryMatterPct: value('dryMatterPct', ''),
      dietPct: value('dietPct', ''),
      mixer1DailyKg: value('mixer1DailyKg', ''),
      mixer2DailyKg: value('mixer2DailyKg', ''),
      mixer3DailyKg: value('mixer3DailyKg', ''),
      tdnPct: value('tdnPct'),
      proteinPct: value('proteinPct'),
      nnpEquivalentProteinGKg: value('nnpEquivalentProteinGKg'),
      rumenProteinPct: value('rumenProteinPct'),
      fiberPct: value('fiberPct'),
      effectiveFiberPct: value('effectiveFiberPct'),
      etherExtractPct: value('etherExtractPct'),
      calciumGKg: value('calciumGKg'),
      phosphorusGKg: value('phosphorusGKg'),
      potassiumGKg: value('potassiumGKg'),
      sulfurGKg: value('sulfurGKg'),
      sodiumGKg: value('sodiumGKg'),
      magnesiumGKg: value('magnesiumGKg'),
      cobaltMgKg: value('cobaltMgKg'),
      copperMgKg: value('copperMgKg'),
      iodineMgKg: value('iodineMgKg'),
      manganeseMgKg: value('manganeseMgKg'),
      seleniumMgKg: value('seleniumMgKg'),
      zincMgKg: value('zincMgKg'),
      chromiumMgKg: value('chromiumMgKg'),
      monensinMgKg: value('monensinMgKg'),
      virginiamycinMgKg: value('virginiamycinMgKg'),
      salinomycinMgKg: value('salinomycinMgKg'),
      starchPct: value('starchPct'),
      vitaminAUiKg: value('vitaminAUiKg'),
      customValues: _customValues(json['customValues']),
    );
  }

  static Map<String, String> _customValues(Object? raw) {
    if (raw is! Map) {
      return const {};
    }
    return raw.map(
      (key, value) => MapEntry(key.toString(), value?.toString() ?? ''),
    );
  }

  final String key;
  final String name;
  final String category;
  final String price;
  final String dryMatterPct;
  final String dietPct;
  final String mixer1DailyKg;
  final String mixer2DailyKg;
  final String mixer3DailyKg;
  final String tdnPct;
  final String proteinPct;
  final String nnpEquivalentProteinGKg;
  final String rumenProteinPct;
  final String fiberPct;
  final String effectiveFiberPct;
  final String etherExtractPct;
  final String calciumGKg;
  final String phosphorusGKg;
  final String potassiumGKg;
  final String sulfurGKg;
  final String sodiumGKg;
  final String magnesiumGKg;
  final String cobaltMgKg;
  final String copperMgKg;
  final String iodineMgKg;
  final String manganeseMgKg;
  final String seleniumMgKg;
  final String zincMgKg;
  final String chromiumMgKg;
  final String monensinMgKg;
  final String virginiamycinMgKg;
  final String salinomycinMgKg;
  final String starchPct;
  final String vitaminAUiKg;
  final Map<String, String> customValues;

  Map<String, Object?> toJson() => {
        'key': key,
        'name': name,
        'category': category,
        'price': price,
        'dryMatterPct': dryMatterPct,
        'dietPct': dietPct,
        'mixer1DailyKg': mixer1DailyKg,
        'mixer2DailyKg': mixer2DailyKg,
        'mixer3DailyKg': mixer3DailyKg,
        'tdnPct': tdnPct,
        'proteinPct': proteinPct,
        'nnpEquivalentProteinGKg': nnpEquivalentProteinGKg,
        'rumenProteinPct': rumenProteinPct,
        'fiberPct': fiberPct,
        'effectiveFiberPct': effectiveFiberPct,
        'etherExtractPct': etherExtractPct,
        'calciumGKg': calciumGKg,
        'phosphorusGKg': phosphorusGKg,
        'potassiumGKg': potassiumGKg,
        'sulfurGKg': sulfurGKg,
        'sodiumGKg': sodiumGKg,
        'magnesiumGKg': magnesiumGKg,
        'cobaltMgKg': cobaltMgKg,
        'copperMgKg': copperMgKg,
        'iodineMgKg': iodineMgKg,
        'manganeseMgKg': manganeseMgKg,
        'seleniumMgKg': seleniumMgKg,
        'zincMgKg': zincMgKg,
        'chromiumMgKg': chromiumMgKg,
        'monensinMgKg': monensinMgKg,
        'virginiamycinMgKg': virginiamycinMgKg,
        'salinomycinMgKg': salinomycinMgKg,
        'starchPct': starchPct,
        'vitaminAUiKg': vitaminAUiKg,
        'customValues': customValues,
      };
}

const percentCompositionSuffixes = [
  'Tdn',
  'Protein',
  'RumenProtein',
  'Fiber',
  'EffectiveFiber',
  'EtherExtract',
  'Starch',
];

const directCompositionSuffixes = [
  'NnpEquivalentProtein',
  'Calcium',
  'Phosphorus',
  'Potassium',
  'Sulfur',
  'Sodium',
  'Magnesium',
  'Cobalt',
  'Copper',
  'Iodine',
  'Manganese',
  'Selenium',
  'Zinc',
  'Chromium',
  'Monensin',
  'Virginiamycin',
  'Salinomycin',
  'VitaminA',
];
