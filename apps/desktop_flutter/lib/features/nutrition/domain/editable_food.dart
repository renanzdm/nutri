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
