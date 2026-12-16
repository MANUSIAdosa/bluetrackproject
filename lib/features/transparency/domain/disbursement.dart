/// Status of a single conservation fund disbursement.
enum DisbursementStatus {
  disalurkan,
  menunggu;

  static DisbursementStatus fromJson(String raw) =>
      raw == 'disalurkan' ? DisbursementStatus.disalurkan : DisbursementStatus.menunggu;
}

/// One public disbursement record from `assets/mock/disbursements.json`.
class Disbursement {
  const Disbursement({
    required this.id,
    required this.locationId,
    required this.category,
    required this.amount,
    required this.status,
    required this.dueDate,
    required this.executor,
    required this.proofPhoto,
  });

  final String id;
  final String locationId;
  final String category;
  final int amount;
  final DisbursementStatus status;
  final DateTime dueDate;
  final String executor;
  final String proofPhoto;

  bool get isDisbursed => status == DisbursementStatus.disalurkan;

  factory Disbursement.fromJson(Map<String, dynamic> json) {
    return Disbursement(
      id: json['id'] as String? ?? '',
      locationId: json['locationId'] as String? ?? '',
      category: json['category'] as String? ?? '',
      amount: (json['amount'] as num?)?.toInt() ?? 0,
      status: DisbursementStatus.fromJson(json['status'] as String? ?? ''),
      dueDate: DateTime.tryParse(json['dueDate'] as String? ?? '') ??
          DateTime.utc(2026),
      executor: json['executor'] as String? ?? '',
      proofPhoto: json['proofPhoto'] as String? ?? '',
    );
  }
}

/// Aggregated public transparency view separating Fund A (100% program)
/// and Fund B (platform operational support).
class TransparencyOverview {
  const TransparencyOverview({
    required this.disbursements,
    required this.fundADisbursed,
    required this.fundAPending,
    required this.fundBTotal,
    required this.fundBAllocated,
  });

  final List<Disbursement> disbursements;
  final int fundADisbursed;
  final int fundAPending;
  final int fundBTotal;
  final int fundBAllocated;

  int get fundATotal => fundADisbursed + fundAPending;
  int get fundBRemaining => fundBTotal - fundBAllocated;
}
