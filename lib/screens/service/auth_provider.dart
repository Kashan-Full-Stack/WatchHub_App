import 'package:flutter/foundation.dart';
import '../../models/user.dart';

class AuthProvider extends ChangeNotifier {
  AppUser? _currentUser;

  bool get isAuthenticated => _currentUser != null;
  AppUser? get currentUser => _currentUser;

  /// Simulated network delay so the UI can show loading states,
  /// standing in for a real authentication API call.
  Future<String?> login(String email, String password) async {
    await Future.delayed(Duration(milliseconds: 900));
    if (email.isEmpty || !email.contains('@')) {
      return 'Please enter a valid email address.';
    }
    if (password.length < 6) {
      return 'Password must be at least 6 characters.';
    }
    _currentUser = AppUser(
      id: 'u_${DateTime.now().millisecondsSinceEpoch}',
      name: email.split('@').first,
      email: email,
      addresses: [
        ShippingAddress(
          label: 'Home',
          line1: '221B Clifton Block 4',
          city: 'Karachi',
          postalCode: '75600',
          country: 'Pakistan',
        ),
      ],
    );
    notifyListeners();
    return null; // null == success
  }

  Future<String?> signup(String name, String email, String password) async {
    await Future.delayed(Duration(milliseconds: 900));
    if (name.trim().isEmpty) return 'Please enter your name.';
    if (!email.contains('@')) return 'Please enter a valid email address.';
    if (password.length < 6) {
      return 'Password must be at least 6 characters.';
    }
    _currentUser = AppUser(
      id: 'u_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      email: email,
    );
    notifyListeners();
    return null;
  }

  Future<String?> requestPasswordReset(String email) async {
    await Future.delayed(Duration(milliseconds: 700));
    if (!email.contains('@')) return 'Please enter a valid email address.';
    return null;
  }

  void updateProfile({String? name, String? phone}) {
    if (_currentUser == null) return;
    if (name != null && name.trim().isNotEmpty) _currentUser!.name = name;
    if (phone != null) _currentUser!.phone = phone;
    notifyListeners();
  }

  void addAddress(ShippingAddress address) {
    _currentUser?.addresses.add(address);
    notifyListeners();
  }

  void logout() {
    _currentUser = null;
    notifyListeners();
  }
}
