class AdvanceRequestJsonParams {
  int? tripid;
  String? expensetype;
  String? drivercode;
  String? amount;
  String? speechtext;

  AdvanceRequestJsonParams({
    this.expensetype,
    this.tripid,
    this.drivercode,
    this.amount,
    this.speechtext,
  });

  AdvanceRequestJsonParams.fromJson(Map<String, dynamic> json) {
    tripid = json['tripid'];
    expensetype = json['expensetype'];
    drivercode = json['drivercode'];
    amount = json['amount'];
    speechtext = json['speechtext'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {};
    data['tripid'] = tripid;
    data['expensetype'] = expensetype;
    data['drivercode'] = drivercode;
    data['amount'] = amount;
    data['speechtext'] = speechtext;
    return data;
  }
}
