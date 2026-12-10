import '../core/helpers/format.dart';

class QuotationItemModel {
  final String? id;
  final String? serviceCode;
  final String description;
  final double quantity;
  final double unitPrice;
  final double lineTotal;

  const QuotationItemModel({
    this.id,
    this.serviceCode,
    required this.description,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
  });

  factory QuotationItemModel.fromMap(Map<String, dynamic> map) {
    final qty = toNum(map['quantity']).toDouble();
    final price = toNum(map['unit_price']).toDouble();
    final total = map['line_total'] != null ? toNum(map['line_total']).toDouble() : qty * price;
    return QuotationItemModel(
      id: map['id']?.toString(),
      serviceCode: map['service_code']?.toString(),
      description: map['description']?.toString() ?? '',
      quantity: qty,
      unitPrice: price,
      lineTotal: total,
    );
  }
}

class QuotationModel {
  final String id;
  final String quotationCode;
  final String title;
  final String status;
  final String currency;
  final double subtotal;
  final double discountAmount;
  final double taxAmount;
  final double total;
  final String? clientName;
  final String? validUntil;
  final List<QuotationItemModel> items;

  const QuotationModel({
    required this.id,
    required this.quotationCode,
    required this.title,
    required this.status,
    required this.currency,
    required this.subtotal,
    required this.discountAmount,
    required this.taxAmount,
    required this.total,
    this.clientName,
    this.validUntil,
    this.items = const [],
  });

  factory QuotationModel.fromMap(Map<String, dynamic> map) {
    final leadMap = asMap(map['lead']);
    final clientMap = asMap(map['client']);
    final name = (leadMap['business_name'] ?? clientMap['business_name'] ?? '').toString();
    final itemList = asList(map['quotation_items'])
        .map((i) => QuotationItemModel.fromMap(asMap(i)))
        .toList();

    return QuotationModel(
      id: map['id']?.toString() ?? '',
      quotationCode: map['quotation_code']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      status: map['status']?.toString() ?? 'draft',
      currency: map['currency']?.toString() ?? 'PKR',
      subtotal: toNum(map['subtotal']).toDouble(),
      discountAmount: toNum(map['discount_amount']).toDouble(),
      taxAmount: toNum(map['tax_amount']).toDouble(),
      total: toNum(map['total']).toDouble(),
      clientName: name.isNotEmpty ? name : null,
      validUntil: map['valid_until']?.toString(),
      items: itemList,
    );
  }
}
