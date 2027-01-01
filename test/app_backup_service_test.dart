import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:super_app/modules/finance/expense_category.dart';
import 'package:super_app/modules/finance/finance_repository.dart';
import 'package:super_app/modules/finance/financial_record.dart';
import 'package:super_app/modules/notes/note.dart';
import 'package:super_app/modules/notes/note_repo.dart';
import 'package:super_app/services/app_backup_service.dart';

void main() {
  late NotesRepository notesRepository;
  late FinanceRepository financeRepository;
  late AppBackupService backupService;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    notesRepository = NotesRepository();
    financeRepository = FinanceRepository();
    backupService = AppBackupService(
      notesRepository: notesRepository,
      financeRepository: financeRepository,
    );
  });

  test(
    'backup restores notes, signed records, and expense categories',
    () async {
      final note = Note.create(
        id: 'note-1',
        title: 'Teste',
        content: 'Conteúdo',
      );
      final category = const ExpenseCategory(name: 'Mercado');
      final record = FinancialRecord(
        id: 'record-1',
        value: -1234,
        macro: FinancialMacro.essential,
        category: category.name,
        date: DateTime(2026, 12, 1),
      );
      final content = jsonEncode({
        'format': AppBackupService.formatName,
        'version': AppBackupService.currentVersion,
        'exportedAt': DateTime.utc(2027).toIso8601String(),
        'notes': [note.toJson()],
        'records': [record.toJson()],
        'categories': [category.toJson()],
      });

      await backupService.restoreBackup(backupService.parseBackup(content));

      expect((await notesRepository.getNotes()).single.title, 'Teste');
      expect((await financeRepository.getRecords()).single.value, -1234);
      expect((await financeRepository.getCategories()).single.name, 'Mercado');
    },
  );

  test('backup preserves note text and checklist order', () async {
    final note = Note(
      id: 'mixed',
      title: 'Nota mista',
      blocks: [
        const TextBlock(text: 'Antes'),
        ChecklistBlock.group(
          items: [
            const ChecklistItem(text: 'Conferir'),
            const ChecklistItem(text: 'Enviar mensagem', isChecked: true),
          ],
        ),
        const TextBlock(text: 'Depois'),
      ],
      editedAt: DateTime(2027, 1, 1),
    );
    await notesRepository.replaceAll([note]);

    final backup = backupService.parseBackup(
      await backupService.createBackupJson(),
    );
    await notesRepository.replaceAll([]);
    await backupService.restoreBackup(backup);

    final restored = (await notesRepository.getNotes()).single;
    expect(restored.blocks.map((block) => block.toJson()['type']).toList(), [
      'text',
      'checklist',
      'text',
    ]);
    expect((restored.blocks[1] as ChecklistBlock).items, hasLength(2));
    expect((restored.blocks[1] as ChecklistBlock).items.last.isChecked, isTrue);
  });

  test('imports version 1 backup with individual checklist entries', () {
    final oldBackup = jsonEncode({
      'format': AppBackupService.formatName,
      'version': 1,
      'exportedAt': DateTime.utc(2026, 12, 31).toIso8601String(),
      'notes': [
        {
          'id': 'old',
          'title': 'Antiga',
          'content': '',
          'blocks': [
            {'type': 'checklist', 'text': 'Primeira', 'isChecked': false},
            {'type': 'checklist', 'text': 'Segunda', 'isChecked': true},
          ],
          'editedAt': DateTime(2026, 12, 31).toIso8601String(),
        },
      ],
      'records': <Object>[],
      'categories': <Object>[],
    });

    final backup = backupService.parseBackup(oldBackup);

    final items = (backup.notes.single.blocks.single as ChecklistBlock).items;
    expect(items, hasLength(2));
    expect(items.first.text, 'Primeira');
    expect(items.last.text, 'Segunda');
    expect(items.last.isChecked, isTrue);
  });

  test(
    'invalid backup category reference is rejected before restoring',
    () async {
      final existing = Note.create(id: 'existing', title: 'Preservada');
      await notesRepository.replaceAll([existing]);
      final content = jsonEncode({
        'format': AppBackupService.formatName,
        'version': AppBackupService.currentVersion,
        'exportedAt': DateTime.utc(2027).toIso8601String(),
        'notes': <Object>[],
        'records': [
          FinancialRecord(
            id: 'orphan',
            value: -500,
            macro: FinancialMacro.nonEssential,
            category: 'Inexistente',
            date: DateTime(2026, 12, 1),
          ).toJson(),
        ],
        'categories': <Object>[],
      });

      expect(() => backupService.parseBackup(content), throwsFormatException);
      expect((await notesRepository.getNotes()).single.id, 'existing');
    },
  );

  test('valid backup can replace corrupted local JSON', () async {
    SharedPreferences.setMockInitialValues({
      NotesRepository.notesKey: '{broken',
      FinanceRepository.recordsKey: '{broken',
      FinanceRepository.categoriesKey: '{broken',
    });
    final content = jsonEncode({
      'format': AppBackupService.formatName,
      'version': AppBackupService.currentVersion,
      'exportedAt': DateTime.utc(2027).toIso8601String(),
      'notes': <Object>[],
      'records': <Object>[],
      'categories': <Object>[],
    });

    await backupService.restoreBackup(backupService.parseBackup(content));

    expect(await notesRepository.getNotes(), isEmpty);
    expect(await financeRepository.getRecords(), isEmpty);
    expect(await financeRepository.getCategories(), isEmpty);
  });

  test('financial record round-trips signed cents and macro', () {
    final record = FinancialRecord(
      id: 'income-1',
      value: 9876,
      macro: FinancialMacro.nonEssential,
      category: null,
      date: DateTime(2027, 1, 1),
    );

    final restored = FinancialRecord.fromJson(record.toJson());

    expect(restored.value, 9876);
    expect(restored.isIncome, isTrue);
    expect(restored.macro, FinancialMacro.nonEssential);
    expect(restored.category, isNull);
  });
}
