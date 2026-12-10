import 'package:supabase_flutter/supabase_flutter.dart';

class QuotationService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<List<Map<String, dynamic>>> getQuotations() async {
    final response = await _supabase
        .from('quotations')
        .select('*, lead:leads(business_name), quotation_items(*), agent:profiles!agent_id(full_name)')
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  Future<void> updateStatus(String quotationId, String status) async {
    await _supabase.from('quotations').update({
      'status': status,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', quotationId);
  }

  Future<void> decideQuotation({
    required String quotationId,
    required bool approve,
    String? note,
  }) async {
    await _supabase.rpc('decide_quotation', params: {
      'p_id': quotationId,
      'p_approve': approve,
      'p_note': note,
    });
  }

  Future<void> submitQuotation(String quotationId) async {
    await _supabase.rpc('submit_quotation', params: {
      'p_id': quotationId,
    });
  }
}
