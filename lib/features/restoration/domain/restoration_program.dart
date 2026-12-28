class RestorationProgram {
  final String id, ecosystem, unit;
  final num? target;
  final num achieved, survivalRate;
  final List<num> conditionSeries;
  final DateTime startMonth;
  final List<RestorationStep> milestones;
  final String? beforePhoto, afterPhoto;
  final bool verified;
  final List<String> projectIds;
  double? get progress => (target ?? 0) <= 0 ? null : achieved / target!;
  RestorationProgram.fromJson(Map<String, dynamic> j)
    : id = j['id'],
      ecosystem = j['ecosystem'],
      unit = j['unit'],
      target = j['target'],
      achieved = j['achieved'],
      survivalRate = j['survivalRate'],
      conditionSeries = List<num>.from(j['conditionSeries']),
      startMonth = DateTime.parse("${j['startMonth']}-01"),
      milestones = [
        for (final m in j['milestones']) RestorationStep.fromJson(m),
      ]..sort((a, b) => a.date.compareTo(b.date)),
      beforePhoto = j['beforePhoto'],
      afterPhoto = j['afterPhoto'],
      verified = j['verified'],
      projectIds = List<String>.from(j['projectIds']) {
    if (conditionSeries.length != 12) {
      throw const FormatException('Expected twelve monthly values');
    }
  }
}

enum StepStatus { done, scheduled, overdue }

class RestorationStep {
  final DateTime date;
  final String id, en;
  final bool done;
  RestorationStep.fromJson(Map<String, dynamic> j)
    : date = DateTime.parse(j['date']),
      id = j['id'],
      en = j['en'],
      done = j['done'];

  /// A step is only overdue from the day after its date; it is never marked
  /// done just because the date has passed.
  StepStatus statusAt(DateTime now) {
    if (done) return StepStatus.done;
    final today = DateTime(now.year, now.month, now.day);
    return date.isBefore(today) ? StepStatus.overdue : StepStatus.scheduled;
  }
}
