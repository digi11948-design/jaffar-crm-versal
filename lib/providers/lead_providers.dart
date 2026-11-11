import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'dashboard_providers.dart';
import 'followup_providers.dart';
import 'meeting_providers.dart';

SupabaseClient get _db => Supabase.instance.client;

List<Map<String, dynamic>> _rows(dynamic r) =>
    List<Map<String, dynamic>>.from(r as List);

/// Leads the current user is allowed to see (the database filters them).
/// Each row also carries `has_pending_update` (true when an Agent update is
/// still waiting for Manager approval).
final leadsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final r = await _db
      .from('leads')
      .select('id,lead_code,business_name,contact_person,phone,status,source,'
          'temperature,priority,owner_id,created_at,'
          'approval_status,approval_note,'
          'owner:profiles!owner_id(full_name)')
      .eq('is_deleted', false)
      .order('created_at', ascending: false)
      .limit(500);
  final pend =
      await _db.from('lead_updates').select('lead_id').eq('status', 'pending');
  final pendingIds = {for (final p in _rows(pend)) p['lead_id'].toString()};
  return [
    for (final l in _rows(r))
      {...l, 'has_pending_update': pendingIds.contains(l['id'].toString())},
  ];
});

/// Active Sales Agents (Manager and Admin use this to assign leads).
final agentsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final r = await _db
      .from('profiles')
      .select('id,full_name')
      .eq('role', 'sales_agent')
      .eq('status', 'active')
      .order('full_name');
  return _rows(r);
});

final leadStatusesProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final r = await _db
      .from('status_options')
      .select('code,label')
      .eq('category', 'lead_status')
      .eq('is_active', true)
      .order('sort_order');
  return _rows(r);
});

/// One lead plus its updates, status history and ownership history.
final leadDetailProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>((ref, id) async {
  final lead = await _db
      .from('leads')
      .select('*, owner:profiles!owner_id(full_name)')
      .eq('id', id)
      .single();
  final updates = await _db
      .from('lead_updates')
      .select('id,proposed_status,note,meeting_at,meeting_type,followup_at,'
          'status,decision_note,decided_at,created_at,'
          'by:profiles!submitted_by(full_name),'
          'decider:profiles!decided_by(full_name)')
      .eq('lead_id', id)
      .order('created_at', ascending: false);
  final status = await _db
      .from('lead_status_history')
      .select('old_status,new_status,created_at')
      .eq('lead_id', id)
      .order('created_at', ascending: false);
  final owners = await _db
      .from('lead_ownership_history')
      .select('reason,created_at,'
          'from:profiles!from_owner(full_name),to:profiles!to_owner(full_name)')
      .eq('lead_id', id)
      .order('created_at', ascending: false);
  return {
    'lead': Map<String, dynamic>.from(lead),
    'updates': _rows(updates),
    'status_history': _rows(status),
    'owner_history': _rows(owners),
  };
});

/// Manager / Admin inbox: leads and lead updates waiting for approval.
final pendingApprovalsProvider = FutureProvider.autoDispose<
    Map<String, List<Map<String, dynamic>>>>((ref) async {
  final leads = await _db
      .from('leads')
      .select('id,lead_code,business_name,contact_person,phone,status,'
          'created_at,owner:profiles!owner_id(full_name)')
      .eq('approval_status', 'pending')
      .eq('is_deleted', false)
      .order('created_at');
  final updates = await _db
      .from('lead_updates')
      .select('id,lead_id,proposed_status,note,meeting_at,meeting_type,'
          'followup_at,created_at,'
          'lead:leads(id,lead_code,business_name,status),'
          'by:profiles!submitted_by(full_name)')
      .eq('status', 'pending')
      .order('created_at');
  return {'leads': _rows(leads), 'updates': _rows(updates)};
});

/// Real-time: when any of these tables change, refresh the screens.
/// Watch this once from each home screen (it lives while the screen lives).
final liveSyncProvider = Provider.autoDispose<void>((ref) {
  Timer? debounce;

  void refreshAll() {
    debounce?.cancel();
    debounce = Timer(const Duration(milliseconds: 400), () {
      ref.invalidate(leadsProvider);
      ref.invalidate(leadDetailProvider);
      ref.invalidate(pendingApprovalsProvider);
      ref.invalidate(followUpsProvider);
      ref.invalidate(meetingsProvider);
      ref.invalidate(tasksProvider);
      ref.invalidate(agentDashboardProvider);
      ref.invalidate(managerDashboardProvider);
      ref.invalidate(adminDashboardProvider);
    });
  }

  final channel = _db.channel('crm-live');
  for (final t in const [
    'leads',
    'lead_updates',
    'meetings',
    'follow_ups',
    'tasks'
  ]) {
    channel.onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: t,
      callback: (_) => refreshAll(),
    );
  }
  channel.subscribe();

  ref.onDispose(() {
    debounce?.cancel();
    _db.removeChannel(channel);
  });
});
