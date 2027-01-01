abstract class NoteBlock {
  const NoteBlock();

  Map<String, dynamic> toJson();

  factory NoteBlock.fromJson(Map<String, dynamic> json) {
    switch (json['type']) {
      case 'checklist':
        final rawItems = json['items'];
        if (rawItems is List) {
          return ChecklistBlock.group(
            items: rawItems
                .whereType<Map<String, dynamic>>()
                .map(ChecklistItem.fromJson)
                .toList(),
          );
        }
        return ChecklistBlock(
          text: json['text'] as String? ?? '',
          isChecked: json['isChecked'] as bool? ?? false,
        );
      case 'text':
      default:
        return TextBlock(text: json['text'] as String? ?? '');
    }
  }
}

class TextBlock extends NoteBlock {
  final String text;

  const TextBlock({required this.text});

  @override
  Map<String, dynamic> toJson() {
    return {'type': 'text', 'text': text};
  }
}

class ChecklistItem {
  final String text;
  final bool isChecked;

  const ChecklistItem({required this.text, this.isChecked = false});

  ChecklistItem copyWith({String? text, bool? isChecked}) {
    return ChecklistItem(
      text: text ?? this.text,
      isChecked: isChecked ?? this.isChecked,
    );
  }

  Map<String, dynamic> toJson() => {'text': text, 'isChecked': isChecked};

  factory ChecklistItem.fromJson(Map<String, dynamic> json) {
    return ChecklistItem(
      text: json['text'] as String? ?? '',
      isChecked: json['isChecked'] as bool? ?? false,
    );
  }
}

class ChecklistBlock extends NoteBlock {
  final List<ChecklistItem> items;

  ChecklistBlock({required String text, bool isChecked = false})
    : items = [ChecklistItem(text: text, isChecked: isChecked)];

  ChecklistBlock.group({required List<ChecklistItem> items})
    : items = List.unmodifiable(items);

  String get text => items.map((item) => item.text).join('\n');

  bool get isChecked =>
      items.isNotEmpty && items.every((item) => item.isChecked);

  ChecklistBlock copyWith({
    List<ChecklistItem>? items,
    String? text,
    bool? isChecked,
  }) {
    if (items != null) return ChecklistBlock.group(items: items);
    final updatedItems = List<ChecklistItem>.of(this.items);
    if (updatedItems.isNotEmpty && (text != null || isChecked != null)) {
      updatedItems[0] = updatedItems[0].copyWith(
        text: text,
        isChecked: isChecked,
      );
    }
    return ChecklistBlock.group(items: updatedItems);
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      'type': 'checklist',
      'items': items.map((item) => item.toJson()).toList(),
    };
  }
}

class Note {
  final String id;
  final String title;
  final List<NoteBlock> blocks;
  final DateTime editedAt;

  Note({
    required this.id,
    required this.title,
    required List<NoteBlock> blocks,
    required this.editedAt,
  }) : blocks = List.unmodifiable(blocks);

  String get content {
    return blocks
        .whereType<TextBlock>()
        .map((block) => block.text)
        .where((text) => text.isNotEmpty)
        .join('\n');
  }

  factory Note.create({
    required String id,
    String title = '',
    String content = '',
    List<NoteBlock>? blocks,
  }) {
    return Note(
      id: id,
      title: title,
      blocks: blocks ?? [TextBlock(text: content)],
      editedAt: DateTime.now(),
    );
  }

  Note copyWith({String? title, String? content, List<NoteBlock>? blocks}) {
    return Note(
      id: id,
      title: title ?? this.title,
      blocks:
          blocks ??
          (content == null ? this.blocks : [TextBlock(text: content)]),
      editedAt: DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'blocks': blocks.map((block) => block.toJson()).toList(),
      'editedAt': editedAt.toIso8601String(),
    };
  }

  factory Note.fromJson(Map<String, dynamic> json) {
    final rawBlocks = json['blocks'];
    final blocks = rawBlocks is List
        ? _readBlocks(rawBlocks)
        : <NoteBlock>[TextBlock(text: json['content'] as String? ?? '')];

    return Note(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      blocks: blocks,
      editedAt: DateTime.parse(json['editedAt'] as String),
    );
  }

  static List<NoteBlock> _readBlocks(List<dynamic> rawBlocks) {
    final blocks = <NoteBlock>[];
    for (final rawBlock in rawBlocks.whereType<Map<String, dynamic>>()) {
      final block = NoteBlock.fromJson(rawBlock);
      if (block is ChecklistBlock &&
          blocks.isNotEmpty &&
          blocks.last is ChecklistBlock) {
        final previousBlock = blocks.removeLast() as ChecklistBlock;
        blocks.add(
          ChecklistBlock.group(items: [...previousBlock.items, ...block.items]),
        );
      } else {
        blocks.add(block);
      }
    }
    return blocks;
  }
}
