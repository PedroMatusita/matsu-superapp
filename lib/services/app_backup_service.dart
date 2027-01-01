import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../modules/finance/expense_category.dart';
import '../modules/finance/finance_repository.dart';
import '../modules/finance/financial_record.dart';
import '../modules/notes/note.dart';
import '../modules/notes/note_repo.dart';

class AppBackupData {
  final List<Note> notes;
  final List<FinancialRecord> records;
  final List<ExpenseCategory> categories;

  const AppBackupData({
    required this.notes,
    required this.records,
    required this.categories,
  });
}

class AppBackupService {
  static const String formatName = 'super_app_backup';
  static const int currentVersion = 2;

  final NotesRepository notesRepository;
  final FinanceRepository financeRepository;

  const AppBackupService({
    required this.notesRepository,
    required this.financeRepository,
  });

  Future<String> createBackupJson() async {
    final notes = await notesRepository.getNotes();
    final records = await financeRepository.getRecords();
    final categories = await financeRepository.getCategories();
    return jsonEncode({
      'format': formatName,
      'version': currentVersion,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'notes': notes.map((note) => note.toJson()).toList(),
      'records': records.map((record) => record.toJson()).toList(),
      'categories': categories.map((category) => category.toJson()).toList(),
    });
  }

  AppBackupData parseBackup(String content) {
    final decoded = jsonDecode(content);
    final version = decoded is Map<String, dynamic> ? decoded['version'] : null;
    if (decoded is! Map<String, dynamic> ||
        decoded['format'] != formatName ||
        version is! int ||
        version < 1 ||
        version > currentVersion) {
      throw const FormatException(
        'O arquivo não é um backup compatível do Super App.',
      );
    }

    final notes = _parseList<Note>(
      decoded['notes'],
      (json) => Note.fromJson(json),
      'notas',
    );
    final records = _parseList<FinancialRecord>(
      decoded['records'],
      (json) => FinancialRecord.fromJson(json),
      'lançamentos',
    );
    final categories = _parseList<ExpenseCategory>(
      decoded['categories'],
      (json) => ExpenseCategory.fromJson(json),
      'categorias',
    );

    _ensureUnique(notes.map((note) => note.id), 'notas');
    _ensureUnique(records.map((record) => record.id), 'lançamentos');
    _ensureUnique(
      categories.map((category) => category.name.toLowerCase()),
      'categorias',
    );
    final categoryNames = categories.map((category) => category.name).toSet();
    if (records.any(
      (record) =>
          record.category != null && !categoryNames.contains(record.category),
    )) {
      throw const FormatException(
        'O backup contém lançamentos com categorias inexistentes.',
      );
    }

    return AppBackupData(
      notes: notes,
      records: records,
      categories: categories,
    );
  }

  Future<void> restoreBackup(AppBackupData backup) async {
    final prefs = await SharedPreferences.getInstance();
    final previousValues = <String, String?>{
      NotesRepository.notesKey: prefs.getString(NotesRepository.notesKey),
      FinanceRepository.recordsKey: prefs.getString(
        FinanceRepository.recordsKey,
      ),
      FinanceRepository.categoriesKey: prefs.getString(
        FinanceRepository.categoriesKey,
      ),
    };
    try {
      await notesRepository.replaceAll(backup.notes);
      await financeRepository.replaceAll(
        records: backup.records,
        categories: backup.categories,
      );
    } on Exception catch (error) {
      try {
        for (final entry in previousValues.entries) {
          if (entry.value == null) {
            final removed = await prefs.remove(entry.key);
            if (!removed) {
              throw Exception('Não foi possível restaurar ${entry.key}.');
            }
          } else {
            final saved = await prefs.setString(entry.key, entry.value!);
            if (!saved) {
              throw Exception('Não foi possível restaurar ${entry.key}.');
            }
          }
        }
      } on Exception catch (rollbackError) {
        throw Exception(
          'A restauração falhou ($error) e os dados anteriores não puderam ser '
          'restaurados ($rollbackError).',
        );
      }
      rethrow;
    }
  }

  List<T> _parseList<T>(
    Object? source,
    T Function(Map<String, dynamic>) decode,
    String label,
  ) {
    if (source is! List) {
      throw FormatException('A lista de $label está ausente ou inválida.');
    }
    try {
      return source.map((item) {
        if (item is! Map) {
          throw FormatException('Item inválido na lista de $label.');
        }
        return decode(Map<String, dynamic>.from(item));
      }).toList();
    } on TypeError catch (error) {
      throw FormatException('Estrutura inválida na lista de $label: $error');
    }
  }

  void _ensureUnique(Iterable<String> values, String label) {
    final list = values.toList();
    if (list.toSet().length != list.length) {
      throw FormatException('O backup contém $label duplicados.');
    }
  }
}
