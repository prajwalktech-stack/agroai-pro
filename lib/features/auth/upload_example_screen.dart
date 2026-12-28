// ignore_for_file: use_build_context_synchronously

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/firebase_service.dart';
// ...existing code...

class UploadExampleScreen extends StatefulWidget {
  const UploadExampleScreen({super.key});

  @override
  State<UploadExampleScreen> createState() => _UploadExampleScreenState();
}

class _UploadExampleScreenState extends State<UploadExampleScreen> {
  XFile? _picked;
  bool _uploading = false;

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
    );
    if (file == null) return;
    setState(() => _picked = file);
  }

  Future<void> _upload() async {
    if (_picked == null) return;
    setState(() => _uploading = true);
    try {
      final user = FirebaseService.auth.currentUser;
      if (user == null) throw Exception('Not signed in');
      final f = File(_picked!.path);
      final path = 'photos/${DateTime.now().toIso8601String()}.jpg';
      final url = await FirebaseService.uploadUserFile(
        uid: user.uid,
        path: path,
        file: f,
      );
      await FirebaseService.addUserPhotoDoc(uid: user.uid, url: url);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Uploaded successfully')));
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Upload failed')));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Upload Example')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            ElevatedButton.icon(
              onPressed: _pickImage,
              icon: const Icon(Icons.photo_library),
              label: const Text('Pick image'),
            ),
            const SizedBox(height: 12),
            if (_picked != null) Image.file(File(_picked!.path), height: 220),
            const Spacer(),
            ElevatedButton(
              onPressed: _uploading ? null : _upload,
              child: _uploading
                  ? const CircularProgressIndicator()
                  : const Text('Upload'),
            ),
          ],
        ),
      ),
    );
  }
}
