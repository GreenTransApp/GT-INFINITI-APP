import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gtlmd/bottomSheet/multiImageBottomSheet.dart';
import 'package:gtlmd/common/Colors.dart';
import 'package:gtlmd/common/Toast.dart';
import 'package:gtlmd/common/Utils.dart';
import 'package:gtlmd/common/alertBox/loadingAlertWithCancel.dart';
import 'package:gtlmd/pages/consignmentEnquiry/consignmentEnquiryViewModel.dart';
import 'package:gtlmd/pages/consignmentEnquiry/model/consignmentEnquiryModel.dart';
import 'package:gtlmd/pages/consignmentEnquiry/model/consignmentImageModel.dart';

class ConsignmentEnquiryPage extends StatefulWidget {
  final String consignmentNo;
  final int tripid;
  const ConsignmentEnquiryPage({
    super.key,
    required this.consignmentNo,
    required this.tripid,
  });

  @override
  State<ConsignmentEnquiryPage> createState() => _ConsignmentEnquiryPageState();
}

class _ConsignmentEnquiryPageState extends State<ConsignmentEnquiryPage> {
  ConsignmentEnquiryModel? consignData;
  List<ConsignmentImageModel> imageList = [];
  List<String> imageUrls = [];
  final ConsignmentEnquiryViewModel viewModel = ConsignmentEnquiryViewModel();
  late LoadingAlertService loadingAlertService;

  static const Color _surfaceBg = Color(0xFFF5F6F8);
  static const Color _dividerColor = Color(0xFFECEEF2);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => loadingAlertService = LoadingAlertService(context: context),
    );
    setObservers();
    ConsignmentEnquiry();
  }

  void setObservers() {
    viewModel.viewDialog.stream.listen((showLoading) async {
      if (!mounted) return;
      if (showLoading) {
        setState(() => loadingAlertService.showLoading());
      } else {
        setState(() => loadingAlertService.hideLoading());
      }
    });

    viewModel.isErrorLiveData.stream.listen((errMsg) {
      failToast(errMsg);
    });

    viewModel.consignLiveData.stream.listen((data) {
      if (!mounted) return;
      setState(() {
        if (data.commandstatus == 1) {
          consignData = data;
        } else {
          failToast(data.commandmessage.toString());
        }
      });
    });

    viewModel.consignImgLiveData.stream.listen((data) {
      if (!mounted) return;
      setState(() {
        imageList = data;
      });
    });
  }

  void ConsignmentEnquiry() {
    Map<String, dynamic> params = {
      "prmgrno": widget.consignmentNo,
      "prmtripid": widget.tripid,
      "prmloginbranchcode": savedUser.loginbranchcode.toString(),
      "prmlogindivisionid": savedUser.logindivisionid.toString(),
      "prmmenucode": menuCode,
      "prmusercode": savedUser.usercode.toString(),
      "prmsessionid": savedUser.sessionid.toString(),
    };

    viewModel.consignmentEnquiry(params);
  }

  void _copyValue(String label, String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return;
    Clipboard.setData(ClipboardData(text: trimmed));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$label copied'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 1),
        ),
      );
  }

  void _openImages() {
    imageUrls = imageList.map((image) => image.filePath ?? "").toList();
    showMultiImageBottomSheetDialog(context, imageUrls, true);
  }

  @override
  Widget build(BuildContext context) {
    final primary = CommonColors.colorPrimary!;

    return Scaffold(
      backgroundColor: _surfaceBg,
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: primary,
        title: Text(
          "Consignment Enquiry",
          style: TextStyle(
            color: CommonColors.White,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: CommonColors.white,
            size: 20,
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomActionBar(primary),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          children: [
            _buildHeaderCard(primary),
            const SizedBox(height: 14),
            buildInfoCard(
              title: "Consignment Details",
              icon: Icons.inventory_2_outlined,
              children: [
                buildDetailTile(
                  "GR No",
                  consignData?.grNo ?? "",
                  Icons.confirmation_number_outlined,
                  isMonospace: true,
                  onTap: () => _copyValue("GR No", consignData?.grNo ?? ""),
                ),
                buildDetailTile(
                  "Reference",
                  consignData?.referenceNo ?? "",
                  Icons.tag,
                  isMonospace: true,
                ),
                buildDetailTile(
                  "Invoice",
                  consignData?.invoiceCode ?? "",
                  Icons.receipt_long_outlined,
                  isLast: true,
                ),
              ],
            ),
            const SizedBox(height: 12),
            buildInfoCard(
              title: "Route Information",
              icon: Icons.route_outlined,
              children: [
                buildDetailTile(
                  "Origin",
                  consignData?.orgName ?? "",
                  Icons.location_on_outlined,
                ),
                buildDetailTile(
                  "Destination",
                  consignData?.destName ?? "",
                  Icons.flag_outlined,
                ),
                buildDetailTile(
                  "Distance",
                  "${consignData?.distance ?? 0} KM",
                  Icons.straighten_outlined,
                  isMonospace: true,
                  isLast: true,
                ),
              ],
            ),
            const SizedBox(height: 12),
            buildInfoCard(
              title: "Consignor",
              icon: Icons.business_outlined,
              children: [
                buildDetailTile(
                  "Name",
                  consignData?.cngrName ?? "",
                  Icons.person_outline,
                ),
                buildDetailTile(
                  "Mobile",
                  consignData?.cngrTelNo ?? "",
                  Icons.phone_outlined,
                  isMonospace: true,
                  isLast: true,
                  onTap: () => _copyValue(
                      "Consignor mobile", consignData?.cngrTelNo ?? ""),
                ),
              ],
            ),
            const SizedBox(height: 12),
            buildInfoCard(
              title: "Consignee",
              icon: Icons.badge_outlined,
              children: [
                buildDetailTile(
                  "Name",
                  consignData?.cngeName ?? "",
                  Icons.person_outline,
                ),
                buildDetailTile(
                  "Mobile",
                  consignData?.cngeTelNo ?? "",
                  Icons.phone_outlined,
                  isMonospace: true,
                  isLast: true,
                  onTap: () => _copyValue(
                      "Consignee mobile", consignData?.cngeTelNo ?? ""),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCard(Color primary) {
    final grNo = (consignData?.grNo?.isNotEmpty ?? false)
        ? consignData!.grNo!
        : widget.consignmentNo;
    final refNo = consignData?.referenceNo ?? "";

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            primary,
            CommonColors.primaryColorShade ?? primary,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.24),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 54,
            width: 54,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
            ),
            child: const Icon(
              Icons.local_shipping_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        grNo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        "Trip #${widget.tripid}",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                if (refNo.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    "Ref: $refNo",
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildInfoCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    final accent = CommonColors.primaryColorShade ?? CommonColors.colorPrimary!;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _dividerColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  height: 36,
                  width: 36,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    icon,
                    size: 19,
                    color: accent,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: accent,
                    letterSpacing: -0.1,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget buildDetailTile(
    String label,
    String value,
    IconData icon, {
    bool isLast = false,
    bool isMonospace = false,
    VoidCallback? onTap,
  }) {
    final displayValue = value.trim().isEmpty ? "—" : value.trim();

    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: CommonColors.colorPrimary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 3,
                  child: Text(
                    label,
                    style: TextStyle(
                      color: CommonColors.grey600,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 5,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Flexible(
                        child: Text(
                          displayValue,
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF181A1F),
                            fontFeatures: isMonospace
                                ? const [FontFeature.tabularFigures()]
                                : null,
                          ),
                        ),
                      ),
                      if (onTap != null && value.trim().isNotEmpty) ...[
                        const SizedBox(width: 6),
                        Icon(
                          Icons.copy_rounded,
                          size: 14,
                          color: CommonColors.grey600,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (!isLast)
          const Divider(
            height: 1,
            thickness: 1,
            color: _dividerColor,
          ),
      ],
    );
  }

  Widget _buildBottomActionBar(Color primary) {
    final count = imageList.length;

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: _dividerColor)),
        ),
        child: SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: _openImages,
            style: ElevatedButton.styleFrom(
              backgroundColor: primary,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.photo_library_outlined, size: 20),
                const SizedBox(width: 8),
                const Text(
                  "View Images",
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    "$count",
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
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
