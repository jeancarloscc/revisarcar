import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:revisacar/models/abastecimento.dart';
import 'package:revisacar/models/lembrete_manutencao.dart';
import 'package:revisacar/models/manutencao.dart';
import 'package:revisacar/providers/abastecimento_provider.dart';
import 'package:revisacar/providers/checklist_provider.dart';
import 'package:revisacar/providers/lembrete_provider.dart';
import 'package:revisacar/providers/manutencao_provider.dart';
import 'package:revisacar/repositories/abastecimento_repository.dart';
import 'package:revisacar/repositories/checklist_repository.dart';
import 'package:revisacar/repositories/lembrete_repository.dart';
import 'package:revisacar/repositories/manutencao_repository.dart';
import 'package:revisacar/repositories/veiculo_repository.dart';
import 'package:revisacar/theme/app_theme.dart';
import 'package:revisacar/widgets/summary_tab.dart';

void main() {
  testWidgets('mostra km, manutenção vencida e gasto do mês, e abre os lembretes', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final firestore = FakeFirebaseFirestore();
    final veiculos = VeiculoRepository(firestore);
    final lembretes = LembreteRepository(firestore);
    final abastecimentos = AbastecimentoRepository(firestore);
    await lembretes.add(
      'u1',
      LembreteManutencao(
        id: '',
        veiculoId: 'v1',
        tipoManutencao: TipoManutencao.trocaOleo,
        intervaloKm: 18500,
        antecedenciaKm: 500,
        antecedenciaDias: 15,
        intervaloRepeticaoDias: 3,
        ativo: true,
      ),
      veiculoId: 'v1',
    );
    await abastecimentos.add(
      'u1',
      Abastecimento(
        id: '',
        veiculoId: 'v1',
        data: DateTime.now(),
        kmAtual: 18740,
        litros: 200,
        valorTotal: 1347.8,
        tanqueCheio: true,
      ),
      veiculoId: 'v1',
    );
    await abastecimentos.add(
      'u1',
      Abastecimento(
        id: '',
        veiculoId: 'v1',
        data: DateTime(DateTime.now().year, DateTime.now().month - 1, 10),
        kmAtual: 18000,
        litros: 100,
        valorTotal: 673.9,
        tanqueCheio: true,
      ),
      veiculoId: 'v1',
    );
    var openedReminders = false;

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) => ManutencaoProvider(
              repository: ManutencaoRepository(firestore),
              veiculoRepository: veiculos,
              lembreteRepository: lembretes,
              uid: 'u1',
            )..escutarVeiculo('v1'),
          ),
          ChangeNotifierProvider(
            create: (_) => AbastecimentoProvider(
              repository: abastecimentos,
              veiculoRepository: veiculos,
              uid: 'u1',
            )..escutarVeiculo('v1'),
          ),
          ChangeNotifierProvider(
            create: (_) =>
                LembreteProvider(repository: lembretes, uid: 'u1')..escutarVeiculo('v1'),
          ),
          ChangeNotifierProvider(
            create: (_) => ChecklistProvider(repository: ChecklistRepository(firestore), uid: 'u1')
              ..escutarVeiculo('v1'),
          ),
        ],
        child: MaterialApp(
          theme: appThemeLight,
          home: Scaffold(
            body: SummaryTab(
              kmAtual: 18740,
              onAddFuel: () {},
              onAddMaintenance: () {},
              onOpenFuel: () {},
              onOpenReminders: () => openedReminders = true,
              onOpenChecklist: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('18.740 km', findRichText: true), findsOneWidget);
    expect(find.text('venceu há 240 km'), findsOneWidget);
    expect(find.text('R\$ 1.347,80'), findsOneWidget);

    expect(find.textContaining('100% a mais que em'), findsOneWidget);
    expect(find.textContaining('Último registro em'), findsOneWidget);

    await tester.tap(find.text('Troca de óleo'));
    expect(openedReminders, isTrue);
  });
}
