import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:revisacar/models/manutencao.dart';
import 'package:revisacar/utils/tipo_manutencao_visual.dart';

void main() {
  group('TipoManutencaoVisual', () {
    test('todo TipoManutencao tem ícone definido', () {
      for (final tipo in TipoManutencao.values) {
        expect(tipo.icon, isA<IconData>());
      }
    });

    test('valores específicos batem com a tabela do design', () {
      expect(TipoManutencao.trocaOleo.icon, Icons.water_drop);
      expect(TipoManutencao.revisao.icon, Icons.assignment_turned_in);
      expect(TipoManutencao.outro.icon, Icons.more_horiz);
    });
  });
}
