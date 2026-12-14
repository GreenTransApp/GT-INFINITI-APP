   import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:get/get.dart';
import 'package:gtlmd/common/Colors.dart';
import 'package:gtlmd/common/Toast.dart';
import 'package:gtlmd/common/Utils.dart';
import 'package:gtlmd/common/alertBox/loadingAlertWithCancel.dart';
import 'package:gtlmd/design_system/size_config.dart';
import 'package:gtlmd/pages/attendance/models/attendanceModel.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/TripExpense/model/expenseHistoryModel.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/TripExpense/model/tripExpenseModel.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/TripExpense/tripExpenseViewModel.dart';



import 'package:gtlmd/service/locationService/locationService.dart';
import 'package:gtlmd/tiles/tripExpenseTile.dart';
import 'package:lottie/lottie.dart';

class TripExpensListPage extends StatefulWidget {
   
  const TripExpensListPage({super.key});

  @override
  State<TripExpensListPage> createState() => TripExpensListPageState();
}

class TripExpensListPageState extends State<TripExpensListPage> {
 List<TripExpenseModel> _tripList = List.empty(growable: true);
 List<ExpenseHistoryModel> _requestHistoryList = List.empty(growable: true);
  List<TripExpenseModel> filterList = List.empty(growable: true);
  late AttendanceModel _attendanceModel = AttendanceModel();
  late LoadingAlertService loadingAlertService;
  TripExpenseViewModel viewModel = TripExpenseViewModel();
  final List<StreamSubscription> _subscription = [];
  final locationService = LocationService();
  final TextEditingController _searchController = TextEditingController();
  late String query = "";
  @override
  void initState() {
    super.initState();
    // _deliveryList = widget.deliveryList;
    
    WidgetsBinding.instance.addPostFrameCallback(
        (_) => loadingAlertService = LoadingAlertService(context: context));
    setObservers();
    onRefresh();
  }

  setObservers() {
    _subscription.add(viewModel.viewDialog.stream.listen((showLoading) async {
      if (showLoading) {
        setState(() {
          loadingAlertService.showLoading();
        });
      } else {
        setState(() {
          loadingAlertService.hideLoading();
        });
      }
    }));

    _subscription.add(viewModel.isErrorLiveData.stream.listen((errMsg) {
      failToast(errMsg);
    }));

    _subscription.add(viewModel.tripsListData.stream.listen((data) {
      setState(() {
        _tripList = data;
        filterList = _tripList;
        
      });
    }));
    _subscription.add(viewModel.requestHistoryList.stream.listen((data) {
      setState(() {
        _requestHistoryList = data;
      });

    }));
    
  }


 


  @override
  void dispose() {
    for (var sub in _subscription) {
      sub.cancel();
    }
    super.dispose();
  }

  void getTripList() {
    Map<String, String> params = {
      "prmcompanyid": savedUser.companyid.toString(),
      "prmusercode": savedUser.usercode.toString(),
      "prmmenucode": "GTLMD_TRIPEXPENSE",
      "prmsessionid": savedUser.sessionid.toString(),

      /// O for open and C for close
    };

    viewModel.getTripsList(params);
  }

  Future<void> onRefresh() async {
    getTripList();
  }

  void updateSearch(String newQuery) {
    List<TripExpenseModel> newMatchQuery = [];

    if (newQuery.isEmpty) {
      setState(() {
        query = '';
        filterList = _tripList;
      });
    } else {
      for (var trip in _tripList) {
        if (trip.tripid
            .toString()
            .toLowerCase()
            .contains(newQuery.toLowerCase())) {
          newMatchQuery.add(trip);
        }
      }
      setState(() {
        query = newQuery;
        filterList = newMatchQuery;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: Colors.white,
      backgroundColor: CommonColors.colorPrimary,
      onRefresh: onRefresh,
      child: Scaffold(
        body: Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(SizeConfig.largeRadius),
          ),
          child: Container(
            color: CommonColors.blueGrey?.withAlpha((0.1 * 255).toInt()),
            child: Column(
              children: [
                Expanded(
                  child: (filterList.isEmpty) == true
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Lottie.asset("assets/emptyDelivery.json",
                                      height: 150),
                                  Text(
                                    "No Trips",
                                    style: TextStyle(
                                        fontSize: SizeConfig.mediumTextSize,
                                        color: CommonColors.appBarColor),
                                  )
                                ],
                              ),
                            ),
                          ],
                        )
                      : ListView.builder(
                        
                          shrinkWrap: true,
                          // physics: const BouncingScrollPhysics(),
                           physics: const AlwaysScrollableScrollPhysics(),
                          itemCount: filterList.length,
                          itemBuilder: (context, index) {
                            var currentData = filterList[index];
                            return TripExpenseTile(
                              model: currentData,
                              requestHistoryModel: _requestHistoryList,
                              attendanceModel: _attendanceModel,
                              onRefresh: onRefresh,
                              
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
