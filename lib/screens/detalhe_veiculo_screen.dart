// lib/screens/detalhe_veiculo_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/veiculo.dart';
import '../providers/abastecimento_provider.dart';
import '../providers/checklist_provider.dart';
import '../providers/lembrete_provider.dart';
import '../providers/manutencao_provider.dart';
import '../providers/veiculo_provider.dart';
import '../repositories/abastecimento_repository.dart';
import '../repositories/checklist_repository.dart';
import '../repositories/lembrete_repository.dart';
import '../repositories/manutencao_repository.dart';
import '../repositories/veiculo_repository.dart';
import '../services/notificacao_service.dart';
import '../widgets/abastecimento_tab.dart';
import '../widgets/checklist_tab.dart';
import '../widgets/lembrete_tab.dart';
import '../utils/formatters.dart';
import '../widgets/manutencao_tab.dart';
import '../widgets/summary_tab.dart';
import 'abastecimento_form_screen.dart';
import 'configuracoes_screen.dart';
import 'lembrete_form_screen.dart';
import 'manutencao_form_screen.dart';
import 'veiculo_list_screen.dart';

class DetalheVeiculoScreen extends StatefulWidget {
  final Veiculo veiculo;

  const DetalheVeiculoScreen({super.key, required this.veiculo});

  @override
  State<DetalheVeiculoScreen> createState() => _DetalheVeiculoScreenState();
}

class _DetalheVeiculoScreenState extends State<DetalheVeiculoScreen> {
  int _selectedIndex = 0;

  void _openTab(int index) => setState(() => _selectedIndex = index);

  void _push(Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  // The form opens in another route, outside this screen's providers.
  void _openForm<P extends ChangeNotifier>(BuildContext context, Widget form) =>
      _push(ChangeNotifierProvider<P>.value(value: context.read<P>(), child: form));

  void _addFuel(BuildContext context) =>
      _openForm<AbastecimentoProvider>(context, const AbastecimentoFormScreen());

  void _addMaintenance(BuildContext context) =>
      _openForm<ManutencaoProvider>(context, const ManutencaoFormScreen());

  Widget _header(BuildContext context, Veiculo veiculo) {
    final textTheme = Theme.of(context).textTheme;
    final (String, VoidCallback)? action = switch (_selectedIndex) {
      1 => ('Registrar', () => _addMaintenance(context)),
      2 => ('Registrar', () => _addFuel(context)),
      3 => ('Lembrete', () => _openForm<LembreteProvider>(context, const LembreteFormScreen())),
      4 => ('Item', () => addChecklistItem(context, veiculo.id)),
      _ => null,
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: Tooltip(
                message: 'Trocar de veículo',
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _push(const VeiculoListScreen()),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            veiculo.nome,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleMedium?.copyWith(fontSize: 18),
                          ),
                        ),
                        const Icon(Icons.expand_more),
                        if (action != null)
                          Text(
                            formatKm(veiculo.kmAtual),
                            style: textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (action == null)
            IconButton(
              tooltip: 'Configurações',
              icon: const Icon(Icons.tune),
              onPressed: () => _push(const ConfiguracoesScreen()),
            )
          else
            FilledButton.icon(
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.fromLTRB(12, 10, 16, 10),
              ),
              onPressed: action.$2,
              icon: const Icon(Icons.add, size: 20),
              label: Text(action.$1),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final veiculoProvider = context.watch<VeiculoProvider>();
    final veiculoAtual = veiculoProvider.veiculos.firstWhere(
      (v) => v.id == widget.veiculo.id,
      orElse: () => widget.veiculo,
    );
    final uid = veiculoProvider.uid;
    // Manutenções e lembretes mudam as metas, então as notificações são refeitas.
    void sincronizarNotificacoes() =>
        NotificacaoService.sincronizar(uid, veiculoProvider.veiculos);

    return MultiProvider(
      key: ValueKey(widget.veiculo.id),
      providers: [
        ChangeNotifierProvider<ManutencaoProvider>(
          create: (context) => ManutencaoProvider(
            repository: ManutencaoRepository(),
            veiculoRepository: context.read<VeiculoRepository>(),
            lembreteRepository: LembreteRepository(),
            uid: uid,
          )
            ..escutarVeiculo(widget.veiculo.id)
            ..addListener(sincronizarNotificacoes),
        ),
        ChangeNotifierProvider<AbastecimentoProvider>(
          create: (context) => AbastecimentoProvider(
            repository: AbastecimentoRepository(),
            veiculoRepository: context.read<VeiculoRepository>(),
            uid: uid,
          )..escutarVeiculo(widget.veiculo.id),
        ),
        ChangeNotifierProvider<LembreteProvider>(
          create: (context) => LembreteProvider(
            repository: LembreteRepository(),
            uid: uid,
          )
            ..escutarVeiculo(widget.veiculo.id)
            ..addListener(sincronizarNotificacoes),
        ),
        ChangeNotifierProvider<ChecklistProvider>(
          create: (context) => ChecklistProvider(
            repository: ChecklistRepository(),
            uid: uid,
          )..escutarVeiculo(widget.veiculo.id),
        ),
      ],
      child: Builder(builder: (context) {
        return Scaffold(
          extendBody: true,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                _header(context, veiculoAtual),
                Expanded(
                  child: IndexedStack(
                    index: _selectedIndex,
                    children: [
                      SummaryTab(
                        kmAtual: veiculoAtual.kmAtual,
                        onAddFuel: () => _addFuel(context),
                        onAddMaintenance: () => _addMaintenance(context),
                        onOpenFuel: () => _openTab(2),
                        onOpenReminders: () => _openTab(3),
                        onOpenChecklist: () => _openTab(4),
                      ),
                      const ManutencaoTab(),
                      const AbastecimentoTab(),
                      LembreteTab(kmAtual: veiculoAtual.kmAtual),
                      ChecklistTab(veiculoId: widget.veiculo.id),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: _FloatingNavBar(selectedIndex: _selectedIndex, onSelected: _openTab),
        );
      }),
    );
  }
}

class _FloatingNavBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const _FloatingNavBar({required this.selectedIndex, required this.onSelected});

  static const _tabs = [
    (Icons.speed, 'Resumo'),
    (Icons.build_outlined, 'Manutenções'),
    (Icons.local_gas_station_outlined, 'Abastecimentos'),
    (Icons.notifications_outlined, 'Lembretes'),
    (Icons.checklist, 'Checklist'),
  ];

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        child: Material(
          color: colorScheme.surface,
          elevation: 8,
          shadowColor: Colors.black54,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
            side: BorderSide(color: colorScheme.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final (index, (icon, label)) in _tabs.indexed)
                  if (index == selectedIndex)
                    Flexible(child: _tab(context, index, icon, label))
                  else
                    _tab(context, index, icon, label),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tab(BuildContext context, int index, IconData icon, String label) {
    final colorScheme = Theme.of(context).colorScheme;
    final selected = index == selectedIndex;
    return Semantics(
      selected: selected,
      button: true,
      child: Tooltip(
        message: label,
        child: Material(
          color: selected ? colorScheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => onSelected(index),
            child: Container(
              height: 50,
              constraints: const BoxConstraints(minWidth: 46),
              padding: EdgeInsets.symmetric(horizontal: selected ? 14 : 0),
              alignment: selected ? null : Alignment.center,
              width: selected ? null : 46,
              child: selected
                  // Shrinks long labels instead of overflowing on narrow phones.
                  ? FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        children: [
                          Icon(icon, color: colorScheme.onPrimary),
                          const SizedBox(width: 8),
                          Text(
                            label,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(color: colorScheme.onPrimary, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    )
                  : Icon(icon, color: colorScheme.onSurfaceVariant),
            ),
          ),
        ),
      ),
    );
  }
}
