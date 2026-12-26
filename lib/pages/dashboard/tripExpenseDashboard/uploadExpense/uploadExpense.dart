import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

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
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/helperUi/dashedBorderPainter.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/uploadExpense/uploadExpenseViewModel.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/helperUi/waveformPainter.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/helperUi/waveformPlayer.dart';
import 'package:material_symbols_icons/symbols.dart';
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
  ValueNotifier<List<double>> _levels = ValueNotifier<List<double>>([]);
  StreamSubscription<Amplitude>? _sub;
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

  @override
  void dispose() {
    _sub?.cancel();
    _audioRecorder.dispose();
    _levels.dispose();
    super.dispose();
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
    String expenseImagesBase64 = "";
    List<String> base64Images = [];
    for (String image in expenseImages) {
      // bookingImagesBase64 += "${convertFilePathToBase64(image)}";
      base64Images.add(convertFilePathToBase64(image));
    }
    expenseImagesBase64 = base64Images.join(',');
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
       "prmspeedchfilepath":
          isNullOrEmpty(_speechNoteBase64) ? "" : _speechNoteBase64.toString(),
      "prmexpenseimagesstr": expenseImagesBase64,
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
    if (expenseImages.isEmpty) {
      failToast("Please select expense image(s)");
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
                      fontWeight: FontWeight.w600,
                      color: Colors.black,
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
        borderSide: BorderSide(color: CommonColors.expenseThemeColor!),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(SizeConfig.mediumRadius),
        borderSide: BorderSide(color: CommonColors.expenseThemeColor!),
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
                    margin: EdgeInsets.only(
                      top: SizeConfig.smallVerticalSpacing,
                    ),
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
                                0xFFFFF6EE), // soft cream/peach square backing
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            Icons.local_shipping_outlined,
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
                              'Tripid ID : ${tripExpenseModel.tripid} ',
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
                    label: "ExpenseAmount  (₹)",
                    isRequired: false,
                    icon: Icons.inventory_2_outlined,
                    child: TextFormField(
                      controller: _expenseAmtController,
                      style: TextStyle(
                          color: CommonColors.appBarColor,
                          fontSize: SizeConfig.mediumTextSize),
                      decoration:
                          _inputDecoration("Enter Expense Amount ").copyWith(
                        prefixText: '₹ ',
                        prefixStyle: TextStyle(
                          color: CommonColors.colorPrimary2,
                          fontSize: SizeConfig.mediumTextSize,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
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
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Symbols.upload,
                    size: SizeConfig.extraLargeIconSize,
                  ),
                  SizedBox(
                    width: SizeConfig.extraSmallHorizontalPadding,
                  ),
                  Text(
                    expenseImages.isEmpty
                        ? 'Upload Expense'
                        : 'Upload Expense (${expenseImages.length} photo${expenseImages.length > 1 ? 's' : ''})',
                    style: TextStyle(
                      color: CommonColors.White,
                      fontSize: SizeConfig.mediumTextSize,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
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

  bool _showImageError = false;

  Future<void> _pickImages() async {
    final paths = await showMultiImageBottomSheetDialog(
      context,
      expenseImages,
      false,
    );
    if (!mounted) return;
    setState(() {
      expenseImages = paths;
      if (paths.isNotEmpty) _showImageError = false;
    });
  }

  Widget _buildDocumentUploadSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFormField(
          label: "Bills / Receipts",
          isRequired: true,
          icon: Icons.receipt_long_outlined,
          child: expenseImages.isEmpty
              ? _buildEmptyUploadZone()
              : _buildImageGrid(),
        ),
        if (_showImageError && expenseImages.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(
              'Please add at least one photo',
              style: TextStyle(
                color: Colors.red.shade700,
                fontSize: SizeConfig.smallTextSize,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildEmptyUploadZone() {
    return InkWell(
      onTap: _pickImages,
      borderRadius: BorderRadius.circular(SizeConfig.mediumRadius),
      child: CustomPaint(
        foregroundPainter: DashedBorderPainter(
          color: Colors.grey,
          strokeWidth: 1.5,
          radius: SizeConfig.mediumRadius,
          dashLength: 6,
          gapLength: 4,
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
          decoration: BoxDecoration(
            color: CommonColors.white,
            borderRadius: BorderRadius.circular(SizeConfig.mediumRadius),
          ),
          child: Column(
            children: [
              Container(
                height: 56,
                width: 56,
                decoration: BoxDecoration(
                  color: CommonColors.expenseThemeColor!.withAlpha(40),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.add_a_photo_outlined,
                    color: CommonColors.colorPrimary2, size: 28),
              ),
              const SizedBox(height: 12),
              Text(
                'Add photos of bills / receipts',
                style: TextStyle(
                  fontSize: SizeConfig.mediumTextSize,
                  fontWeight: FontWeight.w600,
                  color: CommonColors.appBarColor,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Tap to take a photo or choose from gallery',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: SizeConfig.smallTextSize,
                  color: Colors.black54,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _pickImages,
                icon: const Icon(Icons.upload_outlined, size: 18),
                label: const Text('Add Photos'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: CommonColors.expenseThemeColor,
                  foregroundColor: CommonColors.White,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(SizeConfig.smallRadius),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImageGrid() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${expenseImages.length} photo${expenseImages.length > 1 ? 's' : ''} added',
          style: TextStyle(
            fontSize: SizeConfig.smallTextSize,
            color: Colors.black54,
          ),
        ),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 160,
            childAspectRatio: 1,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: expenseImages.length + 1, // +1 for "Add more" tile
          itemBuilder: (context, index) {
            if (index == expenseImages.length) return _buildAddMoreTile();
            return _buildImageTile(index);
          },
        ),
      ],
    );
  }

  Widget _buildAddMoreTile() {
    final primary = CommonColors.colorPrimary2!;
    return InkWell(
      onTap: _pickImages,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: primary.withAlpha(20),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: primary, width: 1.5),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_a_photo_outlined, color: primary, size: 28),
            const SizedBox(height: 6),
            Text('Add more',
                style: TextStyle(color: primary, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  Widget _buildImageTile(int index) {
    final imagePath = expenseImages[index];
    final isNetworkImage =
        imagePath.startsWith("https://") || imagePath.startsWith("http://");

    return Stack(
      children: [
        Positioned.fill(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: isNetworkImage
                ? Image.network(imagePath,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Image.asset(
                        'assets/images/profile.png',
                        fit: BoxFit.cover))
                : Image.file(File(imagePath),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Image.asset(
                        'assets/images/profile.png',
                        fit: BoxFit.cover)),
          ),
        ),
        Positioned(
          top: 6,
          right: 6,
          child: Material(
            color: Colors.white,
            shape: const CircleBorder(),
            elevation: 2,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => setState(() => expenseImages.removeAt(index)),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.close, color: Colors.red, size: 18),
              ),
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
                mainAxisAlignment: MainAxisAlignment.center,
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
                    "Say what this expense was for.",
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
                            CommonColors.colorPrimary2!,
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
