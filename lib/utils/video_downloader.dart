import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:image_gallery_saver/image_gallery_saver.dart';
import 'package:permission_handler/permission_handler.dart';

Future<String?> downloadVideo(
    String url,
    String filename, {
      Function(double progress)? onProgress,
    }) async {
  try {
    // ✅ Request correct permissions for Android 13+ / 14
    if (Platform.isAndroid) {
      final videoPermission = await Permission.videos.request();
      final imagePermission = await Permission.photos.request();

      if (!videoPermission.isGranted && !imagePermission.isGranted) {
        print("❌ Media permission denied.");
        return null;
      }
    }

    final Dio dio = Dio();

    // ✅ Sanitize filename
    filename = filename.replaceAll(RegExp(r'[^\w\s]+'), '_').trim();

    // ✅ Use temporary storage directory
    final Directory tempDir = await getTemporaryDirectory();
    final String savePath = '${tempDir.path}/$filename.mp4';
    print("📂 Temp download path: $savePath");

    // ✅ Convert Google Drive link if applicable
    if (url.contains("drive.google.com") && !url.contains("uc?export=download")) {
      final uri = Uri.parse(url);
      final segments = uri.pathSegments;
      final idIndex = segments.indexOf("d") + 1;
      if (idIndex > 0 && idIndex < segments.length) {
        final fileId = segments[idIndex];
        url = "https://drive.google.com/uc?export=download&id=$fileId";
        print("Converted Google Drive URL: $url");
      }
    }

    // ✅ Download file
    final response = await dio.download(
      url,
      savePath,
      options: Options(
        headers: {"User-Agent": "Mozilla/5.0"},
        responseType: ResponseType.bytes,
        followRedirects: true,
        validateStatus: (status) => status != null && status < 500,
      ),
      onReceiveProgress: (received, total) {
        if (total != -1 && onProgress != null) {
          onProgress(received / total);
        }
      },
    );

    // ✅ Save to gallery if successful
    if (response.statusCode == 200) {
      print("✅ Download complete");

      final result = await ImageGallerySaver.saveFile(savePath);
      print("🖼 Saved to gallery: $result");

      return savePath;
    } else {
      print("❌ Download failed with status: ${response.statusCode}");
      return null;
    }
  } catch (e) {
    print("❌ Download exception: $e");
    return null;
  }
}
