import 'package:flutter_test/flutter_test.dart';
import 'package:super_app/modules/notes/note.dart';

void main() {
  test('reads a legacy note that only contains content', () {
    final note = Note.fromJson({
      'id': 'legacy',
      'title': 'Nota antiga',
      'content': 'Texto preservado',
      'editedAt': DateTime(2026, 12, 31).toIso8601String(),
    });

    expect(note.blocks, hasLength(1));
    expect((note.blocks.single as TextBlock).text, 'Texto preservado');
  });

  test(
    'serialization preserves the order of mixed text and checklist blocks',
    () {
      final note = Note(
        id: 'mixed',
        title: 'Nota mista',
        blocks: [
          const TextBlock(text: 'Antes'),
          ChecklistBlock(text: 'Conferir', isChecked: true),
          const TextBlock(text: 'Depois'),
        ],
        editedAt: DateTime(2027, 1, 1),
      );

      final restored = Note.fromJson(note.toJson());

      expect(restored.blocks.map((block) => block.toJson()['type']).toList(), [
        'text',
        'checklist',
        'text',
      ]);
      expect(
        (restored.blocks[1].toJson()['items'] as List).single['isChecked'],
        isTrue,
      );
    },
  );

  test('combines adjacent legacy checklist blocks into one todo block', () {
    final note = Note.fromJson({
      'id': 'legacy-checklist',
      'title': 'Checklist antiga',
      'blocks': [
        {'type': 'text', 'text': 'Preparação'},
        {'type': 'checklist', 'text': 'Comprar pão', 'isChecked': false},
        {'type': 'checklist', 'text': 'Ligar para Ana', 'isChecked': true},
        {'type': 'text', 'text': 'Fim'},
      ],
      'editedAt': DateTime(2026, 12, 31).toIso8601String(),
    });

    expect(note.blocks, hasLength(3));
    final todoBlock = note.blocks[1] as ChecklistBlock;
    expect(todoBlock.items, hasLength(2));
    expect(todoBlock.items.first.text, 'Comprar pão');
    expect(todoBlock.items.last.isChecked, isTrue);
  });
}
