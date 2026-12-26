
import 'dart:async';

import 'package:flutter/material.dart';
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

import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/advanceRequest/advanceRequest.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/tripExpenseHistory/tripExpenseHistory.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/uploadExpense/uploadExpense.dart';

class TripExpensListPage extends StatefulWidget {
  const TripExpensListPage({super.key});

  @override
  State<TripExpensListPage> createState() => TripExpensListPageState();
}

class TripExpensListPageState extends State<TripExpensListPage> {
  TripExpenseModel expenseModel = TripExpenseModel();

  List<ExpenseHistoryModel> _requestHistoryList = [];

  late LoadingAlertService loadingAlertService;

  final TripExpenseViewModel viewModel = TripExpenseViewModel();

  final List<StreamSubscription> _subscription = [];

  final TextEditingController _searchController = TextEditingController();

  final AttendanceModel _attendanceModel = AttendanceModel();

  String query = '';

  Color get themeColor => CommonColors.expenseThemeColor!;

  bool get _hasTrip =>
      (expenseModel.tripid?.toString() ?? '').trim().isNotEmpty;

  double _amount(dynamic value) {
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _formatAmount(dynamic value) {
    return _amount(value).toStringAsFixed(2);
  }

  double get _balance =>
      _amount(expenseModel.totaladvance) -
      _amount(expenseModel.totalrouteexpense);

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      loadingAlertService = LoadingAlertService(context: context);
    });

    setObservers();
    onRefresh();
  }

  void setObservers() {
    _subscription.add(
      viewModel.viewDialog.stream.listen((showLoading) {
        if (!mounted) return;

        if (showLoading) {
          loadingAlertService.showLoading();
        } else {
          loadingAlertService.hideLoading();
        }
      }),
    );

    _subscription.add(
      viewModel.isErrorLiveData.stream.listen((errMsg) {
        if (mounted) {
          failToast(errMsg);
        }
      }),
    );

    _subscription.add(
      viewModel.tripsListData.stream.listen((data) {
        if (!mounted) return;

        setState(() {
          expenseModel = data;
        });
      }),
    );

    _subscription.add(
      viewModel.requestHistoryList.stream.listen((data) {
        if (!mounted) return;

        setState(() {
          _requestHistoryList = data;
        });
      }),
    );
  }

  void getTripList() {
    final Map<String, String> params = {
      "prmcompanyid": savedUser.companyid.toString(),
      "prmusercode": savedUser.usercode.toString(),
      "prmmenucode": "GTLMD_TRIPEXPENSE",
      "prmsessionid": savedUser.sessionid.toString(),
    };

    viewModel.getTripsList(params);
  }

  Future<void> onRefresh() async {
    getTripList();
  }

  @override
  void dispose() {
    for (final sub in _subscription) {
      sub.cancel();
    }

    _searchController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: RefreshIndicator(
        color: themeColor,
        backgroundColor: Colors.white,
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: [
            _buildHeaderStack(),
            _buildExpenseOverview(),
            _buildActionSection(),
            if (_hasTrip) _buildRequestsSection(),
            const SizedBox(height: 25),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // HEADER
  // ------------------------------------------------------------

  Widget _buildHeaderStack() {
    return SizedBox(
      height: 335,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            height: 245,
            width: double.infinity,
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 12,
              left: 21,
              right: 21,
            ),
            decoration: BoxDecoration(
              color: themeColor,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),

                const Text(
                  "Namaste,",
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),

                const SizedBox(height: 2),

                Text(
                  savedUser.displayusername.toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: SizeConfig.largeTextSize + 5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),

          Positioned(
            top: 159,
            left: 17,
            right: 17,
            child: _buildVehicleCard(),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // VEHICLE AND ROUTE CARD
  // ------------------------------------------------------------

  Widget _buildVehicleCard() {
    final status = (expenseModel.status ?? '').trim();

    final statusColor = status.isEmpty
        ? Colors.orange
        : const Color(0xFF219653);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(20),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 17,
              vertical: 17,
            ),
            child: Row(
              children: [
                Container(
                  height: 52,
                  width: 52,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7EB),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Icon(
                    Icons.local_shipping_outlined,
                    color: Color(0xFFC56A2A),
                    size: 27,
                  ),
                ),

                const SizedBox(width: 13),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        expenseModel.vehicleno?.toString() ?? '-',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF171923),
                        ),
                      ),

                      const SizedBox(height: 3),

                      Text(
                        'Trip ID: ${expenseModel.tripid ?? '-'}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF777777),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 5),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withAlpha(25),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.circle,
                        color: statusColor,
                        size: 7,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        status.isEmpty ? 'Not Started' : status,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Divider(
            height: 1,
            color: Colors.grey.shade200,
          ),

          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 17,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'FROM',
                        style: TextStyle(
                          color: Color(0xFF777777),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        expenseModel.origincity?.toString() ?? '-',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),

                      const SizedBox(height: 3),

                      Text(
                        expenseModel.opendttime?.toString() ?? '-',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF888888),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 5),

                const Icon(
                  Icons.radio_button_unchecked,
                  color: Color(0xFF244FCE),
                  size: 15,
                ),

                const Icon(
                  Icons.more_horiz,
                  color: Color(0xFF9BA8C4),
                  size: 19,
                ),

                const Icon(
                  Icons.arrow_forward,
                  color: Color(0xFF244FCE),
                  size: 21,
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'TO',
                        style: TextStyle(
                          color: Color(0xFF777777),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        expenseModel.destinationcity?.toString() ?? '-',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),

                      const SizedBox(height: 3),

                      Text(
                        status.isEmpty ? 'Not started' : status,
                        maxLines: 1,
                        style: const TextStyle(
                          color: Color(0xFF888888),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // EXPENSE OVERVIEW
  // ------------------------------------------------------------

  Widget _buildExpenseOverview() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(17, 17, 17, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Expense overview',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Color(0xFF171923),
            ),
          ),

          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: _expenseCard(
                  'Advance',
                  _formatAmount(expenseModel.totaladvance),
                  const Color(0xFFEEF4FF),
                  const Color(0xFF193B7A),
                ),
              ),

              const SizedBox(width: 9),

              Expanded(
                child: _expenseCard(
                  'Spent',
                  _formatAmount(expenseModel.totalrouteexpense),
                  const Color(0xFFFFF5EA),
                  const Color(0xFF844329),
                ),
              ),

              const SizedBox(width: 9),

              Expanded(
                child: _expenseCard(
                  'Balance',
                  _balance.toStringAsFixed(2),
                  const Color(0xFFEFFBF4),
                  const Color(0xFF17623F),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _expenseCard(
    String title,
    String amount,
    Color background,
    Color textColor,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 11,
        vertical: 13,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              color: textColor,
            ),
          ),

          const SizedBox(height: 5),

          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '₹ $amount',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // ACTION SECTION
  // ------------------------------------------------------------

  Widget _buildActionSection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(17, 25, 17, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'What do you need?',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Color(0xFF171923),
            ),
          ),

          const SizedBox(height: 13),

          _actionCard(
            title: 'Advance Request',
            subtitle: 'Request money during your trip',
            icon: Icons.account_balance_wallet_outlined,
            iconColor: Colors.white,
            backgroundColor: themeColor,
            isPrimary: true,
            onTap: () {
              if (!_hasTrip) {
                failToast('No active trip available.');
                return;
              }

              Get.to(
                () => AdvanceRequestPage(
                  tripExpenseModel: expenseModel,
                ),
              )?.then((_) => onRefresh());
            },
          ),

          const SizedBox(height: 12),

          _actionCard(
            title: 'Upload Expense Documents',
            subtitle: 'Submit bills, receipts and challans',
            icon: Icons.cloud_upload_outlined,
            iconColor: const Color(0xFFC56A2A),
            backgroundColor: Colors.white,
            isPrimary: false,
            onTap: () {
              if (!_hasTrip) {
                failToast('No active trip available.');
                return;
              }

              Get.to(
                () => UploadExpensePage(
                  tripExpenseModel: expenseModel,
                ),
              )?.then((_) => onRefresh());
            },
          ),
        ],
      ),
    );
  }

  Widget _actionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required Color backgroundColor,
    required bool isPrimary,
    required VoidCallback onTap,
  }) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: 15,
            vertical: 15,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: isPrimary
                ? null
                : Border.all(
                    color: const Color(0xFFE4E4E4),
                  ),
          ),
          child: Row(
            children: [
              Container(
                height: 52,
                width: 52,
                decoration: BoxDecoration(
                  color: isPrimary
                      ? Colors.white.withAlpha(35)
                      : const Color(0xFFFFF6EA),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  color: iconColor,
                  size: 26,
                ),
              ),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: isPrimary
                            ? Colors.white
                            : const Color(0xFF171923),
                      ),
                    ),

                    const SizedBox(height: 3),

                    Text(
                      subtitle,
                      style: TextStyle(
                        color: isPrimary
                            ? Colors.white
                            : const Color(0xFF777777),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              Icon(
                Icons.chevron_right,
                color: isPrimary ? Colors.white : Colors.grey,
                size: 25,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // MY REQUESTS
  // ------------------------------------------------------------

  Widget _buildRequestsSection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(17, 25, 17, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'My Requests',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF171923),
                      ),
                    ),

                    const SizedBox(height: 3),

                    Text(
                      '${_requestHistoryList.length} transactions',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF858B98),
                      ),
                    ),
                  ],
                ),
              ),

              TextButton(
                onPressed: () {
                  Get.to(
                    () => TripExpenseHistoryPage(
                      tripExpenseModel: expenseModel,
                    ),
                  )?.then((_) => onRefresh());
                },
                style: TextButton.styleFrom(
                  foregroundColor: themeColor,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'View All',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 17,
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          if (_requestHistoryList.isEmpty)
            _buildEmptyRequests()
          else
            ..._requestHistoryList.take(3).map(
              (item) => _buildRecentRequests(item),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyRequests() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        vertical: 25,
        horizontal: 17,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFD),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: Colors.grey.shade200,
        ),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.receipt_long_outlined,
            color: Color(0xFF9299A4),
            size: 30,
          ),

          SizedBox(height: 8),

          Text(
            'No requests yet',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFF171923),
            ),
          ),

          SizedBox(height: 4),

          Text(
            'Your submitted requests will appear here.',
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF858B98),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

   Widget _buildRecentRequests(ExpenseHistoryModel item) {
  final transactionType = (item.transactiontype ?? '').toLowerCase();
  final isAdvance = transactionType.contains('advance');

  final icon = isAdvance
      ? Icons.account_balance_wallet_rounded
      : Icons.receipt_long_rounded;

  final iconColor = isAdvance
      ? CommonColors.colorPrimary2
      : CommonColors.colorPrimary;

  final iconBackground = isAdvance
      ? const Color(0xFFE8EAF4)
      : const Color(0xFFFFE9DE);

  final status = (item.status ?? '').toLowerCase();

  final statusColor =
      status == 'paid' ||
              status == 'approved' ||
              status == 'acknowledged'
          ? CommonColors.successColor
          : status == 'returned' || status == 'rejected'
              ? CommonColors.dangerColor
              : CommonColors.amber800;

  return Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: EdgeInsets.symmetric(
      horizontal: SizeConfig.smallHorizontalPadding,
      vertical: SizeConfig.smallVerticalPadding,
    ),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(SizeConfig.mediumRadius),
      border: Border.all(color: Colors.grey.shade200),
    ),
    child: Row(
      children: [
        Row(
          children: [
            Container(
              height: 40,
              width: 40,
              decoration: BoxDecoration(
                color: iconBackground,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: iconColor, size: 21),
            ),
          ],
        ),

        SizedBox(width: SizeConfig.smallHorizontalSpacing),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.transactiontype ?? 'Transaction',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: CommonColors.appBarColor,
                  fontSize: SizeConfig.smallTextSize,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '₹ ${item.transactionamount ?? 0}',
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: SizeConfig.extraSmallTextSize,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Row(
                children: [
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 12,
                    color: Colors.grey.shade500,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      item.transactiondate ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: SizeConfig.extraSmallTextSize,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(width: 5),

        Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: statusColor!.withAlpha(18),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: statusColor.withAlpha(65),
            ),
          ),
          child: Text(
            item.status ?? '-',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: statusColor,
              fontSize: SizeConfig.extraSmallTextSize,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}
}
