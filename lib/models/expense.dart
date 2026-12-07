class Expense {
  const Expense({
    required this.id,
    required this.groupId,
    required this.title,
    required this.totalCentavos,
    required this.paidByUid,
    required this.splits,
    this.createdAt,
  });

  final String id;
  final String groupId;
  final String title;
  final int totalCentavos;
  final String paidByUid;

  /// Map of member UID -> owed amount in integer centavos.
  final Map<String, int> splits;

  /// Null briefly while waiting for Firestore serverTimestamp().
  final DateTime? createdAt;

  factory Expense.fromMap(
      String id,
      Map<String, dynamic> data, {
        DateTime? createdAt,
      }) {
    final groupId = data['groupId'];
    final title = data['title'];
    final totalCentavos = data['totalCentavos'];
    final paidByUid = data['paidByUid'];
    final rawSplits = data['splits'];

    if (groupId is! String ||
        title is! String ||
        totalCentavos is! int ||
        paidByUid is! String ||
        rawSplits is! Map) {
      throw const FormatException(
        'The saved expense has invalid or missing fields.',
      );
    }

    final parsedSplits = <String, int>{};
    rawSplits.forEach((key, value) {
      if (key is String && value is int) {
        parsedSplits[key] = value;
      }
    });

    return Expense(
      id: id,
      groupId: groupId,
      title: title,
      totalCentavos: totalCentavos,
      paidByUid: paidByUid,
      splits: Map<String, int>.unmodifiable(parsedSplits),
      createdAt: createdAt,
    );
  }
}