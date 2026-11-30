import 'dart:ui';

import '../../core/errors/result.dart';

abstract interface class ShareService {
  /// [sharePositionOrigin] is required on iPad.
  Future<Result<void>> shareFile(String path, {String? title, Rect? sharePositionOrigin});
  Future<Result<void>> openFile(String path);
}