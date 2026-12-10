import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

SupabaseClient get _db => Supabase.instance.client;

List<Map<String, dynamic>> _rows(dynamic r) =>
    List<Map<String, dynamic>>.from(r as List);

/// Deals with their payments and handover (RLS: an Agent sees only his own).
final dealsProvider =
FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final r = await _db
      .from('deals')
      .select('id,deal_code,outcome,closing_amount,currency,lost_reason,'
      'verification_status,verification_note,marked_at,lead_id,'
      'lead:leads(business_name,lead_code),'
      'quotation:quotations(title),'
      'payments(id,amount,method,payment_type,status,paid_on,reference_no),'
      'project_handovers(id,status,verification_note,scope_summary)')
      .order('marked_at', ascending: false)
      .limit(300);
  return _rows(r);
});

/// Live notifications of the signed-in user (updates by itself).
final notificationsProvider =
StreamProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  final uid = _db.auth.currentUser?.id;
  if (uid == null) return const Stream.empty();
  return _db
      .from('notifications')
      .stream(primaryKey: ['id'])
      .eq('user_id', uid)
      .order('created_at', ascending: false)
      .limit(200);
});

final activitiesProvider =
FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final r = await _db
      .from('activities')
      .select('id,activity_type,description,occurred_at,lead:leads(business_name)')
      .order('occurred_at', ascending: false)
      .limit(300);
  return _rows(r);
});

final myProfileRowProvider =
FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final uid = _db.auth.currentUser!.id;
  final p = await _db.from('profiles').select().eq('id', uid).single();
  final now = DateTime.now();
  final month =
      '${now.year}-${now.month.toString().padLeft(2, '0')}-01';
  final t = await _db
      .from('targets')
      .select('revenue_target')
      .eq('user_id', uid)
      .eq('period_month', month)
      .maybeSingle();
  return {
    'profile': Map<String, dynamic>.from(p),
    'target': t == null ? null : t['revenue_target'],
  };
});
