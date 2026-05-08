import 'dart:io';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class UploadService {
  UploadService._();
  static final UploadService instance = UploadService._();

  Future<File?> compressImage(File file) async {
    final dir = await getTemporaryDirectory();
    final ext = p.extension(file.path).toLowerCase();
    final targetPath =
        '${dir.path}/${DateTime.now().millisecondsSinceEpoch}_compressed.jpg';

    final result = await FlutterImageCompress.compressAndGetFile(
      file.absolute.path,
      targetPath,
      quality: 80,
      minWidth: 1080,
      minHeight: 1080,
    );

    return result != null ? File(result.path) : null;
  }
}
