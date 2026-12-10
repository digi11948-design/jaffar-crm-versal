import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// One call to the database function agent_dashboard_v2() (Script 015).
final agentDashboardV2Provider =
FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final r = await Supabase.instance.client.rpc('agent_dashboard_v2');
  return Map<String, dynamic>.from(r as Map);
});
