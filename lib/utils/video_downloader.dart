import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

Future<String?> downloadVideo(
    String url,
    String filename, {
      Function(double progress)? onProgress,
    }) async {
  try {
    final Dio dio = Dio();

    // Sanitize filename
    filename = filename.replaceAll(RegExp(r'[^\w\s]+'), '_').trim();

    // Save in app's documents directory so OfflineDownloadsScreen can read it
    final Directory dir = await getApplicationDocumentsDirectory();
    final String savePath = '${dir.path}/$filename.mp4';
    print("📂 Saving to: $savePath");

    // Skip if already downloaded
    final file = File(savePath);
    if (await file.exists()) {
      print("⚠️ File already exists, skipping download.");
      return savePath;
    }

    // Convert Google Drive link if needed
    if (url.contains("drive.google.com") && !url.contains("uc?export=download")) {
      final uri = Uri.parse(url);
      String? fileId;
      if (uri.pathSegments.contains("d")) {
        fileId = uri.pathSegments[uri.pathSegments.indexOf("d") + 1];
      } else if (uri.queryParameters.containsKey("id")) {
        fileId = uri.queryParameters["id"];
      }
      if (fileId != null) {
        url = "https://drive.google.com/uc?export=download&id=$fileId";
        print("🔗 Converted Google Drive URL: $url");
      }
    }

    // Download video
    final response = await dio.download(
      url,
      savePath,
      options: Options(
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

    if (response.statusCode == 200 && await file.exists()) {
      print("✅ Download complete: $savePath");
      return savePath;
    } else {
      print("❌ Download failed with status code: ${response.statusCode}");
      return null;
    }
  } catch (e) {
    print("❌ Download exception: $e");
    return null;
  }
}
