enum FinancialMacro {
  essential,
  nonEssential;

  String get label => switch (this) {
    FinancialMacro.essential => 'Essencial - dinheiro dos meus pais',
    FinancialMacro.nonEssential => 'Não essencial - meu dinheiro',
  };

  String get storageValue => switch (this) {
    FinancialMacro.essential => 'essential',
    FinancialMacro.nonEssential => 'nonEssential',
  };

  static FinancialMacro fromStorageValue(Object? value) {
    return switch (value) {
      'essential' => FinancialMacro.essential,
      'nonEssential' => FinancialMacro.nonEssential,
      _ => throw const FormatException('Classificação financeira inválida.'),
    };
  }
}

class FinancialRecord {
  final String id;
  final int value;
  final FinancialMacro macro;
  final String? category;
  final DateTime date;

  const FinancialRecord({
    required this.id,
    required this.value,
    required this.macro,
    required this.category,
    required this.date,
  });

  bool get isIncome => value > 0;

  Map<String, dynamic> toJson() => {
    'id': id,
    'value': value,
    'macro': macro.storageValue,
    'category': category,
    'date': date.toIso8601String(),
  };

  factory FinancialRecord.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final value = json['value'];
    final category = json['category'];
    final date = json['date'];
    if (id is! String || id.isEmpty || value is! int || value == 0) {
      throw const FormatException('Lançamento financeiro inválido.');
    }
    if (category != null && category is! String) {
      throw const FormatException('Categoria financeira inválida.');
    }
    if (date is! String) {
      throw const FormatException('Data do lançamento inválida.');
    }

    return FinancialRecord(
      id: id,
      value: value,
      macro: FinancialMacro.fromStorageValue(json['macro']),
      category: category as String?,
      date: DateTime.parse(date),
    );
  }
}
