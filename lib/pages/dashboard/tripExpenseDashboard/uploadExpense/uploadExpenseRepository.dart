import 'dart:async';
import 'dart:convert';

import 'package:gtlmd/base/BaseRepository.dart';
import 'package:gtlmd/pages/login/models/UpdatePasswordModel.dart';
import 'package:gtlmd/service/connectionCheckService.dart';

import '../../../../api/HttpCalls.dart';
import '../../../../common/commonResponse.dart';

class UploadExpenseRepository extends BaseRepository {
  StreamController<String> isErrorLiveData = StreamController();
  StreamController<bool> viewDialog = StreamController();
  StreamController<CommonUpdateModel> updateExpenseResp = StreamController();

  Future<void> UpdateExpenseDocument(Map<String, String> params) async {
    viewDialog.add(true);
    final hasInternet = await NetworkStatusService().hasConnection;

    if (hasInternet) {
      // CommonResponse resp = await apiPostWithModel("${lmdUrl}UpdateTripAmountAndExpense", params);
      CommonResponse resp = await apiPostWithModel(
          "${lmdUrl}UpdateTripAmountAndExpenseWithImgs", params);
      viewDialog.add(false);
      if (resp.commandStatus == 1) {
        Map<String, dynamic> table = jsonDecode(resp.dataSet.toString());
        List<dynamic> list = table.values.first;
        List<CommonUpdateModel> resultList = List.generate(
            list.length, (index) => CommonUpdateModel.fromJson(list[index]));
        CommonUpdateModel validateResponse = resultList[0];

        if (validateResponse.CommandStatus == 1) {
          updateExpenseResp.add(resultList[0]);
        } else {
          isErrorLiveData.add(validateResponse.CommandMessage!);
        }
      } else {
        isErrorLiveData.add(resp.commandMessage.toString());
      }
    } else {
      viewDialog.add(false);
      isErrorLiveData.add("No Internet available");
    }
    // saveUnDeliveryLiveData.add(resp);
  }
}
