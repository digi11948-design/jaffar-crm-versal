import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Quotations the signed-in user may see (the database filters them:
/// an Agent sees only his own, Manager and Admin see all).
final quotationsProvider =
FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final r = await Supabase.instance.client
      .from('quotations')
      .select('id,quotation_code,title,status,currency,subtotal,discount_type,'
      'discount_value,discount_amount,tax_rate,tax_amount,total,'
      'payment_terms,valid_until,notes,review_note,revision_no,created_at,'
      'lead:leads(business_name,lead_code),'
      'client:clients(business_name),'
      'agent:profiles!agent_id(full_name),'
      'quotation_items(description,quantity,unit_price,line_total,'
      'service_code,sort_order)')
      .order('created_at', ascending: false)
      .limit(500);
  return List<Map<String, dynamic>>.from(r as List);
});
