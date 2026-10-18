import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../models/ad_model.dart';
import '../../profile/forwarder_profile_screen.dart';

class AdCard extends StatelessWidget {
  final AdModel ad;
  final bool isVerified;
  final VoidCallback? onReport;
  final VoidCallback? onBlock;
  final VoidCallback? onProfileTap;

  AdModel get listing => ad;

  const AdCard({
    super.key,
    required this.ad,
    this.isVerified = false,
    this.onReport,
    this.onBlock,
    this.onProfileTap,
  });

  Future<void> _makeCall(BuildContext context) async {
    final uri = Uri.parse('tel:${ad.authorPhone}');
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
    final cleanPhone = ad.authorPhone.replaceAll(RegExp(r'\D'), '');
    final uri = Uri.parse(
      'https://wa.me/$cleanPhone?text=Merhaba,%20Aksaray%20Nakliyeciler%20ilanınız%20için%20yazıyorum:%20${Uri.encodeComponent(ad.origin + " - " + ad.destination)}',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('WhatsApp açılamadı.')),
        );
      }
    }
  }

  void _shareAd() {
    Share.share(
      '${ad.origin} → ${ad.destination}\n${ad.content}\nİletişim: ${ad.authorPhone}\n\nAksaray Nakliyeciler: https://aksaraynakliyeciler.web.app/ilan/${ad.id}',
      subject: 'Yük İlanı: ${ad.origin} - ${ad.destination}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPinned = ad.isPinned;
    final isGiven = ad.isGiven;

    return RepaintBoundary(
      child: Card(
      elevation: isPinned ? 3 : 1,
      color: isPinned
          ? theme.colorScheme.primaryContainer.withOpacity(0.15)
          : theme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: isPinned
            ? BorderSide(color: theme.colorScheme.primary, width: 1.5)
            : BorderSide(color: Colors.grey.withOpacity(0.2), width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ÜST BİLGİ ALANI: Profil, Rozet, Sabitlendi / Verildi Çipleri ve Menü
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: onProfileTap ??
                        () {
                          context.push(
                            '/forwarder-profile/${listing.userId}',
                            extra: {
                              'name': listing.authorName,
                              'phone': listing.authorPhone,
                              'company': listing.companyName,
                              'photoUrl': listing.authorPhotoUrl,
                              'isVerified': isVerified || listing.isAuthorVerified,
                            },
                          );
                        },
                    borderRadius: BorderRadius.circular(8),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: theme.colorScheme.primary.withOpacity(0.12),
                          backgroundImage: (ad.authorPhotoUrl != null && ad.authorPhotoUrl!.isNotEmpty && ad.authorPhotoUrl!.startsWith('http'))
                              ? NetworkImage(ad.authorPhotoUrl!)
                              : null,
                          onBackgroundImageError: (_, __) {},
                          child: (ad.authorPhotoUrl == null || ad.authorPhotoUrl!.isEmpty || !ad.authorPhotoUrl!.startsWith('http'))
                              ? Text(
                                  ad.authorName.isNotEmpty ? ad.authorName[0].toUpperCase() : 'N',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: theme.colorScheme.primary,
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      ad.authorName,
                                      style: theme.textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (isVerified || ad.isAuthorVerified) ...[
                                    const SizedBox(width: 4),
                                    const Icon(
                                      Icons.verified,
                                      size: 16,
                                      color: Color(0xFF2563EB), // Doğrulanmış mavi rozet
                                    ),
                                  ],
                                ],
                              ),
                              if (ad.companyName != null && ad.companyName!.isNotEmpty)
                                Text(
                                  ad.companyName!,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: Colors.grey.shade600,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (isPinned)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.push_pin, size: 12, color: Colors.white),
                        SizedBox(width: 3),
                        Text(
                          'SABİTLENDİ',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  )
                else if (isGiven)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDC2626),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'VERİLDİ',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert, size: 20),
                  onSelected: (value) {
                    if (value == 'report') onReport?.call();
                    if (value == 'block') onBlock?.call();
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'report',
                      child: Row(
                        children: [
                          Icon(Icons.flag_outlined, size: 18, color: Colors.red),
                          SizedBox(width: 8),
                          Text('Şikayet Et'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'block',
                      child: Row(
                        children: [
                          Icon(Icons.block, size: 18),
                          SizedBox(width: 8),
                          Text('Bu İlanı / Kişiyi Gizle'),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),

            // ROTA ETİKETİ
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.navigation, size: 14, color: theme.colorScheme.primary),
                  const SizedBox(width: 6),
                  Text(
                    '${ad.origin}  ➔  ${ad.destination}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // İLAN METNİ
            Text(
              ad.content,
              style: theme.textTheme.bodyMedium?.copyWith(
                height: 1.4,
                fontSize: 14.5,
              ),
            ),
            const SizedBox(height: 12),

            // SÜRE BİLGİSİ (24 saat geçerlilik)
            Row(
              children: [
                Icon(Icons.access_time, size: 13, color: Colors.grey.shade600),
                const SizedBox(width: 4),
                Text(
                  '24 Saat Yayında Kalır',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: Colors.grey.shade600,
                  ),
                ),
                const Spacer(),
                Text(
                  ad.authorPhone,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface.withOpacity(0.8),
                  ),
                ),
              ],
            ),
            const Divider(height: 20),

            // AKSİYON BUTONLARI (ARA, WHATSAPP, PAYLAŞ)
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: FilledButton.icon(
                    onPressed: isGiven ? null : () => _makeCall(context),
                    icon: const Icon(Icons.call, size: 18),
                    label: const Text('ARA'),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF16A34A), // Yeşil arama butonu
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: OutlinedButton.icon(
                    onPressed: isGiven ? null : () => _openWhatsApp(context),
                    icon: const Icon(Icons.chat_bubble_outline, size: 18),
                    label: const Text('WhatsApp'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF059669),
                      side: const BorderSide(color: Color(0xFF059669)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.outlined(
                  onPressed: _shareAd,
                  icon: const Icon(Icons.share_outlined, size: 18),
                  tooltip: 'İlanı Paylaş',
                  style: IconButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
}
