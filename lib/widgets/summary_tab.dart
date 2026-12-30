import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/abastecimento_provider.dart';
import '../providers/checklist_provider.dart';
import '../providers/lembrete_provider.dart';
import '../providers/manutencao_provider.dart';
import '../services/consumo_service.dart';
import '../services/lembrete_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/mes_chave.dart';
import '../utils/tipo_manutencao_labels.dart';

class SummaryTab extends StatelessWidget {
  final int kmAtual;
  final VoidCallback onAddFuel;
  final VoidCallback onAddMaintenance;
  final VoidCallback onOpenFuel;
  final VoidCallback onOpenReminders;
  final VoidCallback onOpenChecklist;

  const SummaryTab({
    super.key,
    required this.kmAtual,
    required this.onAddFuel,
    required this.onAddMaintenance,
    required this.onOpenFuel,
    required this.onOpenReminders,
    required this.onOpenChecklist,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final checklist = context.watch<ChecklistProvider>().checklistItems;
    final recordDates = [
      ...context.watch<AbastecimentoProvider>().abastecimentos.map((a) => a.data),
      ...context.watch<ManutencaoProvider>().manutencoes.map((m) => m.dataRealizada),
    ]..sort();
    final checked = checklist.where((i) => i.verificado).length;

    return ListView(
      padding: EdgeInsets.fromLTRB(20, 8, 20, 24 + MediaQuery.paddingOf(context).bottom),
      children: [
        Text.rich(
          TextSpan(
            text: formatNumber(kmAtual),
            children: [
              TextSpan(
                text: ' km',
                style: textTheme.titleLarge?.copyWith(color: colorScheme.onSurfaceVariant),
              ),
            ],
          ),
          style: textTheme.displayMedium,
        ),
        if (recordDates.isNotEmpty)
          Text(
            'Último registro em ${formatDate(recordDates.last)}',
            style: textTheme.bodyMedium?.copyWith(color: colorScheme.onSurfaceVariant),
          ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(child: FilledButton(onPressed: onAddFuel, child: const Text('Abastecer'))),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
                ),
                onPressed: onAddMaintenance,
                child: const Text('Manutenção'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _reminders(context),
        const SizedBox(height: 14),
        _fuel(context),
        const SizedBox(height: 14),
        Card(
          child: ListTile(
            onTap: onOpenChecklist,
            title: Text('Checklist', style: textTheme.titleMedium),
            trailing: Text(
              checklist.isEmpty ? 'Nenhum item' : '$checked de ${checklist.length} conferidos',
              style: textTheme.bodyMedium?.copyWith(color: colorScheme.onSurfaceVariant),
            ),
          ),
        ),
      ],
    );
  }

  Widget _reminders(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final next = LembreteService.summarize(
      lembretes: context.watch<LembreteProvider>().lembretes.where((l) => l.ativo),
      manutencoes: context.watch<ManutencaoProvider>().manutencoes,
      kmAtual: kmAtual,
      hoje: DateTime.now(),
    ).take(3);

    return Card(
      child: InkWell(
        onTap: onOpenReminders,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Próximas manutenções', style: textTheme.titleMedium),
              if (next.isEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'Nenhum lembrete ativo.',
                  style: textTheme.bodyMedium?.copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ],
              for (final item in next) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(item.lembrete.tipoManutencao.label, style: textTheme.titleMedium),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      item.remaining,
                      style: textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w700, color: _color(context, item.status)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: item.progress,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(6),
                  color: _color(context, item.status),
                  backgroundColor: colorScheme.surfaceContainerHighest,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Color _color(BuildContext context, StatusLembrete status) => status == StatusLembrete.emDia
      ? Theme.of(context).colorScheme.primary
      : statusColors(context, status).foreground;

  Widget _fuel(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final muted = textTheme.bodyMedium?.copyWith(color: colorScheme.onSurfaceVariant);
    final all = context.watch<AbastecimentoProvider>().abastecimentos;
    final month = chaveMesAtual();
    final months = [for (var i = -4; i <= 0; i++) passoMes(month, i)];
    final totals = [
      for (final m in months)
        ConsumoService.gastoPeriodo(all.where((a) => chaveMes(a.data) == m).toList()),
    ];
    final highest = totals.reduce((a, b) => a > b ? a : b);
    final consumption =
        ConsumoService.mediaConsumoReal(all, all.where((a) => chaveMes(a.data) == month).toList());

    final comparison = compareWithPreviousMonth(month, totals.last, totals[totals.length - 2]);

    return Card(
      child: InkWell(
        onTap: onOpenFuel,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Combustível em ${nomeMes(month)}', style: muted),
                    Text(formatCurrency(totals.last), style: textTheme.headlineMedium),
                    if (comparison != null) Text(comparison, style: muted),
                    Text(
                      totals.last == 0
                          ? 'Nada registrado neste mês'
                          : consumption == null
                              ? 'Sem média de consumo ainda'
                              : '${formatNumber(consumption, decimals: 1)} km/L em média',
                      style: muted,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              for (var i = 0; i < totals.length; i++)
                Container(
                  width: 12,
                  height: highest == 0 ? 3 : 3 + totals[i] / highest * 61,
                  margin: const EdgeInsets.only(left: 5),
                  decoration: BoxDecoration(
                    color: i == totals.length - 1
                        ? colorScheme.primary
                        : colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
