import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../expense_category.dart';
import '../finance_repository.dart';
import '../financial_record.dart';

class RecordFormScreen extends StatefulWidget {
  final FinanceRepository repository;
  final List<ExpenseCategory> categories;
  final FinancialRecord? recordToEdit;

  const RecordFormScreen({
    super.key,
    required this.repository,
    required this.categories,
    this.recordToEdit,
  });

  @override
  State<RecordFormScreen> createState() => _RecordFormScreenState();
}

class _RecordFormScreenState extends State<RecordFormScreen> {
  late final TextEditingController _amountController;
  late bool _isIncome;
  late FinancialMacro _macro;
  late DateTime _date;
  String? _category;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final record = widget.recordToEdit;
    _isIncome = record?.isIncome ?? false;
    _macro = record?.macro ?? FinancialMacro.essential;
    _date = record?.date ?? DateTime.now();
    _category = record?.category;
    _amountController = TextEditingController(
      text: record == null
          ? ''
          : '${record.value.abs() ~/ 100},'
                '${(record.value.abs() % 100).toString().padLeft(2, '0')}',
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  int? _parseAmount() {
    final input = _amountController.text.trim().replaceAll(',', '.');
    if (!RegExp(r'^\d+(?:\.\d{1,2})?$').hasMatch(input)) return null;
    final parts = input.split('.');
    final euros = int.tryParse(parts[0]);
    final cents = parts.length == 1
        ? 0
        : int.tryParse(parts[1].padRight(2, '0'));
    if (euros == null || cents == null) return null;
    final total = euros * 100 + cents;
    return total == 0 ? null : total;
  }

  Future<void> _chooseDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
    );
    if (selected != null) {
      setState(() => _date = selected);
    }
  }

  Future<void> _save() async {
    final amount = _parseAmount();
    if (amount == null) {
      _showMessage(
        'Informe um valor maior que zero com até duas casas decimais.',
      );
      return;
    }
    if (!_isIncome && _category == null) {
      _showMessage('Crie e selecione uma categoria para esta despesa.');
      return;
    }

    setState(() => _isSaving = true);
    try {
      final record = FinancialRecord(
        id:
            widget.recordToEdit?.id ??
            DateTime.now().microsecondsSinceEpoch.toString(),
        value: _isIncome ? amount : -amount,
        macro: _macro,
        category: _isIncome ? null : _category,
        date: DateTime(_date.year, _date.month, _date.day),
      );
      await widget.repository.saveRecord(record);
      if (mounted) Navigator.of(context).pop();
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showMessage('Não foi possível salvar o lançamento: $error');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.recordToEdit == null ? 'Novo lançamento' : 'Editar lançamento',
        ),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _save,
            child: const Text('Salvar'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                value: false,
                label: Text('Despesa'),
                icon: Icon(Icons.arrow_upward),
              ),
              ButtonSegment(
                value: true,
                label: Text('Entrada'),
                icon: Icon(Icons.arrow_downward),
              ),
            ],
            selected: {_isIncome},
            onSelectionChanged: (values) {
              setState(() {
                _isIncome = values.first;
                if (_isIncome) _category = null;
              });
            },
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Valor em EUR',
              prefixText: '€ ',
              border: OutlineInputBorder(),
              hintText: '0,00',
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<FinancialMacro>(
            initialValue: _macro,
            decoration: const InputDecoration(
              labelText: 'Origem do dinheiro',
              border: OutlineInputBorder(),
            ),
            items: FinancialMacro.values
                .map(
                  (macro) =>
                      DropdownMenuItem(value: macro, child: Text(macro.label)),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => _macro = value);
            },
          ),
          if (!_isIncome) ...[
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: const InputDecoration(
                labelText: 'Categoria',
                border: OutlineInputBorder(),
              ),
              items: widget.categories
                  .map(
                    (category) => DropdownMenuItem(
                      value: category.name,
                      child: Text(category.name),
                    ),
                  )
                  .toList(),
              onChanged: (value) => setState(() => _category = value),
            ),
            if (widget.categories.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Adicione uma categoria pela tela Gestão de gastos antes de salvar.',
                ),
              ),
          ],
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _chooseDate,
            icon: const Icon(Icons.calendar_today_outlined),
            label: Text(DateFormat.yMMMMd('pt_PT').format(_date)),
          ),
        ],
      ),
    );
  }
}
