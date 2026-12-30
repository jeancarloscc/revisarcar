const _mesesPt = [
  'Janeiro', 'Fevereiro', 'Março', 'Abril', 'Maio', 'Junho',
  'Julho', 'Agosto', 'Setembro', 'Outubro', 'Novembro', 'Dezembro',
];

String chaveMes(DateTime data) => '${data.year}-${data.month.toString().padLeft(2, '0')}';

String chaveMesAtual() => chaveMes(DateTime.now());

String passoMes(String chave, int delta) {
  final partes = chave.split('-');
  final ano = int.parse(partes[0]);
  final mes = int.parse(partes[1]);
  final data = DateTime(ano, mes + delta, 1);
  return chaveMes(data);
}

String formatarChaveMes(String chave) {
  final partes = chave.split('-');
  final ano = int.parse(partes[0]);
  final mes = int.parse(partes[1]);
  return '${_mesesPt[mes - 1]} de $ano';
}

String nomeMes(String chave) => _mesesPt[int.parse(chave.split('-')[1]) - 1].toLowerCase();

/// Compares the spending of [month] with the month before; null when either has none.
String? compareWithPreviousMonth(String month, double total, double previousTotal) {
  if (total <= 0 || previousTotal <= 0) return null;
  final delta = ((total - previousTotal) / previousTotal * 100).round();
  final previousName = nomeMes(passoMes(month, -1));
  if (delta == 0) return 'Igual a $previousName';
  return '${delta.abs()}% a ${delta > 0 ? 'mais' : 'menos'} que em $previousName';
}
