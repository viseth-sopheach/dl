import 'dart:io';
import 'dart:ui';

import 'package:open_filex/open_filex.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/errors/failure.dart';
import '../../core/errors/result.dart';
import 'share_service.dart';

final class SharePlusShareService implements ShareService {
  const SharePlusShareService();

  @override
  Future<Result<void>> shareFile(String path, {String? title, Rect? sharePositionOrigin}) async {
    if (!await File(path).exists()) return const Err<void>(NotFoundFailure());
    try {
      await Share.shareXFiles(
        [XFile(path)],
        subject: title,
        sharePositionOrigin: sharePositionOrigin,
      );
      return const Ok<void>(null);
    } on Object catch (e) {
      return Err<void>(failureFromException(e));
    }
  }

  @override
  Future<Result<void>> openFile(String path) async {
    if (!await File(path).exists()) return const Err<void>(NotFoundFailure());
    try {
      final result = await OpenFilex.open(path);
      return switch (result.type) {
        ResultType.done => const Ok<void>(null),
        ResultType.fileNotFound => const Err<void>(NotFoundFailure()),
        _ => Err<void>(FileOpenFailure(cause: result.message)),
      };
    } on Object catch (e) {
      return Err<void>(failureFromException(e));
    }
  }
}
