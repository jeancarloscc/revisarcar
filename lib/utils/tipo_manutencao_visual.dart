import 'package:flutter/material.dart';

import '../models/manutencao.dart';

extension TipoManutencaoVisual on TipoManutencao {
  IconData get icon {
    switch (this) {
      case TipoManutencao.revisao:
        return Icons.assignment_turned_in;
      case TipoManutencao.trocaOleo:
        return Icons.water_drop;
      case TipoManutencao.trocaFiltro:
        return Icons.air;
      case TipoManutencao.pneusRodizio:
        return Icons.circle;
      case TipoManutencao.bateria:
        return Icons.battery_charging_full;
      case TipoManutencao.palhetas:
        return Icons.cleaning_services;
      case TipoManutencao.arCondicionado:
        return Icons.ac_unit;
      case TipoManutencao.alinhamentoBalanceamento:
        return Icons.tune;
      case TipoManutencao.outro:
        return Icons.more_horiz;
    }
  }
}
