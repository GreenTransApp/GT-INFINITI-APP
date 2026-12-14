class ExpenseHistoryModel {
  String? transactionno;
  String? transactiontype;
  double? transactionamount;
  String? transactiondate;
  String? status;
  String? speechnote;

  ExpenseHistoryModel({
    this.transactionno,
    this.transactiontype,
    this.transactionamount,
    this.transactiondate,
    this.status,
    this.speechnote,
  });

  factory ExpenseHistoryModel.fromJson(Map<String, dynamic> json) {
    return ExpenseHistoryModel(
      transactionno: json['transactionno']?.toString() ?? '',
      transactiontype: json['transactiontype']?.toString() ?? '',
      transactionamount:
          double.tryParse(json['transactionamount']?.toString() ?? '0') ?? 0,
      transactiondate: json['transactiondate']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      speechnote: json['speechnote']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'transactionno': transactionno,
      'transactiontype': transactiontype,
      'transactionamount': transactionamount,
      'transactiondate': transactiondate,
      'status': status,
      'speechnote': speechnote,
    };
  }
}