import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:gtlmd/common/Colors.dart';
import 'package:gtlmd/design_system/size_config.dart';
import 'package:gtlmd/pages/attendance/models/attendanceModel.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/TripExpense/model/expenseHistoryModel.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/advanceRequest/advanceRequest.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/TripExpense/model/tripExpenseModel.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/tripExpenseHistory/tripExpenseHistory.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/uploadExpense/uploadExpense.dart';

class TripExpenseTile extends StatelessWidget {
  final TripExpenseModel model;
  final AttendanceModel attendanceModel;
  final List<ExpenseHistoryModel> requestHistoryModel;
  final Future<void> Function() onRefresh;

  const TripExpenseTile({
    super.key,
    required this.model,
    required this.attendanceModel,
    required this.onRefresh,
    required this.requestHistoryModel,
  });

  bool get _isTripStarted => (model.status ?? '').trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: SizeConfig.horizontalPadding,
        vertical: SizeConfig.extraSmallVerticalSpacing,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(
          SizeConfig.mediumRadius + 5,
        ),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(12),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          Padding(
            padding: EdgeInsets.all(SizeConfig.horizontalPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // _buildRouteSection(),
                _buildFinancialSummary(),
                SizedBox(height: SizeConfig.verticalPadding),
                Text(
                  'What do you need?',
                  style: TextStyle(
                    color: CommonColors.appBarColor,
                    fontSize: SizeConfig.mediumTextSize,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: SizeConfig.smallVerticalSpacing),
                _buildActionCards(),
                SizedBox(height: SizeConfig.verticalPadding),
                _buildRequestsHeader(),
                SizedBox(height: SizeConfig.smallVerticalSpacing),
                _buildRecentRequests(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // HEADER
  // --------------------------------------------------

  Widget _buildHeader() {
    return Card(
        shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(20),
  ),
      elevation: 3,
      color: Colors.white,
      margin: EdgeInsets.only(
          top: SizeConfig.mediumHorizontalSpacing,
          left: SizeConfig.mediumHorizontalSpacing,
          right: SizeConfig.mediumHorizontalSpacing),
      // padding: EdgeInsets.symmetric(
      //   horizontal: SizeConfig.horizontalPadding,
      //   vertical: SizeConfig.smallVerticalPadding,
      // ),
      // decoration: BoxDecoration(
      //     borderRadius: const BorderRadius.all(
      //       Radius.circular(15),
      //     ),
      //     // color: Colors.grey.withAlpha((0.2 * 100).toInt())
      //     color: Colors.white),
          
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  height: 44,
                  width: 44,
                  decoration: BoxDecoration(
                    color: CommonColors.colorPrimary!.withAlpha(40),
                    borderRadius: BorderRadius.circular(50),
                  ),
                  child:  Icon(
                    Icons.local_shipping_outlined,
                    color: CommonColors.dangerColor,
                    size: 24,
                  ),
                ),
                SizedBox(width: SizeConfig.smallHorizontalSpacing),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        model.vehicleno ?? '-',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: SizeConfig.mediumTextSize + 2,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.confirmation_number_outlined,
                            color: Color(0xFFFFB18A),
                            size: 13,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              'Trip ID: ${model.tripid ?? '-'}',
                              style: TextStyle(
                                color: Colors.grey,
                                fontSize: SizeConfig.extraSmallTextSize,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      // Row(
                      //   children: [
                      //     const Icon(
                      //       Icons.access_time_rounded,
                      //       color: Color(0xFFFFB18A),
                      //       size: 13,
                      //     ),
                      //     const SizedBox(width: 4),
                      //     Expanded(
                      //       child: Text(
                      //         model.opendttime ?? '-',
                      //         maxLines: 1,
                      //         overflow: TextOverflow.ellipsis,
                      //         style: TextStyle(
                      //           color: Colors.grey,
                      //           fontSize: SizeConfig.extraSmallTextSize,
                      //         ),
                      //       ),
                      //     ),
                      //   ],
                      // ),
                    ],
                  ),
                ),
                const SizedBox(width: 5),
                _buildTripStatus(),
              ],
            ),
            _buildRouteSection()
          ],
        ),
      ),
    );
  }

  Widget _buildTripStatus() {
    final color =
        _isTripStarted ? const Color.fromARGB(255, 24, 116, 79) : const Color(0xFFFFB15C);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withAlpha(40),
        borderRadius: BorderRadius.circular(20),
        // border: Border.all(color: color.withAlpha(150)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _isTripStarted
                ? Icons.circle
                : Icons.schedule_rounded,
            color: color,
            size: 13,
          ),
          const SizedBox(width: 4),
          Text(
            model.status?.trim().isNotEmpty == true
                ? model.status!
                : 'Not Started',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: SizeConfig.extraSmallTextSize,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // ROUTE SECTION
  // --------------------------------------------------

  Widget _buildRouteSection() {
    final origin = (model.origincity ?? '').trim();
    final destination = (model.destinationcity ?? '').trim();

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: SizeConfig.smallHorizontalPadding,
        vertical: SizeConfig.smallVerticalPadding,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(SizeConfig.mediumRadius),
        // border: Border.all(color: CommonColors.dividerColor),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "FROM",
                      style: TextStyle(
                          fontWeight: FontWeight.w700, color: Colors.grey),
                    ),
                    Text(
                      origin.isEmpty ? '-' : origin,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: SizeConfig.smallTextSize,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    
                  ],
                ),
              ),
              // Padding(
              //   padding: const EdgeInsets.symmetric(horizontal: 6),
              //   child: Icon(
              //     Icons.arrow_forward_rounded,
              //     color: CommonColors.colorPrimary,
              //     size: 19,
              //   ),
              // ),
              Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Image.asset(
              'assets/images/brancharrow.png',
              width: 80,
              height: 100,
              fit: BoxFit.contain,
            ),
          ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      "TO",
                      style: TextStyle(
                          fontWeight: FontWeight.w700, color: Colors.grey),
                    ),
                    Text(
                      destination.isEmpty ? '-' : destination,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        color: CommonColors.colorPrimary2,
                        fontSize: SizeConfig.smallTextSize,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    
                  ],
                  
                ),
              ),
            ],
          ),
           Row(
                        children: [
                          // const Icon(
                          //   Icons.access_time_rounded,
                          //   color: Color(0xFFFFB18A),
                          //   size: 13,
                          // ),
                       
                          Text(
                            model.opendttime ?? '-',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.grey,
                              fontSize: SizeConfig.extraSmallTextSize,
                            ),
                          ),
                        ],
                      ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // FINANCIAL SUMMARY
  // --------------------------------------------------

  Widget _buildFinancialSummary() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            // Icon(
            //   Icons.account_balance_wallet_rounded,
            //   color: CommonColors.colorPrimary,
            //   size: 19,
            // ),
            // const SizedBox(width: 7),
            Text(
              'Expense Overview',
              style: TextStyle(
                color: CommonColors.colorPrimary2,
                fontSize: SizeConfig.mediumTextSize,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        SizedBox(height: SizeConfig.smallVerticalSpacing),
        Row(
          children: [
            Expanded(
              child: _buildAmountCard(
                title: 'Advance Received',
                amount: model.totaladvance,
                icon: Icons.account_balance_wallet_rounded,
                color: CommonColors.colorPrimary2,
                background: const Color(0xFFE8EAF4),
              ),
            ),
            SizedBox(width: SizeConfig.smallHorizontalSpacing),
            Expanded(
              child: _buildAmountCard(
                title: 'Expense Booked',
                amount: model.totalrouteexpense,
                icon: Icons.receipt_long_rounded,
                color: CommonColors.dangerColor!,
                background: const Color(0xFFFFE9DE),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAmountCard({
    required String title,
    required dynamic amount,
    required IconData icon,
    required Color color,
    required Color background,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: SizeConfig.smallHorizontalPadding,
        vertical: SizeConfig.smallVerticalPadding,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(SizeConfig.mediumRadius),
        // border: Border.all(color: color.withAlpha(45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 17),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color,
                    fontSize: SizeConfig.extraSmallTextSize,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            '₹ ${amount ?? 0}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: SizeConfig.largeTextSize,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // COMMON SECTION HEADING
  // --------------------------------------------------

  Widget _buildSectionHeading(
    String title,
    String subtitle,
    IconData? icon,
  ) {
    return Row(
      children: [
        // Container(
        //   height: 34,
        //   width: 34,
        //   decoration: BoxDecoration(
        //     color: CommonColors.colorPrimary!.withAlpha(15),
        //     borderRadius: BorderRadius.circular(10),
        //   ),
        //   child: Icon(
        //     icon,
        //     color: CommonColors.colorPrimary,
        //     size: 19,
        //   ),
        // ),
        // SizedBox(width: SizeConfig.smallHorizontalSpacing),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: CommonColors.appBarColor,
                  fontSize: SizeConfig.mediumTextSize,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  color: Colors.grey.shade500,
                  fontSize: SizeConfig.extraSmallTextSize,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------
  // ACTION CARDS
  // --------------------------------------------------

  Widget _buildActionCards() {
    return Column(
      children: [
        _buildActionTile(
          title: 'Advance Request',
          subtitle: 'Request money during your trip',
          icon: Icons.account_balance_wallet_outlined,
          color: CommonColors.white!,
          // background: CommonColors.colorPrimary2,
          background: const Color.fromARGB(255, 14, 81, 198),
          textColor: CommonColors.white!,

          onTap: () {
            Get.to(
              () => AdvanceRequestPage(tripExpenseModel: model),
            )?.then((_) => onRefresh());
          },
        ),
        SizedBox(height: SizeConfig.smallVerticalSpacing),
        _buildActionTile(
          title: 'Upload Expense Documents',
          subtitle: 'Submit bills, receipts and challans',
          icon: Icons.cloud_upload_outlined,
          color: CommonColors.dangerColor!,
          background: CommonColors.white!,
          textColor: CommonColors.appBarColor,
          onTap: () {
            Get.to(
              () => UploadExpensePage(tripExpenseModel: model),
            )?.then((_) => onRefresh());
          },
        ),
      ],
    );
  }

  Widget _buildActionTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required Color textColor,
    required Color background,
    required VoidCallback onTap,
  }) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(
        SizeConfig.mediumRadius,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(
          SizeConfig.mediumRadius,
        ),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: SizeConfig.smallHorizontalPadding,
            vertical: SizeConfig.smallVerticalPadding,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(
              SizeConfig.mediumRadius,
            ),
            border: Border.all(
              color: color.withAlpha(40),
            ),
          ),
          child: Row(
            children: [
              Container(
                height: 43,
                width: 43,
                decoration: BoxDecoration(
                  color: color.withAlpha(40),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 23,
                ),
              ),
              SizedBox(width: SizeConfig.smallHorizontalSpacing),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: textColor,
                        fontSize: SizeConfig.smallTextSize,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: textColor,
                        fontSize: SizeConfig.extraSmallTextSize,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                color: color,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------
  // REQUEST HISTORY
  // --------------------------------------------------

  Widget _buildRequestsHeader() {
    return Row(
      children: [
        Expanded(
          child: _buildSectionHeading(
            'My Requests',
            '${requestHistoryModel.length} recent transactions',
            Icons.history_rounded,
          ),
        ),
        OutlinedButton(
          onPressed: () {
            Get.to(
              () => TripExpenseHistoryPage(
                tripExpenseModel: model,
              ),
            )?.then((_) => onRefresh());
          },
          style: OutlinedButton.styleFrom(
            foregroundColor: CommonColors.colorPrimary,
            backgroundColor: Colors.grey.withAlpha((0.2 * 100).toInt()),
            side: BorderSide(color: Colors.grey.withAlpha((0.2 * 100).toInt())),
            padding: const EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 8,
            ),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'View All',
                style: TextStyle(
                  color:const Color.fromARGB(255, 14, 81, 198),
                  fontSize: SizeConfig.extraSmallTextSize,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 4),
               Icon(
                Icons.arrow_forward_rounded,
                size: 16,
                color: const Color.fromARGB(255, 14, 81, 198) ,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRecentRequests() {
    if (requestHistoryModel.isEmpty) {
      return Container(
        width: double.infinity,
        padding: EdgeInsets.all(SizeConfig.verticalPadding),
        decoration: BoxDecoration(
          color: const Color(0xFFF8F9FC),
          borderRadius: BorderRadius.circular(SizeConfig.mediumRadius),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 32,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 7),
            Text(
              'No requests yet',
              style: TextStyle(
                color: CommonColors.appBarColor,
                fontWeight: FontWeight.w700,
                fontSize: SizeConfig.smallTextSize,
              ),
            ),
            Text(
              'Your submitted requests will appear here.',
              style: TextStyle(
                color: Colors.grey.shade500,
                fontSize: SizeConfig.extraSmallTextSize,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: requestHistoryModel.take(3).map((item) {
        final transactionType = (item.transactiontype ?? '').toLowerCase();
        final isAdvance = transactionType.contains('advance');

        final icon = isAdvance
            ? Icons.account_balance_wallet_rounded
            : Icons.receipt_long_rounded;

        final iconColor =
            isAdvance ? CommonColors.colorPrimary2 : CommonColors.colorPrimary;

        final iconBackground =
            isAdvance ? const Color(0xFFE8EAF4) : const Color(0xFFFFE9DE);

        final status = (item.status ?? '').toLowerCase();

        final statusColor =
            status == 'paid' || status == 'approved' || status == 'acknowledged'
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                    child: Icon(
                      icon,
                      color: iconColor,
                      size: 21,
                    ),
                  ),
                  SizedBox(width: SizeConfig.smallHorizontalSpacing),
                  Column(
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
                          Text(
                            item.transactiondate ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: SizeConfig.extraSmallTextSize,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Container(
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
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
