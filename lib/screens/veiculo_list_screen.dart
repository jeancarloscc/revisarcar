import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/veiculo.dart';
import '../providers/veiculo_provider.dart';
import '../repositories/lembrete_repository.dart';
import '../repositories/manutencao_repository.dart';
import '../services/lembrete_service.dart';
import '../widgets/veiculo_card.dart';
import 'calculadora_combustivel_screen.dart';
import 'configuracoes_screen.dart';
import 'veiculo_form_screen.dart';

class VeiculoListScreen extends StatelessWidget {
  const VeiculoListScreen({super.key});

  Future<void> _confirmarExclusao(BuildContext context, String id, String nome) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir veículo'),
        content: Text(
          'Excluir "$nome" e todos os registros associados (manutenções, abastecimentos, '
          'lembretes, checklist)? Essa ação não pode ser desfeita.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirmar == true && context.mounted) {
      try {
        await context.read<VeiculoProvider>().remover(id);
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Não foi possível excluir. Tente novamente.')),
          );
        }
      }
    }
  }

  Future<({int vencidos, int alertas})> _calcularResumoAlerta(String uid, Veiculo veiculo) async {
    final lembretes = await LembreteRepository().getAll(uid, veiculoId: veiculo.id);
    final manutencoes = await ManutencaoRepository().getAll(uid, veiculoId: veiculo.id);
    final summaries = LembreteService.summarize(
      lembretes: lembretes.where((l) => l.ativo),
      manutencoes: manutencoes,
      kmAtual: veiculo.kmAtual,
      hoje: DateTime.now(),
    );
    int count(StatusLembrete status) => summaries.where((s) => s.status == status).length;
    return (
      vencidos: count(StatusLembrete.vencido),
      alertas: count(StatusLembrete.alertaAntecipado),
    );
  }

  @override
  Widget build(BuildContext context) {
    final veiculoProvider = context.watch<VeiculoProvider>();
    final veiculos = veiculoProvider.veiculos;
    final uid = veiculoProvider.uid;

    return Scaffold(
      appBar: AppBar(
        title: Text('Meus veículos', style: Theme.of(context).textTheme.headlineMedium),
        actions: [
          IconButton(
            tooltip: 'Calculadora de combustível',
            icon: const Icon(Icons.calculate_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const CalculadoraCombustivelScreen()),
            ),
          ),
          IconButton(
            tooltip: 'Configurações',
            icon: const Icon(Icons.tune),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ConfiguracoesScreen()),
            ),
          ),
        ],
      ),
      body: veiculos.isEmpty
          ? const Center(
              child: Text(
                'Nenhum veículo cadastrado.\nToque em Adicionar veículo para começar.',
                textAlign: TextAlign.center,
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
              separatorBuilder: (_, _) => const SizedBox(height: 14),
              itemCount: veiculos.length,
              itemBuilder: (context, index) {
                final veiculo = veiculos[index];
                return FutureBuilder<({int vencidos, int alertas})>(
                  key: ValueKey(veiculo.id),
                  future: _calcularResumoAlerta(uid, veiculo),
                  builder: (context, snapshot) {
                    return VeiculoCard(
                      veiculo: veiculo,
                      resumoAlerta: snapshot.data,
                      ativo: veiculo.id == veiculoProvider.veiculoAtivo?.id,
                      // The first route always shows the selected vehicle.
                      onTap: () {
                        veiculoProvider.selecionarVeiculo(veiculo.id);
                        Navigator.of(context).popUntil((route) => route.isFirst);
                      },
                      onEditar: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => VeiculoFormScreen(veiculo: veiculo)),
                      ),
                      onExcluir: () => _confirmarExclusao(context, veiculo.id, veiculo.nome),
                    );
                  },
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const VeiculoFormScreen()),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Adicionar veículo'),
      ),
    );
  }
}
