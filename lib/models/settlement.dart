class Settlement {
  const Settlement({
    required this.id,
    required this.groupId,
    required this.fromUid,
    required this.toUid,
    required this.amountCentavos,
    required this.status,
    required this.method,
    required this.note,
    this.createdAt,
  });

  static const statusPending = 'pending';
  static const statusSettled = 'settled';
  static const methods = ['GCash', 'Cash', 'Bank', 'Other'];

  final String id;
  final String groupId;
  final String fromUid;
  final String toUid;
  final int amountCentavos;
  final String status;
  final String method;
  final String note;
  final DateTime? createdAt;

  bool get isPending => status == statusPending;
  bool get isSettled => status == statusSettled;

  factory Settlement.fromMap(
      String id,
      Map<String, dynamic> data, {
        DateTime? createdAt,
      }) {
    final groupId = data['groupId'];
    final fromUid = data['fromUid'];
    final toUid = data['toUid'];
    final amount = data['amountCentavos'];
    final status = data['status'];
    if (groupId is! String ||
        fromUid is! String ||
        toUid is! String ||
        amount is! int ||
        status is! String) {
      throw const FormatException(
        'The saved settlement has invalid or missing fields.',
      );
    }
    final method = data['method'];
    final note = data['note'];
    return Settlement(
      id: id,
      groupId: groupId,
      fromUid: fromUid,
      toUid: toUid,
      amountCentavos: amount,
      status: status,
      method: method is String ? method : 'Other',
      note: note is String ? note : '',
      createdAt: createdAt,
    );
  }
}