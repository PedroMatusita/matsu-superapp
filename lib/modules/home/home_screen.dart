import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../modules/finance/finance_repository.dart';
import '../../modules/finance/screens/finance_screen.dart';
import '../../modules/notes/note_repo.dart';
import '../../modules/notes/screens/list_note.dart';
import '../../services/app_backup_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AppBackupService _backupService = AppBackupService(
    notesRepository: NotesRepository(),
    financeRepository: FinanceRepository(),
  );
  bool _isWorking = false;

  Future<void> _exportBackup() async {
    setState(() => _isWorking = true);
    try {
      final content = await _backupService.createBackupJson();
      final location = await FilePicker.saveFile(
        fileName: 'super_app_backup.json',
        bytes: Uint8List.fromList(utf8.encode(content)),
        mimeType: 'application/json',
        dialogTitle: 'Exportar dados do Super App',
      );
      if (mounted && location != null) {
        _showMessage('Backup exportado com sucesso.');
      }
    } on Exception catch (error) {
      if (mounted) _showMessage('Não foi possível exportar: $error');
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  Future<void> _importBackup() async {
    setState(() => _isWorking = true);
    try {
      final file = await FilePicker.pickFile(
        dialogTitle: 'Selecione o backup do Super App',
        type: FileType.custom,
        allowedExtensions: const ['json'],
      );
      if (file == null) return;

      final content = utf8.decode(await file.readAsBytes());
      final backup = _backupService.parseBackup(content);
      if (!mounted) return;
      final shouldRestore = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Restaurar backup?'),
          content: Text(
            'Esta ação substituirá todas as notas, despesas, entradas e categorias atuais. '
            'O backup contém ${backup.notes.length} notas e '
            '${backup.records.length} lançamentos.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Substituir dados'),
            ),
          ],
        ),
      );
      if (shouldRestore != true) return;
      await _backupService.restoreBackup(backup);
      if (mounted) _showMessage('Backup importado com sucesso.');
    } on FormatException catch (error) {
      if (mounted) _showMessage('Arquivo de backup inválido: ${error.message}');
    } on Exception catch (error) {
      if (mounted) _showMessage('Não foi possível importar: $error');
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Super App')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'O que você quer fazer?',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 16),
          _ModuleCard(
            title: 'Notas',
            description: 'Suas notas e checklists',
            icon: Icons.notes_rounded,
            color: Colors.amber.shade700,
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const ListNotesScreen())),
          ),
          const SizedBox(height: 12),
          _ModuleCard(
            title: 'Gestão de gastos',
            description: 'Entradas, despesas e relatórios',
            icon: Icons.account_balance_wallet_outlined,
            color: Colors.teal.shade700,
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const FinanceScreen())),
          ),
          const SizedBox(height: 28),
          Text('Seus dados', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text(
            'Exporte um backup antes de reinstalar o app e importe-o depois para restaurar suas informações.',
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _isWorking ? null : _exportBackup,
            icon: const Icon(Icons.upload_file_outlined),
            label: const Text('Exportar dados'),
          ),
          OutlinedButton.icon(
            onPressed: _isWorking ? null : _importBackup,
            icon: const Icon(Icons.download_outlined),
            label: const Text('Importar dados'),
          ),
          if (_isWorking) ...[
            const SizedBox(height: 12),
            const Center(child: CircularProgressIndicator()),
          ],
        ],
      ),
    );
  }
}

class _ModuleCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ModuleCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: color.withValues(alpha: 0.12),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(description),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
