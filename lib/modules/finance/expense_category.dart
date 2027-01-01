class ExpenseCategory {
  final String name;

  const ExpenseCategory({required this.name});

  Map<String, dynamic> toJson() => {'name': name};

  factory ExpenseCategory.fromJson(Map<String, dynamic> json) {
    final name = json['name'];
    if (name is! String || name.trim().isEmpty) {
      throw const FormatException('Categoria de despesa inválida.');
    }
    return ExpenseCategory(name: name.trim());
  }
}
