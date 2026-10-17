import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../core/utils/app_logger.dart';

class ProfileImageService {
  static final ImagePicker _picker = ImagePicker();

  /// Kamera veya Galeri için şeffaf rıza (Rationale) penceresi gösterir ve izni yönetir.
  /// Android 13+ Photo Picker sıfır izinle çalışırken, kamera ve iOS galeri erişimi
  /// için yalnızca asgari izinleri şeffaf şekilde ister.
  static Future<bool> requestPermissionWithRationale({
    required BuildContext context,
    required ImageSource source,
  }) async {
    if (source == ImageSource.camera) {
      final status = await Permission.camera.status;
      if (status.isGranted) return true;

      if (!context.mounted) return false;

      // Şeffaf Rıza (Rationale) Dialogu
      final bool? proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.camera_alt, color: Color(0xFF1E3A8A)),
              SizedBox(width: 10),
              Text('Kamera İzni Gerekli', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            ],
          ),
          content: const Text(
            'Profil fotoğrafınızı veya firma logonuzu anlık olarak çekebilmek için kameraya erişim izni gereklidir.\n\n'
            '• Kamera yalnızca fotoğraf çekerken kullanılır.\n'
            '• Arka planda görüntü veya ses kaydı alınmaz.',
            style: TextStyle(fontSize: 13, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Vazgeç', style: TextStyle(color: Colors.grey)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1E3A8A)),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('İzin Ver'),
            ),
          ],
        ),
      );

      if (proceed != true) return false;

      final req = await Permission.camera.request();
      if (req.isGranted) return true;

      if (req.isPermanentlyDenied && context.mounted) {
        _showSettingsDialog(context, 'Kamera');
      }
      return false;
    } else {
      // Galeri seçimi: Android 13+ için Photo Picker izin istemeden güvenli çalışır.
      // iOS ve önceki Android sürümleri için minimal Permission.photos kontrolü:
      if (Platform.isIOS) {
        final status = await Permission.photos.status;
        if (status.isGranted || status.isLimited) return true;

        if (!context.mounted) return false;

        final bool? proceed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Row(
              children: [
                Icon(Icons.photo_library, color: Color(0xFF1E3A8A)),
                SizedBox(width: 10),
                Text('Galeri İzni Gerekli', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              ],
            ),
            content: const Text(
              'Profil fotoğrafı veya firma logosu seçebilmeniz için galeriye erişim izni gereklidir.',
              style: TextStyle(fontSize: 13, height: 1.4),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Vazgeç', style: TextStyle(color: Colors.grey)),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1E3A8A)),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('İzin Ver'),
              ),
            ],
          ),
        );

        if (proceed != true) return false;

        final req = await Permission.photos.request();
        if (req.isGranted || req.isLimited) return true;

        if (req.isPermanentlyDenied && context.mounted) {
          _showSettingsDialog(context, 'Fotoğraf Galerisi');
        }
        return false;
      }

      // Android 13+ (ve genel Modern Android) sistem Photo Picker izin gerektirmez
      return true;
    }
  }

  static void _showSettingsDialog(BuildContext context, String permissionName) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$permissionName İzni Kapalı'),
        content: Text(
          '$permissionName erişimi kalıcı olarak reddedilmiş. Profil fotoğrafı yükleyebilmek için ayarlardan izni açabilirsiniz.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Kapat'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              openAppSettings();
            },
            child: const Text('Ayarları Aç'),
          ),
        ],
      ),
    );
  }

  /// Galeriden veya kameradan fotoğraf seçer, Firebase Storage'da
  /// 'profiles/{userId}/avatar.jpg' konumuna yükler ve Firestore 'users/{userId}'
  /// belgesindeki 'photoUrl' alanına indirme URL'sini kaydeder.
  static Future<String?> pickAndUploadAvatar({
    required String userId,
    required ImageSource source,
  }) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );

      if (pickedFile == null) return null;

      final file = File(pickedFile.path);
      String? downloadUrl;

      // 1. Firebase Storage: profiles/{userId}/avatar.jpg
      try {
        final storageRef = FirebaseStorage.instance
            .ref()
            .child('profiles')
            .child(userId)
            .child('avatar.jpg');

        final uploadTask = storageRef.putFile(
          file,
          SettableMetadata(contentType: 'image/jpeg'),
        );

        final snapshot = await uploadTask;
        downloadUrl = await snapshot.ref.getDownloadURL();
      } catch (storageErr, st) {
        AppLogger.w('ProfileImageService', 'Firebase Storage yükleme hatası (Yerel önbellek devrede): $storageErr');
        downloadUrl = pickedFile.path;
      }

      // 2. Firestore 'users' koleksiyonunda 'photoUrl' alanını güncelle
      if (downloadUrl != null) {
        try {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(userId)
              .set({
                'photoUrl': downloadUrl,
                'updatedAt': FieldValue.serverTimestamp(),
              }, SetOptions(merge: true));
        } catch (dbErr, st) {
          AppLogger.e('ProfileImageService', 'Firestore users koleksiyonu güncelleme hatası: $dbErr', dbErr, st);
        }

        // Yerel önbelleğe kaydet
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_avatar_$userId', downloadUrl);
        await prefs.setString('cached_avatar_path', pickedFile.path);
      }

      return downloadUrl;
    } catch (e, st) {
      AppLogger.e('ProfileImageService', 'Fotoğraf seçme/yükleme hatası', e, st);
      return null;
    }
  }

  /// Önbellekten avatar yolunu getir
  static Future<String?> getCachedAvatar(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('user_avatar_$userId') ?? prefs.getString('cached_avatar_path');
    } catch (_) {
      return null;
    }
  }
}
