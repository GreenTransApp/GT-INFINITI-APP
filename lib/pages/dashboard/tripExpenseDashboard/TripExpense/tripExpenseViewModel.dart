import 'dart:async';

import 'package:gtlmd/base/baseViewModel.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/TripExpense/model/expenseHistoryModel.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/TripExpense/model/tripExpenseModel.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/TripExpense/tripExpenseRepository.dart';

class TripExpenseViewModel extends BaseViewModel {
   TripExpenseRepository _repo = TripExpenseRepository();
  StreamController<List<TripExpenseModel>> tripsListData =
      StreamController<List<TripExpenseModel>>();
  StreamController<List<ExpenseHistoryModel>> requestHistoryList =
      StreamController<List<ExpenseHistoryModel>>();
  StreamController<bool> viewDialog = StreamController();
    StreamController<TripExpenseModel> validateTripLiveData =
      StreamController();

  TripExpenseViewModel() {
    tripsListData = _repo.tripsListData;
    requestHistoryList = _repo.requestHistoryList;
    viewDialog = _repo.viewDialog;
    isErrorLiveData = _repo.isErrorLiveData;

  }

  void getTripsList(Map<String, String> params) {
    _repo.getTripsList(params);
  }


}
