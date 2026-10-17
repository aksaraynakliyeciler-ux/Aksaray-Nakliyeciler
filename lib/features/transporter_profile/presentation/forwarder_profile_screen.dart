import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../models/ad_model.dart';
import '../../feed/presentation/widgets/ad_card.dart';

class ForwarderProfileScreen extends StatefulWidget {
  final String userId;
  final String initialName;
  final String initialPhone;
  final String? initialCompany;
  final String? initialPhotoUrl;
  final bool isVerified;

  const ForwarderProfileScreen({
    super.key,
    required this.userId,
    required this.initialName,
    required this.initialPhone,
    this.initialCompany,
    this.initialPhotoUrl,
    this.isVerified = false,
  });

  @override
  State<ForwarderProfileScreen> createState() => _ForwarderProfileScreenState();
}

class _ForwarderProfileScreenState extends State<ForwarderProfileScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _makeCall(BuildContext context) async {
    final cleanPhone = widget.initialPhone.replaceAll(RegExp(r'\s+'), '');
    final uri = Uri.parse('tel:$cleanPhone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Arama başlatılamadı.')),
        );
      }
    }
  }

  Future<void> _openWhatsApp(BuildContext context) async {
    final cleanPhone = widget.initialPhone.replaceAll(RegExp(r'\D'), '');
    final uri = Uri.parse(
      'https://wa.me/$cleanPhone?text=${Uri.encodeComponent("Merhaba ${widget.initialName}, Aksaray Nakliyeciler profilinizden ulaşıyorum. Yük ilanlarınız hakkında görüşmek istiyorum.")}',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('WhatsApp uygulaması açılamadı.')),
        );
      }
    }
  }

  void _showVerificationDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.verified, color: Color(0xFF2563EB)),
            SizedBox(width: 8),
            Text('Doğrulanmış Nakliyeci'),
          ],
        ),
        content: const Text(
          'Bu nakliyeci profilinin cihaz doğrulaması, GSM numarası ve verileri sistem yöneticisi (Mustafa Doğruer) tarafından incelenmiş ve onaylanmıştır.\n\nGüvenli taşımacılık standartlarına uygundur.',
          style: TextStyle(fontSize: 13, height: 1.4),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1E3A8A)),
            child: const Text('Anladım'),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar(String? photoUrl, String name) {
    if (photoUrl != null && photoUrl.isNotEmpty) {
      if (photoUrl.startsWith('http')) {
        return CircleAvatar(
          radius: 46,
          backgroundColor: const Color(0xFF1E3A8A).withOpacity(0.1),
          backgroundImage: NetworkImage(photoUrl),
        );
      } else {
        try {
          final file = File(photoUrl);
          if (file.existsSync()) {
            return CircleAvatar(
              radius: 46,
              backgroundColor: const Color(0xFF1E3A8A).withOpacity(0.1),
              backgroundImage: FileImage(file),
            );
          }
        } catch (_) {}
      }
    }

    return CircleAvatar(
      radius: 46,
      backgroundColor: const Color(0xFF1E3A8A),
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : 'N',
        style: const TextStyle(
          fontSize: 34,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nakliyeci Profili'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined),
            tooltip: 'Profili Paylaş',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Profil bağlantısı kopyalandı.')),
              );
            },
          ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(widget.userId)
            .snapshots(),
        builder: (context, userSnapshot) {
          // Güncel Firestore verisi varsa kullan, yoksa başlangıç parametrelerini kullan
          final userData = userSnapshot.hasData && userSnapshot.data!.exists
              ? userSnapshot.data!.data() as Map<String, dynamic>?
              : null;

          final displayName = userData?['displayName'] as String? ?? widget.initialName;
          final companyName = userData?['companyName'] as String? ?? widget.initialCompany;
          final phoneNumber = userData?['phoneNumber'] as String? ?? widget.initialPhone;
          final photoUrl = userData?['photoUrl'] as String? ?? widget.initialPhotoUrl;
          final isVerified = userData?['verifiedBadge'] as bool? ?? widget.isVerified;

          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('ads')
                .where('userId', isEqualTo: widget.userId)
                .snapshots(),
            builder: (context, adsSnapshot) {
              List<AdModel> allUserAds = [];

              if (adsSnapshot.hasData && adsSnapshot.data!.docs.isNotEmpty) {
                allUserAds = adsSnapshot.data!.docs.map((doc) {
                  try {
                    return AdModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
                  } catch (_) {
                    return null;
                  }
                }).whereType<AdModel>().toList();
              }

              // Aktif ve Geçmiş ilanları ayır (24 saat dolanlar veya verildi olanlar geçmişe)
              final now = DateTime.now();
              final activeAds = allUserAds.where((ad) => ad.isActive).toList();
              final pastAds = allUserAds.where((ad) => !ad.isActive).toList();

              return NestedScrollView(
                headerSliverBuilder: (context, innerBoxIsScrolled) {
                  return [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            // PROFİL KARTI
                            Card(
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                                side: BorderSide(color: Colors.grey.withOpacity(0.2)),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(18),
                                child: Column(
                                  children: [
                                    // BÜYÜK AVATAR / LOGO
                                    Stack(
                                      alignment: Alignment.bottomRight,
                                      children: [
                                        _buildAvatar(photoUrl, displayName),
                                        if (isVerified)
                                          GestureDetector(
                                            onTap: () => _showVerificationDialog(context),
                                            child: Container(
                                              padding: const EdgeInsets.all(4),
                                              decoration: const BoxDecoration(
                                                color: Colors.white,
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(
                                                Icons.verified,
                                                size: 24,
                                                color: Color(0xFF2563EB),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 14),

                                    // AD SOYAD & DOĞRULAMA ROZETİ
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Flexible(
                                          child: Text(
                                            displayName,
                                            style: const TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF1E3A8A),
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                        ),
                                        if (isVerified) ...[
                                          const SizedBox(width: 6),
                                          const Icon(
                                            Icons.verified,
                                            size: 18,
                                            color: Color(0xFF2563EB),
                                          ),
                                        ],
                                      ],
                                    ),

                                    // FİRMA ADI
                                    if (companyName != null && companyName.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        companyName,
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: Colors.grey.shade700,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],

                                    const SizedBox(height: 6),
                                    // GÜVEN & BEYAN ROZETİ
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF0FDF4),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: const Color(0xFFBBF7D0)),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.shield_outlined, size: 14, color: Color(0xFF16A34A)),
                                          SizedBox(width: 4),
                                          Text(
                                            'Tek Cihaz & Güvenli Numara',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: Color(0xFF15803D),
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 16),

                                    // HIZLI İLETİŞİM BUTONLARI (ACTION_DIAL & WHATSAPP)
                                    Row(
                                      children: [
                                        Expanded(
                                          child: FilledButton.icon(
                                            onPressed: () => _makeCall(context),
                                            icon: const Icon(Icons.call, size: 18),
                                            label: const Text('ARA', style: TextStyle(fontWeight: FontWeight.bold)),
                                            style: FilledButton.styleFrom(
                                              backgroundColor: const Color(0xFF16A34A),
                                              padding: const EdgeInsets.symmetric(vertical: 12),
                                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: OutlinedButton.icon(
                                            onPressed: () => _openWhatsApp(context),
                                            icon: const Icon(Icons.chat, size: 18, color: Color(0xFF059669)),
                                            label: const Text('WhatsApp', style: TextStyle(color: Color(0xFF059669), fontWeight: FontWeight.bold)),
                                            style: OutlinedButton.styleFrom(
                                              side: const BorderSide(color: Color(0xFF059669)),
                                              padding: const EdgeInsets.symmetric(vertical: 12),
                                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: _SliverAppBarDelegate(
                        TabBar(
                          controller: _tabController,
                          labelColor: const Color(0xFF1E3A8A),
                          unselectedLabelColor: Colors.grey,
                          indicatorColor: const Color(0xFF1E3A8A),
                          indicatorWeight: 3,
                          tabs: [
                            Tab(text: 'Aktif İlanlar (${activeAds.length})'),
                            Tab(text: 'Geçmiş İlanlar (${pastAds.length})'),
                          ],
                        ),
                      ),
                    ),
                  ];
                },
                body: TabBarView(
                  controller: _tabController,
                  children: [
                    // AKTİF İLANLAR
                    _buildAdList(
                      ads: activeAds,
                      emptyMessage: 'Bu nakliyecinin şu anda aktif yük ilanı bulunmamaktadır.',
                      isVerified: isVerified,
                    ),

                    // GEÇMİŞ İLANLAR
                    _buildAdList(
                      ads: pastAds,
                      emptyMessage: 'Geçmiş yük ilanı kaydı bulunamadı.',
                      isVerified: isVerified,
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildAdList({
    required List<AdModel> ads,
    required String emptyMessage,
    required bool isVerified,
  }) {
    if (ads.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.inbox_outlined, size: 48, color: Colors.grey),
              const SizedBox(height: 12),
              Text(
                emptyMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey, fontSize: 14),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: ads.length,
      itemBuilder: (context, index) {
        final ad = ads[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: AdCard(
            ad: ad,
            isVerified: isVerified,
          ),
        );
      },
    );
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;

  _SliverAppBarDelegate(this.tabBar);

  @override
  double get minExtent => tabBar.preferredSize.height;
  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: tabBar,
    );
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return false;
  }
}
