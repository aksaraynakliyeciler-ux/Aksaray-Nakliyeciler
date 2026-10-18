import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../models/user_model.dart';
import '../../core/utils/app_logger.dart';
import '../../core/utils/normalization_utils.dart';
import '../../core/utils/turkish_input_formatters.dart';

class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({super.key});

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Firestore üzerinde kullanıcının isAccountClosed alanını günceller
  Future<void> _toggleAccountStatus(UserModel user) async {
    final bool newStatus = !user.isAccountClosed;
    final String actionText = newStatus ? 'kapatmak ve engellemek' : 'yeniden açmak';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(
              newStatus ? Icons.block : Icons.check_circle,
              color: newStatus ? Colors.red : Colors.green,
            ),
            const SizedBox(width: 8),
            Text(newStatus ? 'Hesabı Kapat / Engelle' : 'Hesabı Yeniden Aç'),
          ],
        ),
        content: Text(
          '${user.displayName} (${user.phoneNumber}) kullanıcısının hesabını $actionText istediğinize emin misiniz?\n\n'
          '${newStatus ? "Kapatılan hesaplar sisteme giriş yapamaz ve ilan paylaşamaz." : "Hesap aktifleşecek ve kullanıcı sisteme erişebilecektir."}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: newStatus ? Colors.red : Colors.green,
            ),
            child: Text(newStatus ? 'Hesabı Kapat' : 'Aktifleştir'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      // Firestore 'users' koleksiyonunu güncelle
      await FirebaseFirestore.instance.collection('users').doc(user.id).set({
        'isAccountClosed': newStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              newStatus
                  ? '${user.displayName} hesabı başarıyla kapatıldı ve engellendi.'
                  : '${user.displayName} hesabı yeniden aktifleştirildi.',
            ),
            backgroundColor: newStatus ? Colors.red : const Color(0xFF16A34A),
          ),
        );
      }
    } catch (e, st) {
      AppLogger.e('AdminPanel', 'Hesap durumu değiştirme hatası: ${user.id}', e, st);
      if (mounted) {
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
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Yönetici Paneli',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            Text(
              'Gizli Yönetici • Hesap Kapatma & Kullanıcı Yönetimi',
              style: TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF1E3A8A),
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('users').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF1E3A8A)));
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  AppLogger.safeUserErrorMessage(snapshot.error),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.grey),
                ),
              ),
            );
          }

          List<UserModel> users = [];

          if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
            users = snapshot.data!.docs.map((doc) {
              try {
                final data = doc.data() as Map<String, dynamic>;
                return UserModel.fromMap(data, doc.id);
              } catch (_) {
                return null;
              }
            }).whereType<UserModel>().toList();
          }

          // Arama filtresi (normalizeTr uyumlu Türkçe karakter desteği)
          if (_searchQuery.isNotEmpty) {
            final query = normalizeTr(_searchQuery);
            users = users.where((u) {
              return normalizeTr(u.displayName).contains(query) ||
                  normalizeTr(u.phoneNumber).contains(query) ||
                  (u.companyName != null && normalizeTr(u.companyName!).contains(query));
            }).toList();
          }

          final closedCount = users.where((u) => u.isAccountClosed).length;
          final activeCount = users.length - closedCount;

          return Column(
            children: [
              // BİLGİLENDİRME & İSTATİSTİK BANNERI
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                color: const Color(0xFF1E3A8A).withOpacity(0.08),
                child: Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          const Icon(Icons.shield, color: Color(0xFF1E3A8A), size: 20),
                          const SizedBox(width: 8),
                          Text(
                            'Toplam: ${users.length} | Aktif: $activeCount | Kapatılan: $closedCount',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: Color(0xFF1E3A8A),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // ARAMA ÇUBUĞU
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  controller: _searchController,
                  inputFormatters: [TurkishTextInputFormatter.textWithPunctuation],
                  decoration: InputDecoration(
                    hintText: 'Kullanıcı adı, telefon veya firma ara...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  ),
                  onChanged: (val) {
                    setState(() => _searchQuery = val.trim());
                  },
                ),
              ),

              // KULLANICI LİSTESİ
              Expanded(
                child: users.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.person_search, size: 54, color: Colors.grey.shade400),
                            const SizedBox(height: 8),
                            const Text(
                              'Kriterlere uygun kullanıcı bulunamadı.',
                              style: TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        itemCount: users.length,
                        itemBuilder: (context, index) {
                          final user = users[index];
                          final isClosed = user.isAccountClosed;

                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            elevation: isClosed ? 0 : 1.5,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: BorderSide(
                                color: isClosed
                                    ? Colors.red.withOpacity(0.5)
                                    : Colors.grey.withOpacity(0.2),
                                width: isClosed ? 1.5 : 1,
                              ),
                            ),
                            color: isClosed ? Colors.red.shade50.withOpacity(0.4) : Colors.white,
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      // Profil Avatarı
                                      CircleAvatar(
                                        radius: 22,
                                        backgroundColor: isClosed
                                            ? Colors.red.shade100
                                            : const Color(0xFF1E3A8A).withOpacity(0.12),
                                        backgroundImage: user.photoUrl != null &&
                                                user.photoUrl!.isNotEmpty
                                            ? NetworkImage(user.photoUrl!)
                                            : null,
                                        child: (user.photoUrl == null || user.photoUrl!.isEmpty)
                                            ? Text(
                                                user.displayName.isNotEmpty
                                                    ? user.displayName[0].toUpperCase()
                                                    : 'U',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  color: isClosed
                                                      ? Colors.red
                                                      : const Color(0xFF1E3A8A),
                                                ),
                                              )
                                            : null,
                                      ),
                                      const SizedBox(width: 12),

                                      // Kullanıcı Bilgisi
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    user.displayName,
                                                    style: TextStyle(
                                                      fontWeight: FontWeight.bold,
                                                      fontSize: 15,
                                                      decoration: isClosed
                                                          ? TextDecoration.lineThrough
                                                          : null,
                                                    ),
                                                  ),
                                                ),
                                                if (user.verifiedBadge) ...[
                                                  const SizedBox(width: 4),
                                                  const Icon(
                                                    Icons.verified,
                                                    color: Colors.blue,
                                                    size: 16,
                                                  ),
                                                ],
                                              ],
                                            ),
                                            if (user.companyName != null &&
                                                user.companyName!.isNotEmpty) ...[
                                              const SizedBox(height: 2),
                                              Text(
                                                user.companyName!,
                                                style: const TextStyle(
                                                  fontSize: 12.5,
                                                  color: Colors.black87,
                                                ),
                                              ),
                                            ],
                                            const SizedBox(height: 2),
                                            Text(
                                              user.phoneNumber,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey.shade600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),

                                      // Durum Rozeti
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isClosed
                                              ? Colors.red.withOpacity(0.15)
                                              : Colors.green.withOpacity(0.15),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          isClosed ? 'KAPATILDI' : 'AKTİF',
                                          style: TextStyle(
                                            color: isClosed ? Colors.red : Colors.green.shade800,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),

                                  const SizedBox(height: 12),
                                  const Divider(height: 1),
                                  const SizedBox(height: 10),

                                  // YÖNETİCİ HESAP KAPATMA / ENGELLEME BUTONU
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      if (isClosed)
                                        OutlinedButton.icon(
                                          onPressed: () => _toggleAccountStatus(user),
                                          icon: const Icon(Icons.check_circle_outline, size: 16),
                                          label: const Text('Hesabı Yeniden Aç'),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: Colors.green.shade700,
                                            side: BorderSide(color: Colors.green.shade400),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 8,
                                            ),
                                          ),
                                        )
                                      else
                                        FilledButton.icon(
                                          onPressed: () => _toggleAccountStatus(user),
                                          icon: const Icon(Icons.block, size: 16),
                                          label: const Text('Hesabı Kapat / Engelle'),
                                          style: FilledButton.styleFrom(
                                            backgroundColor: Colors.red.shade700,
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 8,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
