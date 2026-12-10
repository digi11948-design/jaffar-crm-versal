import 'package:intl/intl.dart';

final NumberFormat _numFmt = NumberFormat.decimalPattern();

num toNum(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v;
  return num.tryParse(v.toString()) ?? 0;
}

String fmtNum(dynamic v) => _numFmt.format(toNum(v).round());

String fmtPkr(dynamic v) => 'Rs. ${fmtNum(v)}';

/// 1500000 -> "Rs. 1.50M", 12300 -> "Rs. 12.3K", 800 -> "Rs. 800"
String fmtPkrShort(dynamic v) {
  final n = toNum(v).toDouble();
  if (n >= 1000000) return 'Rs. ${(n / 1000000).toStringAsFixed(2)}M';
  if (n >= 1000) return 'Rs. ${(n / 1000).toStringAsFixed(1)}K';
  return 'Rs. ${n.toStringAsFixed(0)}';
}

String money(dynamic v, [dynamic cur]) {
  final c = (cur ?? 'PKR').toString();
  final formatted = fmtNum(v);
  if (c == 'PKR') return 'Rs. $formatted';
  if (c == 'USD') return '\$ $formatted';
  return '$c $formatted';
}

/// "failed_logins_24h" -> "Failed logins 24h"
String humanize(String key) {
  final s = key.replaceAll('_', ' ').trim();
  if (s.isEmpty) return s;
  return s[0].toUpperCase() + s.substring(1);
}

Map<String, dynamic> asMap(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

List<dynamic> asList(dynamic v) => v is List ? v : <dynamic>[];

String fmtDateTime(dynamic iso) {
  final d = DateTime.tryParse(iso?.toString() ?? '')?.toLocal();
  if (d == null) return '-';
  return DateFormat('dd MMM yyyy, hh:mm a').format(d);
}

/// "2026-11-21T10:30:00Z" -> "21 Nov 2026". Khali ya ghalat value par "-".
String dmy(dynamic iso) {
  final d = DateTime.tryParse(iso?.toString() ?? '')?.toLocal();
  if (d == null) return '-';
  return DateFormat('dd MMM yyyy').format(d);
}

/// `dmy` ka doosra naam, taake naye pages `fmtDate` bhi use kar saken.
String fmtDate(dynamic iso) => dmy(iso);

String timeAgo(dynamic iso) {
  final d = DateTime.tryParse(iso?.toString() ?? '')?.toLocal();
  if (d == null) return '-';
  final diff = DateTime.now().difference(d);
  if (diff.inSeconds < 60) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return DateFormat('dd MMM yyyy').format(d);
}