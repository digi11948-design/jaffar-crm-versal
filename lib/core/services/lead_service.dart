import 'package:supabase_flutter/supabase_flutter.dart';

class LeadService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Stream<List<Map<String, dynamic>>> getLeadsStream({
    required String role,
    required String userId,
  }) {
    // Agar role 'agent' hai, toh sirf apne leads ka stream return karein
    if (role == 'agent') {
      return _supabase
          .from('leads')
          .stream(primaryKey: ['id'])
          .eq('owner_id', userId)
          .map((data) => List<Map<String, dynamic>>.from(data));
    }
    // Agar role 'manager' ya 'admin' hai, toh saare leads ka stream return karein
    else {
      return _supabase
          .from('leads')
          .stream(primaryKey: ['id'])
          .order('created_at', ascending: false)
          .map((data) => List<Map<String, dynamic>>.from(data));
    }
  }

  Future<void> updateApprovalStatus({
    required String leadId,
    required String status,
    String? note,
  }) async {
    await _supabase.from('leads').update({
      'approval_status': status,
      if (note != null) 'approval_note': note,
      if (status == 'approved') 'approved_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', leadId);
  }
}