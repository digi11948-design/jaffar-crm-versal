import 'package:supabase_flutter/supabase_flutter.dart';

class MeetingService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<List<Map<String, dynamic>>> getMeetings() async {
    final response = await _supabase
        .from('meetings')
        .select('*, lead:leads(business_name, contact_person), agent:profiles!agent_id(full_name)')
        .order('meeting_time', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  Future<void> createMeeting(Map<String, dynamic> data) async {
    await _supabase.from('meetings').insert(data);
  }

  Future<void> updateMeeting(String id, Map<String, dynamic> data) async {
    await _supabase.from('meetings').update(data).eq('id', id);
  }

  Future<void> deleteMeeting(String id) async {
    await _supabase.from('meetings').delete().eq('id', id);
  }
}
