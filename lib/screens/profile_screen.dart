import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'package:auraplay/providers/theme_provider.dart';

class ProfileScreen extends StatefulWidget {
  @override
  _ProfileScreenState createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  TextEditingController _nameController = TextEditingController();
  TextEditingController _bioController = TextEditingController();

  String _email = '';
  String _appVersion = '';
  late String _selectedTheme;

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    _selectedTheme = ThemeProvider.appThemes.keys.first;

    if (themeProvider.selectedTheme.isNotEmpty &&
        ThemeProvider.appThemes.containsKey(themeProvider.selectedTheme)) {
      _selectedTheme = themeProvider.selectedTheme;
    }

    await _loadUserInfo();
    await _loadAppVersion();
    setState(() {});
  }

  Future<void> _loadUserInfo() async {
    final user = _auth.currentUser;
    if (user != null) {
      _email = user.email ?? '';
    }

    SharedPreferences prefs = await SharedPreferences.getInstance();
    _nameController.text = prefs.getString('user_name') ?? '';
    _bioController.text = prefs.getString('user_bio') ?? '';
  }

  Future<void> _loadAppVersion() async {
    PackageInfo packageInfo = await PackageInfo.fromPlatform();
    _appVersion = packageInfo.version;
  }

  void _saveProfile() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_name', _nameController.text);
    await prefs.setString('user_bio', _bioController.text);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Profile updated')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text("Profile", style: TextStyle(color: Colors.white)),
        backgroundColor: Theme.of(context).primaryColor,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: ListView(
          children: [
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: 'Name',
                prefixIcon: Icon(Icons.person, color: Theme.of(context).primaryColor),
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 15),
            TextField(
              controller: _bioController,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'Bio',
                prefixIcon: Icon(Icons.info_outline, color: Theme.of(context).primaryColor),
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 15),
            ListTile(
              leading: Icon(Icons.email, color: Theme.of(context).primaryColor),
              title: Text('Email'),
              subtitle: Text(_email),
            ),
            Divider(),

            // Theme Dropdown
            ListTile(
              leading: Icon(Icons.color_lens, color: Theme.of(context).primaryColor),
              title: Text("App Theme"),
              subtitle: DropdownButton<String>(
                value: _selectedTheme,
                isExpanded: true,
                onChanged: (String? newTheme) {
                  if (newTheme != null) {
                    setState(() => _selectedTheme = newTheme);
                    themeProvider.setTheme(newTheme);
                  }
                },
                items: ThemeProvider.appThemes.keys.toSet().map((themeKey) {
                  return DropdownMenuItem<String>(
                    value: themeKey,
                    child: Text(themeKey[0].toUpperCase() + themeKey.substring(1)),
                  );
                }).toList(),
              ),
            ),
            Divider(),
            ListTile(
              leading: Icon(Icons.info, color: Theme.of(context).primaryColor),
              title: Text("App Version"),
              subtitle: Text(_appVersion),
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: _saveProfile,
              child: Text("Save Profile"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
