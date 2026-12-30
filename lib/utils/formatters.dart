String formatNumber(num value, {int decimals = 0}) {
  final parts = value.toStringAsFixed(decimals).split('.');
  final integer = parts[0].replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]}.');
  return parts.length == 1 ? integer : '$integer,${parts[1]}';
}

String formatCurrency(num value) => 'R\$ ${formatNumber(value, decimals: 2)}';

String formatKm(num km) => '${formatNumber(km)} km';

String formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
