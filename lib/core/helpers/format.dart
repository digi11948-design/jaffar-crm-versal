import 'package:intl/intl.dart';

final NumberFormat _numFmt = NumberFormat.decimalPattern();

num toNum(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v;
  return num.tryParse(v.toString()) ?? 0;
}

String fmtNum(dynamic v) => _numFmt.format(toNum(v).round());

String fmtPkr(dynamic v) => 'PKR ${fmtNum(v)}';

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
  return DateFormat('dd-MM-yyyy hh:mm a').format(d);
}