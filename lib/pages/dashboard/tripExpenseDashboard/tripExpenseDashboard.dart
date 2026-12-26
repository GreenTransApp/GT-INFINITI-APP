

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:gtlmd/api/HttpCalls.dart';
import 'package:gtlmd/base/BaseRepository.dart';
import 'package:gtlmd/common/Colors.dart';
import 'package:gtlmd/common/Environment.dart';
import 'package:gtlmd/common/Toast.dart';
import 'package:gtlmd/common/Utils.dart';
import 'package:gtlmd/common/alertBox/commonAlertDialog.dart';
import 'package:gtlmd/common/alertBox/loadingAlertWithCancel.dart';
import 'package:gtlmd/common/commonModel/pageLinkJsonParams.dart';
import 'package:gtlmd/common/navDrawer/ExpenseNavDrawer.dart';
import 'package:gtlmd/common/navDrawer/navDrawer.dart';
import 'package:gtlmd/design_system/size_config.dart';
import 'package:gtlmd/navigateRoutes/Routes.dart';
import 'package:gtlmd/navigateRoutes/RoutesName.dart';
import 'package:gtlmd/pages/attendance/attendanceScreen.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/TripExpense/tripExpenseList.dart';
import 'package:gtlmd/pages/home/Model/notificationCountModel.dart';
import 'package:gtlmd/pages/home/homeViewModel.dart';
import 'package:gtlmd/pages/offlineView/dbHelper.dart';
import 'package:gtlmd/pages/routes/routesList/allotedRouteWidget.dart';
import 'package:gtlmd/pages/updateVersionScreen/updateVersionScreen.dart';
import 'package:gtlmd/service/locationService/locationService.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:url_launcher/url_launcher.dart';


class TripExpenseDashboard extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => _TripExpenseDashboard();
}

class _TripExpenseDashboard extends State<TripExpenseDashboard>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  String fromDt = "";
  String toDt = "";
  String viewFromDt = "";
  String viewToDt = "";
  late DateTime todayDateTime;
  late String smallDateTime;
  late LoadingAlertService loadingAlertService;
  



  bool menuCardVisibility = true;
  String menuTitle = "";
  // DateTime? nowTime;
  String formattedDate = '';

  Color? cardColor;
  
  late TabController _tabController;
  int offlinePodCount = 0;
  int offlineUndeliveryCount = 0;
  final locationService = LocationService();
  // final authService = AuthenticationService();
  bool showLocationWarning = false;
  int _selectedIndex = 3;
  
  
  
  
  
  final List<StreamSubscription> _subscriptions = [];
  final BaseRepository _baseRepo = BaseRepository();
  NotificationCountModel countModel = NotificationCountModel();
  String deviceId = "";
  static const String portalUrl = "https://gtjinni.com";
  String JINNI_URL = "";
  bool ENABLE_TRIPEXPENSE = true;
final HomeViewModel viewModel = HomeViewModel();
GlobalKey<TripExpensListPageState> tripExpenseListKey = GlobalKey();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
        (_) => loadingAlertService = LoadingAlertService(context: context));
    getLoginPrefs();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((timestamp) {
      ScreenDimension.width = MediaQuery.of(context).size.width;
      ScreenDimension.height = MediaQuery.of(context).size.height;
    });

    formattedDate = formatDate(DateTime.now().millisecondsSinceEpoch);
    debugPrint('Formatted date $formattedDate');
    todayDateTime = DateTime.now();
    smallDateTime = DateFormat('yyyy-MM-dd').format(todayDateTime);
    fromDt = smallDateTime.toString();
    toDt = smallDateTime.toString();
    DateTime fromdt = DateTime.parse(fromDt);
    DateTime todt = DateTime.parse(toDt);
    viewFromDt = DateFormat('dd-MM-yyyy').format(fromdt);
    viewToDt = DateFormat('dd-MM-yyyy').format(todt);
    fetchOfflineDrsCounts();
    // fetchLocationStartTimeInterval(); // Moved to getLoginPrefs
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        refreshScreen();
      }
    });
  ///midmile  open for  OTEX and OTEX Testing companyid only
      if( savedUser.companyid.toString() == "11223345" ||  savedUser.companyid.toString() == "99883345"){
        ENABLE_TRIPEXPENSE = false;
      } else{
        ENABLE_TRIPEXPENSE = true;
      }
    // Bluetooth().scan();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (var sub in _subscriptions) {
      sub.cancel();
    }
    super.dispose();
  }

  @override
  void didPopNext() {
    refreshScreen();
  }

  Future<void> refreshScreen() async {
    // Fluttertoast.showToast(msg: 'Refreshing');
    
    fetchOfflineDrsCounts();
    // getNotifiocaionCount();
  }


  openActionCentre() {
    PageLinkJsonParams param = PageLinkJsonParams(
      drivercode: savedUser.drivercode.toString(),
      grno: "",
    );
    Map<String, String> params = {
      "prmlinkpagemenucode": "GTI_LINKPAGEACTIONCENTRE",
      "prmjsondatastr": jsonEncode(param),
      "prmusercode": savedUser.usercode.toString(),
      "prmmenucode": "GTAPP_NOTIFICATIONPANEL",
      "prmsessionid": savedUser.sessionid.toString(),
      "prmloginbranchcode": savedUser.loginbranchcode.toString(),
      "prmloginbranchtype": savedUser.loginbranchtype.toString(),
    };

    printParams(params);
    _baseRepo.getInfinitiOpsLink(params);
  }

  openFuelForm() {
    PageLinkJsonParams param = PageLinkJsonParams(
      drivercode: savedUser.drivercode.toString(),
      grno: "",
    );
    Map<String, String> params = {
      "prmlinkpagemenucode": "GTI_FUELINGDETAILMASTER",
      "prmjsondatastr": jsonEncode(param),
      "prmusercode": savedUser.usercode.toString(),
      "prmmenucode": "GTAPP_FUELINGDETAIL",
      "prmsessionid": savedUser.sessionid.toString(),
      "prmloginbranchcode": savedUser.loginbranchcode.toString(),
      "prmloginbranchtype": savedUser.loginbranchtype.toString(),
    };

    printParams(params);
    _baseRepo.getInfinitiOpsLink(params);
  }

  fetchOfflineDrsCounts() async {
    try {
      int pod = await DBHelper.getPodEntryCount();
      int undelivery = await DBHelper.getUndeliveryCount();

      setState(() {
        offlinePodCount = pod;
        offlineUndeliveryCount = undelivery;
      });
    } catch (err) {
      failToast(err.toString());
    }
  }

  setObservers() {
    
   
   
    _subscriptions.add(viewModel.viewDialog.stream.listen((showLoading) {
      if (showLoading) {
        loadingAlertService.showLoading();
      } else {
        loadingAlertService.hideLoading();
      }
    }));

  
    _subscriptions
        .add(viewModel.validateDeviceLiveData.stream.listen((validate) async {
   
        if (validate.validlogin == "N" || validate.singledevice == "N") {
          failToast(validate.commandmessage.toString());
          authService.logout(context);
        } else if (validate.requiredaupdate == "Y") {
          failToast(validate.commandmessage.toString());
          _updateScreen(context);
          // } else if (validate.executiveid == null ||
          //     validate.employeeid == null) {
          // } else if (validate.executiveid == null) {
          //   failToast("Invalid User details");
          //   authService.logout(context);
        } else {
          if (isNullOrEmpty(savedUser.drivercode)) {
            // Get.off(UserDashboardPage());
            // failToast("Driver Details Not Found Please Contact Admin.");
            // authService.logout(context);
          }
           final value = await _baseRepo.returnValueFromCompAccPara({
          "prmvarname": "GENABLEGOOGLEMAPAPI",
          "prmcompanyid": savedLogin.companyid.toString(),
        });
        if (!isNullOrEmpty(value)) {
          ENABLE_GOOGLE_MAPS = value == "Y";
        }
        }
        // else if (isNullOrEmpty(validate.executiveid.toString()) == false &&
        //     int.parse(validate.executiveid.toString()) > 0) {
        //   // getNotifiocaionCount();
        //   // getDashboardDetails();
        // }
       
     
    }));

    _subscriptions.add(viewModel.isErrorLiveData.stream.listen((errMsg) {
      failToast(errMsg);
    }));
    _subscriptions.add(_baseRepo.isErrorLiveData.stream.listen((errMsg) {
      failToast(errMsg);
    }));

    _subscriptions.add(_baseRepo.viewDialog.stream.listen((showLoading) {
      if (showLoading) {
        loadingAlertService.showLoading();
      } else {
        loadingAlertService.hideLoading();
      }
    }));

    _subscriptions.add(
        viewModel.drsDateTimeUpdateLiveData.stream.listen((drsUpdate) async {
      if (drsUpdate.commandstatus == 1) {
        // if(drsUpdate.drsstatus == "O"){
        //     locationService.startService(activeDrsList,savedUser);
        // }else if(drsUpdate.drsstatus == "C"){
        //     locationService.stopService();
        // }
        //  else
        if (drsUpdate.commandmessage != null) {
          successToast(drsUpdate.commandmessage!);
        } else {
          successToast("Date time updated successfully");
        }
        
      } else {
        if (drsUpdate.commandmessage != null) {
          failToast(drsUpdate.commandmessage!);
        } else {
          failToast("Something went wrong");
        }
      }
    }));

   
    _subscriptions
        .add(viewModel.notificationCountLiveData.stream.listen((value) {
      if (value.commandstatus == 1) {
        setState(() {
          countModel = value;
          notificationCountModel = countModel;
        });
      } else {
        if (value.commandmessage != null) {
          failToast(value.commandmessage!);
        } else {
          failToast("Something went wrong");
        }
      }
    }));

    _subscriptions.add(_baseRepo.urlModel.stream.listen((value) async {
      // if (value != null) {
      if (value != null && value.commandstatus == 1) {
        var url = value.pageLink;
        debugPrint(url);
        if (url != null && url.isNotEmpty) {
          try {
            await launchUrl(
              Uri.parse(url),
              mode: LaunchMode.externalApplication,
            );
          } catch (_) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Could not launch URL',
                  ),
                ),
              );
            }
          }
        }
      } else {
        failToast(
            value.commandmessage ?? "Unable To Open Action Centre,INVALID URL");
      }
    }));
  }

  
  
  getLoginPrefs() {
    try {
      getLoginData().then((login) => {
            if (login.commandstatus == null || login.commandstatus == -1)
              {_goToLogin()}
            else
              {
                companyId = login.companyid.toString(),
                getUserData().then((user) => {
                      if (user.commandstatus == null ||
                          user.commandstatus == -1)
                        throw Exception("")
                      else
                        {
                          setObservers(),
                          validateDevice(),
                          
                        
                        }
                    })
              }
          });
    } catch (err) {
      debugPrint(err.toString());
      _goToLogin();
    }
  }

  _goToLogin() {
    Routes.goToPage(RoutesName.login, "Login");
  }

 

  void _updateScreen(BuildContext context) {
    // storageClear();
    // Routes.goToPage(RoutesName.update, "Update");
    Get.offAll(const UpdateVersionScreen());
  }

  logout() {
    commonAlertDialog(context, "ALERT!", "Are you sure you want to logout?", "",
        const Icon(Icons.logout), okayCallBack,
        cancelCallBack: cancelPopup);
  }

  okayCallBack() {
    Future.delayed(Duration.zero, () {
      // Get.off(const LoginPage());
      // authService.storageRemove(ENV.userPrefTag);
      // authService.storageRemove(ENV.loginPrefTag);
      authService.logout(context);
    });
  }

  void cancelPopup() {
    // Navigator.pop(context);
    Get.back();
  }

  Future<void> validateDevice() async {
    // failToast('data not found');
    String deviceId = await getDeviceId();
    Map<String, String> params = {
      "prmconstring": savedLogin.companyid.toString(),
      "prmusercode": savedUser.usercode.toString(),
      "prmpassword": savedUser.password.toString(),
      "prmappversion": ENV.appVersion,
      "prmapp": ENV.appName,
      // "prmdeviceid": getUuid(),
      "prmdeviceid": deviceId,
      "prmsessionid": savedUser.sessionid.toString(),
      "prmappplatform": Platform.isAndroid ? "ANDROID" : "IOS",
    };
    debugPrint("Validating Device: ");
    printParams(params);
    viewModel.callValidateDeviceData(params);
  }

  
  void getNotifiocaionCount() {
    Map<String, String> params = {
      "prmcompanyid": savedLogin.companyid.toString(),
      "prmloginbranchcode": savedUser.loginbranchcode.toString(),
      "prmloginbranchtype": savedUser.loginbranchtype.toString(),
      "prmlogindt": convert2SmallDateTime(savedUser.logindatetime.toString()),
      "prmusercode": savedUser.usercode.toString(),
      "prmdivisionid": savedUser.logindivisionid.toString(),
      "prmsessionid": savedUser.sessionid.toString(),
    };

    printParams(params);
    viewModel.getNotificationCount(params);
  }

  

  Widget attendanceInfo() {
    // double screenWidth = MediaQuery.of(context).size.width;
    // bool isSmallDevice = screenWidth <= 360;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter, // Starts at the top
          end: Alignment.bottomCenter, // Ends at the bottom
          colors: [
            CommonColors.colorPrimary!, // Top color
            CommonColors.colorPrimary!
                .withAlpha((0.50 * 255).toInt()!), // Bottom color
            // You can add more colors here if needed
          ],
        ),
      ),
      child: Container(
        padding: EdgeInsets.symmetric(
            horizontal: SizeConfig.smallHorizontalPadding,
            vertical: SizeConfig.smallVerticalPadding),
        margin: EdgeInsets.symmetric(
            horizontal: SizeConfig.horizontalPadding,
            vertical: SizeConfig.smallVerticalPadding),
        decoration: BoxDecoration(
          color: CommonColors.colorPrimary2,
          borderRadius: BorderRadius.circular(SizeConfig.largeRadius),
        ),
        child: Column(
          children: [
         
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Icon(
                    //   Icons.person_pin,
                    //   color: CommonColors.White,
                    // ),
                      Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: (CommonColors.white ?? Colors.white)
                        .withAlpha((0.2 * 255).toInt()),
                    shape: BoxShape.circle,
                  ),
                  child: CircleAvatar(
                    radius: SizeConfig.largeRadius * 0.8,
                    backgroundColor: CommonColors.white ?? Colors.white,
                    child: ClipOval(
                      child: Image.network(
                        savedLogin.logoimage.toString(),
                        width: SizeConfig.extraLargeRadius * 1.6,
                        height: SizeConfig.extraLargeRadius * 1.6,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Image.asset(
                            "assets/icon.png",
                            fit: BoxFit.contain,
                          );
                        },
                      ),
                    ),
                  ),
                ),
                    SizedBox(width: 5),
                    Text(
                      'Driver',
                      style: TextStyle(
                        fontSize: SizeConfig.smallTextSize,
                        color: CommonColors.White,
                      ),
                    ),
                  ],
                ),
                // SizedBox(height: SizeConfig.smallVerticalSpacing),
                Text(
                  // formattedDate,
                  '  • ${savedLogin.displayname.toString().toUpperCase()}',
                  style: TextStyle(
                    fontSize: SizeConfig.smallTextSize,
                    fontWeight: FontWeight.w800,
                    color: CommonColors.White,
                  ),
                ),
              ],
            )
      
          ],
        ),
      ),
    );

  
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    bool isSmallDevice = screenWidth <= 360;

  
      return Scaffold(
          appBar: AppBar(
         
            backgroundColor: CommonColors.expenseThemeColor,
            centerTitle: true,
            title: Text("GTInfiniti Driver",style: TextStyle(color: CommonColors.white),),
            leading: Builder(builder: (context) {
              return IconButton(
                  onPressed: () {
                    Scaffold.of(context).openDrawer();
                  },
                  icon: CircleAvatar(
                    backgroundColor: Colors.white.withAlpha(35),
                    child: Icon(
                      Icons.menu,
                      size: SizeConfig.largeIconSize,
                      color: CommonColors.white,
                    ),
                  ));
            }),
            actions: [
            SizedBox(width: SizeConfig.smallHorizontalSpacing),
              Badge(
                backgroundColor: Colors.orange,
                label: Text(
                  // '${countModel.totalcount ?? 0}',
                  '',
                  style: TextStyle(color: CommonColors.colorPrimary),
                ),
                offset: const Offset(-1, 1),
                child: IconButton.outlined(
                  style: ButtonStyle(
                    minimumSize: const WidgetStatePropertyAll(Size(40, 40)),
                    padding: const WidgetStatePropertyAll(EdgeInsets.all(12)),
                    backgroundColor:
                        WidgetStatePropertyAll(CommonColors.white!.withAlpha(35)),
                    side: WidgetStatePropertyAll(
                      BorderSide(color: CommonColors.white!.withAlpha(35)),
                    ),
                    shape: WidgetStatePropertyAll(
                      RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                  ),
                  color: CommonColors.colorPrimary,
                  onPressed: () async {
                    // await notificationOptionBottomSheet(context).then((value) {
                    //   refreshScreen();
                    // });
                    openActionCentre();
                  },
                  icon: Icon(
                    Symbols.notifications,
                    size: SizeConfig.largeIconSize,
                    color: CommonColors.white,
                  ),
                ),
              ),
              SizedBox(width: SizeConfig.smallHorizontalSpacing),
              
               ],
          ),
       
          drawer: const ExpenseNavDrawer(),
        
          body: 
           Column(
                  children: [
                    // attendanceInfo(),
                    Expanded(
                      child: TripExpensListPage(
                        key: tripExpenseListKey,
                        
                      ),
                    ),
                  ],
                )
          
          
          );
    
  }

  Widget _navItem({
    required String image,
    required String label,
    required int index,
  }) {
    bool selected = _selectedIndex == index;

    return InkWell(
      onTap: () {
        setState(() {
          _selectedIndex = index;

          debugPrint("value $_selectedIndex");
          
           if(ENABLE_TRIPEXPENSE){
            tripExpenseListKey.currentState?.onRefresh();
           }else {
            //  midMileTripsKey.currentState?.onRefresh();
           }
          
        });
      },
      child: SizedBox(
        width: 65,
        height: 65,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              image,
              width: SizeConfig.extraLargeIconSize,
              height: SizeConfig.extraLargeIconSize,
              color: selected
                  ? CommonColors.colorPrimary
                  : CommonColors.white, // remove if your image has fixed colors
            ),
            const SizedBox(height: 1),
            Text(
              label,
              maxLines: 2,
              softWrap: true,
              textAlign: TextAlign.center,
              overflow: TextOverflow.clip,
              style: TextStyle(
                color:
                    selected ? CommonColors.colorPrimary : CommonColors.white,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

}

class InvertedCircularNotchedRectangle extends NotchedShape {
  const InvertedCircularNotchedRectangle();

  @override
  Path getOuterPath(Rect host, Rect? guest) {
    if (guest == null || !host.overlaps(guest)) {
      return Path()..addRect(host);
    }

    final double radius = guest.width / 2;

    // FAB center
    final double centerX = guest.center.dx;

    // How high the inverted curve rises above the bar
    final double curveHeight = radius * 0.99;

    final Path path = Path();

    path.moveTo(host.left, host.top);

    // Left side before inverted curve
    path.lineTo(centerX - radius - 20, host.top);

    // Smooth left transition going upward (∩)
    path.cubicTo(
      centerX - radius,
      host.top,
      centerX - radius,
      host.top - curveHeight,
      centerX,
      host.top - curveHeight,
    );

    // Top circular curve
    path.cubicTo(
      centerX + radius,
      host.top - curveHeight,
      centerX + radius,
      host.top,
      centerX + radius + 20,
      host.top,
    );

    // Right side
    path.lineTo(host.right, host.top);
    path.lineTo(host.right, host.bottom);
    path.lineTo(host.left, host.bottom);

    path.close();

    return path;
  }
}
