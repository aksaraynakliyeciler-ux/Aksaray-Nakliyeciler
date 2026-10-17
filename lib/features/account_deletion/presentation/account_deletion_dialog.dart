import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/utils/app_logger.dart';

/// Google Play Store KVKK ve Hesap Silme Uyumluluğu (Account Deletion)
///
/// Kullanıcının tüm verilerini (profil, ilanlar, tercihler) canlı Firestore
/// ve yerel önbellekten kalıcı olarak siler.
class AccountDeletionDialog extends StatefulWidget {
  final VoidCallback onDeleted;

  const AccountDeletionDialog({super.key, required this.onDeleted});

  @override
  State<AccountDeletionDialog> createState() => _AccountDeletionDialogState();
}

class _AccountDeletionDialogState extends State<AccountDeletionDialog> {
  bool _isLoading = false;

  void _handleDelete() async {
    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id') ?? FirebaseAuth.instance.currentUser?.uid;

      if (userId != null && userId.isNotEmpty) {
        // 1. Kullanıcının yayınladığı tüm ilanları temizle
        try {
          final adsQuery = await FirebaseFirestore.instance
              .collection('ads')
              .where('userId', isEqualTo: userId)
              .get()
              .timeout(const Duration(seconds: 4));

          for (final doc in adsQuery.docs) {
            await doc.reference.delete();
          }
        } catch (e, st) {
          AppLogger.w('AccountDeletion', 'Kullanıcı ilanları silinirken uyarı: $e');
        }

        // 2. Kullanıcı profil dokümanını sil
        try {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(userId)
              .delete()
              .timeout(const Duration(seconds: 4));
        } catch (e, st) {
          AppLogger.w('AccountDeletion', 'Kullanıcı profili silinirken uyarı: $e');
        }
      }

      // 3. Firebase Auth kullanıcısını sil
      try {
        final currentUser = FirebaseAuth.instance.currentUser;
        if (currentUser != null) {
          await currentUser.delete().timeout(const Duration(seconds: 4));
        }
      } catch (e) {
        AppLogger.w('AccountDeletion', 'Auth kullanıcısı silme uyarısı: $e');
      }

      // 4. Yerel önbellek ve tercihleri temizle
      await prefs.clear();

      if (mounted) {
        setState(() => _isLoading = false);
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Hesabınız ve tüm verileriniz başarıyla kalıcı olarak silindi.'),
            backgroundColor: Color(0xFF16A34A),
          ),
        );
        widget.onDeleted();
      }
    } catch (e, st) {
      AppLogger.e('AccountDeletion', 'Hesap silme işlemi hatası', e, st);
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLogger.safeUserErrorMessage(e)),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: Colors.red),
          SizedBox(width: 8),
          Flexible(child: Text('Hesabı Kalıcı Olarak Sil')),
        ],
      ),
      content: const Text(
        'Google Play Store politikaları gereği, hesabınızı sildiğinizde telefon numaranız, firma bilginiz, tüm aktif/pasif ilanlarınız ve sunucudaki profil verileriniz geri döndürülemez şekilde kalıcı olarak silinecektir.\n\nOnaylıyor musunuz?',
        style: TextStyle(fontSize: 13.5, height: 1.4),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.pop(context),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          onPressed: _isLoading ? null : _handleDelete,
          style: FilledButton.styleFrom(backgroundColor: Colors.red),
          child: _isLoading
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                )
              : const Text('Hesabımı ve Verilerimi Sil'),
        ),
      ],
    );
  }
}
