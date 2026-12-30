import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/manutencao_provider.dart';
import '../screens/manutencao_form_screen.dart';
import '../utils/formatters.dart';
import '../utils/tipo_manutencao_labels.dart';
import '../utils/tipo_manutencao_visual.dart';
import 'confirmar_exclusao_dialog.dart';

class ManutencaoTab extends StatelessWidget {
  const ManutencaoTab({super.key});

  Future<bool> _excluir(BuildContext context, ManutencaoProvider provider, String id) async {
    final confirmar = await confirmarExclusaoDialog(
      context,
      titulo: 'Excluir manutenção',
      mensagem: 'Excluir este registro de manutenção? Essa ação não pode ser desfeita.',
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

  @override
  Widget build(BuildContext context) {
    final manutencoes = context.watch<ManutencaoProvider>().manutencoes.toList()
      ..sort((a, b) => b.dataRealizada.compareTo(a.dataRealizada));
    final provider = context.read<ManutencaoProvider>();
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final muted = textTheme.bodyMedium?.copyWith(color: colorScheme.onSurfaceVariant);
    final year = DateTime.now().year;
    final yearTotal = manutencoes
        .where((m) => m.dataRealizada.year == year)
        .fold<double>(0, (total, m) => total + m.custo);

    if (manutencoes.isEmpty) {
      return const Center(
        child: Text(
          'Nenhuma manutenção registrada.\nToque em Registrar para adicionar a primeira.',
          textAlign: TextAlign.center,
        ),
      );
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(20, 8, 20, 24 + MediaQuery.paddingOf(context).bottom),
      children: [
        Text('Gasto em manutenções em $year', style: muted),
        Text(formatCurrency(yearTotal), style: textTheme.displaySmall),
        const SizedBox(height: 20),
        Text('Histórico', style: textTheme.titleMedium?.copyWith(fontSize: 18)),
        const SizedBox(height: 10),
        Card(
          child: Column(
            children: [
              for (final (index, manutencao) in manutencoes.indexed) ...[
                if (index > 0) const Divider(indent: 16, endIndent: 16),
                Dismissible(
                  key: ValueKey(manutencao.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    color: colorScheme.error,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Icon(Icons.delete, color: colorScheme.onError),
                  ),
                  confirmDismiss: (_) => _excluir(context, provider, manutencao.id),
                  child: ListTile(
                    leading: Icon(manutencao.tipo.icon, color: colorScheme.primary),
                    title: Text(manutencao.tipo.label, style: textTheme.titleMedium),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(manutencao.oficina, style: muted, overflow: TextOverflow.ellipsis),
                        Text(
                          '${formatDate(manutencao.dataRealizada)} · ${formatKm(manutencao.kmNaData)}',
                          style: muted,
                        ),
                      ],
                    ),
                    trailing: Text(formatCurrency(manutencao.custo), style: textTheme.titleLarge),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ChangeNotifierProvider.value(
                          value: provider,
                          child: ManutencaoFormScreen(manutencao: manutencao),
                        ),
                      ),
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
