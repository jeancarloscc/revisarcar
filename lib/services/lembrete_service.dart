import '../models/lembrete_manutencao.dart';
import '../models/manutencao.dart';
import '../utils/formatters.dart';

class MetaLembrete {
  final int? metaKm;
  final DateTime? metaData;
  const MetaLembrete({this.metaKm, this.metaData});
}

enum StatusLembrete { emDia, alertaAntecipado, vencido }

/// A reminder ready to display: [progress] goes from 0 (just done) to 1 (due).
typedef ReminderSummary = ({
  LembreteManutencao lembrete,
  StatusLembrete status,
  double progress,
  double estimatedDays,
  String remaining,
  String target,
});

class LembreteService {
  // shortcut: fixed average to compare km with dates, use the vehicle's own pace if order looks off.
  static const _kmPerDay = 40;

  static MetaLembrete calcularProximaMeta({
    required LembreteManutencao lembrete,
    required int kmReferencia,
    required DateTime dataReferencia,
  }) {
    final metaKm = lembrete.intervaloKm != null ? kmReferencia + lembrete.intervaloKm! : null;
    final metaData = lembrete.intervaloDias != null
        ? dataReferencia.add(Duration(days: lembrete.intervaloDias!))
        : null;
    return MetaLembrete(metaKm: metaKm, metaData: metaData);
  }

  static Manutencao? manutencaoMaisRecente(List<Manutencao> manutencoes, TipoManutencao tipo) {
    final doTipo = manutencoes.where((m) => m.tipo == tipo).toList()
      ..sort((a, b) => a.dataRealizada.compareTo(b.dataRealizada));
    return doTipo.isEmpty ? null : doTipo.last;
  }

  static StatusLembrete calcularStatus({
    required LembreteManutencao lembrete,
    required MetaLembrete meta,
    required int kmAtual,
    required DateTime hoje,
  }) {
    final vencidoPorKm = meta.metaKm != null && kmAtual >= meta.metaKm!;
    final vencidoPorData = meta.metaData != null && !hoje.isBefore(meta.metaData!);
    if (vencidoPorKm || vencidoPorData) return StatusLembrete.vencido;

    final alertaPorKm =
        meta.metaKm != null && kmAtual >= meta.metaKm! - lembrete.antecedenciaKm;
    final alertaPorData = meta.metaData != null &&
        !hoje.isBefore(meta.metaData!.subtract(Duration(days: lembrete.antecedenciaDias)));
    if (alertaPorKm || alertaPorData) return StatusLembrete.alertaAntecipado;

    return StatusLembrete.emDia;
  }

  /// Summarizes the reminders, most urgent first.
  static List<ReminderSummary> summarize({
    required Iterable<LembreteManutencao> lembretes,
    required List<Manutencao> manutencoes,
    required int kmAtual,
    required DateTime hoje,
  }) {
    final summaries = lembretes.map((lembrete) {
      final referencia = manutencaoMaisRecente(manutencoes, lembrete.tipoManutencao);
      final meta = calcularProximaMeta(
        lembrete: lembrete,
        kmReferencia: referencia?.kmNaData ?? 0,
        dataReferencia: referencia?.dataRealizada ?? lembrete.criadoEm ?? hoje,
      );
      final metaKm = meta.metaKm;
      final metaData = meta.metaData;

      // The form accepts 0 as interval, which would divide by zero.
      double used(int left, int interval) => interval <= 0 ? 1 : 1 - left / interval;

      final kmLeft = metaKm == null ? null : metaKm - kmAtual;
      final daysLeft = metaData == null
          ? null
          : DateTime.utc(metaData.year, metaData.month, metaData.day)
              .difference(DateTime.utc(hoje.year, hoje.month, hoje.day))
              .inDays;
      final kmUsed = kmLeft == null ? null : used(kmLeft, lembrete.intervaloKm!);
      final daysUsed = daysLeft == null ? null : used(daysLeft, lembrete.intervaloDias!);
      final kmDays = kmLeft == null ? double.infinity : kmLeft / _kmPerDay;
      final dateDays = daysLeft?.toDouble() ?? double.infinity;
      final kmFirst = kmDays <= dateDays;

      return (
        lembrete: lembrete,
        status: calcularStatus(lembrete: lembrete, meta: meta, kmAtual: kmAtual, hoje: hoje),
        progress: ((kmFirst ? kmUsed : daysUsed) ?? 0).clamp(0.0, 1.0).toDouble(),
        estimatedDays: kmFirst ? kmDays : dateDays,
        remaining: kmFirst
            ? (kmLeft == null ? '' : _remainingText(kmLeft, formatKm(kmLeft.abs())))
            : _remainingText(daysLeft!, _daysText(daysLeft.abs())),
        target: [
          if (metaKm != null) formatKm(metaKm),
          if (metaData != null) formatDate(metaData),
        ].join(' ou '),
      );
    }).toList();
    return summaries
      ..sort((a, b) {
        final byStatus = b.status.index.compareTo(a.status.index);
        return byStatus != 0 ? byStatus : a.estimatedDays.compareTo(b.estimatedDays);
      });
  }

  static String _remainingText(int left, String amount) {
    if (left == 0) return 'vence agora';
    if (left < 0) return 'venceu há $amount';
    return left == 1 ? 'falta $amount' : 'faltam $amount';
  }

  static String _daysText(int days) {
    if (days >= 60) return '${days ~/ 30} meses';
    return days == 1 ? '1 dia' : '$days dias';
  }

  /// Próximos avisos depois de `agora`, sempre às 9h: o primeiro cai no dia
  /// de `inicio` e os seguintes se repetem a cada `repeticaoDias`.
  static List<DateTime> proximosAvisos({
    required DateTime inicio,
    required int repeticaoDias,
    required DateTime agora,
    int quantidade = 3,
  }) {
    // O formulário aceita 0; sem isso a divisão abaixo falharia.
    final repeticao = repeticaoDias < 1 ? 1 : repeticaoDias;
    final primeiro = DateTime(inicio.year, inicio.month, inicio.day, 9);
    var k = primeiro.isAfter(agora) ? 0 : agora.difference(primeiro).inDays ~/ repeticao;
    final avisos = <DateTime>[];
    while (avisos.length < quantidade) {
      final aviso = DateTime(primeiro.year, primeiro.month, primeiro.day + k * repeticao, 9);
      if (aviso.isAfter(agora)) avisos.add(aviso);
      k++;
    }
    return avisos;
  }
}
