import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../expense_category.dart';
import '../finance_repository.dart';
import '../financial_record.dart';
import 'record_form_screen.dart';

class FinanceScreen extends StatefulWidget {
  const FinanceScreen({super.key});

  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen> {
  final FinanceRepository _repository = FinanceRepository();
  List<FinancialRecord> _records = [];
  List<ExpenseCategory> _categories = [];
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final records = await _repository.getRecords();
      final categories = await _repository.getCategories();
      if (!mounted) return;
      setState(() {
        _records = records;
        _categories = categories;
        _isLoading = false;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível carregar os dados: $error')),
      );
    }
  }

  Future<void> _openRecordForm({FinancialRecord? record}) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RecordFormScreen(
          repository: _repository,
          categories: _categories,
          recordToEdit: record,
        ),
      ),
    );
    if (mounted) await _loadData();
  }

  Future<void> _addCategory() async {
    var categoryName = '';
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nova categoria de despesa'),
        content: TextField(
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Nome da categoria'),
          onChanged: (value) => categoryName = value,
          onSubmitted: (value) => Navigator.pop(context, value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, categoryName),
            child: const Text('Adicionar'),
          ),
        ],
      ),
    );
    if (name == null || name.trim().isEmpty) return;
    try {
      await _repository.addCategory(name);
      if (mounted) await _loadData();
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Não foi possível adicionar a categoria: $error'),
        ),
      );
    }
  }

  Future<void> _deleteRecord(FinancialRecord record) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir lançamento?'),
        content: const Text('Essa ação não pode ser desfeita.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (shouldDelete != true) return;
    try {
      await _repository.deleteRecord(record.id);
      if (mounted) await _loadData();
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível excluir: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final monthRecords =
        _records
            .where(
              (record) =>
                  record.date.year == _selectedMonth.year &&
                  record.date.month == _selectedMonth.month,
            )
            .toList()
          ..sort((a, b) => b.date.compareTo(a.date));
    final income = monthRecords
        .where((record) => record.isIncome)
        .fold<int>(0, (total, record) => total + record.value);
    final expenses = monthRecords
        .where((record) => !record.isIncome)
        .fold<int>(0, (total, record) => total - record.value);
    final byCategory = <String, int>{};
    final byMacro = <FinancialMacro, int>{};
    for (final record in monthRecords.where((item) => !item.isIncome)) {
      final category = record.category ?? 'Sem categoria';
      byCategory.update(
        category,
        (value) => value - record.value,
        ifAbsent: () => -record.value,
      );
      byMacro.update(
        record.macro,
        (value) => value - record.value,
        ifAbsent: () => -record.value,
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestão de gastos'),
        actions: [
          IconButton(
            tooltip: 'Categorias de despesas',
            onPressed: _addCategory,
            icon: const Icon(Icons.category_outlined),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                children: [
                  _buildMonthlyReport(
                    income: income,
                    expenses: expenses,
                    byCategory: byCategory,
                    byMacro: byMacro,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Lançamentos do mês',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  if (monthRecords.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Center(
                        child: Text('Nenhum lançamento neste mês.'),
                      ),
                    )
                  else
                    ...monthRecords.map(_buildRecordTile),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openRecordForm(),
        icon: const Icon(Icons.add),
        label: const Text('Lançamento'),
      ),
    );
  }

  Widget _buildMonthlyReport({
    required int income,
    required int expenses,
    required Map<String, int> byCategory,
    required Map<FinancialMacro, int> byMacro,
  }) {
    final money = NumberFormat.currency(locale: 'pt_PT', name: 'EUR');
    final monthLabel = DateFormat.yMMMM('pt_PT').format(_selectedMonth);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Mês anterior',
                  onPressed: () => setState(
                    () => _selectedMonth = DateTime(
                      _selectedMonth.year,
                      _selectedMonth.month - 1,
                    ),
                  ),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Text(
                    toBeginningOfSentenceCase(monthLabel) ?? monthLabel,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: 'Próximo mês',
                  onPressed: () => setState(
                    () => _selectedMonth = DateTime(
                      _selectedMonth.year,
                      _selectedMonth.month + 1,
                    ),
                  ),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            const Divider(),
            _summaryLine('Entradas', income, money, Colors.green.shade700),
            _summaryLine('Despesas', -expenses, money, Colors.red.shade700),
            _summaryLine('Saldo', income - expenses, money, null, bold: true),
            if (byCategory.isNotEmpty || byMacro.isNotEmpty) ...[
              const Divider(height: 24),
              Text(
                'Despesas por categoria',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              ...byCategory.entries.map(
                (entry) => _breakdownLine(entry.key, entry.value, money),
              ),
              const SizedBox(height: 8),
              Text(
                'Despesas por origem',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              ...byMacro.entries.map(
                (entry) => _breakdownLine(entry.key.label, entry.value, money),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _summaryLine(
    String label,
    int amount,
    NumberFormat money,
    Color? color, {
    bool bold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(fontWeight: bold ? FontWeight.bold : null),
          ),
          Text(
            money.format(amount / 100),
            style: TextStyle(
              color: color,
              fontWeight: bold ? FontWeight.bold : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _breakdownLine(String label, int amount, NumberFormat money) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(label, overflow: TextOverflow.ellipsis)),
          const SizedBox(width: 8),
          Text(money.format(amount / 100)),
        ],
      ),
    );
  }

  Widget _buildRecordTile(FinancialRecord record) {
    final money = NumberFormat.currency(locale: 'pt_PT', name: 'EUR');
    final category = record.category == null ? '' : ' · ${record.category}';
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: record.isIncome
              ? Colors.green.withValues(alpha: 0.12)
              : Colors.red.withValues(alpha: 0.12),
          child: Icon(
            record.isIncome ? Icons.arrow_downward : Icons.arrow_upward,
            color: record.isIncome
                ? Colors.green.shade700
                : Colors.red.shade700,
          ),
        ),
        title: Text(
          '${record.isIncome ? 'Entrada' : 'Despesa'}$category',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${DateFormat.yMMMd('pt_PT').format(record.date)} · ${record.macro.label}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              money.format(record.value / 100),
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: record.isIncome
                    ? Colors.green.shade700
                    : Colors.red.shade700,
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Ações do lançamento',
              onSelected: (action) {
                if (action == 'edit') _openRecordForm(record: record);
                if (action == 'delete') _deleteRecord(record);
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Editar')),
                PopupMenuItem(value: 'delete', child: Text('Excluir')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
