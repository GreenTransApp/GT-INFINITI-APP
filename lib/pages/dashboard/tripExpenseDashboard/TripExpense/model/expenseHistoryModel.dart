class ExpenseHistoryModel {
  String? transactionno;
  String? transactiontype;
  double? transactionamount;
  String? transactiondate;
  String? status;
  String? speechnote;
  String? passedtime;
  String? executivecontactno;
  bool? hasAudioContent;

  ExpenseHistoryModel({
    this.transactionno,
    this.transactiontype,
    this.transactionamount,
    this.transactiondate,
    this.status,
    this.speechnote,
    this.passedtime,
    this.executivecontactno,
    this.hasAudioContent,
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
      passedtime: json['passedtime']?.toString() ?? '',
      executivecontactno: json['executivecontactno']?.toString() ?? '',
      hasAudioContent: json['hasAudioContent'] == true ||
    json['hasAudioContent']?.toString().toLowerCase() == 'true' ||
    json['hasAudioContent']?.toString() == '1',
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
      'passedtime': passedtime,
      'executivecontactno': executivecontactno,
      'hasAudioContent': hasAudioContent
    };
  }
}
