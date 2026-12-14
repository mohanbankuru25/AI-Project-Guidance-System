
import 'dart:typed_data';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'account_settings_page.dart';
import 'login_page.dart';

class MyProfilePage extends StatefulWidget {
  const MyProfilePage({super.key});

  @override
  State<MyProfilePage> createState() => _MyProfilePageState();
}

class _MyProfilePageState extends State<MyProfilePage> {
  static const navy = Color(0xFF17365D);
  static const blue = Color(0xFF3730A3);
  static const background = Color(0xFFF5F9FE);

  final ImagePicker _picker = ImagePicker();

  Uint8List? profileImage;

  final nameController = TextEditingController(text: 'Student');
  final emailController = TextEditingController();
  final collegeController = TextEditingController();
  final courseController =
      TextEditingController(text: 'Computer Engineering');
  final yearController = TextEditingController(text: '2026');

  String bio = 'Passionate about learning and building new projects.';

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 75,
        maxWidth: 600,
      );

      if (image != null) {
        final bytes = await image.readAsBytes();

        if (!mounted) return;

        setState(() {
          profileImage = bytes;
        });
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to select image: $e')),
      );
    }
  }

  void _editBio() {
    final controller = TextEditingController(text: bio);

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit Bio'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Write something about yourself',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                bio = controller.text.trim();
              });
              Navigator.pop(dialogContext);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _saveProfile() async {
  final prefs = await SharedPreferences.getInstance();

  try {
    await prefs.setString(
      'profile_name',
      nameController.text.trim(),
    );

    await prefs.setString(
      'profile_email',
      emailController.text.trim(),
    );

    await prefs.setString(
      'profile_college',
      collegeController.text.trim(),
    );

    await prefs.setString(
      'profile_course',
      courseController.text.trim(),
    );

    await prefs.setString(
      'profile_year',
      yearController.text.trim(),
    );

    await prefs.setString(
      'profile_bio',
      bio,
    );

    if (profileImage != null) {
      await prefs.setString(
        'profile_image',
        base64Encode(profileImage!),
      );
    }

    if (!mounted) return;

    setState(() {});

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Profile saved successfully!'),
        backgroundColor: Colors.green,
      ),
    );
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Failed to save profile: $e'),
        backgroundColor: Colors.red,
      ),
    );
  }
}

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AccountSettingsPage(),
      ),
    );
  }

  void _logout() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Logout'),
        content: const Text(
          'Are you sure you want to logout from ProjectMentor AI?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(dialogContext);

              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(
                  builder: (context) => LoginPage(),
                ),
                (route) => false,
              );
            },
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15, top: 25),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.bold,
          color: navy,
        ),
      ),
    );
  }

  Widget _buildField(
    String label,
    TextEditingController controller, {
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 17),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: navy,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            keyboardType: keyboardType,
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 15,
                vertical: 15,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(
                  color: Color(0xFFDCE6F2),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(
                  color: Color(0xFFDCE6F2),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _accountOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color iconColor = blue,
    Color? titleColor,
  }) {
    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(13),
        side: const BorderSide(color: Color(0xFFDCE6F2)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 7,
        ),
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFE8EEFF),
          child: Icon(icon, color: iconColor),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: titleColor ?? navy,
          ),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 16,
          color: Colors.blueGrey,
        ),
        onTap: onTap,
      ),
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    collegeController.dispose();
    courseController.dispose();
    yearController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: navy,
        title: const Text(
          'My Profile',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Account settings',
            onPressed: _openSettings,
            icon: const Icon(Icons.settings_outlined),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 750),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Profile header
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(25),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFFDCE6F2),
                    ),
                  ),
                  child: Column(
                    children: [
                      Stack(
                        children: [
                          CircleAvatar(
                            radius: 57,
                            backgroundColor: const Color(0xFFE0E7FF),
                            backgroundImage: profileImage != null
                                ? MemoryImage(profileImage!)
                                : null,
                            child: profileImage == null
                                ? const Icon(
                                    Icons.person,
                                    size: 65,
                                    color: blue,
                                  )
                                : null,
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: InkWell(
                              onTap: _pickImage,
                              child: Container(
                                padding: const EdgeInsets.all(9),
                                decoration: const BoxDecoration(
                                  color: blue,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.camera_alt,
                                  size: 19,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 13),
                      Text(
                        nameController.text.isEmpty
                            ? 'Your Name'
                            : nameController.text,
                        style: const TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.bold,
                          color: navy,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        emailController.text.isEmpty
                            ? 'Add your email address'
                            : emailController.text,
                        style: const TextStyle(
                          color: Colors.blueGrey,
                        ),
                      ),
                      const SizedBox(height: 13),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0E7FF),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'STUDENT ACCOUNT',
                          style: TextStyle(
                            color: blue,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextButton.icon(
                        onPressed: _pickImage,
                        icon: const Icon(Icons.camera_alt_outlined),
                        label: const Text('Change Profile Picture'),
                      ),
                    ],
                  ),
                ),

                _sectionTitle('About Me'),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: const Color(0xFFDCE6F2),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          bio,
                          style: const TextStyle(
                            color: Colors.blueGrey,
                            height: 1.5,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _editBio,
                        icon: const Icon(
                          Icons.edit_outlined,
                          color: blue,
                        ),
                      ),
                    ],
                  ),
                ),

                _sectionTitle('Personal Information'),

                _buildField('Full Name', nameController),
                _buildField(
                  'Email Address',
                  emailController,
                  keyboardType: TextInputType.emailAddress,
                ),
                _buildField('College Name', collegeController),
                _buildField('Course / Branch', courseController),
                _buildField('Academic Year', yearController),

                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: _saveProfile,
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('Save Profile Changes'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: navy,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                  ),
                ),

                _sectionTitle('Account Management'),

                _accountOption(
                  icon: Icons.settings_outlined,
                  title: 'Account Settings',
                  subtitle: 'Manage your app preferences',
                  onTap: _openSettings,
                ),

                _accountOption(
                  icon: Icons.lock_outline,
                  title: 'Privacy & Security',
                  subtitle: 'Manage password and privacy preferences',
                  onTap: _openSettings,
                ),

                _accountOption(
                  icon: Icons.notifications_none,
                  title: 'Notifications',
                  subtitle: 'Manage project and mentor alerts',
                  onTap: _openSettings,
                ),

                _accountOption(
                  icon: Icons.help_outline,
                  title: 'Help & Support',
                  subtitle: 'Get help with ProjectMentor AI',
                  onTap: () {
                    showAboutDialog(
                      context: context,
                      applicationName: 'ProjectMentor AI',
                      applicationVersion: '1.0.0',
                      applicationLegalese:
                          'AI Academic Project Mentor',
                    );
                  },
                ),

                const SizedBox(height: 25),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton.icon(
                    onPressed: _logout,
                    icon: const Icon(Icons.logout, color: Colors.red),
                    label: const Text(
                      'Logout',
                      style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.red),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 25),

                const Center(
                  child: Text(
                    'ProjectMentor AI • Version 1.0.0',
                    style: TextStyle(
                      color: Colors.blueGrey,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
  @override
void initState() {
  super.initState();
  _loadProfile();
}

Future<void> _loadProfile() async {
  final prefs = await SharedPreferences.getInstance();

  if (!mounted) return;

  setState(() {
    nameController.text =
        prefs.getString('profile_name') ?? 'Student';

    emailController.text =
        prefs.getString('profile_email') ?? '';

    collegeController.text =
        prefs.getString('profile_college') ?? '';

    courseController.text =
        prefs.getString('profile_course') ?? 'Computer Engineering';

    yearController.text =
        prefs.getString('profile_year') ?? '2026';

    bio = prefs.getString('profile_bio') ??
        'Passionate about learning and building new projects.';

    final savedImage = prefs.getString('profile_image');

    if (savedImage != null && savedImage.isNotEmpty) {
      profileImage = base64Decode(savedImage);
    }
  });
}
}
