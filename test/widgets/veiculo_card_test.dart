import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:revisacar/models/veiculo.dart';
import 'package:revisacar/widgets/veiculo_card.dart';

void main() {
  var deleted = false;

  testWidgets('mostra o km com separador de milhar', (tester) async {
    const veiculo = Veiculo(
      id: 'v1',
      nome: 'Civic',
      modelo: 'Honda Civic EX',
      ano: 2021,
      placa: 'BRA2I21',
      kmAtual: 42850,
      tipoVeiculo: TipoVeiculo.carro,
    );

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: VeiculoCard(veiculo: veiculo, onTap: () {}, onEditar: () {}, onExcluir: () => deleted = true),
      ),
    ));

    expect(find.text('42.850 km'), findsOneWidget);
  });

  testWidgets('excluir fica no menu de opções', (tester) async {
    const veiculo = Veiculo(
      id: 'v1',
      nome: 'Civic',
      modelo: 'Honda Civic EX',
      ano: 2021,
      placa: 'BRA2I21',
      kmAtual: 42850,
      tipoVeiculo: TipoVeiculo.carro,
    );

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: VeiculoCard(veiculo: veiculo, onTap: () {}, onEditar: () {}, onExcluir: () => deleted = true),
      ),
    ));

    await tester.tap(find.byTooltip('Mais opções'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Excluir'));
    await tester.pumpAndSettle();

    expect(deleted, isTrue);
  });
}
