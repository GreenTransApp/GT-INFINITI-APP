class TripExpenseModel {
  int? commandstatus;
  String? commandmessage;

  int? sno;
  int? tripid;
  String? opendttime;
  String? branchname;
  String? vehicleno;
  String? lastupdatedlocation;
  String? drivercode;
  String? drivername;
  String? mobileno;
  double? rating;
  String? status;

  double? totaladvance;
  double? totalfueladvance;
  double? totalfuelissued;
  double? totalrouteexpense;
  double? totalrepairandmaintenance;
  double? totalechallan;
  double? totalpenalties;
  double? totaltollexpense;
  double? totalamount;
  String? origincity;
  String? destinationcity;    

  TripExpenseModel({
    this.commandstatus,
    this.commandmessage,
    this.sno,
    this.tripid,
    this.opendttime,
    this.branchname,
    this.vehicleno,
    this.lastupdatedlocation,
    this.drivercode,
    this.drivername,
    this.mobileno,
    this.rating,
    this.status,
    this.totaladvance,
    this.totalfueladvance,
    this.totalfuelissued,
    this.totalrouteexpense,
    this.totalrepairandmaintenance,
    this.totalechallan,
    this.totalpenalties,
    this.totaltollexpense,
    this.totalamount,
    this.origincity,
    this.destinationcity,
  });

  TripExpenseModel.fromJson(Map<String, dynamic> json) {
    commandstatus = json['commandstatus'];
    commandmessage = json['commandmessage'];

    sno = json['sno'];
    tripid = json['tripid'];
    opendttime = json['opendttime']?.toString();
    branchname = json['branchname']?.toString();
    vehicleno = json['vehicleno']?.toString();
    lastupdatedlocation = json['lastupdatedlocation']?.toString();
    drivercode = json['drivercode']?.toString();
    drivername = json['drivername']?.toString();
    mobileno = json['mobileno']?.toString();
    rating = double.tryParse(json['rating']?.toString() ?? '');
    status = json['status']?.toString();

    totaladvance = double.tryParse(json['totaladvance']?.toString() ?? '');
    totalfueladvance = double.tryParse(json['totalfueladvance']?.toString() ?? '');
    totalfuelissued = double.tryParse(json['totalfuelissued']?.toString() ?? '');
    totalrouteexpense = double.tryParse(json['totalrouteexpense']?.toString() ?? '');
    totalrepairandmaintenance = double.tryParse(json['totalrepairandmaintenance']?.toString() ?? '');
    totalechallan = double.tryParse(json['totalechallan']?.toString() ?? '');
    totalpenalties = double.tryParse(json['totalpenalties']?.toString() ?? '');
    totaltollexpense = double.tryParse(json['totaltollexpense']?.toString() ?? '');
    totalamount = double.tryParse(json['totalamount']?.toString() ?? '');
    origincity = json['origincity']?.toString();
    destinationcity = json['destinationcity']?.toString();
  }

  Map<String, dynamic> toJson() {
    return {
      'commandstatus': commandstatus,
      'commandmessage': commandmessage,
      'sno': sno,
      'tripid': tripid,
      'opendttime': opendttime,
      'branchname': branchname,
      'vehicleno': vehicleno,
      'lastupdatedlocation': lastupdatedlocation,
      'drivercode': drivercode,
      'drivername': drivername,
      'mobileno': mobileno,
      'rating': rating,
      'status': status,
      'totaladvance': totaladvance,
      'totalfueladvance': totalfueladvance,
      'totalfuelissued': totalfuelissued,
      'totalrouteexpense': totalrouteexpense,
      'totalrepairandmaintenance': totalrepairandmaintenance,
      'totalechallan': totalechallan,
      'totalpenalties': totalpenalties,
      'totaltollexpense': totaltollexpense,
      'totalamount': totalamount,
      'origincity': origincity,
      'destinationcity': destinationcity,
    };
  }
}