import 'dart:async';

import 'package:gtlmd/base/baseViewModel.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/TripExpense/model/expenseHistoryModel.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/TripExpense/tripExpenseRepository.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/tripExpenseHistory/tripExpenseHistoryRepository.dart';

class TripExpenseHistoryViewModel extends BaseViewModel {
TripExpenseHistoryRepository _repo = TripExpenseHistoryRepository();
  StreamController<bool> viewDialog = StreamController();
  StreamController<List<ExpenseHistoryModel>> requestHistoryList =
      StreamController<List<ExpenseHistoryModel>>();

  TripExpenseHistoryViewModel() {
    viewDialog = _repo.viewDialog;
    isErrorLiveData = _repo.isErrorLiveData;
    requestHistoryList = _repo.historyListData;
    
  }
  
    void getExpenseHistory(Map<String, String> params) {
    _repo.getExpenseHistory(params);
  }
}
