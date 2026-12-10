import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

SupabaseClient get _db => Supabase.instance.client;

List<Map<String, dynamic>> _rows(dynamic r) =>
    List<Map<String, dynamic>>.from(r as List);

final meetingsProvider =
FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final r = await _db
      .from('meetings')
      .select('id,title,meeting_type,is_special,status,scheduled_start,'
      'location,meeting_link,outcome_notes,agent_id,'
      'lead:leads(business_name),'
      'agent:profiles!agent_id(full_name)')
      .order('scheduled_start')
      .limit(500);
  return _rows(r);
});

final tasksProvider =
FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final r = await _db
      .from('tasks')
      .select('id,title,description,category,priority,status,due_at,'
      'requires_verification,assigned_to,'
      'assignee:profiles!assigned_to(full_name)')
      .order('created_at', ascending: false)
      .limit(500);
  return _rows(r);
});

final taskCategoriesProvider =
FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final r = await _db
      .from('task_categories')
      .select('code,label,requires_verification')
      .eq('is_active', true)
      .order('sort_order');
  return _rows(r);
});
