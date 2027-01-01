import 'package:flutter/material.dart';

import '../note.dart';
import '../note_repo.dart';

class AddEditNoteScreen extends StatefulWidget {
  final Note? noteToEdit;
  final NotesRepository notesRepository;

  const AddEditNoteScreen({
    super.key,
    this.noteToEdit,
    required this.notesRepository,
  });

  @override
  State<AddEditNoteScreen> createState() => _AddEditNoteScreenState();
}

class _AddEditNoteScreenState extends State<AddEditNoteScreen>
    with WidgetsBindingObserver {
  late final TextEditingController _titleController;
  final List<NoteBlock> _blocks = [];
  final List<List<TextEditingController>> _blockControllers = [];
  final List<List<FocusNode>> _blockFocusNodes = [];
  Note? _workingNote;
  int? _activeBlockIndex;
  bool _allowPop = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _titleController = TextEditingController(
      text: widget.noteToEdit?.title ?? '',
    );
    _workingNote = widget.noteToEdit;
    _blocks.addAll(widget.noteToEdit?.blocks ?? []);
    for (final block in _blocks) {
      _blockControllers.add(
        _blockTexts(block)
            .map((text) => TextEditingController(text: text))
            .toList(),
      );
      _blockFocusNodes.add(_blockTexts(block).map((_) => FocusNode()).toList());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _titleController.dispose();
    for (final controllers in _blockControllers) {
      for (final controller in controllers) {
        controller.dispose();
      }
    }
    for (final focusNodes in _blockFocusNodes) {
      for (final focusNode in focusNodes) {
        focusNode.dispose();
      }
    }
    super.dispose();
  }

  String _blockText(NoteBlock block) {
    if (block is ChecklistBlock) {
      return block.items.map((item) => item.text).join('\n');
    }
    return (block as TextBlock).text;
  }

  List<String> _blockTexts(NoteBlock block) {
    if (block is ChecklistBlock) {
      return block.items.map((item) => item.text).toList();
    }
    return [(block as TextBlock).text];
  }

  void _addTextBlock() {
    _insertBlock(const TextBlock(text: ''));
  }

  void _addChecklistBlock() {
    _insertBlock(ChecklistBlock(text: ''));
  }

  void _insertBlock(NoteBlock block) {
    final insertionIndex = _activeBlockIndex == null
        ? _blocks.length
        : _activeBlockIndex! + 1;
    final controller = TextEditingController();
    final focusNode = FocusNode();
    setState(() {
      _blocks.insert(insertionIndex, block);
      _blockControllers.insert(insertionIndex, [controller]);
      _blockFocusNodes.insert(insertionIndex, [focusNode]);
      _activeBlockIndex = insertionIndex;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) focusNode.requestFocus();
    });
  }

  void _removeBlock(int index) {
    final controllers = _blockControllers.removeAt(index);
    final focusNodes = _blockFocusNodes.removeAt(index);
    for (final controller in controllers) {
      controller.dispose();
    }
    for (final focusNode in focusNodes) {
      focusNode.dispose();
    }
    setState(() {
      _blocks.removeAt(index);
      if (_blocks.isEmpty) {
        _activeBlockIndex = null;
      } else {
        _activeBlockIndex = index.clamp(0, _blocks.length - 1).toInt();
      }
    });
  }

  List<NoteBlock> _currentBlocks() {
    return List.generate(_blocks.length, (index) {
      final block = _blocks[index];
      if (block is ChecklistBlock) {
        return ChecklistBlock.group(
          items: List.generate(
            block.items.length,
            (itemIndex) => ChecklistItem(
              text: _blockControllers[index][itemIndex].text,
              isChecked: block.items[itemIndex].isChecked,
            ),
          ),
        );
      }
      return TextBlock(text: _blockControllers[index].single.text);
    });
  }

  void _toggleChecklist(int index, int itemIndex, bool value) {
    final block = _blocks[index] as ChecklistBlock;
    final items = List<ChecklistItem>.of(block.items);
    items[itemIndex] = items[itemIndex].copyWith(isChecked: value);
    setState(() {
      _blocks[index] = block.copyWith(items: items);
      _activeBlockIndex = index;
    });
  }

  void _addChecklistItem(int blockIndex) {
    final block = _blocks[blockIndex] as ChecklistBlock;
    final controller = TextEditingController();
    final focusNode = FocusNode();
    setState(() {
      _blocks[blockIndex] = ChecklistBlock.group(
        items: [
          ...block.items,
          const ChecklistItem(text: ''),
        ],
      );
      _blockControllers[blockIndex].add(controller);
      _blockFocusNodes[blockIndex].add(focusNode);
      _activeBlockIndex = blockIndex;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) focusNode.requestFocus();
    });
  }

  void _removeChecklistItem(int blockIndex, int itemIndex) {
    final block = _blocks[blockIndex] as ChecklistBlock;
    if (block.items.length == 1) {
      _removeBlock(blockIndex);
      return;
    }
    final controller = _blockControllers[blockIndex].removeAt(itemIndex);
    final focusNode = _blockFocusNodes[blockIndex].removeAt(itemIndex);
    controller.dispose();
    focusNode.dispose();
    final items = List<ChecklistItem>.of(block.items)..removeAt(itemIndex);
    setState(() {
      _blocks[blockIndex] = ChecklistBlock.group(items: items);
      _activeBlockIndex = blockIndex;
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _persistCurrentNote();
    }
  }

  Future<void> _persistCurrentNote() async {
    final title = _titleController.text.trim();
    final blocks = _currentBlocks();
    final hasContent =
        title.isNotEmpty ||
        blocks.any((block) => _blockText(block).trim().isNotEmpty);

    if (!hasContent) return;

    final finalTitle = title.isEmpty ? 'Nota sem título' : title;
    if (_workingNote == null) {
      _workingNote = await widget.notesRepository.addNote(
        title: finalTitle,
        content: '',
        blocks: blocks,
      );
    } else {
      _workingNote = _workingNote!.copyWith(title: finalTitle, blocks: blocks);
      await widget.notesRepository.updateNote(_workingNote!);
    }
  }

  Future<void> _save() async {
    final navigator = Navigator.of(context);
    await _persistCurrentNote();
    if (!mounted) return;
    setState(() => _allowPop = true);
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        await _persistCurrentNote();
        if (!mounted) return;
        setState(() => _allowPop = true);
        navigator.pop();
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.amber),
          actions: [
            TextButton(
              onPressed: _save,
              child: const Text(
                'Pronto',
                style: TextStyle(
                  color: Colors.amber,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          children: [
            TextField(
              controller: _titleController,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
              decoration: const InputDecoration(
                hintText: 'Título',
                hintStyle: TextStyle(color: Colors.black26),
                border: InputBorder.none,
              ),
            ),
            const SizedBox(height: 8),
            ...List.generate(_blocks.length, _buildBlock),
            const SizedBox(height: 80),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Container(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Colors.black12)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: 'Adicionar texto',
                  onPressed: _addTextBlock,
                  icon: const Icon(Icons.text_fields),
                ),
                IconButton(
                  tooltip: 'Adicionar checklist',
                  onPressed: _addChecklistBlock,
                  icon: const Icon(Icons.check_box_outlined),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBlock(int index) {
    final block = _blocks[index];
    if (block is ChecklistBlock) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...List.generate(block.items.length, (itemIndex) {
            final item = block.items[itemIndex];
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Checkbox(
                  value: item.isChecked,
                  activeColor: Colors.amber,
                  onChanged: (value) =>
                      _toggleChecklist(index, itemIndex, value ?? false),
                ),
                Expanded(
                  child: TextField(
                    controller: _blockControllers[index][itemIndex],
                    focusNode: _blockFocusNodes[index][itemIndex],
                    onTap: () => _activeBlockIndex = index,
                    onChanged: (_) => _activeBlockIndex = index,
                    onSubmitted: (_) => _addChecklistItem(index),
                    minLines: 1,
                    maxLines: null,
                    textInputAction: TextInputAction.next,
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.black54,
                      decoration: item.isChecked
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'Item da checklist',
                      border: InputBorder.none,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Remover item da checklist',
                  onPressed: () => _removeChecklistItem(index, itemIndex),
                  icon: const Icon(Icons.close, color: Colors.black38),
                ),
              ],
            );
          }),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => _addChecklistItem(index),
              icon: const Icon(Icons.add),
              label: const Text('Adicionar item'),
            ),
          ),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TextField(
            controller: _blockControllers[index].single,
            focusNode: _blockFocusNodes[index].single,
            onTap: () => _activeBlockIndex = index,
            onChanged: (_) => _activeBlockIndex = index,
            minLines: 1,
            maxLines: null,
            style: const TextStyle(fontSize: 16, color: Colors.black54),
            decoration: const InputDecoration(
              hintText: 'Comece a digitar...',
              border: InputBorder.none,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Remover texto',
          onPressed: () => _removeBlock(index),
          icon: const Icon(Icons.close, color: Colors.black38),
        ),
      ],
    );
  }
}
