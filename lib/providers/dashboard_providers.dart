import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<Map<String, dynamic>> _call(String fn) async {
  final res = await Supabase.instance.client.rpc(fn);
  return Map<String, dynamic>.from(res as Map);
}

/// Each function refuses anyone who is not allowed (checked in the database).
final adminDashboardProvider =
FutureProvider.autoDispose<Map<String, dynamic>>((ref) => _call('admin_dashboard'));

final managerDashboardProvider =
FutureProvider.autoDispose<Map<String, dynamic>>((ref) => _call('manager_dashboard'));

final agentDashboardProvider =
FutureProvider.autoDispose<Map<String, dynamic>>((ref) => _call('agent_dashboard'));
