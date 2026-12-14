 import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:gtlmd/bottomSheet/multiImageBottomSheet.dart';
import 'package:gtlmd/common/Utils.dart';
import 'package:gtlmd/common/alertBox/SuccessAlert.dart';
import 'package:gtlmd/common/alertBox/loadingAlertWithCancel.dart';
import 'package:gtlmd/common/colors.dart';
import 'package:gtlmd/common/toast.dart';
import 'package:gtlmd/design_system/size_config.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/TripExpense/model/tripExpenseModel.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/advanceRequest/model/advanecRequestJsonParams.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/uploadExpense/uploadExpenseViewModel.dart';
import 'package:record/record.dart';

class UploadExpensePage extends StatefulWidget {
   final TripExpenseModel? tripExpenseModel;
  const UploadExpensePage({super.key, this.tripExpenseModel});

  @override
  State<UploadExpensePage> createState() => _UploadExpensePageState();
}

class _UploadExpensePageState extends State<UploadExpensePage> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool imageRequired = false;
  TripExpenseModel tripExpenseModel = TripExpenseModel();
  late LoadingAlertService loadingAlertService;
  UploadExpenseViewModel viewModel = UploadExpenseViewModel();

  final TextEditingController _expenseAmtController = TextEditingController();

// Audio recording
  final AudioRecorder _audioRecorder = AudioRecorder();
  final AudioPlayer _audioPlayer = AudioPlayer();

  String? _speechNotePath;
  String? _speechNoteBase64;

  bool _isRecording = false;
  bool _isPlaying = false;

  Duration _recordingDuration = Duration.zero;
  Duration _audioDuration = Duration.zero;
  Duration _audioPosition = Duration.zero;
 List<String> expenseImages = [];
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

    viewModel.updateExpenseLiveData.stream.listen((resp) {
      if (resp.CommandStatus == 1) {
        successToast("expense updated successfully");

        showSuccessAlert(
            context,
            // "UNDELIVER SUCCESSFULLY\n Consignment# -: ${resp.grNo}",
            " EXPENSE UPDATED SUCCESSFULLY\n Trip# -: ${tripExpenseModel.tripid}",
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

  _inputFieldWithHeading(
    TextInputType inputType,
    TextEditingController controller,
    String label,
    Icon? prefixIcon,
    Icon? suffixIcon,
    String heading,
    bool isRequired,
    bool isEnabled,
  ) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(
            left: MediaQuery.sizeOf(context).width * 0.02,
            right: MediaQuery.sizeOf(context).width * 0.02,
            top: MediaQuery.sizeOf(context).height * 0.02,
            bottom: MediaQuery.sizeOf(context).height * 0.01,
          ),
          child: isRequired == true
              ? RichText(
                  textAlign: TextAlign.start,
                  text: TextSpan(
                    style: const TextStyle(),
                    children: <TextSpan>[
                      TextSpan(
                        text: heading,
                        style: const TextStyle(color: CommonColors.appBarColor),
                      ),
                      TextSpan(
                        text: '*',
                        style: TextStyle(color: CommonColors.dangerColor),
                      ),
                    ],
                  ),
                )
              : Text(heading),
        ),
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: MediaQuery.sizeOf(context).width * 0.02,
          ),
          child: inputField(inputType, controller, label, suffixIcon,
              prefixIcon, isEnabled, 32),
        )
      ],
    );
  }

  void UpdateExpenseDocument() {

      AdvanceRequestJsonParams param = AdvanceRequestJsonParams(
      tripid: tripExpenseModel.tripid,
      expensetype: "E",
      drivercode: tripExpenseModel.drivercode,
      amount: _expenseAmtController.text.toString(),
      speechtext: "",
    );
    Map<String, String> params = {
      "prmjsondatastr": jsonEncode(param),
      "prmloginbranchcode": savedUser.loginbranchcode.toString(),
      "prmlogindivisionid": savedUser.logindivisionid.toString(),
      "prmusercode": savedUser.usercode.toString(),
      "prmmenucode": "GTI_GTAPP_TRIPEXPENSE",
      "prmsessionid": savedUser.sessionid.toString(),
    };

   
    viewModel.updateExpenseDocument(params);
  
  }

  Future<void> validateBeforeUpdate() async {
    // loadingAlertService.showLoading();
    // String? address = await AppLocationService().getCurrentAddress();
    // loadingAlertService.hideLoading();
    if (isNullOrEmpty(_expenseAmtController.text.toString())) {
       failToast("Please enter amount");
        return;
    }

    UpdateExpenseDocument();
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
                size: SizeConfig.smallTextSize, color: const Color(0xFF64748B)),
            const SizedBox(width: 6),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: label,
                    style: TextStyle(
                      fontSize: SizeConfig.smallTextSize,
                      fontWeight: FontWeight.w500,
                      color: CommonColors.darkCyanBlue!,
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
        borderSide: BorderSide(color: CommonColors.grey600!),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(SizeConfig.mediumRadius),
        borderSide: BorderSide(color: CommonColors.grey600!),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(SizeConfig.mediumRadius),
        borderSide:
            BorderSide(color: CommonColors.primaryColorShade!, width: 1.5),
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

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    bool isSmallDevice = screenWidth <= 360;
    return Scaffold(
        appBar: AppBar(
          backgroundColor: CommonColors.colorPrimary,
          foregroundColor: CommonColors.White,
          elevation: 0,
          title: Text(
            'Upload Expense',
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
                      color: CommonColors.colorPrimary!
                          .withAlpha((0.3 * 255).toInt()),
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(SizeConfig.mediumRadius),
                        topRight: Radius.circular(SizeConfig.mediumRadius),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.local_shipping_outlined,
                          color: CommonColors.colorPrimary!,
                          size: SizeConfig.largeIconSize,
                        ),
                        SizedBox(width: SizeConfig.smallHorizontalSpacing),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Tripid ID : ${tripExpenseModel.tripid} ',
                              style: TextStyle(
                                fontSize: SizeConfig.smallTextSize,
                                fontWeight: FontWeight.w600,
                                color: CommonColors.appBarColor,
                              ),
                            ),
                            Text(
                              'Vehicle No. : ${tripExpenseModel.vehicleno} ',
                              style: TextStyle(
                                fontSize: SizeConfig.smallTextSize,
                                color: CommonColors.appBarColor,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  SizedBox(height: SizeConfig.mediumVerticalSpacing),
                  // Date and Time row
                  _buildFormField(
                    label: "ExpenseAmount  (₹)",
                    isRequired: false,
                    icon: Icons.inventory_2_outlined,
                    child: TextFormField(
                      controller: _expenseAmtController,
                      style: TextStyle(
                          color: CommonColors.appBarColor,
                          fontSize: SizeConfig.mediumTextSize),
                      decoration: _inputDecoration("Enter Expense Amount "),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter expense amount';
                        }
                        return null;
                      },
                    ),
                  ),
                  SizedBox(height: SizeConfig.mediumVerticalSpacing),
                 
                  _buildSpeechNoteSection(),
                 
                  SizedBox(height: SizeConfig.mediumVerticalSpacing),
                 
               _buildDocumentUploadSection(),
                 SizedBox(height: SizeConfig.mediumVerticalSpacing),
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
                backgroundColor:
                    CommonColors.colorPrimary!.withAlpha((0.3 * 255).toInt()),
                foregroundColor: CommonColors.White,
                padding: EdgeInsets.symmetric(
                    vertical: SizeConfig.smallHorizontalPadding),
                side: BorderSide(
                  color: CommonColors.colorPrimary!,
                  width: 2,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(SizeConfig.smallRadius),
                ),
                elevation: 0,
              ),
              child: Text(
                'Upload Expense',
                style: TextStyle(
                  color: CommonColors.appBarColor,
                  fontSize: SizeConfig.mediumTextSize,
                  fontWeight: FontWeight.w500,
                ),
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
            child: Row(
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
                          : CommonColors.blue600!.withAlpha(25),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _isRecording ? Icons.stop : Icons.mic,
                      color: _isRecording ? Colors.red : CommonColors.blue600!,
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
                      Text(
                        _isRecording
                            ? "Recording..."
                            : _speechNotePath != null
                                ? "Recording completed"
                                : "Tap microphone to record",
                        style: const TextStyle(
                          fontWeight: FontWeight.w500,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 6),
                      if (_isRecording)
                        Row(
                          children: List.generate(
                            12,
                            (index) => Expanded(
                              child: Container(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 2,
                                ),
                                height: index.isEven ? 17 : 9,
                                decoration: BoxDecoration(
                                  color: CommonColors.blue600,
                                  borderRadius: BorderRadius.circular(5),
                                ),
                              ),
                            ),
                          ),
                        )
                      else if (_speechNotePath != null)
                        Row(
                          children: [
                            IconButton(
                              onPressed: _playAudio,
                              icon: Icon(
                                _isPlaying
                                    ? Icons.pause_circle
                                    : Icons.play_circle,
                                color: CommonColors.blue600,
                                size: 30,
                              ),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                "Audio ready to play",
                                style: TextStyle(fontSize: 11),
                              ),
                            ),
                          ],
                        )
                      else
                        Container(
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade200,
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                    ],
                  ),
                ),

                const SizedBox(width: 8),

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
                  InkWell(
                    onTap: _deleteRecording,
                    child: const Icon(
                      Icons.refresh,
                      color: Colors.red,
                      size: 22,
                    ),
                  ),
                ],
              ],
            ),
          ),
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


Widget _buildDocumentUploadSection() {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      // Document Upload Header
      Container(
        decoration: BoxDecoration(
          color: CommonColors.colorPrimary!
              .withAlpha((0.3 * 255).toInt()),
          borderRadius: BorderRadius.circular(
            SizeConfig.mediumRadius,
          ),
        ),
        padding: EdgeInsets.symmetric(
          horizontal: SizeConfig.horizontalPadding,
          vertical: SizeConfig.verticalPadding,
        ),
        child: Row(
          children: [
            const Icon(
              Icons.camera_alt_outlined,
              color: Colors.black54,
            ),
            SizedBox(
              width: SizeConfig.mediumHorizontalSpacing,
            ),
            const Text(
              "DOCUMENT UPLOAD",
              style: TextStyle(
                color: Colors.black87,
                fontWeight: FontWeight.w500,
              ),
            ),
            const Spacer(),
            InkWell(
              onTap: () async {
                List<String> imagePaths =
                    await showMultiImageBottomSheetDialog(
                  context,
                  expenseImages,
                  false,
                );

                if (!mounted) return;

                setState(() {
                  expenseImages = imagePaths;
                });
              },
              child: const Icon(
                Icons.file_upload_outlined,
                color: Colors.black54,
                size: 24,
              ),
            ),
          ],
        ),
      ),

      // Selected Images Grid
      if (expenseImages.isNotEmpty) ...[
        SizedBox(
          height: SizeConfig.mediumVerticalSpacing,
        ),

        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          gridDelegate:
              const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 200,
            childAspectRatio: 1,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: expenseImages.length,
          itemBuilder: (context, index) {
            final imagePath = expenseImages[index];

            final isNetworkImage =
                imagePath.startsWith("https://") ||
                imagePath.startsWith("http://");

            return Stack(
              children: [
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: Colors.grey.shade400,
                      width: 1.5,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withAlpha(38),
                        blurRadius: 6,
                        offset: const Offset(2, 2),
                      ),
                    ],
                    color: Colors.white,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox.expand(
                      child: isNetworkImage
                          ? Image.network(
                              imagePath,
                              fit: BoxFit.cover,
                              loadingBuilder:
                                  (context, child, progress) {
                                if (progress == null) {
                                  return child;
                                }

                                return const Center(
                                  child: CircularProgressIndicator(),
                                );
                              },
                              errorBuilder:
                                  (context, error, stackTrace) {
                                return Image.asset(
                                  'assets/images/profile.png',
                                  fit: BoxFit.cover,
                                );
                              },
                            )
                          : Image.file(
                              File(imagePath),
                              fit: BoxFit.cover,
                              errorBuilder:
                                  (context, error, stackTrace) {
                                return Image.asset(
                                  'assets/images/profile.png',
                                  fit: BoxFit.cover,
                                );
                              },
                            ),
                    ),
                  ),
                ),

                // Delete Image
                Positioned(
                  bottom: 8,
                  right: 8,
                  child: Material(
                    color: Colors.white,
                    shape: const CircleBorder(),
                    elevation: 2,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () {
                        setState(() {
                          expenseImages.removeAt(index);
                        });
                      },
                      child: const Padding(
                        padding: EdgeInsets.all(6),
                        child: Icon(
                          Icons.delete,
                          color: Colors.red,
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    ],
  );
}

}
