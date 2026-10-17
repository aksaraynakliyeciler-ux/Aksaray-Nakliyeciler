import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/normalization_utils.dart';
import '../services/firestore_ad_service.dart';
import '../../../core/utils/app_logger.dart';
import '../../../models/ad_model.dart';
import 'widgets/ad_card.dart';
import 'widgets/scam_warning_card.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/unfocus_scope.dart';
import '../../profile/forwarder_profile_screen.dart';
import '../../monetization/services/ad_frequency_manager.dart';

final adSearchQueryProvider = StateProvider<String>((ref) => '');
final selectedRegionFilterProvider = StateProvider<String>((ref) => 'Tümü');
final hiddenAdIdsProvider = StateProvider<Set<String>>((ref) => {});

class FeedScreen extends ConsumerStatefulWidget {
  const FeedScreen({super.key});

  @override
  ConsumerState<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends ConsumerState<FeedScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _showScamWarning = true;

  final List<String> _filters = [
    'Tümü',
    'Eskil',
    'Aksaray OSB',
    'Sultanhanı',
    'Ortaköy',
    'İstanbul',
    'İzmir',
    'Ankara',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showReportDialog(AdModel ad) {
    String selectedReason = 'Spam / Mükerrer İlan';
    final TextEditingController noteController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('İlanı Şikayet Et'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Bu ilanda uygunsuz bir durum tespit ettiyseniz lütfen sebebi seçiniz:',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: selectedReason,
                items: [
                  'Spam / Mükerrer İlan',
                  'Dolandırıcılık Şüphesi',
                  'Küfür / Hakaret İçeriği',
                  'Yanlış / Sahte Telefon Numarası',
                  'Daha Önce Taşınmış (Geçersiz Yük)',
                ].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                onChanged: (val) {
                  if (val != null) setDialogState(() => selectedReason = val);
                },
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteController,
                decoration: const InputDecoration(
                  labelText: 'Ek Açıklama (İsteğe bağlı)',
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('İptal'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Şikayetiniz moderasyon kuyruğuna iletildi.'),
                  ),
                );
              },
              child: const Text('Gönder'),
            ),
          ],
        ),
      ),
    );
  }

  void _blockAd(String adId) {
    ref.read(hiddenAdIdsProvider.notifier).update((state) => {...state, adId});
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('İlan listeden gizlendi.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final searchQuery = ref.watch(adSearchQueryProvider);
    final selectedFilter = ref.watch(selectedRegionFilterProvider);
    final hiddenIds = ref.watch(hiddenAdIdsProvider);

    return Scaffold(
      body: UnfocusScope(
        child: StreamBuilder<List<AdModel>>(
          stream: FirestoreAdService.instance.streamActiveAds(),
          builder: (context, snapshot) {
            final allAds = snapshot.data ?? [];
            final isLoading = snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData;
            final hasError = snapshot.hasError;

            // Filter list using normalizeTr for Turkish insensitive match
            final filteredAds = allAds.where((ad) {
              if (hiddenIds.contains(ad.id)) return false;

              final normalizedQuery = normalizeTr(searchQuery);
              final normalizedContent = normalizeTr(ad.content);
              final normalizedOrigin = normalizeTr(ad.origin);
              final normalizedDest = normalizeTr(ad.destination);
              final normalizedAuthor = normalizeTr(ad.authorName);

              final matchesQuery = normalizedQuery.isEmpty ||
                  normalizedContent.contains(normalizedQuery) ||
                  normalizedOrigin.contains(normalizedQuery) ||
                  normalizedDest.contains(normalizedQuery) ||
                  normalizedAuthor.contains(normalizedQuery);

              final matchesFilter = selectedFilter == 'Tümü' ||
                  normalizeTr(ad.origin).contains(normalizeTr(selectedFilter)) ||
                  normalizeTr(ad.destination).contains(normalizeTr(selectedFilter));

              return matchesQuery && matchesFilter;
            }).toList();

            return CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
              child: Column(
                children: [
                  // Search TextField
                  TextField(
                    controller: _searchController,
                    onChanged: (val) =>
                        ref.read(adSearchQueryProvider.notifier).state = val,
                    onSubmitted: (val) {
                      if (val.trim().isNotEmpty) {
                        AdFrequencyManager.instance.handleActionWithAd(
                          context: context,
                          module: AdModule.search,
                          onProceed: () {
                            ref.read(adSearchQueryProvider.notifier).state = val;
                          },
                        );
                      }
                    },
                    decoration: InputDecoration(
                      hintText: 'Şehir, ilçe, dorse veya yük ara (örn: Eskil, damper)...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                                ref.read(adSearchQueryProvider.notifier).state = '';
                                UnfocusScope.safeUnfocus(context);
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: theme.cardColor,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Filter Chips - Optimized with ListView.builder
                  SizedBox(
                    height: 38,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: _filters.length,
                      itemBuilder: (context, index) {
                        final filter = _filters[index];
                        final isSelected = selectedFilter == filter;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: FilterChip(
                            label: Text(filter),
                            selected: isSelected,
                            onSelected: (selected) {
                              UnfocusScope.safeUnfocus(context);
                              if (filter != 'Tümü') {
                                AdFrequencyManager.instance.handleActionWithAd(
                                  context: context,
                                  module: AdModule.search,
                                  onProceed: () {
                                    ref.read(selectedRegionFilterProvider.notifier).state = filter;
                                  },
                                );
                              } else {
                                ref.read(selectedRegionFilterProvider.notifier).state = filter;
                              }
                            },
                            selectedColor: theme.colorScheme.primary.withOpacity(0.15),
                            checkmarkColor: theme.colorScheme.primary,
                            labelStyle: TextStyle(
                              color: isSelected
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.onSurface,
                              fontWeight:
                                  isSelected ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  // Scam Warning Card
                  if (_showScamWarning) ...[
                    const SizedBox(height: 10),
                    ScamWarningCard(
                      onDismiss: () => setState(() => _showScamWarning = false),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Stream / Lazy Loading List
          if (isLoading)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: CircularProgressIndicator(color: Color(0xFF1E3A8A)),
              ),
            )
          else if (hasError)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    AppLogger.safeUserErrorMessage(snapshot.error),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.grey),
                  ),
                ),
              ),
            )
          else if (filteredAds.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.inbox_outlined, size: 48, color: Colors.grey),
                    SizedBox(height: 10),
                    Text(
                      'Kriterlere uygun aktif yük ilanı bulunamadı.',
                      style: TextStyle(color: Colors.grey, fontSize: 15),
                    ),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final ad = filteredAds[index];
                    final isVerified = ad.isAuthorVerified ||
                        ad.userId.contains('admin') ||
                        ad.isPinned;
                    return Padding(
                      key: ValueKey('feed_ad_${ad.id}'),
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AdCard(
                        ad: ad,
                        isVerified: isVerified,
                        onReport: () => _showReportDialog(ad),
                        onBlock: () => _blockAd(ad.id),
                        onProfileTap: () {
                          context.push(
                            '/forwarder-profile/${ad.userId}',
                            extra: {
                              'name': ad.authorName,
                              'phone': ad.authorPhone,
                              'company': ad.companyName,
                              'photoUrl': ad.authorPhotoUrl,
                              'isVerified': isVerified,
                            },
                          );
                        },
                      ),
                    );
                  },
                  childCount: filteredAds.length,
                ),
              ),
            ),
        ],
      );
    },
  ),
);
}
}
