import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_worksmart_mobile_app/core/util/cloudinary/cloudinary_profile_image_service.dart';
import 'package:image_picker/image_picker.dart';

class AdminSystemSettingsLogic with ChangeNotifier {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();

  bool isEditingProfile = false;
  bool isSavingProfile = false;
  bool isUploadingImage = false;

  void enterEditMode() {
    isEditingProfile = true;
    notifyListeners();
  }

  void cancelEditing() {
    isEditingProfile = false;
    selectedImageFile = null;
    nameController.text = 'Admin';
    notifyListeners();
  }

  String? profileImageUrl;
  XFile? selectedImageFile;

  Future<void> init() async {
    nameController.text = 'Admin';
    emailController.text = 'admin@worksmart.com';
    await loadAdminProfile();
  }

  Future<void> loadAdminProfile() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final doc = await FirebaseFirestore.instance
          .collection('admin_profiles')
          .doc(user.uid)
          .get();

      if (doc.exists) {
        final data = doc.data();
        nameController.text = data?['name'] ?? 'Admin';
        emailController.text = data?['email'] ?? 'admin@worksmart.com';
        profileImageUrl = data?['profileImageUrl'] as String?;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error loading admin profile: $e');
    }
  }

  Future<void> pickProfileImage() async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1200,
        maxHeight: 1200,
      );

      if (pickedFile != null) {
        selectedImageFile = pickedFile;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
    }
  }

  Future<Uint8List?> getImageBytes() async {
    if (selectedImageFile == null) return null;
    try {
      return await selectedImageFile!.readAsBytes();
    } catch (e) {
      debugPrint('Error reading image bytes: $e');
      return null;
    }
  }

  Future<void> saveProfile({required BuildContext context}) async {
    if (nameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Name cannot be empty'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      return;
    }

    isSavingProfile = true;
    notifyListeners();

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('No user logged in');

      String? uploadedImageUrl = profileImageUrl;

      if (selectedImageFile != null) {
        isUploadingImage = true;
        notifyListeners();
        try {
          final cloudinaryService = CloudinaryProfileImageService();

          if (kIsWeb) {
            final bytes = await selectedImageFile!.readAsBytes();
            uploadedImageUrl = await cloudinaryService
                .uploadProfileImageFromBytes(
                  imageBytes: bytes,
                  userId: user.uid,
                  fileName: selectedImageFile!.name,
                  previousImageUrl: profileImageUrl,
                );
          } else {
            final imageFile = File(selectedImageFile!.path);
            uploadedImageUrl = await cloudinaryService.uploadProfileImage(
              imageFile: imageFile,
              userId: user.uid,
              previousImageUrl: profileImageUrl,
            );
          }
        } catch (e) {
          debugPrint('Error uploading image: $e');
          isUploadingImage = false;
          isSavingProfile = false;
          notifyListeners();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error uploading image: ${e.toString()}'),
              backgroundColor: Theme.of(context).colorScheme.error,
              duration: const Duration(seconds: 3),
            ),
          );
          return;
        }
        isUploadingImage = false;
      }

      await FirebaseFirestore.instance
          .collection('admin_profiles')
          .doc(user.uid)
          .set({
            'name': nameController.text.trim(),
            'email': emailController.text.trim(),
            'role': 'Administrator',
            'profileImageUrl': uploadedImageUrl,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      isEditingProfile = false;
      isSavingProfile = false;
      selectedImageFile = null;
      profileImageUrl = uploadedImageUrl;
      notifyListeners();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Profile updated successfully'),
          backgroundColor: Theme.of(context).colorScheme.primary,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      isSavingProfile = false;
      notifyListeners();
      debugPrint('Error saving profile: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error saving profile: ${e.toString()}'),
          backgroundColor: Theme.of(context).colorScheme.error,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    super.dispose();
  }
}
