import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:go_router/go_router.dart';
import '../../core/widgets/unfocus_scope.dart';
import 'profile_image_service.dart';
import 'forwarder_profile_screen.dart';

import '../../core/utils/app_logger.dart';

class ProfileScreen extends StatefulWidget {
  final String? userId;

  const ProfileScreen({
    super.key,
    this.userId,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _displayName = 'Kullanıcı';
  String _companyName = '';
  String _phone = '';
  String? _photoUrl;
  bool _isUploading = false;
  String _effectiveUserId = '';

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _effectiveUserId = widget.userId ?? prefs.getString('user_id') ?? '';
      final cached = _effectiveUserId.isNotEmpty
          ? await ProfileImageService.getCachedAvatar(_effectiveUserId)
          : null;

      if (mounted) {
        setState(() {
          _displayName = prefs.getString('user_name') ?? _displayName;
          _companyName = prefs.getString('user_company') ?? _companyName;
          _phone = prefs.getString('user_phone') ?? _phone;
          _photoUrl = cached;
        });
      }

      // Firestore'dan en güncel bilgileri çek
      if (_effectiveUserId.isNotEmpty) {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(_effectiveUserId)
            .get();
        if (doc.exists && doc.data() != null && mounted) {
          final data = doc.data()!;
          setState(() {
            if (data['displayName'] != null) _displayName = data['displayName'];
            if (data['companyName'] != null) _companyName = data['companyName'];
            if (data['phoneNumber'] != null) _phone = data['phoneNumber'];
            if (data['photoUrl'] != null) _photoUrl = data['photoUrl'];
          });
        }
      }
    } catch (e, st) {
      AppLogger.e('ProfileScreen', 'Firestore profil getirme hatası', e, st);
    }
  }

  Future<void> _pickAndUploadPhoto(ImageSource source) async {
    Navigator.pop(context); // Seçim modalını kapat

    // Şeffaf Rıza (Rationale) ve İzin Kontrolü (Android 13+ / iOS uyumlu)
    final bool hasPermission = await ProfileImageService.requestPermissionWithRationale(
      context: context,
      source: source,
    );
    if (!hasPermission) return;

    if (!mounted) return;
    setState(() => _isUploading = true);

    final newUrl = await ProfileImageService.pickAndUploadAvatar(
      userId: widget.userId,
      source: source,
    );

    if (mounted) {
      setState(() {
        _isUploading = false;
        if (newUrl != null) {
          _photoUrl = newUrl;
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(newUrl != null
              ? 'Profil fotoğrafınız Firebase Storage ve Firestore üzerine kaydedildi.'
              : 'Fotoğraf seçilmedi veya yüklenemedi.'),
          backgroundColor: newUrl != null ? const Color(0xFF16A34A) : Colors.grey.shade700,
        ),
      );
    }
  }

  void _showImagePickerModal() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Profil Fotoğrafı Seç',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A)),
              ),
              const SizedBox(height: 6),
              const Text(
                'Fotoğrafınız Firebase Storage üzerinde saklanır ve ilanlarınızda görünür.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFEFF6FF),
                  child: Icon(Icons.photo_library_outlined, color: Color(0xFF1E3A8A)),
                ),
                title: const Text('Galeriden Seç', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Cihaz galerisinden veya logolardan yükle'),
                onTap: () => _pickAndUploadPhoto(ImageSource.gallery),
              ),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFEFF6FF),
                  child: Icon(Icons.camera_alt_outlined, color: Color(0xFF1E3A8A)),
                ),
                title: const Text('Kameradan Çek', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Kamerayı kullanarak anlık fotoğraf çek'),
                onTap: () => _pickAndUploadPhoto(ImageSource.camera),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarWidget() {
    ImageProvider? imageProvider;
    if (_photoUrl != null && _photoUrl!.isNotEmpty) {
      if (_photoUrl!.startsWith('http')) {
        imageProvider = NetworkImage(_photoUrl!);
      } else if (File(_photoUrl!).existsSync()) {
        imageProvider = FileImage(File(_photoUrl!));
      }
    }

    return Stack(
      children: [
        CircleAvatar(
          radius: 54,
          backgroundColor: const Color(0xFF1E3A8A).withOpacity(0.12),
          backgroundImage: imageProvider,
          child: imageProvider == null
              ? Text(
                  _displayName.isNotEmpty ? _displayName[0].toUpperCase() : 'N',
                  style: const TextStyle(fontSize: 42, fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A)),
                )
              : null,
        ),
        Positioned(
          bottom: 0,
          right: 0,
          child: GestureDetector(
            onTap: _showImagePickerModal,
            child: Container(
              padding: const EdgeInsets.all(7),
              decoration: const BoxDecoration(
                color: Color(0xFF1E3A8A),
                shape: BoxShape.circle,
              ),
              child: _isUploading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : const Icon(Icons.camera_alt, size: 16, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profilim'),
        centerTitle: true,
      ),
      body: UnfocusScope(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: Colors.grey.withOpacity(0.2)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      _buildAvatarWidget(),
                      const SizedBox(height: 16),
                      Text(
                        _displayName,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E3A8A),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _companyName,
                        style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _phone,
                        style: const TextStyle(fontSize: 13, color: Color(0xFF16A34A), fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: _showImagePickerModal,
                        icon: const Icon(Icons.add_a_photo_outlined),
                        label: const Text('Profil Fotoğrafını Değiştir'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                elevation: 1,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFEFF6FF),
                    child: Icon(Icons.visibility_outlined, color: Color(0xFF1E3A8A)),
                  ),
                  title: const Text('Tırcıların Gözünden Profilimi İncele', style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text('Tırcıların gördüğü profil ve ilan listesi görünümü'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    context.push(
                      '/forwarder-profile/${widget.userId}',
                      extra: {
                        'name': _displayName,
                        'phone': _phone,
                        'company': _companyName,
                        'photoUrl': _photoUrl,
                        'isVerified': true,
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
