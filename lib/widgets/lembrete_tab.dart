// lib/widgets/lembrete_tab.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/lembrete_manutencao.dart';
import '../providers/lembrete_provider.dart';
import '../providers/manutencao_provider.dart';
import '../screens/lembrete_form_screen.dart';
import '../screens/manutencao_form_screen.dart';
import '../services/lembrete_service.dart';
import '../theme/app_theme.dart';
import '../utils/tipo_manutencao_labels.dart';
import '../utils/tipo_manutencao_visual.dart';
import 'confirmar_exclusao_dialog.dart';

class LembreteTab extends StatelessWidget {
  final int kmAtual;

  const LembreteTab({super.key, required this.kmAtual});

  Future<bool> _excluir(BuildContext context, LembreteProvider provider, String id) async {
    final confirmar = await confirmarExclusaoDialog(
      context,
      titulo: 'Excluir lembrete',
      mensagem: 'Excluir este lembrete? Essa ação não pode ser desfeita.',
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

  void _marcarComoFeito(BuildContext context, LembreteManutencao lembrete) {
    final manutencaoProvider = context.read<ManutencaoProvider>();
    final lembreteProvider = context.read<LembreteProvider>();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: manutencaoProvider),
            ChangeNotifierProvider.value(value: lembreteProvider),
          ],
          child: ManutencaoFormScreen(
            tipoInicial: lembrete.tipoManutencao,
            lembreteParaResolver: lembrete,
          ),
        ),
      ),
    );
  }

  void _editar(BuildContext context, LembreteManutencao lembrete) {
    final lembreteProvider = context.read<LembreteProvider>();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: lembreteProvider,
          child: LembreteFormScreen(lembrete: lembrete),
        ),
      ),
    );
  }

  Widget _dismissible(BuildContext context, LembreteManutencao lembrete, Widget child) {
    final colorScheme = Theme.of(context).colorScheme;
    return Dismissible(
      key: ValueKey(lembrete.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: colorScheme.error,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Icon(Icons.delete, color: colorScheme.onError),
      ),
      confirmDismiss: (_) => _excluir(context, context.read<LembreteProvider>(), lembrete.id),
      child: child,
    );
  }

  Widget _urgentCard(BuildContext context, ReminderSummary item) {
    final textTheme = Theme.of(context).textTheme;
    final colors = statusColors(context, item.status);
    return Card(
      color: colors.background,
      margin: const EdgeInsets.only(bottom: 12),
      child: _dismissible(
        context,
        item.lembrete,
        InkWell(
          onTap: () => _editar(context, item.lembrete),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(item.lembrete.tipoManutencao.icon, color: colors.foreground),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.lembrete.tipoManutencao.label, style: textTheme.titleMedium),
                          Text(
                            item.remaining,
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: colors.foreground,
                            ),
                          ),
                          Text('Meta: ${item.target}', style: textTheme.bodyMedium),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.foreground,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: () => _marcarComoFeito(context, item.lembrete),
                  child: const Text('Marcar como feito'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _section(BuildContext context, String title, List<ReminderSummary> items) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    if (items.isEmpty) return const [];
    return [
      Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 10),
        child: Text(title, style: textTheme.titleMedium?.copyWith(fontSize: 18)),
      ),
      Card(
        child: Column(
          children: [
            for (final (index, item) in items.indexed) ...[
              if (index > 0) const Divider(indent: 16, endIndent: 16),
              _dismissible(
                context,
                item.lembrete,
                ListTile(
                  contentPadding: const EdgeInsets.only(left: 16, right: 6),
                  leading: Icon(item.lembrete.tipoManutencao.icon, color: colorScheme.primary),
                  title: Text(item.lembrete.tipoManutencao.label, style: textTheme.titleMedium),
                  subtitle: Text(
                    '${item.remaining}\nMeta: ${item.target}',
                    style: textTheme.bodyMedium?.copyWith(color: colorScheme.onSurfaceVariant),
                  ),
                  trailing: IconButton(
                    tooltip: 'Marcar como feito',
                    icon: const Icon(Icons.check),
                    onPressed: () => _marcarComoFeito(context, item.lembrete),
                  ),
                  onTap: () => _editar(context, item.lembrete),
                ),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 12),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final items = LembreteService.summarize(
      lembretes: context.watch<LembreteProvider>().lembretes,
      manutencoes: context.watch<ManutencaoProvider>().manutencoes,
      kmAtual: kmAtual,
      hoje: DateTime.now(),
    );
    if (items.isEmpty) {
      return const Center(
        child: Text(
          'Nenhum lembrete cadastrado.\nToque em Lembrete para adicionar o primeiro.',
          textAlign: TextAlign.center,
        ),
      );
    }

    final active = items.where((i) => i.lembrete.ativo);
    return ListView(
      padding: EdgeInsets.fromLTRB(20, 8, 20, 24 + MediaQuery.paddingOf(context).bottom),
      children: [
        for (final item in active.where((i) => i.status != StatusLembrete.emDia))
          _urgentCard(context, item),
        ..._section(
          context,
          'Em dia',
          active.where((i) => i.status == StatusLembrete.emDia).toList(),
        ),
        ..._section(context, 'Desativados', items.where((i) => !i.lembrete.ativo).toList()),
      ],
    );
  }
}
