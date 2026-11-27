import 'package:flutter/foundation.dart';
import '../models/watch.dart';

class WishlistProvider extends ChangeNotifier {
  final Map<String, Watch> _watches = {};

  List<Watch> get watches => _watches.values.toList();

  bool contains(String watchId) => _watches.containsKey(watchId);

  void toggle(Watch watch) {
    if (_watches.containsKey(watch.id)) {
      _watches.remove(watch.id);
    } else {
      _watches[watch.id] = watch;
    }
    notifyListeners();
  }

  void remove(String watchId) {
    _watches.remove(watchId);
    notifyListeners();
  }
}
