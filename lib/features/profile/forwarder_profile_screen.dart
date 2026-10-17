import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/ad_model.dart';
import '../feed/presentation/widgets/ad_card.dart';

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
    this.initialName = 'Nakliyeci',
    this.initialPhone = '',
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

  Future<void> _makeCall(String phone) async {
    final cleanPhone = phone.replaceAll(RegExp(r'\s+'), '');
    final uri = Uri.parse('tel:$cleanPhone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Arama başlatılamadı.')),
        );
      }
    }
  }

  Future<void> _openWhatsApp(String phone, String name) async {
    final cleanPhone = phone.replaceAll(RegExp(r'\D'), '');
    final uri = Uri.parse(
      'https://wa.me/$cleanPhone?text=${Uri.encodeComponent("Merhaba $name, Aksaray Nakliyeciler profilinizden ulaşıyorum. Yük ilanlarınız hakkında görüşmek istiyorum.")}',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('WhatsApp uygulaması açılamadı.')),
        );
      }
    }
  }

  Widget _buildAvatar(String? photoUrl, String name) {
    if (photoUrl != null && photoUrl.isNotEmpty) {
      if (photoUrl.startsWith('http')) {
        return CircleAvatar(
          radius: 52,
          backgroundColor: const Color(0xFF1E3A8A).withOpacity(0.12),
          backgroundImage: NetworkImage(photoUrl),
        );
      } else {
        try {
          final file = File(photoUrl);
          if (file.existsSync()) {
            return CircleAvatar(
              radius: 52,
              backgroundColor: const Color(0xFF1E3A8A).withOpacity(0.12),
              backgroundImage: FileImage(file),
            );
          }
        } catch (_) {}
      }
    }

    return CircleAvatar(
      radius: 52,
      backgroundColor: const Color(0xFF1E3A8A),
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : 'N',
        style: const TextStyle(
          fontSize: 38,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nakliyeci Profili'),
        centerTitle: true,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(widget.userId)
            .snapshots(),
        builder: (context, userSnapshot) {
          // Güncel Firestore kullanıcı verisi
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

              final activeAds = allUserAds.where((ad) => ad.isActive).toList();
              final pastAds = allUserAds.where((ad) => !ad.isActive).toList();

              return NestedScrollView(
                headerSliverBuilder: (context, innerBoxIsScrolled) {
                  return [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Card(
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: Colors.grey.withOpacity(0.2)),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              children: [
                                // BÜYÜK PROFİL FOTOĞRAFI & ROZET
                                Stack(
                                  alignment: Alignment.bottomRight,
                                  children: [
                                    _buildAvatar(photoUrl, displayName),
                                    if (isVerified)
                                      Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: const BoxDecoration(
                                          color: Colors.white,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.verified,
                                          size: 26,
                                          color: Color(0xFF2563EB),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 14),

                                // NAKLİYECİ ADI & ROZET
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        displayName,
                                        style: const TextStyle(
                                          fontSize: 21,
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
                                        size: 20,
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
                                      fontSize: 15,
                                      color: Colors.grey.shade700,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],

                                const SizedBox(height: 8),

                                // GÜVEN ROZETİ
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
                                        'Onaylı Nakliyeci & Güvenli Numara',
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

                                // HIZLI ARAMA VE WHATSAPP İLETİŞİM BUTONLARI
                                Row(
                                  children: [
                                    Expanded(
                                      child: FilledButton.icon(
                                        onPressed: () => _makeCall(phoneNumber),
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
                                        onPressed: () => _openWhatsApp(phoneNumber, displayName),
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
                      ),
                    ),
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: _ProfileTabBarDelegate(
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
                    _buildAdList(
                      ads: activeAds,
                      emptyMessage: 'Bu nakliyecinin şu an aktif yük ilanı bulunmamaktadır.',
                      isVerified: isVerified,
                    ),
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
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.all(14),
      itemCount: ads.length,
      itemBuilder: (context, index) {
        final ad = ads[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: AdCard(
            key: ValueKey(ad.id),
            ad: ad,
            isVerified: isVerified,
          ),
        );
      },
    );
  }
}

class _ProfileTabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;

  _ProfileTabBarDelegate(this.tabBar);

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
  bool shouldRebuild(_ProfileTabBarDelegate oldDelegate) => false;
}
