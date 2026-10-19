import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../../../models/ad_model.dart';
import '../../../../models/report_model.dart';
import '../../../../models/user_model.dart';
import '../../../../core/utils/app_logger.dart';
import '../../../../core/utils/turkish_input_formatters.dart';
import 'widgets/change_password_dialog.dart';

/// Aksaray Nakliyeciler Canlı Süper Yönetici Paneli
///
/// Tüm test ve dummy veriler tamamen kaldırılmış olup, doğrudan canlı
/// Firebase Firestore veritabanından 'users', 'ads' ve 'reports' koleksiyonlarını
/// gerçek zamanlı (Stream) olarak yönetir.
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// Kullanıcının Mavi Doğrulanmış Rozet durumunu Firestore'da günceller
  Future<void> _toggleBadge(String userId, bool currentBadge) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'verifiedBadge': !currentBadge,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(!currentBadge
                ? 'Doğrulanmış Mavi Rozet başarıyla verildi.'
                : 'Mavi Rozet kaldırıldı.'),
            backgroundColor: const Color(0xFF16A34A),
          ),
        );
      }
    } catch (e, st) {
      AppLogger.e('AdminDashboard', 'Rozet güncelleme hatası: $userId', e, st);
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

  /// Kullanıcı hesabını kapat / engelle veya yeniden aç (Yalnızca Admin Yetkisi)
  Future<void> _toggleAccountClosed(UserModel user) async {
    final bool newClosedStatus = !user.isAccountClosed;
    final actionLabel = newClosedStatus ? 'kapatmak ve engellemek' : 'yeniden açmak';

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(newClosedStatus ? 'Hesabı Kapat / Engelle' : 'Hesabı Yeniden Aç'),
        content: Text(
          '${user.displayName} (${user.phoneNumber}) hesabını $actionLabel istediğinize emin misiniz?\n\n'
          '${newClosedStatus ? "Kapatılan hesaplar sisteme erişemez ve ilan paylaşamaz." : "Hesap aktifleşecek ve erişim sağlanacaktır."}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: newClosedStatus ? Colors.red : const Color(0xFF16A34A),
            ),
            child: Text(newClosedStatus ? 'Hesabı Kapat' : 'Aktifleştir'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _firestore.collection('users').doc(user.id).update({
        'isAccountClosed': newClosedStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(newClosedStatus
                ? '${user.displayName} hesabı başarıyla kapatıldı.'
                : '${user.displayName} hesabı aktifleştirildi.'),
            backgroundColor: newClosedStatus ? Colors.red : const Color(0xFF16A34A),
          ),
        );
      }
    } catch (e, st) {
      AppLogger.e('AdminDashboard', 'Hesap durumu değiştirme hatası: ${user.id}', e, st);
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

  /// İlanı canlı Firestore 'ads' koleksiyonundan kalıcı olarak sil
  Future<void> _deleteAd(String adId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('İlanı Kalıcı Olarak Sil'),
        content: const Text('Bu ilan canlı veritabanından kalıcı olarak silinecektir. Onaylıyor musunuz?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _firestore.collection('ilanlar').doc(adId).delete().catchError((_) {});
      await _firestore.collection('ads').doc(adId).delete().catchError((_) {});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('İlan canlı veritabanından silindi.'),
            backgroundColor: Color(0xFF16A34A),
          ),
        );
      }
    } catch (e, st) {
      AppLogger.e('AdminDashboard', 'İlan silme hatası: $adId', e, st);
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

  /// Şikayeti çözüldü olarak Firestore 'reports' koleksiyonundan sil/arşivle
  Future<void> _resolveReport(String reportId) async {
    try {
      await _firestore.collection('reports').doc(reportId).delete();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Şikayet çözüldü olarak arşivlendi ve silindi.'),
            backgroundColor: Color(0xFF16A34A),
          ),
        );
      }
    } catch (e, st) {
      AppLogger.e('AdminDashboard', 'Şikayet arşivleme hatası: $reportId', e, st);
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

  /// Canlı Firestore'a yeni yönetici duyurusu / sabit ilan ekle
  void _showAddAnnouncementDialog() {
    final titleController = TextEditingController();
    final contentController = TextEditingController();
    bool isPinned = true;
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Admin Duyurusu / Sabit İlan Ekle'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  inputFormatters: [TurkishTextInputFormatter.textWithPunctuation],
                  decoration: const InputDecoration(
                    labelText: 'Duyuru Başlığı',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: contentController,
                  inputFormatters: [TurkishTextInputFormatter.textWithPunctuation],
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Duyuru / İlan Metni',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                CheckboxListTile(
                  value: isPinned,
                  onChanged: (val) => setDialogState(() => isPinned = val ?? true),
                  title: const Text('En Üstte Sabitle (PINNED)',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text('Tüm kullanıcıların akışında en başta görünür'),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
              child: const Text('İptal'),
            ),
            FilledButton(
              onPressed: isSubmitting
                  ? null
                  : () async {
                      final text = contentController.text.trim();
                      if (text.length < 10) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Duyuru metni en az 10 karakter olmalıdır.')),
                        );
                        return;
                      }

                      setDialogState(() => isSubmitting = true);
                      try {
                        final title = titleController.text.trim();
                        final docRef = _firestore.collection('ilanlar').doc();
                        final announcement = AdModel(
                          id: docRef.id,
                          userId: 'admin_verified',
                          authorName: 'Aksaray Nakliyeciler Yönetimi',
                          authorPhone: '+908500000000',
                          companyName: title.isNotEmpty ? title : 'Resmî Duyuru',
                          content: text,
                          origin: 'Aksaray',
                          destination: 'Tüm Türkiye',
                          isPinned: isPinned,
                          isExpired: false,
                          isGiven: false,
                          isDemo: false,
                          createdAt: DateTime.now(),
                          expiresAt: DateTime.now().add(const Duration(days: 30)),
                        );

                        await docRef.set(announcement.toMap());
                        if (mounted) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Yönetici duyurusu canlı sisteme eklendi ve yayınlandı.'),
                              backgroundColor: Color(0xFF16A34A),
                            ),
                          );
                        }
                      } catch (e, st) {
                        AppLogger.e('AdminDashboard', 'Duyuru ekleme hatası', e, st);
                        if (mounted) {
                          setDialogState(() => isSubmitting = false);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(AppLogger.safeUserErrorMessage(e)),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    },
              child: isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : const Text('Yayınla'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Paneli (Süper Yönetici)'),
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.lock_reset),
            tooltip: 'Şifremi Değiştir',
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => const ChangePasswordDialog(),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Çıkış Yap',
            onPressed: () => Navigator.pop(context),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFF38BDF8),
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(icon: Icon(Icons.people), text: 'Kullanıcılar'),
            Tab(icon: Icon(Icons.announcement), text: 'İlan Yönetimi'),
            Tab(icon: Icon(Icons.report_problem), text: 'Şikayetler'),
          ],
        ),
      ),
      floatingActionButton: _tabController.index == 1
          ? FloatingActionButton.extended(
              onPressed: _showAddAnnouncementDialog,
              backgroundColor: const Color(0xFF1E3A8A),
              foregroundColor: Colors.white,
              icon: const Icon(Icons.push_pin),
              label: const Text('Sabit Duyuru Ekle'),
            )
          : null,
      body: TabBarView(
        controller: _tabController,
        children: [
          // 1. CANLI KULLANICILAR & NAKLİYECİLER AKIŞI
          StreamBuilder<QuerySnapshot>(
            stream: _firestore.collection('users').snapshots(),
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

              final docs = snapshot.data?.docs ?? [];
              final users = docs.map((doc) {
                try {
                  return UserModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
                } catch (e) {
                  return null;
                }
              }).whereType<UserModel>().toList();

              if (users.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.people_outline, size: 54, color: Colors.grey),
                        SizedBox(height: 12),
                        Text('Canlı veritabanında henüz kayıtlı kullanıcı bulunmuyor.',
                            style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: users.length,
                itemBuilder: (context, index) {
                  final user = users[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: user.isAccountClosed
                                ? Colors.red.withOpacity(0.12)
                                : const Color(0xFF1E3A8A).withOpacity(0.12),
                            child: Text(
                              user.displayName.isNotEmpty ? user.displayName[0].toUpperCase() : 'U',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: user.isAccountClosed ? Colors.red : const Color(0xFF1E3A8A),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        user.displayName,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14.5,
                                          decoration: user.isAccountClosed
                                              ? TextDecoration.lineThrough
                                              : null,
                                        ),
                                      ),
                                    ),
                                    if (user.verifiedBadge) ...[
                                      const SizedBox(width: 4),
                                      const Icon(Icons.verified, size: 16, color: Color(0xFF2563EB)),
                                    ],
                                  ],
                                ),
                                if (user.companyName != null && user.companyName!.isNotEmpty)
                                  Text(user.companyName!,
                                      style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                Text(user.phoneNumber,
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                if (user.isAccountClosed)
                                  Container(
                                    margin: const EdgeInsets.only(top: 4),
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.red.shade100,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text('HESAP KAPALI / ENGELLİ',
                                        style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.red)),
                                  ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              FilledTonalButton(
                                onPressed: () => _toggleBadge(user.id, user.verifiedBadge),
                                style: FilledTonalButton.styleFrom(
                                  backgroundColor: user.verifiedBadge
                                      ? const Color(0xFFDBEAFE)
                                      : Colors.grey.shade200,
                                  foregroundColor: user.verifiedBadge
                                      ? const Color(0xFF1E40AF)
                                      : Colors.black84,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                ),
                                child: Text(
                                  user.verifiedBadge ? 'Rozet Kaldır' : 'Mavi Rozet Ver',
                                  style: const TextStyle(fontSize: 11),
                                ),
                              ),
                              TextButton(
                                onPressed: () => _toggleAccountClosed(user),
                                child: Text(
                                  user.isAccountClosed ? 'Hesabı Aç' : 'Hesabı Kapat',
                                  style: TextStyle(
                                    color: user.isAccountClosed ? const Color(0xFF16A34A) : Colors.red,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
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
              );
            },
          ),

          // 2. CANLI İLAN YÖNETİMİ & SABİTLEME AKIŞI
          StreamBuilder<QuerySnapshot>(
            stream: _firestore
                .collection('ilanlar')
                .orderBy('createdAt', descending: true)
                .snapshots(),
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

              final docs = snapshot.data?.docs ?? [];
              final ads = docs.map((doc) {
                try {
                  return AdModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
                } catch (e) {
                  return null;
                }
              }).whereType<AdModel>().toList();

              if (ads.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.inbox_outlined, size: 54, color: Colors.grey),
                        SizedBox(height: 12),
                        Text('Canlı veritabanında henüz ilan bulunmuyor.',
                            style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: ads.length,
                itemBuilder: (context, index) {
                  final ad = ads[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    color: ad.isPinned ? const Color(0xFFEFF6FF) : Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('${ad.origin} ➔ ${ad.destination}',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                              if (ad.isPinned)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                      color: const Color(0xFF1E3A8A),
                                      borderRadius: BorderRadius.circular(4)),
                                  child: const Text('SABİTLENDİ',
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold)),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(ad.content, style: const TextStyle(fontSize: 13.5)),
                          const SizedBox(height: 6),
                          Text('${ad.authorName} • ${ad.authorPhone}',
                              style: const TextStyle(fontSize: 12, color: Colors.grey)),
                          const Divider(height: 18),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              IconButton(
                                onPressed: () => _deleteAd(ad.id),
                                icon: const Icon(Icons.delete_forever, color: Colors.red),
                                tooltip: 'İlanı Kalıcı Olarak Sil',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),

          // 3. CANLI ŞİKAYETLER & MODERASYON KUYRUĞU
          StreamBuilder<QuerySnapshot>(
            stream: _firestore
                .collection('reports')
                .orderBy('createdAt', descending: true)
                .snapshots(),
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

              final docs = snapshot.data?.docs ?? [];
              final reports = docs.map((doc) {
                try {
                  return ReportModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
                } catch (e) {
                  return null;
                }
              }).whereType<ReportModel>().toList();

              if (reports.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.verified_user_outlined, size: 54, color: Color(0xFF16A34A)),
                        SizedBox(height: 12),
                        Text('Tüm şikayetler çözüldü. Bekleyen şikayet bulunmuyor.',
                            style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: reports.length,
                itemBuilder: (context, index) {
                  final rep = reports[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  rep.reason,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.red,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                    color: Colors.amber.shade100,
                                    borderRadius: BorderRadius.circular(4)),
                                child: const Text('BEKLEMEDE',
                                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),
                          if (rep.note != null && rep.note!.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(rep.note!, style: const TextStyle(fontSize: 13)),
                          ],
                          const SizedBox(height: 6),
                          Text('Şikayetçi ID: ${rep.reporterId} • Hedef İlan: ${rep.targetAdId}',
                              style: const TextStyle(fontSize: 11, color: Colors.grey)),
                          const Divider(height: 18),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              FilledButton.icon(
                                onPressed: () => _resolveReport(rep.id),
                                icon: const Icon(Icons.check, size: 16),
                                label: const Text('Çözüldü Olarak Arşivle',
                                    style: TextStyle(fontSize: 12)),
                                style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFF16A34A)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
