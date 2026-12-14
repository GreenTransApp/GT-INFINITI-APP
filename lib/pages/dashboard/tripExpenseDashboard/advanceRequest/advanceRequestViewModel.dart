 import 'dart:async';

import 'package:gtlmd/base/baseViewModel.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/advanceRequest/advanceRequestRepository.dart';
import 'package:gtlmd/pages/login/models/UpdatePasswordModel.dart';

class AdvanceRequestViewModel extends BaseViewModel{
 final AdvanceRequestRepository _repo = AdvanceRequestRepository();
  StreamController<bool> viewDialog = StreamController();

  StreamController<CommonUpdateModel> updateAmtLiveData =
      StreamController();

  AdvanceRequestViewModel() {
    viewDialog = _repo.viewDialog;
    isErrorLiveData = _repo.isErrorLiveData;
    updateAmtLiveData = _repo.updateAmtResp;
  }



  void updateAmount(Map<String, String> params) {
    _repo.UpdateAmount(params);
  }

 
}
