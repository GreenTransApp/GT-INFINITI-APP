import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:gtlmd/common/Utils.dart';
import 'package:gtlmd/common/alertBox/SuccessAlert.dart';
import 'package:gtlmd/common/alertBox/loadingAlertWithCancel.dart';
import 'package:gtlmd/common/colors.dart';
import 'package:gtlmd/common/toast.dart';
import 'package:gtlmd/design_system/size_config.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/TripExpense/model/expenseHistoryModel.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/TripExpense/model/tripExpenseModel.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/advanceRequest/advanceRequestViewModel.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/tripExpenseHistory/tripExpenseHistoryViewModel.dart';
import 'package:http/http.dart' as http;
import 'package:material_symbols_icons/symbols.dart';
import 'package:url_launcher/url_launcher.dart';

class TripExpenseHistoryPage extends StatefulWidget {
  final TripExpenseModel? tripExpenseModel;
  const TripExpenseHistoryPage({super.key, this.tripExpenseModel});

  @override
  State<TripExpenseHistoryPage> createState() => _TripExpenseHistoryPageState();
}

class _TripExpenseHistoryPageState extends State<TripExpenseHistoryPage> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool imageRequired = false;
  TripExpenseModel tripExpenseModel = TripExpenseModel();
  late LoadingAlertService loadingAlertService;
  TripExpenseHistoryViewModel viewModel = TripExpenseHistoryViewModel();
  List<ExpenseHistoryModel> _requestHistoryList = List.empty(growable: true);
  String _selectedFilter = 'All';

 List<String> get _filters {
  final types = _requestHistoryList
      .map((item) => (item.transactiontype ?? '').trim())
      .where((type) => type.isNotEmpty)
      .toSet()
      .toList();

  types.sort();

  return ['All', ...types];
}

  List<ExpenseHistoryModel> get _filteredHistoryList {
  if (_selectedFilter == 'All') {
    return _requestHistoryList;
  }

  return _requestHistoryList.where((item) {
    return (item.transactiontype ?? '').trim().toLowerCase() ==
        _selectedFilter.trim().toLowerCase();
  }).toList();
}

  final AudioPlayer _audioPlayer = AudioPlayer();

  Duration _audioDuration = Duration.zero;
  Duration _audioPosition = Duration.zero;

  bool _isAudioPlaying = false;
  bool _isAudioLoading = false;
  String? _currentAudioUrl;
  bool hasAudioContent = false;


  Future<void> _playVoiceNote(String url) async {
    try {
      if (_currentAudioUrl != url) {
        await _audioPlayer.stop();

        setState(() {
          _currentAudioUrl = url;
          _audioDuration = Duration.zero;
          _audioPosition = Duration.zero;
          _isAudioPlaying = false;
          _isAudioLoading = true;
        });

        await _audioPlayer.play(UrlSource(url));
      } else if (_isAudioPlaying) {
        await _audioPlayer.pause();
      } else {
        if (_audioDuration > Duration.zero &&
            _audioPosition >= _audioDuration) {
          await _audioPlayer.seek(Duration.zero);
        }

        await _audioPlayer.resume();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isAudioLoading = false;
          _isAudioPlaying = false;
        });

        failToast('Unable to play voice note');
      }

      debugPrint('Audio error: $e');
    }
  }

Future<bool> hasAudioContentFromUrl(String audioUrl) async {
  try {
    final response = await http.get(Uri.parse(audioUrl));

    return response.statusCode == 200 &&
        response.bodyBytes.isNotEmpty;
  } catch (e) {
    return false;
  }
}

  @override
  void initState() {
    super.initState();

    _initializeAudioListeners();
    WidgetsBinding.instance.addPostFrameCallback(
        (_) => loadingAlertService = LoadingAlertService(context: context));
    tripExpenseModel = widget.tripExpenseModel ?? TripExpenseModel();

    setObservers();
    getTripsHistoryList();
  }

  setObservers() {
    viewModel.viewDialog.stream.listen((showLoading) {
      if (showLoading) {
        loadingAlertService.showLoading();
      } else {
        loadingAlertService.hideLoading();
      }
    });

    viewModel.isErrorLiveData.stream.listen((errMsg) {
      if (errMsg != null) {
        failToast(errMsg.toString());
      } else {
        failToast("Something went wrong");
      }
    });

    viewModel.requestHistoryList.stream.listen((data) async {
      // setState(() {
      //   _requestHistoryList = data;
        
      // });
       for (var item in data) {
    final audioUrl = (item.speechnote ?? '').trim();

    if (audioUrl.isNotEmpty) {
      item.hasAudioContent =
          await hasAudioContentFromUrl(audioUrl);
    }
  }

  if (mounted) {
    setState(() {
      _requestHistoryList = data;
    });
  }
    });
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  void _initializeAudioListeners() {
    _audioPlayer.onDurationChanged.listen((duration) {
      if (mounted) {
        setState(() => _audioDuration = duration);
      }
    });

    _audioPlayer.onPositionChanged.listen((position) {
      if (mounted) {
        setState(() => _audioPosition = position);
      }
    });

    _audioPlayer.onPlayerStateChanged.listen((state) {
      if (mounted) {
        setState(() {
          _isAudioPlaying = state == PlayerState.playing;

          if (state == PlayerState.playing ||
              state == PlayerState.paused ||
              state == PlayerState.completed) {
            _isAudioLoading = false;
          }
        });
      }
    });

    _audioPlayer.onPlayerComplete.listen((event) {
      if (mounted) {
        setState(() {
          _isAudioPlaying = false;
          _audioPosition = Duration.zero;
        });
      }
    });
  }

  void backCallBackForAlert() {
    Navigator.pop(context);
  }

  void getTripsHistoryList() {
    Map<String, String> params = {
      "prmcompanyid": savedUser.companyid.toString(),
      "prmusercode": savedUser.usercode.toString(),
      "prmmenucode": "GTLMD_TRIPEXPENSE",
      "prmsessionid": savedUser.sessionid.toString(),

      /// O for open and C for close
    };

    viewModel.getExpenseHistory(params);
  }

  @override
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        backgroundColor: CommonColors.expenseThemeColor,
        foregroundColor: CommonColors.White,
        elevation: 0,
        centerTitle: false,
        title: Text(
          'My Requests',
          style: TextStyle(
            fontSize: SizeConfig.largeTextSize,
            fontWeight: FontWeight.w700,
            color: CommonColors.White,
          ),
        ),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_rounded,
            size: SizeConfig.largeIconSize,
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTripInfoCard(),
            SizedBox(height: SizeConfig.smallVerticalSpacing),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: SizeConfig.horizontalPadding,
              ),
              child: Text(
                'Transaction History',
                style: TextStyle(
                  fontSize: SizeConfig.mediumTextSize,
                  fontWeight: FontWeight.w700,
                  color: CommonColors.appBarColor,
                ),
              ),
            ),
            _buildFilterTabs(),
            Expanded(
              child: _filteredHistoryList.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                      padding: EdgeInsets.only(
                        bottom: SizeConfig.verticalPadding,
                        top: 2,
                      ),
                      itemCount: _filteredHistoryList.length,
                      itemBuilder: (context, index) {
                        final currentData = _filteredHistoryList[index];
                        return _buildRequestCard(currentData);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTripInfoCard() {
    return Container(
      margin: EdgeInsets.fromLTRB(
        SizeConfig.horizontalPadding,
        SizeConfig.verticalPadding,
        SizeConfig.horizontalPadding,
        4,
      ),
      padding: EdgeInsets.all(SizeConfig.horizontalPadding),
      decoration: BoxDecoration(
        color: CommonColors.expenseThemeColor,
        borderRadius: BorderRadius.circular(SizeConfig.mediumRadius + 4),
        border: Border.all(
          color: CommonColors.colorPrimary!.withAlpha(25),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 52,
            width: 52,
            decoration: BoxDecoration(
              color: CommonColors.white!,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(
              Icons.local_shipping_outlined,
              color: CommonColors.dangerColor,
              size: SizeConfig.largeIconSize + 5,
            ),
          ),
          SizedBox(width: SizeConfig.smallHorizontalSpacing),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Text(
                //   'TRIP DETAILS',
                //   style: TextStyle(
                //     fontSize: SizeConfig.extraSmallTextSize,
                //     fontWeight: FontWeight.w700,
                //     color: Colors.grey.shade500,
                //     letterSpacing: 1,
                //   ),
                // ),
                const SizedBox(height: 7),
                Row(
                  children: [
                    Icon(
                      Icons.confirmation_number_outlined,
                      size: 15,
                      color: CommonColors.white,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        'Trip ID: ${tripExpenseModel.tripid ?? '-'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: SizeConfig.smallTextSize,
                          fontWeight: FontWeight.w700,
                          color: CommonColors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Icon(
                      Icons.directions_car_outlined,
                      size: 15,
                      color: CommonColors.white,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        '${tripExpenseModel.vehicleno ?? '-'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: SizeConfig.smallTextSize,
                          color: CommonColors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Icon(
                      Icons.person_2_outlined,
                      size: 15,
                      color:CommonColors.white,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        '${savedLogin.displayname ?? '-'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: SizeConfig.smallTextSize,
                          color: CommonColors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Icon(
            Icons.verified_outlined,
            color: CommonColors.white!.withAlpha(130),
            size: 22,
          ),
        ],
      ),
    );
  }

 


Widget _buildFilterTabs() {
  int getFilterCount(String filter) {
    if (filter == 'All') {
      return _requestHistoryList.length;
    }

    return _requestHistoryList.where((item) {
      return (item.transactiontype ?? '').trim().toLowerCase() ==
          filter.trim().toLowerCase();
    }).length;
  }

  return Padding(
    padding: EdgeInsets.symmetric(
      horizontal: SizeConfig.horizontalPadding,
      vertical: SizeConfig.smallVerticalPadding,
    ),
    child: Container(
      height: 54,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF1F6),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: _filters.map((filter) {
          final isSelected = _selectedFilter == filter;
          final count = getFilterCount(filter);

          return Expanded(
            child: InkWell(
              onTap: () {
                setState(() {
                  _selectedFilter = filter;
                });
              },
              borderRadius: BorderRadius.circular(14),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeInOut,
                decoration: BoxDecoration(
                  color: isSelected
                      ? CommonColors.White
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: Colors.black.withAlpha(12),
                            blurRadius: 5,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : [],
                ),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          filter,
                          style: TextStyle(
                            fontSize: SizeConfig.mediumTextSize,
                            fontWeight: FontWeight.w700,
                            color: isSelected
                                ? CommonColors.appBarColor
                                : Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? CommonColors.expenseThemeColor
                                : Colors.grey.shade300,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            count.toString(),
                            style: TextStyle(
                              color: isSelected
                                  ? Colors.white
                                  : Colors.grey.shade700,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    ),
  );
}
  Color _getStatusColor(String? status) {
    switch ((status ?? '').toLowerCase()) {
      case 'submitted':
        return Colors.orange;

      case 'paid':
        return Colors.green;

      case 'acknowledged':
        return Colors.green.shade700;

      case 'returned':
        return Colors.red;

      default:
        return Colors.grey;
    }
  }

  Widget _buildRequestCard(ExpenseHistoryModel item) {
    final statusColor = _getStatusColor(item.status);
    final audioUrl = (item.speechnote ?? '').trim();
    final isCurrentAudio = audioUrl.isNotEmpty && _currentAudioUrl == audioUrl;

    final isAdvance = (item.transactiontype ?? '').toLowerCase() == 'advance';

    return Container(
       margin: EdgeInsets.symmetric(
              horizontal: SizeConfig.horizontalPadding,
              vertical: 5,
            ),
            padding: EdgeInsets.all(SizeConfig.horizontalPadding),
            decoration: BoxDecoration(
              color: CommonColors.White,
              borderRadius: BorderRadius.circular(SizeConfig.mediumRadius + 3),
              border: Border.all(
                color: Colors.grey.shade200,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(9),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
      child: Column(
        children: [
          Container(
            // margin: EdgeInsets.symmetric(
            //   horizontal: SizeConfig.horizontalPadding,
            //   vertical: 5,
            // ),
            // padding: EdgeInsets.all(SizeConfig.horizontalPadding),
            // decoration: BoxDecoration(
            //   color: CommonColors.White,
            //   borderRadius: BorderRadius.circular(SizeConfig.mediumRadius + 3),
            //   border: Border.all(
            //     color: Colors.grey.shade200,
            //   ),
            //   boxShadow: [
            //     BoxShadow(
            //       color: Colors.black.withAlpha(9),
            //       blurRadius: 10,
            //       offset: const Offset(0, 3),
            //     ),
            //   ],
            // ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Transaction icon
                Container(
                  height: 44,
                  width: 44,
                  decoration: BoxDecoration(
                    color:isAdvance
                        ? CommonColors.colorPrimary2.withAlpha(18)
                        :  CommonColors.colorPrimary!.withAlpha(18),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    isAdvance
                        ? Icons.account_balance_wallet_outlined
                        : Icons.receipt_long_outlined,
                    color: isAdvance
                        ? CommonColors.colorPrimary2
                        :  CommonColors.colorPrimary,
                    size: 23,
                  ),
                ),
          
                SizedBox(width: SizeConfig.smallHorizontalSpacing),
          
                // Transaction details and voice note
                Expanded(
                  flex: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "${item.transactiontype} Request" ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: SizeConfig.smallTextSize,
                          // fontWeight: FontWeight.w700,
                          color: CommonColors.grey600,
                        ),
                      ),
          
                      // const SizedBox(height: 3),
          
                      // Text(
                      //   item.transactiontype ?? '',
                      //   style: TextStyle(
                      //     fontSize: SizeConfig.extraSmallTextSize,
                      //     color: Colors.grey.shade600,
                      //     fontWeight: FontWeight.w500,
                      //   ),
                      // ),
          
                      const SizedBox(height: 9),
          
                      // Amount
                      Row(
                        children: [
                          Text(
                            '₹${item.transactionamount ?? 0}',
                            style: TextStyle(
                              fontSize: SizeConfig.mediumTextSize,
                              fontWeight: FontWeight.w800,
                              color: CommonColors.appBarColor,
                            ),
                          ),
                        ],
                      ),
          
                      const SizedBox(height: 4),
          
                      // Date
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
          
                      // Voice note
                      
                      // if (audioUrl.isNotEmpty) ...[
                      if (audioUrl.isNotEmpty && item.hasAudioContent!) ...[
                        const SizedBox(height: 12),
          
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF3F4FA),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: CommonColors.colorPrimary!.withAlpha(25),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.graphic_eq_rounded,
                                      size: 19,
                                      color: CommonColors.colorPrimary,
                                    ),
          
                                    const SizedBox(width: 7),
          
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Voice Note',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: SizeConfig.extraSmallTextSize,
                                              fontWeight: FontWeight.w700,
                                              color: CommonColors.appBarColor,
                                            ),
                                          ),
                                          Text(
                                            isCurrentAudio
                                                ? _formatAudioDuration(_audioDuration)
                                                : 'Audio recording',
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
          
                                    const SizedBox(width: 5),
          
                                    // Play / Pause
                                    InkWell(
                                      onTap: _isAudioLoading && isCurrentAudio
                                          ? null
                                          : () => _playVoiceNote(audioUrl),
                                      borderRadius: BorderRadius.circular(30),
                                      child: Container(
                                        height: 36,
                                        width: 36,
                                        decoration: BoxDecoration(
                                          color: CommonColors.colorPrimary2,
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: CommonColors.colorPrimary!
                                                  .withAlpha(45),
                                              blurRadius: 6,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: _isAudioLoading && isCurrentAudio
                                            ? const Padding(
                                                padding: EdgeInsets.all(10),
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color: Colors.white,
                                                ),
                                              )
                                            : Icon(
                                                isCurrentAudio && _isAudioPlaying
                                                    ? Icons.pause_rounded
                                                    : Icons.play_arrow_rounded,
                                                color: Colors.white,
                                                size: 23,
                                              ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
          
                        // Audio progress
                        if (isCurrentAudio) ...[
                          const SizedBox(height: 3),
                          SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              trackHeight: 3,
                              thumbShape: const RoundSliderThumbShape(
                                enabledThumbRadius: 5,
                              ),
                              overlayShape: const RoundSliderOverlayShape(
                                overlayRadius: 10,
                              ),
                            ),
                            child: Slider(
                              value: _audioDuration.inMilliseconds > 0
                                  ? _audioPosition.inMilliseconds
                                      .clamp(0, _audioDuration.inMilliseconds)
                                      .toDouble()
                                  : 0,
                              min: 0,
                              max: _audioDuration.inMilliseconds > 0
                                  ? _audioDuration.inMilliseconds.toDouble()
                                  : 1,
                              activeColor: CommonColors.colorPrimary,
                              inactiveColor: Colors.grey.shade300,
                              onChanged: _audioDuration.inMilliseconds > 0
                                  ? (value) {
                                      setState(() {
                                        _audioPosition = Duration(
                                          milliseconds: value.toInt(),
                                        );
                                      });
                                      _audioPlayer.seek(
                                        Duration(milliseconds: value.toInt()),
                                      );
                                    }
                                  : null,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 5),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _formatAudioDuration(_audioPosition),
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                Text(
                                  _formatAudioDuration(_audioDuration),
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
          
                       ],
                  ),
                ),
          
                const SizedBox(width: 8),
          
                // Status badge
                Expanded(
                  flex: 1,
                  child: Align(
                    alignment: Alignment.topRight,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withAlpha(22),
                        borderRadius: BorderRadius.circular(9),
                        // border: Border.all(
                        //   color: statusColor.withAlpha(70),
                        // ),
                      ),
                      child: Text(
                        item.status ?? '',
                        textAlign: TextAlign.center,
                        softWrap: true,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: SizeConfig.extraSmallTextSize,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
              const SizedBox(height: 10),
        Divider(
                thickness: 0.2,
                color:  Colors.grey.shade500,
              ),
                 const SizedBox(height: 10),
           Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Icon(
                            Symbols.history_2,
                            size: 12,
                            color: Colors.grey.shade500,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: RichText(
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              text: TextSpan(
                                style: TextStyle(
                                  fontSize: SizeConfig.extraSmallTextSize,
                                  color: Colors.grey.shade600,
                                ),
                                children: [
                                  if (item.passedtime != '') ...[
                                    const TextSpan(text: 'Waiting '),
                                    TextSpan(
                                      text: item.passedtime,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          GestureDetector(
                            onTap: () async {
                              try {
                                var url = Uri.parse("tel:${item.executivecontactno}");
          
                                if (!await launchUrl(
                                  url,
                                  mode: LaunchMode.externalApplication,
                                )) {
                                  failToast(
                                      "Something went wrong, please try again later");
                                }
                              } catch (err) {
                                failToast(err.toString());
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: Colors.green.shade50,
                                // shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.green.shade100,
                                  width: 1,
                                ),
                                borderRadius: BorderRadius.all(Radius.circular(10))
                              ),
                              child: Row(
                                children: [
                                 
                                  Icon(
                                    Icons.call_outlined,
                                    color: Colors.green.shade700,
                                    size: SizeConfig.largeIconSize,
                                  ),
                                  SizedBox(width: 10,),
                                   Text("Call",style: TextStyle(color:  Colors.green.shade700,fontWeight: FontWeight.bold,fontSize: SizeConfig.smallTextSize),)
                                ],
                              ),
                            ),
                          ),
                        
                        ],
                      ) 
        ],
      ),
    );
  }

  String _formatAudioDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');

    return '$minutes:$seconds';
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(SizeConfig.horizontalPadding * 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 90,
              width: 90,
              decoration: BoxDecoration(
                color: CommonColors.colorPrimary!.withAlpha(15),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.receipt_long_outlined,
                size: 42,
                color: CommonColors.colorPrimary,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'No Requests Found',
              style: TextStyle(
                fontSize: SizeConfig.mediumTextSize,
                fontWeight: FontWeight.w700,
                color: CommonColors.appBarColor,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              _selectedFilter == 'All'
                  ? 'Your transaction history will appear here.'
                  : 'No ${_selectedFilter.toLowerCase()} requests available.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: SizeConfig.smallTextSize,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
