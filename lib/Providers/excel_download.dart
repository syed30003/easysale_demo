import 'dart:io';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:pos/config/AppColors.dart';
import 'package:pos/widgets/CommonWidget.dart';
import 'package:pos/widgets/buttonsWidget.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path/path.dart' as path;
import 'package:pos/config/language_provider.dart';

import 'package:permission_handler/permission_handler.dart';
import '../Services/storageService.dart';
import '../config/apiConfig.dart';
import 'package:image_picker/image_picker.dart';
import 'package:photo_view/photo_view.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import '../screens/resultPage.dart';
class ExcelDownloader {
  static Future<void> downloadFile(BuildContext context, String format) async {
    final fileName = 'item_data';
    final apiUrl = '${ApiConfig.ApiBaseURL+ApiConfig.ApiSubPath+ApiBath.exportItems}'; // Accept ?type=csv/pdf/xlsx
    try {
      final LoginData = await SessionStorageService.getUserInfo();
      final companyLoginData = await SessionStorageService.getCompanyUserInfo();
      final dio = Dio();
      final response = await dio.post<List<int>>(
        apiUrl,
        options: Options(responseType: ResponseType.bytes,headers:{
          'user-id': LoginData?.userId,
          'company-code':LoginData?.companyCode,
          'x-session-key':LoginData?.sessionKey,
          'Authorization': 'Bearer ${LoginData?.token}'
        } ),
      );

      if (response.statusCode == 200 && response.data != null) {
        final bytes = Uint8List.fromList(response.data!);
        final extension = format;
        final mimeType = {
          'csv': 'text/csv',
          'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
          'pdf': 'application/pdf',
        }[format] ?? 'application/octet-stream';

        final downloadsDir = Directory('/storage/emulated/0/Download');
        if (!downloadsDir.existsSync()) downloadsDir.createSync(recursive: true);
        final filePath = '${downloadsDir.path}/$fileName${LoginData?.companyCode}.$extension';

        final file = File(filePath);
        await file.writeAsBytes(bytes);

      await  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('✅ Exported as $extension')));
        await showFileActionSheet(
          context: context,
          filePath: filePath,
          mimeType: mimeType,
          fileName: '$fileName${LoginData?.companyCode}.$extension',
        );
        // Optional: Auto-open
        // await OpenFilex.open(filePath);

      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('❌ Download failed')));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('❌ Error: $e')));
    }
  }
  static Future<void> downloadZip(BuildContext context, String apiUrl, String fileName) async {
    final loginData = await SessionStorageService.getUserInfo();

    try {


      // Target download path (Downloads folder)
      final directory = Directory('/storage/emulated/0/Download');
      if (!directory.existsSync()) directory.createSync(recursive: true);

      final safeCompanyCode = loginData?.companyCode ?? 'COMPANY';
      final finalFileName = "${fileName}_$safeCompanyCode.zip"; // ensure it has .zip
      final savePath = '${directory.path}/$finalFileName';

      final dio = Dio();

      await dio.download(
        '${ApiConfig.ApiBaseURL}${ApiConfig.ApiSubPath}$apiUrl',
        savePath,
        queryParameters: {"company_key": loginData?.companyId},
        onReceiveProgress: (received, total) {
          if (total != -1) {
            // You can add a progress dialog or snackbar if neededd
            if(kDebugMode)
            debugPrint("Downloading: ${(received / total * 100).toStringAsFixed(0)}%");
          }
        },
      );

      await showFileActionSheet(
        context: context,
        filePath: savePath,
        mimeType: 'application/zip',
        fileName: finalFileName,
      );
    } catch (e) {
      if(kDebugMode)
      print("Download error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("❌ Failed to download: $e")),
      );
    }
  }

  static Future<void> downloadCsvWithOptions(
      BuildContext context, String apiUrl, String fileName) async {
    try {
      final LoginData = await SessionStorageService.getUserInfo();
      final dio = Dio();

      final response = await dio.post<List<int>>(
        ApiConfig.ApiBaseURL + ApiConfig.ApiSubPath + apiUrl,
        options: Options(
          responseType: ResponseType.bytes,
          headers: {
            'user-id': LoginData?.userId,
            'company-code': LoginData?.companyCode,
            'x-session-key':LoginData?.sessionKey,
            'Authorization': 'Bearer ${LoginData?.token}'
          },
        ),
      );

      if (response.statusCode == 200 && response.data != null) {
        Uint8List bytes = Uint8List.fromList(response.data!);
        final saved = await FileSaver.instance.saveFile(
          name: "$fileName${LoginData?.companyCode ?? ''}",
          bytes: bytes,
          ext: "csv",
          mimeType: MimeType.custom,
          customMimeType: "text/csv",
        );

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('✅ File saved: $fileName${LoginData?.companyCode ?? ''}.csv')),
        );

        await showFileActionSheet(
          context: context,
          filePath: saved,
          mimeType: 'text/csv',
          fileName: fileName,
        );
            } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ Download failed: ${response.statusCode}')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('❌ Error: $e')));
    }
  }
  static Future<void> downloadAndShareExcel(BuildContext context, String apiUrl, String fileName) async {
    final LoginData = await SessionStorageService.getUserInfo();
    try {
      final dio = Dio();

      final response = await dio.post<List<int>>(
        ApiConfig.ApiBaseURL + ApiConfig.ApiSubPath + apiUrl,
        options: Options(
          responseType: ResponseType.bytes,
          headers: {

            'user-id': LoginData?.userId,
            'company-code': LoginData?.companyCode,
            'x-session-key':LoginData?.sessionKey,
            'Authorization': 'Bearer ${LoginData?.token}'
          },
        ),
      );

      if (response.statusCode == 200 && response.data != null) {
        Uint8List bytes = Uint8List.fromList(response.data!);
        final saved = await FileSaver.instance.saveFile(
          name: "$fileName${LoginData?.companyCode ?? ''}",
          bytes: bytes,
          ext: "xlsx",
          mimeType: MimeType.microsoftExcel,
        );

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('✅ File saved: $fileName${LoginData?.companyCode ?? ''}.xlsx')),
        );

        await showFileActionSheet(
          context: context,
          filePath: saved,
          mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
          fileName: fileName,
        );
            } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('❌ Download failed')));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('❌ Error: $e')));
    }
  }

  // static Future<void> downloadCsvWithOptions(
  //     BuildContext context, String apiUrl, String fileName) async
  // {
  //
  //
  //
  //   try {
  //     final LoginData = await SessionStorageService.getUserInfo();
  //     final companyLoginData = await SessionStorageService.getCompanyUserInfo();
  //     final dio = Dio();
  //     final response = await dio.post<List<int>>(
  //       ApiConfig.ApiBaseURL+ApiConfig.ApiSubPath+ apiUrl,
  //       options: Options(responseType: ResponseType.bytes,headers:{
  //         'user-id': LoginData?.userId,
  //         'company-code':LoginData?.companyCode,
  //       } ),
  //     );
  //
  //     if (response.statusCode == 200 && response.data != null) {
  //       Uint8List bytes = Uint8List.fromList(response.data!);
  //
  //       // Save to Downloads as .csv
  //       final directory = Directory('/storage/emulated/0/Download');
  //       if (!directory.existsSync()) directory.createSync(recursive: true);
  //
  //       // final filePath = '${directory.path}/$fileName${LoginData?.companyCode}.csv';
  //       // final file = File(filePath);
  //       // await file.writeAsBytes(bytes);
  //       final fullPath = '${directory.path}/$fileName${LoginData?.companyCode}.csv';
  //       final file = File(fullPath);
  //       await file.writeAsBytes(bytes);
  //
  //       if (!file.existsSync()) {
  //         ScaffoldMessenger.of(context)
  //             .showSnackBar(SnackBar(content: Text('❌ File save failed.')));
  //         return;
  //       }
  //    await   ScaffoldMessenger.of(context).showSnackBar(
  //           SnackBar(content: Text('✅ File saved: $fileName${LoginData?.companyCode}.csv')));
  //       // Show action options
  //       await showFileActionSheet(
  //         context: context,
  //         filePath: fullPath,
  //         mimeType: 'text/csv',
  //         fileName: fileName,
  //       );
  //
  //     } else {
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         SnackBar(content: Text('❌ Download failed: ${response.statusCode}')),
  //       );
  //     }
  //   } catch (e) {
  //     ScaffoldMessenger.of(context)
  //         .showSnackBar(SnackBar(content: Text('❌ Error: $e')));
  //   }
  // }
  // static Future<void> downloadAndShareExcel(BuildContext context, String apiUrl, String fileName) async {
  //
  //   final LoginData = await SessionStorageService.getUserInfo();
  //   final companyLoginData = await SessionStorageService.getCompanyUserInfo();
  //   try {
  //     final dio = Dio();
  //     Options options = Options();
  //     options.headers = {
  //       ...?options.headers,
  //       'user-id': LoginData?.userId,
  //       'company-code':LoginData?.companyCode,
  //       // 'company-username':companyLoginData?.companyUserName
  //
  //     };
  //     final response = await dio.post<List<int>>(
  //       ApiConfig.ApiBaseURL+ApiConfig.ApiSubPath+ apiUrl,
  //       options: Options(responseType: ResponseType.bytes,headers:{
  //         'user-id': LoginData?.userId,
  //         'company-code':LoginData?.companyCode,
  //       } ),
  //     );
  //
  //     if (response.statusCode == 200 && response.data != null) {
  //       Uint8List bytes = Uint8List.fromList(response.data!);
  //       // Save to public Download folder
  //       final downloadsDir = Directory('/storage/emulated/0/Download');
  //       if (!downloadsDir.existsSync()) {
  //         downloadsDir.createSync(recursive: true);
  //       }
  //       // final filePath = '${downloadsDir.path}/$fileName${LoginData?.companyCode}.xlsx';
  //       // final file = File(filePath);
  //       // await file.writeAsBytes(bytes);
  //       final fullPath = '${downloadsDir.path}/$fileName${LoginData?.companyCode}.xlsx';
  //       final file = File(fullPath);
  //       await file.writeAsBytes(bytes);
  //
  //
  //       await ScaffoldMessenger.of(context).showSnackBar(
  //           SnackBar(content: Text('✅ File saved: $fileName${LoginData?.companyCode}.xlsx')));
  //       await showFileActionSheet(
  //         context: context,
  //         filePath: fullPath,
  //
  //         mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  //         fileName: fileName,
  //       );
  //
  //     } else {
  //       ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('❌ Download failed')));
  //     }
  //   } catch (e) {
  //     ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('❌ Error: $e')));
  //   }
  // }

  Future<void> requestStoragePermissionIfNeeded() async {
    if (await Permission.storage.isGranted) return;

    await Permission.storage.request();
  }

}

class MultiImageUpload extends StatefulWidget {
   MultiImageUpload({super.key});

  @override
  _MultiImageUploadState createState() => _MultiImageUploadState();
}

class _MultiImageUploadState extends State<MultiImageUpload> {
  List<XFile> _images = [];
  bool isUploading = false;
  double uploadProgress = 0.0;
  final picker = ImagePicker();
  CancelToken? _cancelToken;
  Future<void> pickImages() async {
    final List<XFile>? picked = await picker.pickMultiImage();

    if (picked != null && picked.isNotEmpty) {
      List<XFile> newImages = [];
      List<String> existingPaths = _images.map((img) => img.path).toList();

      for (var image in picked) {
        if (!mounted) return;
        if (existingPaths.contains(image.path) && mounted) {
          // Show alert for duplicate
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              title: Text('duplicate_image'.tr),
              content: Text("Image '${path.basename(image.path)}' is already selected."),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text('ok'.tr),
                ),
              ],
            ),
          );
          return;
        } else {
          newImages.add(image);
        }
      }

      setState(() {
        _images.addAll(newImages);
      });
    }
  }


  // Future<void> pickImages() async {
  //   final List<XFile>? picked = await picker.pickMultiImage();
  //   if (picked != null && picked.isNotEmpty) {
  //     List<XFile> newImages = [];
  //
  //     for (var file in picked) {
  //       if (_images.any((img) => img.path == file.path)) {
  //         ScaffoldMessenger.of(context).showSnackBar(SnackBar(
  //           content: Text("Image already selected: ${file.name}"),
  //           backgroundColor: Colors.orange,
  //         ));
  //       } else {
  //         newImages.add(file);
  //       }
  //     }
  //
  //     setState(() {
  //       _images.addAll(newImages);
  //     });
  //   }
  // }

  void deleteImage(int index) {
    setState(() {
      _images.removeAt(index);
    });
  }

  void previewImage(String imagePath, String fileName) {
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PublicScaffold(
          title: fileName,
          body: PhotoView(
            imageProvider: FileImage(File(imagePath)),
          ),
        ),
      ),
    );
  }

  Future<void> uploadImages() async {
    if (_images.isEmpty) return;

    setState(() {
      isUploading = true;
      uploadProgress = 0.0;
      _cancelToken = CancelToken();
    });

    try {
      // Replace with your actual upload implementation
      if (mounted) await UploadService.uploadMultipleImages(
        context: context,
        uploadUrl: '${ApiBath.UploadItemImages}',
        files: _images.map((x) => File(x.path)).toList(),
        additionalData: {
          "company_id": 53,
          "uploaded_by": "admin",
        },
        cancelToken: _cancelToken!,
        onProgress: (sent, total) {
          double percent = sent / total;
          setState(() {
            uploadProgress = percent;
          });
        },
      );
    } catch (e) {
      // print("Upload cancelled or failed: $e");
    } finally {
      setState(() {
        isUploading = false;
        _cancelToken = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async => !isUploading,
      child: PublicScaffold(
        title:'select_images'.tr,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Padding(
              padding:  const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  CustomButton(
                    onPressed: pickImages,
                    text: _images.isNotEmpty ? 'Pick More Images' : 'Pick Images',
                    icon: Icons.add_a_photo_outlined,
                  ),
                   const SizedBox(height: 10),
                  Expanded(
                    child: _images.isNotEmpty
                        ? GridView.builder(
                            itemCount: _images.length,
                            gridDelegate:  const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              crossAxisSpacing: 8,
                              mainAxisSpacing: 8,
                            ),
                            itemBuilder: (context, index) {
                              final image = _images[index];
                              final file = File(_images[index].path);
                              final fileName = path.basename(file.path);
                              return _ImageGridItem(
                                image: image,
                                fileName: fileName,
                                onPreview: () => previewImage(image.path, fileName),
                                onDelete: () => deleteImage(index),
                              );
                            },
                          )
                        :  Center(child: Text('no_images_selected'.tr)),
                  ),
                   const SizedBox(height: 20),
                  if(_images.isNotEmpty)
                    CustomButton(
                      buttonColor: AppColors.successColor,
                      icon: Icons.cloud_upload,
                      onPressed: isUploading ? null : uploadImages,
                      text: isUploading ? 'uploading'.tr : 'upload_images'.tr,
                    ),
                ],
              ),
            ),
            if (isUploading)
              Container(
                color: Colors.black.withOpacity(0.5),
                child:
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(
                        value: uploadProgress > 0 ? uploadProgress : null,
                      ),
                       const SizedBox(height: 16),
                      Text(
                        '${(uploadProgress * 100).toStringAsFixed(1)}%',
                        style:  const TextStyle(color: Colors.white),
                      ),
                       const SizedBox(height: 20),
                      CustomButton(
                        onPressed: () {
                          _cancelToken?.cancel('upload_cancelled'.tr);
                        },
                        icon: Icons.cancel,
                        text: 'cancel_upload'.tr,
                        buttonColor: AppColors.dangerColor,
                      )
                    ],
                  ),

              ),
          ],
        ),
      ),
    );
  }
}

class _ImageGridItem extends StatelessWidget {
  final XFile image;
  final String fileName;
  final VoidCallback onPreview;
  final VoidCallback onDelete;

   _ImageGridItem({
    required this.image,
    required this.fileName,
    required this.onPreview,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPreview,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            decoration: BoxDecoration(
              border: Border.all(
                color: AppColors.primaryDarkColor,
                width: 2,
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.file(
                File(image.path),
                fit: BoxFit.cover,
              ),
            ),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: GestureDetector(
              onTap: onDelete,
              child:  const CircleAvatar(
                radius: 12,
                backgroundColor: Colors.black54,
                child: Icon(Icons.close, color: Colors.white, size: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
class UploadService {
  static Future<void> uploadMultipleImages({
  required BuildContext context,
  required String uploadUrl,
  required List<File> files,
  Map<String, dynamic>? additionalData,
  required CancelToken cancelToken,
  String fieldName = 'images',
  Function(int sent, int total)? onProgress,
  }) async {
  if (files.isEmpty) return;

  final dio = Dio();

  FormData formData = FormData();
  final LoginData = await SessionStorageService.getUserInfo();
  // Attach images
  for (var file in files) {
  String fileName = path.basename(file.path);
  formData.files.add(
  MapEntry(
  fieldName,
  await MultipartFile.fromFile(file.path, filename: fileName),
  ),
  );
  }

  // Attach additional data
  if (additionalData != null) {
  additionalData.forEach((key, value) {
  formData.fields.add(MapEntry(key, value.toString()));
  });
  }

  try {
  final response = await dio.post(
  '${ApiConfig.ApiBaseURL}${ApiConfig.ApiSubPath}$uploadUrl', // Replace with actual full URL
  data: formData,
  cancelToken: cancelToken,
  onSendProgress: onProgress,
  options: Options(
  contentType: 'multipart/form-data',
  headers: {
    'user-id': LoginData?.userId,
            'company-code':LoginData?.companyCode,
    'x-session-key':LoginData?.sessionKey,
    'Authorization': 'Bearer ${LoginData?.token}'
  // Add headers here if needed
  },
  ),
  );
  if (context.mounted && response.statusCode == 200 && response.data['success'] == true) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ResultMessageScreen(
          message: response.data['message'] ?? 'Upload completed.',
          type: MessageType.success,
        ),
      ),
    );
  } else if(context.mounted) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ResultMessageScreen(
          message: response.data['message'] ?? 'Upload failed',
          type: MessageType.error,
        ),
      ),
    );
  }

  // if (response.statusCode == 200) {
  // ScaffoldMessenger.of(context).showSnackBar(
  // SnackBar(content: Text('✅ Upload successful!')),
  // );
  // } else {
  // ScaffoldMessenger.of(context).showSnackBar(
  // SnackBar(content: Text('❌ Upload failed')),
  // );
  // }
  } catch (e) {
    if (!context.mounted) return;
    if (e is DioException && CancelToken.isCancel(e)) {
      ScaffoldMessenger.of(context).showSnackBar(
         const SnackBar(content: Text('⚠️ Upload cancelled')),
      );
    } else if (e is DioException) {
      // Handle Dio-specific errors
      final message = e.message ?? 'An unknown network error occurred';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('⚠️ Network Error: $message')),
      );
    } else {
      // Generic error handling
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('⚠️ Error: $e')));
    }
  }

  }
  // static Future<void> uploadMultipleImages({
  //   required BuildContext context,
  //   required String uploadUrl,
  //   required List<File> files,
  //   Map<String, dynamic>? additionalData,
  //   String fieldName = 'images',
  //   Function(int sent, int total)? onProgress,
  // }) async
  // {
  //   if (files.isEmpty) return;
  //
  //   try
  //   {
  //     final dio = Dio();
  //
  //     FormData formData = FormData();
  //
  //     // Attach images
  //     for (var file in files) {
  //       String fileName = path.basename(file.path);
  //       formData.files.add(
  //         MapEntry(
  //           fieldName,
  //           await MultipartFile.fromFile(file.path, filename: fileName),
  //         ),
  //       );
  //     }
  //
  //     // Attach additional fields if any
  //     if (additionalData != null) {
  //       additionalData.forEach((key, value) {
  //         formData.fields.add(MapEntry(key, value.toString()));
  //       });
  //     }
  //     final LoginData = await SessionStorageService.getUserInfo();
  //     final response = await dio.post(
  //       ApiConfig.ApiBaseURL+ApiConfig.ApiSubPath+uploadUrl,
  //       data: formData,
  //       onSendProgress: onProgress,
  //       options: Options(contentType: 'multipart/form-data', headers:{
  //         'user-id': LoginData?.userId,
  //         'company-code':LoginData?.companyCode,
  //       }),
  //     );
  //
  //     if (response.statusCode == 200) {
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         SnackBar(content: Text('✅ Upload successful!')),
  //       );
  //     } else {
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         SnackBar(content: Text('❌ Upload failed')),
  //       );
  //     }
  //   } catch (e) {
  //     print('Upload error: $e');
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       SnackBar(content: Text('⚠️ Error: $e')),
  //     );
  //   }
  // }
}
Future<void> showFileActionSheet({
  required BuildContext context,
  required String filePath,
  String? fileName,
  String mimeType = 'application/octet-stream',
}) async {
  final name = fileName ?? path.basename(filePath);

  await showModalBottomSheet(
    context: context,
    builder: (ctx) => _FileActionSheet(
      filePath: filePath,
      fileName: name,
      mimeType: mimeType,
    ),
  );
}

class _FileActionSheet extends StatelessWidget {
  final String filePath;
  final String fileName;
  final String mimeType;

   _FileActionSheet({
    required this.filePath,
    required this.fileName,
    required this.mimeType,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:  const EdgeInsets.all(16.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading:  const Icon(Icons.open_in_new),
            title:  Text('open_file'.tr),
            onTap: () {
              Navigator.pop(context);
              OpenFilex.open(filePath);
            },
          ),
          ListTile(
            leading:  const Icon(Icons.share),
            title:  Text('share_file'.tr),
            onTap: () {
              Navigator.pop(context);
              Share.shareXFiles(
                [XFile(filePath, mimeType: mimeType)],
                text: 'Here is the file: $fileName',
              );
            },
          ),
        ],
      ),
    );
  }
}