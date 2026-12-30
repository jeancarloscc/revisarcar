import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/checklist_item.dart';
import '../providers/checklist_provider.dart';
import '../utils/checklist_padrao.dart';
import 'confirmar_exclusao_dialog.dart';

Future<void> addChecklistItem(BuildContext context, String veiculoId) async {
  final provider = context.read<ChecklistProvider>();
  final controller = TextEditingController();
  final descricao = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Novo item'),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: const InputDecoration(labelText: 'Descrição'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(controller.text.trim()),
          child: const Text('Adicionar'),
        ),
      ],
    ),
  );
  controller.dispose();
  if (descricao == null || descricao.isEmpty || !context.mounted) return;

  try {
    await provider.adicionar(ChecklistItem(
      id: '',
      veiculoId: veiculoId,
      descricao: descricao,
      ordem: provider.checklistItems.length,
      verificado: false,
    ));
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível adicionar o item. Tente novamente.')),
      );
    }
  }
}

class ChecklistTab extends StatelessWidget {
  final String veiculoId;

  const ChecklistTab({super.key, required this.veiculoId});

  Future<void> _usarChecklistSugerido(BuildContext context, ChecklistProvider provider) async {
    try {
      for (final descricao in checklistPadrao) {
        await provider.adicionar(ChecklistItem(
          id: '',
          veiculoId: veiculoId,
          descricao: descricao,
          ordem: provider.checklistItems.length,
          verificado: false,
        ));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível criar o checklist. Tente novamente.')),
        );
      }
    }
  }

  Future<void> _alternar(BuildContext context, ChecklistProvider provider, ChecklistItem item) async {
    try {
      await provider.alternarVerificado(item);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível atualizar o item. Tente novamente.')),
        );
      }
    }
  }

  Future<bool> _excluir(BuildContext context, ChecklistProvider provider, String id) async {
    final confirmar = await confirmarExclusaoDialog(
      context,
      titulo: 'Excluir item',
      mensagem: 'Excluir este item do checklist? Essa ação não pode ser desfeita.',
    );
    if (!confirmar) return false;

    try {
      await provider.remover(id);
      return true;
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível excluir. Tente novamente.')),
        );
      }
      return false;
    }
  }

  Future<void> _reiniciar(BuildContext context, ChecklistProvider provider) async {
    final confirmar = await confirmarExclusaoDialog(
      context,
      titulo: 'Reiniciar checklist',
      mensagem: 'Todos os itens marcados voltam a ficar pendentes.',
      textoConfirmar: 'Reiniciar',
    );
    if (!confirmar) return;

    try {
      await provider.resetarTodos();
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível reiniciar o checklist. Tente novamente.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ChecklistProvider>();
    final itens = provider.checklistItems.toList()..sort((a, b) => a.ordem.compareTo(b.ordem));
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    if (itens.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Nenhum item no checklist.', textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => _usarChecklistSugerido(context, provider),
                icon: const Icon(Icons.playlist_add_check),
                label: const Text('Usar checklist sugerido'),
              ),
            ],
          ),
        ),
      );
    }

    final concluidos = itens.where((i) => i.verificado).length;
    return ListView(
      padding: EdgeInsets.fromLTRB(20, 8, 20, 24 + MediaQuery.paddingOf(context).bottom),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '$concluidos de ${itens.length} conferidos',
                style: textTheme.titleMedium?.copyWith(fontSize: 18),
              ),
            ),
            TextButton(
              onPressed: concluidos > 0 ? () => _reiniciar(context, provider) : null,
              child: const Text('Reiniciar'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        LinearProgressIndicator(
          value: concluidos / itens.length,
          minHeight: 8,
          borderRadius: BorderRadius.circular(8),
          backgroundColor: colorScheme.surfaceContainerHighest,
        ),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              for (final (index, item) in itens.indexed) ...[
                if (index > 0) const Divider(indent: 16, endIndent: 16),
                Dismissible(
                  key: ValueKey(item.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    color: colorScheme.error,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Icon(Icons.delete, color: colorScheme.onError),
                  ),
                  confirmDismiss: (_) => _excluir(context, provider, item.id),
                  child: CheckboxListTile(
                    controlAffinity: ListTileControlAffinity.leading,
                    value: item.verificado,
                    onChanged: (_) => _alternar(context, provider, item),
                    title: Text(
                      item.descricao,
                      style: item.verificado
                          ? textTheme.bodyLarge?.copyWith(color: colorScheme.onSurfaceVariant)
                          : textTheme.bodyLarge,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
