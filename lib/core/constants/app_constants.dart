/// Jaffar CRM Application Enums & Constants

enum AppRole {
  admin('admin', 'Admin'),
  manager('manager', 'Manager'),
  salesAgent('sales_agent', 'Sales Agent');

  final String code;
  final String label;
  const AppRole(this.code, this.label);

  static AppRole fromCode(String? code) {
    switch (code?.toLowerCase()) {
      case 'admin':
        return AppRole.admin;
      case 'manager':
        return AppRole.manager;
      case 'sales_agent':
      default:
        return AppRole.salesAgent;
    }
  }
}

enum ApprovalStatus {
  pending('pending', 'Pending Approval'),
  approved('approved', 'Approved'),
  rejected('rejected', 'Rejected');

  final String code;
  final String label;
  const ApprovalStatus(this.code, this.label);

  static ApprovalStatus fromCode(String? code) {
    switch (code?.toLowerCase()) {
      case 'approved':
        return ApprovalStatus.approved;
      case 'rejected':
        return ApprovalStatus.rejected;
      case 'pending':
      default:
        return ApprovalStatus.pending;
    }
  }
}

enum LeadStatus {
  fresh('fresh', 'Fresh Lead'),
  contacted('contacted', 'Contacted'),
  qualified('qualified', 'Qualified'),
  meetingScheduled('meeting_scheduled', 'Meeting Scheduled'),
  quotationSent('quotation_sent', 'Quotation Sent'),
  negotiation('negotiation', 'Negotiation'),
  won('won', 'Won'),
  lost('lost', 'Lost'),
  junk('junk', 'Junk / Invalid');

  final String code;
  final String label;
  const LeadStatus(this.code, this.label);

  static LeadStatus fromCode(String? code) {
    for (final s in LeadStatus.values) {
      if (s.code == code?.toLowerCase()) return s;
    }
    return LeadStatus.fresh;
  }
}

enum LeadTemperature {
  hot('hot', 'Hot'),
  warm('warm', 'Warm'),
  cold('cold', 'Cold');

  final String code;
  final String label;
  const LeadTemperature(this.code, this.label);

  static LeadTemperature fromCode(String? code) {
    switch (code?.toLowerCase()) {
      case 'hot':
        return LeadTemperature.hot;
      case 'cold':
        return LeadTemperature.cold;
      case 'warm':
      default:
        return LeadTemperature.warm;
    }
  }
}

enum LeadPriority {
  high('high', 'High'),
  medium('medium', 'Medium'),
  low('low', 'Low');

  final String code;
  final String label;
  const LeadPriority(this.code, this.label);

  static LeadPriority fromCode(String? code) {
    switch (code?.toLowerCase()) {
      case 'high':
        return LeadPriority.high;
      case 'low':
        return LeadPriority.low;
      case 'medium':
      default:
        return LeadPriority.medium;
    }
  }
}
