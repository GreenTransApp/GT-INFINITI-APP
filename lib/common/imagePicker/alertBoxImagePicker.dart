import 'dart:io';

import 'package:flutter/material.dart';
import 'package:gtlmd/design_system/size_config.dart';
import 'package:gtlmd/pages/imageEditor/data/image_editing_repository_impl.dart';
import 'package:image_picker/image_picker.dart';

final ImagePicker _picker = ImagePicker();
final ImageEditingRepositoryImpl _imageEditingRepo =
    ImageEditingRepositoryImpl();
XFile? _image;

//
// XFile? getImage(){
//   if(_image != null) {
//     return _image;
//   }
//   return null;
// }
// void fun(){
//   if(_isLoading==true){
//
//   }
//   else{
//     CircularProgressIndicator();
//   }
// }

Future<void> showImagePickerDialog(
    BuildContext context, void Function(XFile?) onPressed) async {
  // _isLoading=true;
  showDialog<void>(
    context: context,
    barrierDismissible: true, // user must tap button!
    builder: (BuildContext dialogContext) {
      return AlertDialog(
        title: Text(
          'SELECT IMAGE',
          style: TextStyle(fontSize: SizeConfig.largeTextSize),
          textAlign: TextAlign.center,
        ),
        content: SingleChildScrollView(
          child: Column(
            children: [
              const Divider(
                thickness: 0.5,
                color: Colors.grey,
              ),
              SizedBox(
                height: SizeConfig.mediumVerticalSpacing,
              ),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () async {
                        // onPressed.call("Other Testing");
                        Navigator.pop(dialogContext);
                        onPressed.call(await chooseGalleryImg(context));
                        // chooseGalleryImg();
                      },
                      child: Column(children: [
                        Icon(
                          Icons.photo_library,
                          size: SizeConfig.extraLargeIconSize,
                        ),
                        SizedBox(
                          height: SizeConfig.mediumVerticalSpacing,
                        ),
                        Text(
                          "GALLERY",
                          style: TextStyle(fontSize: SizeConfig.smallTextSize),
                        )
                      ]),
                    ),
                  ),
                  SizedBox(
                    width: SizeConfig.largeVerticalSpacing,
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: () async {
                        // onPressed.call("Testing");
                        Navigator.pop(dialogContext);
                        onPressed.call(await chooseCameraImg(context));
                        // chooseCameraImg();
                      },
                      child: Column(children: [
                        Icon(
                          Icons.camera_alt,
                          size: SizeConfig.extraLargeIconSize,
                        ),
                        SizedBox(
                          height: SizeConfig.mediumVerticalSpacing,
                        ),
                        Text(
                          "CAMERA",
                          style: TextStyle(fontSize: SizeConfig.smallTextSize),
                        )
                      ]),
                    ),
                  ),
                ],
              ),

              //   _image==null ?Container():Image.file(File(_image!.path))
              //
            ],
          ),
        ),
      );
    },
  );
}

Future<XFile?> _pickAndEditImage(
    BuildContext context, ImageSource source) async {
  final XFile? pickedImg = await _picker.pickImage(source: source);
  _image = pickedImg;
  if (pickedImg == null || pickedImg.path.isEmpty) {
    return null;
  }
  return editImage(context, pickedImg);
}

Future<XFile?> chooseGalleryImg(BuildContext context) =>
    _pickAndEditImage(context, ImageSource.gallery);

Future<XFile?> editImage(
  BuildContext context,
  XFile path,
) async {
  if (path.path.isEmpty) return null;

  try {
    final File? editedFile =
        await _imageEditingRepo.cropImage(sourcePath: path.path);
    if (editedFile != null) {
      return XFile(editedFile.path);
    }
  } catch (error) {
    debugPrint('Error in editImage: $error');
  }

  // If cropper was closed without saving or failed, return original image
  return path;
}

Future<XFile?> askForEdit(BuildContext context, XFile? path) async {
  if (path == null) return null;

  XFile? result = await showDialog<XFile?>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("Do you want to edit image?"),
          actions: [
            Row(
              mainAxisAlignment: MainAxisAlignment.end, // Better alignment
              children: [
                TextButton(
                  child: const Text("Yes"),
                  onPressed: () async {
                    final XFile? editedFile = await editImage(context, path);

                    if (context.mounted) {
                      Navigator.pop(context, editedFile ?? path);
                    }
                  },
                ),
                const SizedBox(
                  width: 8,
                ),
                TextButton(
                  child: const Text("No"),
                  onPressed: () {
                    Navigator.pop(context, path);
                  },
                )
              ],
            )
          ],
        );
      });
  return result ?? path;
}

Future<XFile?> chooseCameraImg(BuildContext context) =>
    _pickAndEditImage(context, ImageSource.camera);
