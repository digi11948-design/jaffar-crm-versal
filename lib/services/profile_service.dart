import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<Map<String, dynamic>?> getProfile(String userId) async {
    final response = await _supabase
        .from('profiles')
        .select('*')
        .eq('id', userId)
        .maybeSingle();
    return response;
  }

  Future<List<Map<String, dynamic>>> getAgents() async {
    final response = await _supabase
        .from('profiles')
        .select('id, full_name, email, phone, status, created_at')
        .eq('role', 'sales_agent')
        .order('full_name');
    return List<Map<String, dynamic>>.from(response);
  }

  Future<void> updateProfile(String userId, Map<String, dynamic> data) async {
    await _supabase.from('profiles').update(data).eq('id', userId);
  }
}
