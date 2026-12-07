import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stores the AI Chat Activity opt-in locally and on the user's profile.
class ChatActivityPreference {
  static String _key(String uid) => 'ai_chat_activity_enabled_$uid';

  static Future<void> save(String uid, bool enabled) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool(_key(uid), enabled);
    } catch (error) {
      debugPrint('Could not cache chat activity preference: $error');
    }
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .set({'aiChatActivityEnabled': enabled}, SetOptions(merge: true))
          .timeout(const Duration(seconds: 4));
    } catch (error) {
      debugPrint('Could not sync chat activity preference: $error');
    }
  }

  static Future<bool> load(String? uid) async {
    if (uid == null) return true;
    final preferences = await SharedPreferences.getInstance();
    final cached = preferences.getBool(_key(uid));
    if (cached != null) return cached;
    try {
      final profile = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get()
          .timeout(const Duration(seconds: 4));
      final enabled = profile.data()?['aiChatActivityEnabled'];
      if (enabled is bool) {
        await preferences.setBool(_key(uid), enabled);
        return enabled;
      }
    } catch (error) {
      debugPrint('Could not load chat activity preference: $error');
    }
    // Preserve the existing experience for accounts created before this opt-in.
    return true;
  }
}
