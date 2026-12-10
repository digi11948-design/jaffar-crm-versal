import '../core/helpers/format.dart';

class LeadModel {
  final String id;
  final String leadCode;
  final String businessName;
  final String? contactPerson;
  final String? phone;
  final String status;
  final String? source;
  final String? temperature;
  final String? priority;
  final String? ownerId;
  final String? ownerName;
  final String approvalStatus;
  final String? approvalNote;
  final bool isDeleted;
  final DateTime? createdAt;
  final bool hasPendingUpdate;

  const LeadModel({
    required this.id,
    required this.leadCode,
    required this.businessName,
    this.contactPerson,
    this.phone,
    required this.status,
    this.source,
    this.temperature,
    this.priority,
    this.ownerId,
    this.ownerName,
    required this.approvalStatus,
    this.approvalNote,
    this.isDeleted = false,
    this.createdAt,
    this.hasPendingUpdate = false,
  });

  factory LeadModel.fromMap(Map<String, dynamic> map) {
    final ownerMap = asMap(map['owner']);
    return LeadModel(
      id: map['id']?.toString() ?? '',
      leadCode: map['lead_code']?.toString() ?? '',
      businessName: map['business_name']?.toString() ?? '',
      contactPerson: map['contact_person']?.toString(),
      phone: map['phone']?.toString(),
      status: map['status']?.toString() ?? 'fresh',
      source: map['source']?.toString(),
      temperature: map['temperature']?.toString(),
      priority: map['priority']?.toString(),
      ownerId: map['owner_id']?.toString(),
      ownerName: ownerMap['full_name']?.toString(),
      approvalStatus: map['approval_status']?.toString() ?? 'pending',
      approvalNote: map['approval_note']?.toString(),
      isDeleted: map['is_deleted'] == true,
      createdAt: map['created_at'] != null ? DateTime.tryParse(map['created_at'].toString()) : null,
      hasPendingUpdate: map['has_pending_update'] == true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'lead_code': leadCode,
      'business_name': businessName,
      'contact_person': contactPerson,
      'phone': phone,
      'status': status,
      'source': source,
      'temperature': temperature,
      'priority': priority,
      'owner_id': ownerId,
      'approval_status': approvalStatus,
      'approval_note': approvalNote,
      'is_deleted': isDeleted,
      'created_at': createdAt?.toIso8601String(),
    };
  }
}
