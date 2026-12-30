import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:revisacar/models/abastecimento.dart';
import 'package:revisacar/models/veiculo.dart';
import 'package:revisacar/providers/abastecimento_provider.dart';
import 'package:revisacar/repositories/abastecimento_repository.dart';
import 'package:revisacar/repositories/veiculo_repository.dart';

/// Simula o cenário real de falha: as regras do Firestore permitem escrever na
/// subcoleção de abastecimentos, mas negam a leitura/escrita do doc do veículo.
class _VeiculoRepositoryQueFalha extends VeiculoRepository {
  _VeiculoRepositoryQueFalha(super.firestore);

  @override
  Future<Veiculo?> get(String uid, String id, {String? veiculoId}) async {
    throw StateError('permission-denied');
  }
}

/// Simulates a write the server never acknowledges (offline, blocked token).
// ignore: subtype_of_sealed_class
class _UnacknowledgedDoc implements DocumentReference<Map<String, dynamic>> {
  @override
  String get id => 'a1';

  @override
  Future<void> set(Map<String, dynamic> data, [SetOptions? options]) => Completer<void>().future;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// ignore: subtype_of_sealed_class
class _UnacknowledgedCollection implements CollectionReference<Map<String, dynamic>> {
  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) => _UnacknowledgedDoc();

  @override
  Future<DocumentReference<Map<String, dynamic>>> add(Map<String, dynamic> data) =>
      Completer<DocumentReference<Map<String, dynamic>>>().future;

  @override
  Stream<QuerySnapshot<Map<String, dynamic>>> snapshots({
    bool includeMetadataChanges = false,
    ListenSource source = ListenSource.defaultSource,
  }) =>
      const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnacknowledgedAbastecimentoRepository extends AbastecimentoRepository {
  _UnacknowledgedAbastecimentoRepository(super.firestore);

  @override
  CollectionReference<Map<String, dynamic>> collection(String uid, {String? veiculoId}) =>
      _UnacknowledgedCollection();
}

Abastecimento _abastecimento({required String veiculoId, required int kmAtual, String id = ''}) =>
    Abastecimento(
      id: id,
      veiculoId: veiculoId,
      data: DateTime(2026, 1, 1),
      kmAtual: kmAtual,
      litros: 30,
      valorTotal: 180,
      tanqueCheio: true,
    );

void main() {
  test('escutarVeiculo carrega os abastecimentos daquele veículo', () async {
    final firestore = FakeFirebaseFirestore();
    final repository = AbastecimentoRepository(firestore);
    final provider = AbastecimentoProvider(
      repository: repository,
      veiculoRepository: VeiculoRepository(firestore),
      uid: 'uid1',
    );

    provider.escutarVeiculo('v1');
    await provider.adicionar(Abastecimento(
      id: '',
      veiculoId: 'v1',
      data: DateTime(2026, 1, 1),
      kmAtual: 40000,
      litros: 30,
      valorTotal: 180,
      tanqueCheio: true,
    ));
    await Future<void>.delayed(Duration.zero);

    expect(provider.abastecimentos, hasLength(1));
  });

  test('adicionar atualiza Veiculo.kmAtual quando o km do abastecimento é maior', () async {
    final firestore = FakeFirebaseFirestore();
    final veiculoRepository = VeiculoRepository(firestore);
    final veiculoId = await veiculoRepository.add(
      'uid1',
      const Veiculo(
        id: '',
        nome: 'HB20',
        modelo: 'Hyundai HB20',
        ano: 2020,
        placa: 'ABC1D23',
        kmAtual: 40000,
        tipoVeiculo: TipoVeiculo.carro,
      ),
    );
    final repository = AbastecimentoRepository(firestore);
    final provider = AbastecimentoProvider(
      repository: repository,
      veiculoRepository: veiculoRepository,
      uid: 'uid1',
    );
    provider.escutarVeiculo(veiculoId);

    await provider.adicionar(Abastecimento(
      id: '',
      veiculoId: veiculoId,
      data: DateTime(2026, 1, 1),
      kmAtual: 40500,
      litros: 30,
      valorTotal: 180,
      tanqueCheio: true,
    ));

    final veiculoAtualizado = await veiculoRepository.get('uid1', veiculoId);
    expect(veiculoAtualizado?.kmAtual, 40500);
  });

  test('adicionar não propaga erro quando a sincronização do km do veículo falha', () async {
    final firestore = FakeFirebaseFirestore();
    final provider = AbastecimentoProvider(
      repository: AbastecimentoRepository(firestore),
      veiculoRepository: _VeiculoRepositoryQueFalha(firestore),
      uid: 'uid1',
    );
    provider.escutarVeiculo('v1');

    await expectLater(
      provider.adicionar(_abastecimento(veiculoId: 'v1', kmAtual: 40500)),
      completes,
    );

    final salvos = await AbastecimentoRepository(firestore).getAll('uid1', veiculoId: 'v1');
    expect(salvos, hasLength(1), reason: 'o abastecimento precisa ficar gravado mesmo assim');
  });

  test('atualizar propaga o km editado para o veículo', () async {
    final firestore = FakeFirebaseFirestore();
    final veiculoRepository = VeiculoRepository(firestore);
    final veiculoId = await veiculoRepository.add(
      'uid1',
      const Veiculo(
        id: '',
        nome: 'HB20',
        modelo: 'Hyundai HB20',
        ano: 2020,
        placa: 'ABC1D23',
        kmAtual: 40000,
        tipoVeiculo: TipoVeiculo.carro,
      ),
    );
    final repository = AbastecimentoRepository(firestore);
    final provider = AbastecimentoProvider(
      repository: repository,
      veiculoRepository: veiculoRepository,
      uid: 'uid1',
    );
    provider.escutarVeiculo(veiculoId);
    final id = await repository.add(
      'uid1',
      _abastecimento(veiculoId: veiculoId, kmAtual: 40200),
      veiculoId: veiculoId,
    );

    await provider.atualizar(_abastecimento(id: id, veiculoId: veiculoId, kmAtual: 40800));

    final veiculoAtualizado = await veiculoRepository.get('uid1', veiculoId);
    expect(veiculoAtualizado?.kmAtual, 40800);
  });

  test('adicionar conclui e atualiza o km mesmo sem confirmação do servidor', () async {
    final firestore = FakeFirebaseFirestore();
    final veiculoRepository = VeiculoRepository(firestore);
    final veiculoId = await veiculoRepository.add(
      'uid1',
      const Veiculo(
        id: '',
        nome: 'HB20',
        modelo: 'Hyundai HB20',
        ano: 2020,
        placa: 'ABC1D23',
        kmAtual: 40000,
        tipoVeiculo: TipoVeiculo.carro,
      ),
    );
    final provider = AbastecimentoProvider(
      repository: _UnacknowledgedAbastecimentoRepository(firestore),
      veiculoRepository: veiculoRepository,
      uid: 'uid1',
    );
    provider.escutarVeiculo(veiculoId);

    await provider
        .adicionar(_abastecimento(veiculoId: veiculoId, kmAtual: 40500))
        .timeout(const Duration(seconds: 5));

    final veiculo = await veiculoRepository.get('uid1', veiculoId);
    expect(veiculo?.kmAtual, 40500);
  });
}
