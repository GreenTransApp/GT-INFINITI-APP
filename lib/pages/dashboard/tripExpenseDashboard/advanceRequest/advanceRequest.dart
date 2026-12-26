import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:gtlmd/common/Colors.dart';
import 'package:gtlmd/common/Toast.dart';
import 'package:gtlmd/common/Utils.dart';
import 'package:gtlmd/common/alertBox/SuccessAlert.dart';
import 'package:gtlmd/common/alertBox/loadingAlertWithCancel.dart';
import 'package:gtlmd/design_system/size_config.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/TripExpense/model/tripExpenseModel.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/advanceRequest/advanceRequestViewModel.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/advanceRequest/model/advanecRequestJsonParams.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/helperUi/waveformPainter.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/helperUi/waveformPlayer.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:record/record.dart';

class AdvanceRequestPage extends StatefulWidget {
  final TripExpenseModel? tripExpenseModel;
  const AdvanceRequestPage({super.key, required this.tripExpenseModel});

  @override
  State<AdvanceRequestPage> createState() => _AdvanceRequestPageState();
}

class _AdvanceRequestPageState extends State<AdvanceRequestPage> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool imageRequired = false;
  TripExpenseModel tripExpenseModel = TripExpenseModel();
  late LoadingAlertService loadingAlertService;
  AdvanceRequestViewModel viewModel = AdvanceRequestViewModel();

  final TextEditingController _amtController = TextEditingController();

// Audio recording
  final AudioRecorder _audioRecorder = AudioRecorder();
  final AudioPlayer _audioPlayer = AudioPlayer();
  ValueNotifier<List<double>> _levels = ValueNotifier<List<double>>([]);
  StreamSubscription<Amplitude>? _sub;
  String? _speechNotePath;
  String? _speechNoteBase64;

  bool _isRecording = false;
  bool _isPlaying = false;

  Duration _recordingDuration = Duration.zero;
  Duration _audioDuration = Duration.zero;
  Duration _audioPosition = Duration.zero;

  Timer? _recordingTimer;

  Future<void> _startRecording() async {
    try {
      final hasPermission = await _audioRecorder.hasPermission();

      if (!hasPermission) {
        failToast("Microphone permission is required");
        return;
      }

      // Remove previous recording
      if (_speechNotePath != null) {
        final oldFile = File(_speechNotePath!);

        if (await oldFile.exists()) {
          await oldFile.delete();
        }
      }

      final filePath =
          '${Directory.systemTemp.path}/advance_note_${DateTime.now().millisecondsSinceEpoch}.m4a';

      _levels.value = [];
      _sub = _audioRecorder
          .onAmplitudeChanged(const Duration(milliseconds: 80))
          .listen((amp) {
        final level = ((amp.current + 45) / 45).clamp(0.0, 1.0);
        final next = [..._levels.value, level];
        if (next.length > 200) next.removeAt(0);
        _levels.value = next;
      });

      await _audioRecorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 128000,
          sampleRate: 44100,
        ),
        path: filePath,
      );

      setState(() {
        _speechNotePath = null;
        _speechNoteBase64 = null;
        _recordingDuration = Duration.zero;
        _isRecording = true;
      });

      _recordingTimer?.cancel();

      _recordingTimer = Timer.periodic(
        const Duration(seconds: 1),
        (timer) {
          if (mounted && _isRecording) {
            setState(() {
              _recordingDuration += const Duration(seconds: 1);
            });
          }
        },
      );
    } catch (e) {
      debugPrint("Recording error: $e");
      failToast("Unable to start recording");
    }
  }

  Future<void> _stopRecording() async {
    try {
      _recordingTimer?.cancel();
      await _sub?.cancel();

      final path = await _audioRecorder.stop();

      if (path == null) return;

      final audioFile = File(path);

      if (!await audioFile.exists()) {
        failToast("Recording file not found");
        return;
      }

      // Convert audio file into Base64
      final audioBytes = await audioFile.readAsBytes();

      final base64Audio = base64Encode(audioBytes);

      setState(() {
        _speechNotePath = path;
        _speechNoteBase64 = base64Audio;
        _isRecording = false;
        _audioDuration = _recordingDuration;
        _audioPosition = Duration.zero;
      });

      debugPrint("Audio Base64 generated successfully");
      debugPrint("Audio size: ${audioBytes.length} bytes");
      debugPrint("Base64 length: ${base64Audio.length}");
    } catch (e) {
      debugPrint("Stop recording error: $e");
      failToast("Unable to save recording");
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _audioRecorder.dispose();
    _levels.dispose();
    super.dispose();
  }

  Future<void> _playAudio() async {
    if (_speechNotePath == null) return;

    try {
      if (_isPlaying) {
        await _audioPlayer.pause();

        setState(() {
          _isPlaying = false;
        });
      } else {
        await _audioPlayer.play(
          DeviceFileSource(_speechNotePath!),
        );

        setState(() {
          _isPlaying = true;
        });
      }
    } catch (e) {
      debugPrint("Audio playback error: $e");
    }
  }

  Future<void> _deleteRecording() async {
    await _audioPlayer.stop();

    if (_speechNotePath != null) {
      final file = File(_speechNotePath!);

      if (await file.exists()) {
        await file.delete();
      }
    }

    setState(() {
      _speechNotePath = null;
      _speechNoteBase64 = null;
      _isRecording = false;
      _isPlaying = false;
      _recordingDuration = Duration.zero;
      _audioDuration = Duration.zero;
      _audioPosition = Duration.zero;
    });
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');

    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');

    return '$minutes:$seconds';
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback(
        (_) => loadingAlertService = LoadingAlertService(context: context));
    tripExpenseModel = widget.tripExpenseModel ?? TripExpenseModel();

    setObservers();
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

    viewModel.updateAmtLiveData.stream.listen((resp) {
      if (resp.CommandStatus == 1) {
        successToast("Amount updated successfully");

        showSuccessAlert(
            context,
            // "UNDELIVER SUCCESSFULLY\n Consignment# -: ${resp.grNo}",
            " AMOUNT UPDATED SUCCESSFULLY\n Trip# -: ${tripExpenseModel.tripid}",
            "",
            backCallBackForAlert);
      } else {
        failToast(resp.CommandMessage!.toString() ?? "Something went wrong");
      }
    });
  }

  void backCallBackForAlert() {
    Navigator.pop(context);
  }

  void validateUnDeliveryForm() {
    if (_formKey.currentState!.validate()) {
      validateBeforeUpdate();
    }
  }

  void updateAmount() {
    AdvanceRequestJsonParams param = AdvanceRequestJsonParams(
      tripid: tripExpenseModel.tripid,
      expensetype: "A",
      drivercode: tripExpenseModel.drivercode,
      amount: _amtController.text.toString(),
      speechtext: "",
    );
    Map<String, String> params = {
      "prmjsondatastr": jsonEncode(param),
      "prmloginbranchcode": savedUser.loginbranchcode.toString(),
      "prmlogindivisionid": savedUser.logindivisionid.toString(),
      "prmusercode": savedUser.usercode.toString(),
      "prmspeedchfilepath":
          isNullOrEmpty(_speechNoteBase64) ? "" : _speechNoteBase64.toString(),
      "prmmenucode": "GTI_GTAPP_TRIPEXPENSE",
      "prmsessionid": savedUser.sessionid.toString(),
    };

    viewModel.updateAmount(params);
  }

  Future<void> validateBeforeUpdate() async {
    if (isNullOrEmpty(_amtController.text.toString())) {
      failToast("Please enter amount");
      return;
    }

    updateAmount();
  }

  Widget _buildFieldLabel(String label, bool isRequired) {
    return Row(
      children: [
        Text(
          label,
          style: TextStyle(
            color: CommonColors.black,
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
        ),
        if (isRequired)
          Text(
            ' *',
            style: TextStyle(
              color: CommonColors.dangerColor,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
      ],
    );
  }

  Widget _buildFormField({
    required String label,
    required bool isRequired,
    required IconData icon,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon,
                size: SizeConfig.smallTextSize,
                color: CommonColors.colorPrimary2),
            const SizedBox(width: 6),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: label,
                    style: TextStyle(
                      fontSize: SizeConfig.smallTextSize,
                      fontWeight: FontWeight.w600,
                      color: Colors.black!,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (isRequired)
                    TextSpan(
                      text: ' *',
                      style: TextStyle(
                        color: CommonColors.red!,
                        fontWeight: FontWeight.bold,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: SizeConfig.smallVerticalSpacing),
        child,
      ],
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
          color: CommonColors.grey400!, fontSize: SizeConfig.smallTextSize),
      contentPadding: EdgeInsets.symmetric(
          horizontal: SizeConfig.smallHorizontalPadding,
          vertical: SizeConfig.smallVerticalPadding),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(SizeConfig.mediumRadius),
        borderSide: BorderSide(color: CommonColors.expenseThemeColor!,width: 2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(SizeConfig.mediumRadius),
        borderSide: BorderSide(color: CommonColors.expenseThemeColor!,width: 2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(SizeConfig.mediumRadius),
        borderSide:
            BorderSide(color: CommonColors.expenseThemeColor!, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(SizeConfig.mediumRadius),
        borderSide: BorderSide(color: CommonColors.red!, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: CommonColors.red!, width: 1.5),
      ),
    );
  }

  Future<void> _toggle() async {
    if (_isRecording) return; // ignore double taps
    _isRecording = true;
    try {
      _isRecording ? await _stopRecording() : await _startRecording();
    } finally {
      _isRecording = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    bool isSmallDevice = screenWidth <= 360;
    return Scaffold(
        appBar: AppBar(
          backgroundColor: CommonColors.expenseThemeColor,
          foregroundColor: CommonColors.White,
          elevation: 0,
          title: Text(
            'Advance Request',
            style: TextStyle(
              fontSize: SizeConfig.largeTextSize,
              fontWeight: FontWeight.w600,
            ),
          ),
          leading: IconButton(
            icon: Icon(Icons.arrow_back, size: SizeConfig.largeIconSize),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                  horizontal: SizeConfig.horizontalPadding,
                  vertical: SizeConfig.verticalPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: SizeConfig.horizontalPadding,
                        vertical: SizeConfig.verticalPadding),
                    decoration: BoxDecoration(
                      color: CommonColors.expenseThemeColor,
                      borderRadius: BorderRadius.all(
                        Radius.circular(SizeConfig.mediumRadius),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(
                                0XFFFBCEB1), // soft cream/peach square backing
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            Symbols
                                .local_shipping, // filled truck icon (closest to the second screenshot)
                            color: CommonColors.colorPrimary!,
                            size: SizeConfig.largeIconSize,
                          ),
                        ),
                        SizedBox(width: SizeConfig.smallHorizontalSpacing),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Trip ID : ${tripExpenseModel.tripid} ',
                              style: TextStyle(
                                fontSize: SizeConfig.smallTextSize,
                                fontWeight: FontWeight.w600,
                                color: CommonColors.white,
                              ),
                            ),
                            Text(
                              'Vehicle No. : ${tripExpenseModel.vehicleno} ',
                              style: TextStyle(
                                fontSize: SizeConfig.smallTextSize,
                                color: CommonColors.white,
                              ),
                            ),
                            Text(
                              'Driver : ${savedUser.displayusername.toString()} ',
                              style: TextStyle(
                                fontSize: SizeConfig.smallTextSize,
                                color: CommonColors.white,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: SizeConfig.mediumVerticalSpacing),
                  // Date and Time row
                  _buildFormField(
                      label: "How much do you need?",
                      isRequired: false,
                      icon: Icons.inventory_2_outlined,
                      child: TextFormField(
                        controller: _amtController,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        style: TextStyle(
                          color: CommonColors.appBarColor,
                          fontSize: SizeConfig.mediumTextSize,
                        ),
                        decoration: _inputDecoration("Enter Amount ").copyWith(
                           prefix: Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: Text(
                              '₹',
                              style: TextStyle(
                                color: CommonColors.colorPrimary2,
                                fontSize: SizeConfig.mediumTextSize,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter amount';
                          }
                          return null;
                        },
                      )),
                  SizedBox(height: SizeConfig.mediumVerticalSpacing),
                  _buildSpeechNoteSection()
                ],
              ),
            ),
          ),
        ),
        persistentFooterButtons: [
          Container(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                validateUnDeliveryForm();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: CommonColors.expenseThemeColor,
                foregroundColor: CommonColors.White,
                padding: EdgeInsets.symmetric(
                    vertical: SizeConfig.smallHorizontalPadding),
                side: BorderSide(
                  color: CommonColors.expenseThemeColor!,
                  width: 2,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(SizeConfig.smallRadius),
                ),
                elevation: 0,
              ),
              child: ValueListenableBuilder<TextEditingValue>(
                valueListenable: _amtController,
                builder: (context, value, _) {
                  final rawText = value.text.trim();
                  final amountLabel = rawText.isEmpty ? '₹0' : '₹$rawText';

                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Submit Request · $amountLabel',
                        style: TextStyle(
                          color: CommonColors.white,
                          fontSize: SizeConfig.mediumTextSize,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.arrow_forward,
                        color: CommonColors.white,
                        size: SizeConfig.mediumTextSize,
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ]);
  }

  Widget _buildSpeechNoteSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFormField(
          label: "Speech Note",
          isRequired: false,
          icon: Icons.mic_none,
          child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 14,
              ),
              decoration: BoxDecoration(
                color: CommonColors.White,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: CommonColors.aliceBlue!,
                ),
              ),
              child: _speechNotePath == null
                  ? buildRecordAudio()
                  : WaveformPlayer(
                      path: _speechNotePath!,
                      levels: _levels.value,
                      onDelete: _deleteRecording,
                    )),
        ),
        if (_isRecording)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              "Tap stop to finish recording",
              style: TextStyle(
                fontSize: 12,
                color: CommonColors.grey,
              ),
            ),
          ),
      ],
    );
  }

  Widget buildRecordAudio() {
    return Row(
      children: [
        // Microphone button
        InkWell(
          onTap: _isRecording ? _stopRecording : _startRecording,
          borderRadius: BorderRadius.circular(30),
          child: Container(
            height: 46,
            width: 46,
            decoration: BoxDecoration(
              color: _isRecording
                  ? Colors.red.withAlpha(25)
                  : CommonColors.expenseThemeColor,
              shape: BoxShape.circle,
            ),
            child: Icon(
              _isRecording ? Icons.stop : Icons.mic,
              color: _isRecording ? Colors.red : CommonColors.white!,
              size: 25,
            ),
          ),
        ),

        const SizedBox(width: 12),

        // Recording waveform
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isRecording
                        ? "Recording..."
                        : _speechNotePath != null
                            ? "Recording completed"
                            : "Tap to record",
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 13,
                    ),
                  ),
                  const Text(
                    "Say what this advance is for.",
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 13,
                    ),
                  )
                ],
              ),
              const SizedBox(height: 6),
              if (_isRecording)
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 56,
                        child: CustomPaint(
                          painter: WaveformPainter(
                            _levels,
                            CommonColors.colorPrimary2,
                          ),
                        ),
                      ),
                    ),
                  ],
                )
            ],
          ),
        ),

        const SizedBox(width: 8),

        if (_speechNotePath != null)
          Text(
            _formatDuration(
              _isRecording ? _recordingDuration : _audioDuration,
            ),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),

        if (_speechNotePath != null || _isRecording) ...[
          const SizedBox(width: 8),
          Material(
            color: Colors.red.shade50,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: _deleteRecording,
              child: const SizedBox(
                width: 40,
                height: 40,
                child: Icon(
                  Icons.delete_outline_rounded,
                  color: Colors.red,
                  size: 20,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
