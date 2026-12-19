/// Status of a single conservation fund disbursement.
enum DisbursementStatus { disalurkan, menunggu }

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
    this.activityPhoto = '',
  });

  final String id;
  final String locationId;
  final String category;
  final int amount;
  final DisbursementStatus status;
  final DateTime dueDate;
  final String executor;
  final String proofPhoto;
  final String activityPhoto;

  bool get isDisbursed => status == DisbursementStatus.disalurkan;

  factory Disbursement.fromJson(Map<String, dynamic> json) {
    String requiredText(String key) {
      final value = json[key];
      if (value is! String || value.trim().isEmpty) throw FormatException(key);
      return value.trim();
    }

    String optionalText(String key) {
      final value = json[key];
      if (value == null) return '';
      if (value is! String) throw FormatException(key);
      return value.trim();
    }

    final amount = json['amount'];
    if (amount is! int || amount <= 0) throw const FormatException('amount');
    final rawDate = requiredText('dueDate');
    final date = DateTime.parse(rawDate);
    // DateTime.parse normalizes impossible dates such as 31 February.
    final canonical = date.toIso8601String();
    if (rawDate != canonical &&
        rawDate != canonical.replaceFirst('.000', '') &&
        rawDate != canonical.split('T').first) {
      throw const FormatException('dueDate');
    }
    final status = DisbursementStatus.values.byName(requiredText('status'));
    final proof = optionalText('proofPhoto');
    return Disbursement(
      id: requiredText('id'),
      locationId: requiredText('locationId'),
      category: requiredText('category'),
      amount: amount,
      status: status,
      dueDate: date,
      executor: requiredText('executor'),
      activityPhoto: optionalText('activityPhoto'),
      // The shared mock ledger uses generic report illustrations, not evidence.
      proofPhoto:
          status == DisbursementStatus.disalurkan &&
              !proof.startsWith('assets/mock/report_photo_')
          ? proof
          : '',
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
