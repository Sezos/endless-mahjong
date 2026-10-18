import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

/// Feeds the home-screen widget (1.1): the streak and the day the daily board was last done. The widgets read
/// these through the App Group (iOS) or shared preferences (Android) and draw "Today's board" or "Done today".
class WidgetService {
  static const appGroup = 'group.dev.badral.endlessmahjong';

  Future<void> refresh({required int streak, required String? doneDay}) async {
    try {
      await HomeWidget.setAppGroupId(appGroup);
      await HomeWidget.saveWidgetData<int>('streak', streak);
      await HomeWidget.saveWidgetData<String>('doneDay', doneDay ?? '');
      await HomeWidget.updateWidget(iOSName: 'TodayBoardWidget', androidName: 'TodayBoardWidgetProvider');
    } catch (e) {
      debugPrint('widget: $e');
    }
  }
}
