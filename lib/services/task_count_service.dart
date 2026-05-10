import 'package:flutter/foundation.dart';

class TaskCountService {
  static final ValueNotifier<int> visibleTaskCount = ValueNotifier<int>(0);

  static void updateVisibleCount(int count) {
    visibleTaskCount.value = count;
  }

  static void reset() {
    visibleTaskCount.value = 0;
  }
}
