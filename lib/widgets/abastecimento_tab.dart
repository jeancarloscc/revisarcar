import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/abastecimento.dart';
import '../providers/abastecimento_provider.dart';
import '../screens/abastecimento_form_screen.dart';
import '../screens/calculadora_combustivel_screen.dart';
import '../services/consumo_service.dart';
import '../services/lembrete_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/mes_chave.dart';
import '../utils/tipo_combustivel_labels.dart';
import 'confirmar_exclusao_dialog.dart';

class AbastecimentoTab extends StatefulWidget {
  const AbastecimentoTab({super.key});

  @override
  State<AbastecimentoTab> createState() => _AbastecimentoTabState();
}

class _AbastecimentoTabState extends State<AbastecimentoTab> {
  String _mesSelecionado = chaveMesAtual();

  Future<bool> _excluir(BuildContext context, AbastecimentoProvider provider, String id) async {
    final confirmar = await confirmarExclusaoDialog(
      context,
      titulo: 'Excluir abastecimento',
      mensagem: 'Excluir este registro de abastecimento? Essa ação não pode ser desfeita.',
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

  void _abrirCalculadora(List<Abastecimento> todos) {
    final abastecimentoProvider = context.read<AbastecimentoProvider>();
    final navigator = Navigator.of(context);
    navigator.push(
      MaterialPageRoute(
        builder: (_) => CalculadoraCombustivelScreen(
          consumoSugerido: ConsumoService.consumoPeriodo(todos),
          aoRegistrarAbastecimento: (litros, valorTotal) {
            navigator.pushReplacement(
              MaterialPageRoute(
                builder: (_) => ChangeNotifierProvider.value(
                  value: abastecimentoProvider,
                  child: AbastecimentoFormScreen(
                    litrosInicial: litros,
                    valorTotalInicial: valorTotal,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _monthChart(Map<String, double> totals) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final keys = [...totals.keys, chaveMesAtual()]..sort();
    final first = keys.first.split('-').map(int.parse).toList();
    final last = keys.last.split('-').map(int.parse).toList();
    final count = (last[0] - first[0]) * 12 + last[1] - first[1] + 1;
    final highest = totals.values.fold<double>(0, (a, b) => a > b ? a : b);

    return SizedBox(
      height: 128,
      // Reversed so it opens on the latest month and older ones scroll into view.
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        reverse: true,
        itemCount: count,
        itemBuilder: (context, index) {
          final month = passoMes(keys.last, -index);
          final total = totals[month] ?? 0;
          final selected = month == _mesSelecionado;
          return Semantics(
            button: true,
            selected: selected,
            label: '${formatarChaveMes(month)}, ${formatCurrency(total)}',
            excludeSemantics: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => setState(() => _mesSelecionado = month),
              child: SizedBox(
                width: 56,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      width: 46,
                      height: highest == 0 ? 4 : 4 + total / highest * 84,
                      decoration: BoxDecoration(
                        color: selected ? colorScheme.primary : colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      nomeMes(month).substring(0, 3),
                      style: textTheme.bodySmall?.copyWith(
                        fontSize: 13,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected ? colorScheme.onSurface : colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _comparison(double total, double previousTotal) {
    final textTheme = Theme.of(context).textTheme;
    final text = compareWithPreviousMonth(_mesSelecionado, total, previousTotal);
    if (text == null) return const SizedBox.shrink();
    return Text(
      text,
      style: textTheme.bodyMedium?.copyWith(
        fontWeight: FontWeight.w600,
        color: statusColors(context, total > previousTotal ? StatusLembrete.vencido : StatusLembrete.emDia)
            .foreground,
      ),
    );
  }

  Widget _stat(String value, String label) {
    final textTheme = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: textTheme.titleLarge),
          Text(
            label,
            style: textTheme.bodySmall
                ?.copyWith(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _registro(Abastecimento a, List<Abastecimento> todos, AbastecimentoProvider provider) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final muted = textTheme.bodyMedium?.copyWith(color: colorScheme.onSurfaceVariant);
    final referencia = ConsumoService.referenciaAnterior(todos, a);
    final distancia = referencia.distancia;
    final consumo = referencia.consumo;
    final posto = a.posto;

    return Dismissible(
      key: ValueKey(a.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: colorScheme.error,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Icon(Icons.delete, color: colorScheme.onError),
      ),
      confirmDismiss: (_) => _excluir(context, provider, a.id),
      child: ListTile(
        title: Text('${formatDate(a.data)} · ${formatKm(a.kmAtual)}', style: textTheme.titleMedium),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              [
                '${formatNumber(a.litros, decimals: 1)} L',
                if (a.litros > 0) '${formatCurrency(a.valorTotal / a.litros)}/L',
                a.tipoCombustivel.label,
                if (a.tanqueCheio) 'tanque cheio',
              ].join(' · '),
              style: muted,
            ),
            if (distancia != null)
              Text(
                [
                  '${formatKm(distancia)} percorridos',
                  if (consumo != null) '${formatNumber(consumo, decimals: 1)} km/L',
                ].join(' · '),
                style: muted?.copyWith(fontWeight: FontWeight.w600, color: colorScheme.primary),
              ),
            if (posto != null && posto.isNotEmpty)
              Text(posto, style: muted, overflow: TextOverflow.ellipsis),
          ],
        ),
        trailing: Text(formatCurrency(a.valorTotal), style: textTheme.titleLarge),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ChangeNotifierProvider.value(
              value: provider,
              child: AbastecimentoFormScreen(abastecimento: a),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final todos = context.watch<AbastecimentoProvider>().abastecimentos;
    final provider = context.read<AbastecimentoProvider>();
    final textTheme = Theme.of(context).textTheme;
    final muted =
        textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);

    final doMes = todos.where((a) => chaveMes(a.data) == _mesSelecionado).toList()
      ..sort((a, b) => b.kmAtual.compareTo(a.kmAtual));
    final totals = <String, double>{};
    for (final a in todos) {
      totals.update(chaveMes(a.data), (t) => t + a.valorTotal, ifAbsent: () => a.valorTotal);
    }
    final total = totals[_mesSelecionado] ?? 0;
    final litros = doMes.fold<double>(0, (soma, a) => soma + a.litros);
    final consumo = ConsumoService.mediaConsumoReal(todos, doMes);

    return ListView(
      padding: EdgeInsets.fromLTRB(20, 8, 20, 24 + MediaQuery.paddingOf(context).bottom),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Gasto em ${formatarChaveMes(_mesSelecionado).toLowerCase()}', style: muted),
                Text(formatCurrency(total), style: textTheme.displaySmall),
                _comparison(total, totals[passoMes(_mesSelecionado, -1)] ?? 0),
                const SizedBox(height: 14),
                _monthChart(totals),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (doMes.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              'Sem registros em ${formatarChaveMes(_mesSelecionado).toLowerCase()}.\n'
              'Toque em outro mês no gráfico ou em Registrar.',
              textAlign: TextAlign.center,
              style: muted,
            ),
          )
        else ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                _stat(consumo == null ? '—' : '${formatNumber(consumo, decimals: 1)} km/L',
                    'consumo médio'),
                _stat('${formatNumber(litros)} L', 'abastecidos'),
                _stat('${doMes.length}x', 'no mês'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                for (final (index, a) in doMes.indexed) ...[
                  if (index > 0) const Divider(indent: 16, endIndent: 16),
                  _registro(a, todos, provider),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => _abrirCalculadora(todos),
          icon: const Icon(Icons.calculate_outlined),
          label: const Text('Calcular viagem'),
        ),
      ],
    );
  }
}
