// user_provider.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UserProvider extends ChangeNotifier {
  String _userName = '';
  String _userBio = '';
  String _userEmail = '';
  bool _hasProfileImage = false;
  String _profileImagePath = '';

  // Getters
  String get userName => _userName;
  String get userBio => _userBio;
  String get userEmail => _userEmail;
  bool get hasProfileImage => _hasProfileImage;
  String get profileImagePath => _profileImagePath;

  // Get display name for chat (fallback to email if name is empty)
  String get displayName {
    if (_userName.trim().isNotEmpty) {
      return _userName.trim();
    }
    if (_userEmail.isNotEmpty) {
      return _userEmail.split('@')[0]; // Use part before @ as fallback
    }
    return 'Anonymous User';
  }

  // Get user initials for profile avatar
  String get userInitials {
    if (_userName.trim().isEmpty) return 'AU';

    List<String> nameParts = _userName.trim().split(' ');
    if (nameParts.length >= 2) {
      return '${nameParts[0][0]}${nameParts[1][0]}'.toUpperCase();
    } else {
      return _userName.length >= 2
          ? _userName.substring(0, 2).toUpperCase()
          : _userName.substring(0, 1).toUpperCase();
    }
  }

  // Initialize user data from SharedPreferences
  Future<void> initializeUserData() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    _userName = prefs.getString('user_name') ?? '';
    _userBio = prefs.getString('user_bio') ?? '';
    _userEmail = prefs.getString('user_email') ?? '';
    _hasProfileImage = prefs.getBool('has_profile_image') ?? false;
    _profileImagePath = prefs.getString('profile_image_path') ?? '';
    notifyListeners();
  }

  // Update user name
  Future<void> updateUserName(String name) async {
    _userName = name;
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_name', name);
    notifyListeners();
  }

  // Update user bio
  Future<void> updateUserBio(String bio) async {
    _userBio = bio;
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_bio', bio);
    notifyListeners();
  }

  // Update user email
  Future<void> updateUserEmail(String email) async {
    _userEmail = email;
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_email', email);
    notifyListeners();
  }

  // Update profile image
  Future<void> updateProfileImage(String imagePath) async {
    _profileImagePath = imagePath;
    _hasProfileImage = imagePath.isNotEmpty;
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('profile_image_path', imagePath);
    await prefs.setBool('has_profile_image', _hasProfileImage);
    notifyListeners();
  }

  // Clear all user data (for logout)
  Future<void> clearUserData() async {
    _userName = '';
    _userBio = '';
    _userEmail = '';
    _hasProfileImage = false;
    _profileImagePath = '';

    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_name');
    await prefs.remove('user_bio');
    await prefs.remove('user_email');
    await prefs.remove('has_profile_image');
    await prefs.remove('profile_image_path');

    notifyListeners();
  }
}