import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'expense_category.dart';
import 'financial_record.dart';

class FinanceRepository {
  static const String recordsKey = 'financial_records_key';
  static const String categoriesKey = 'expense_categories_key';

  Future<List<FinancialRecord>> getRecords() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(recordsKey);
    if (stored == null) return [];
    final decoded = jsonDecode(stored);
    if (decoded is! List) {
      throw const FormatException('A lista de lançamentos está inválida.');
    }
    return decoded.map((item) {
      if (item is! Map) {
        throw const FormatException('Lançamento financeiro inválido.');
      }
      return FinancialRecord.fromJson(Map<String, dynamic>.from(item));
    }).toList();
  }

  Future<List<ExpenseCategory>> getCategories() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(categoriesKey);
    if (stored == null) return [];
    final decoded = jsonDecode(stored);
    if (decoded is! List) {
      throw const FormatException('A lista de categorias está inválida.');
    }
    return decoded.map((item) {
      if (item is! Map) {
        throw const FormatException('Categoria de despesa inválida.');
      }
      return ExpenseCategory.fromJson(Map<String, dynamic>.from(item));
    }).toList();
  }

  Future<void> saveRecord(FinancialRecord record) async {
    final records = await getRecords();
    final index = records.indexWhere((item) => item.id == record.id);
    if (index == -1) {
      records.add(record);
    } else {
      records[index] = record;
    }
    await _saveRecords(records);
  }

  Future<void> deleteRecord(String id) async {
    final records = await getRecords();
    records.removeWhere((record) => record.id == id);
    await _saveRecords(records);
  }

  Future<void> addCategory(String name) async {
    final normalizedName = name.trim();
    if (normalizedName.isEmpty) {
      throw const FormatException('Informe o nome da categoria.');
    }
    final categories = await getCategories();
    if (categories.any(
      (category) => category.name.toLowerCase() == normalizedName.toLowerCase(),
    )) {
      throw const FormatException('Essa categoria já foi adicionada.');
    }
    categories.add(ExpenseCategory(name: normalizedName));
    await _saveCategories(categories);
  }

  Future<void> replaceAll({
    required List<FinancialRecord> records,
    required List<ExpenseCategory> categories,
  }) async {
    await _saveRecords(records);
    await _saveCategories(categories);
  }

  Future<void> _saveRecords(List<FinancialRecord> records) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = await prefs.setString(
      recordsKey,
      jsonEncode(records.map((record) => record.toJson()).toList()),
    );
    if (!saved) throw Exception('Não foi possível salvar os lançamentos.');
  }

  Future<void> _saveCategories(List<ExpenseCategory> categories) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = await prefs.setString(
      categoriesKey,
      jsonEncode(categories.map((category) => category.toJson()).toList()),
    );
    if (!saved) throw Exception('Não foi possível salvar as categorias.');
  }
}
