import 'package:flutter/cupertino.dart';

import '../data/models/video_info.dart';
import '../features/video/video_info_screen.dart';

abstract final class AppRoutes {
  static Future<void> videoInfo(BuildContext context, VideoInfo info) =>
      Navigator.of(context).push(
        CupertinoPageRoute<void>(builder: (_) => VideoInfoScreen(info: info)),
      );
}
