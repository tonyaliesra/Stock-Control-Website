import 'package:shared_preferences/shared_preferences.dart';

class Session {
  static const _kEmail = 'email';
  static const _kUserName = 'userName';
  static const _kBusinessName = 'businessName';
  static const _kLoggedIn = 'loggedIn';

  static Future<void> save({
    required String? email,
    required String? userName,
    required String? businessName,
  }) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setBool(_kLoggedIn, true);
    await sp.setString(_kEmail, email ?? '');
    await sp.setString(_kUserName, userName ?? '');
    await sp.setString(_kBusinessName, businessName ?? '');
  }

  static Future<Map<String, String?>> read() async {
    final sp = await SharedPreferences.getInstance();
    final ok = sp.getBool(_kLoggedIn) ?? false;
    if (!ok) return {'email': null, 'userName': null, 'businessName': null};

    final email = sp.getString(_kEmail);
    final userName = sp.getString(_kUserName);
    final businessName = sp.getString(_kBusinessName);

    return {
      'email': (email ?? '').isEmpty ? null : email,
      'userName': (userName ?? '').isEmpty ? null : userName,
      'businessName': (businessName ?? '').isEmpty ? null : businessName,
    };
  }

  static Future<void> clear() async {
    final sp = await SharedPreferences.getInstance();
    await sp.remove(_kLoggedIn);
    await sp.remove(_kEmail);
    await sp.remove(_kUserName);
    await sp.remove(_kBusinessName);
  }

  static Future<bool> isLoggedIn() async {
    final sp = await SharedPreferences.getInstance();
    return sp.getBool(_kLoggedIn) ?? false;
  }
}
