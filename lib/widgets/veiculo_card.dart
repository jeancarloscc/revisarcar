import 'package:flutter/material.dart';

import '../models/veiculo.dart';
import '../services/lembrete_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class VeiculoCard extends StatelessWidget {
  final Veiculo veiculo;
  final VoidCallback onTap;
  final VoidCallback onEditar;
  final VoidCallback onExcluir;
  final bool ativo;
  final ({int vencidos, int alertas})? resumoAlerta;

  const VeiculoCard({
    super.key,
    required this.veiculo,
    required this.onTap,
    required this.onEditar,
    required this.onExcluir,
    this.ativo = false,
    this.resumoAlerta,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final foreground = ativo ? colorScheme.onPrimaryContainer : colorScheme.onSurface;
    final muted = ativo ? foreground.withValues(alpha: 0.8) : colorScheme.onSurfaceVariant;
    final resumo = resumoAlerta;

    return Card(
      color: ativo ? colorScheme.primaryContainer : null,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 8, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    veiculo.tipoVeiculo == TipoVeiculo.moto
                        ? Icons.two_wheeler
                        : Icons.directions_car,
                    size: 40,
                    color: ativo ? foreground : colorScheme.primary,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          veiculo.nome,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium?.copyWith(fontSize: 18, color: foreground),
                        ),
                        Text(
                          '${veiculo.modelo} · ${veiculo.ano} · ${veiculo.placa}',
                          style: textTheme.bodyMedium?.copyWith(color: muted),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<VoidCallback>(
                    tooltip: 'Mais opções',
                    iconColor: foreground,
                    onSelected: (action) => action(),
                    itemBuilder: (_) => [
                      PopupMenuItem(value: onEditar, child: const Text('Editar')),
                      PopupMenuItem(
                        value: onExcluir,
                        child: Text('Excluir', style: TextStyle(color: colorScheme.error)),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                formatKm(veiculo.kmAtual),
                style: textTheme.displaySmall?.copyWith(color: foreground),
              ),
              if (resumo != null) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (resumo.vencidos > 0)
                      _statusChip(
                        context,
                        StatusLembrete.vencido,
                        '${resumo.vencidos} vencido${resumo.vencidos > 1 ? 's' : ''}',
                      ),
                    if (resumo.alertas > 0)
                      _statusChip(
                        context,
                        StatusLembrete.alertaAntecipado,
                        '${resumo.alertas} perto de vencer',
                      ),
                    if (resumo.vencidos + resumo.alertas == 0)
                      _statusChip(context, StatusLembrete.emDia, 'Sem pendências'),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusChip(BuildContext context, StatusLembrete status, String text) {
    final colors = statusColors(context, status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: colors.foreground),
      ),
    );
  }
}
