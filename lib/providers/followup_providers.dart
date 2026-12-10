import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

SupabaseClient get _db => Supabase.instance.client;

List<Map<String, dynamic>> _rows(dynamic r) =>
    List<Map<String, dynamic>>.from(r as List);

final followUpsProvider =
FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final r = await _db
      .from('follow_ups')
      .select('id,due_at,status,follow_up_type,notes,outcome_notes,'
      'lead:leads(id,business_name,lead_code),'
      'assignee:profiles!assigned_to(full_name)')
      .order('due_at')
      .limit(500);
  return _rows(r);
});

final transferRequestsProvider =
FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final r = await _db
      .from('lead_transfer_requests')
      .select('id,reason,created_at,suggested_owner,'
      'lead:leads(business_name,lead_code),'
      'requester:profiles!requested_by(full_name)')
      .eq('status', 'pending')
      .order('created_at');
  return _rows(r);
});
