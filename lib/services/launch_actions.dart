import 'package:flutter/widgets.dart';
import 'package:home_widget/home_widget.dart';

import '../app/app.dart';

/// Taps from outside the app (1.1): the daily reminder and the home-screen widget open today's board.
class LaunchActions {
  final AppServices services;
  LaunchActions(this.services);

  static bool isDaily(Uri? uri) => uri != null && uri.host == 'daily';

  Future<void> init() async {
    void open() {
      WidgetsBinding.instance.addPostFrameCallback((_) => services.openTodaysBoard());
      WidgetsBinding.instance.scheduleFrame(); // a still home screen may never draw another frame on its own
    }
    try {
      HomeWidget.widgetClicked.listen((uri) {
        if (isDaily(uri)) open();
      });
      if (isDaily(await HomeWidget.initiallyLaunchedFromHomeWidget())) open();
    } catch (e) {
      debugPrint('launch: widget: $e');
    }
    final reminder = services.reminder;
    if (reminder != null) {
      reminder.onTap = open;
      if (await reminder.launchedFromNotification()) open();
    }
  }
}
