import '../core/helpers/format.dart';

class MeetingModel {
  final String id;
  final String? leadId;
  final String? leadName;
  final String title;
  final String? meetingType;
  final DateTime? meetingTime;
  final String? status;
  final String? notes;
  final String? agentName;

  const MeetingModel({
    required this.id,
    this.leadId,
    this.leadName,
    required this.title,
    this.meetingType,
    this.meetingTime,
    this.status,
    this.notes,
    this.agentName,
  });

  factory MeetingModel.fromMap(Map<String, dynamic> map) {
    final leadMap = asMap(map['lead']);
    final agentMap = asMap(map['agent']);
    return MeetingModel(
      id: map['id']?.toString() ?? '',
      leadId: map['lead_id']?.toString(),
      leadName: leadMap['business_name']?.toString(),
      title: map['title']?.toString() ?? map['subject']?.toString() ?? 'Meeting',
      meetingType: map['meeting_type']?.toString(),
      meetingTime: map['meeting_time'] != null
          ? DateTime.tryParse(map['meeting_time'].toString())
          : map['created_at'] != null
              ? DateTime.tryParse(map['created_at'].toString())
              : null,
      status: map['status']?.toString() ?? 'scheduled',
      notes: map['notes']?.toString(),
      agentName: agentMap['full_name']?.toString(),
    );
  }
}
