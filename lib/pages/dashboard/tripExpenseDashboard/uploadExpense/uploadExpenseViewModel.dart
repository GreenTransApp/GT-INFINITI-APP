import 'dart:async';

import 'package:gtlmd/base/baseViewModel.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/uploadExpense/uploadExpenseRepository.dart';
import 'package:gtlmd/pages/login/models/UpdatePasswordModel.dart';

class UploadExpenseViewModel  extends BaseViewModel {
  final UploadExpenseRepository _repo = UploadExpenseRepository();
  StreamController<bool> viewDialog = StreamController();

  StreamController<CommonUpdateModel> updateExpenseLiveData =
      StreamController();

  UploadExpenseViewModel() {
    viewDialog = _repo.viewDialog;
    isErrorLiveData = _repo.isErrorLiveData;
    updateExpenseLiveData = _repo.updateExpenseResp;
  }



  void updateExpenseDocument(Map<String, String> params) {
    _repo.UpdateExpenseDocument(params);
  }

 
}

