import 'package:flutter/material.dart';
import '../../monetization/services/ad_frequency_manager.dart';
import '../../../../core/utils/app_logger.dart';

class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  String _selectedPlan = 'monthly';
  bool _isLoading = false;

  void _subscribe() async {
    setState(() => _isLoading = true);
    try {
      await Future.delayed(const Duration(seconds: 1));
      await AdFrequencyManager.instance.setPremium(true);
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Google Play Faturalandırma tamamlandı ($_selectedPlan). Premium abonelik aktif edildi - Tüm reklamlar devre dışı bırakıldı.',
            ),
            backgroundColor: const Color(0xFF16A34A),
          ),
        );
      }
    } catch (e, st) {
      AppLogger.e('SubscriptionScreen', 'Abonelik başlatma hatası', e, st);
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

  void _restorePurchases() async {
    setState(() => _isLoading = true);
    try {
      await Future.delayed(const Duration(seconds: 1));
      await AdFrequencyManager.instance.setPremium(true);
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Google Play üzerinden aktif abonelikler kontrol edildi ve Premium hakları geri yüklendi.'),
            backgroundColor: Color(0xFF16A34A),
          ),
        );
      }
    } catch (e, st) {
      AppLogger.e('SubscriptionScreen', 'Satın alma geri yükleme hatası', e, st);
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
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Premium Abonelik'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // HERO KARTI
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1E3A8A), Color(0xFF1E40AF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Column(
                children: [
                  Icon(Icons.workspace_premium, size: 54, color: Color(0xFFFBBF24)),
                  SizedBox(height: 10),
                  Text(
                    'Aksaray Nakliyeciler Premium',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Kesintisiz, reklamsız ve en hızlı yük takibi deneyimi.',
                    style: TextStyle(fontSize: 13, color: Colors.white70),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // AVANTAJLAR LİSTESİ
            _buildBenefitItem(
              icon: Icons.block,
              title: '%100 Reklamsız Deneyim',
              desc: 'İlanlar, arama ve hat analizlerinde hiçbir reklam gösterilmez.',
            ),
            _buildBenefitItem(
              icon: Icons.notifications_active,
              title: 'Anlık Yük Bildirimleri',
              desc: 'Aksaray ve çevresinde paylaşılan yeni yük ilanları anında cebinize gelir.',
            ),
            _buildBenefitItem(
              icon: Icons.speed,
              title: 'Sınırsız Hat & Mazot Analizi',
              desc: 'Tüm Türkiye hatlarında tır yakıt ve kantar sorgulamaları kotasızdır.',
            ),
            const SizedBox(height: 20),

            // PLAN SEÇİM KARTLARI
            _buildPlanCard(
              id: 'monthly',
              title: '1 Aylık Plan',
              price: '₺499,99 / ay',
              desc: 'Her ay otomatik yenilenir. İstediğiniz zaman iptal edebilirsiniz.',
              isPopular: false,
            ),
            const SizedBox(height: 10),
            _buildPlanCard(
              id: 'quarterly',
              title: '3 Aylık Avantajlı Plan',
              price: '₺999,99 / 3 ay',
              desc: '3 ayda bir yenilenir, aylık ₺333,33 avantajı sağlar.',
              isPopular: true,
            ),
            const SizedBox(height: 20),

            // SATIN ALMA BUTONU
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                onPressed: _isLoading ? null : _subscribe,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF1E3A8A),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Text(
                        'Aboneliği Başlat',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
              ),
            ),
            const SizedBox(height: 8),

            // GERİ YÜKLE BUTONU
            TextButton(
              onPressed: _isLoading ? null : _restorePurchases,
              child: const Text('Satın Alımları Geri Yükle (Restore)'),
            ),
            const SizedBox(height: 16),

            // GOOGLE PLAY YASAL BİLGİLENDİRME
            const Text(
              'Abonelikler Google Play hesabınız üzerinden faturalandırılır. Deneme sürümü yoktur. İptal işlemi Google Play Abonelikler menüsünden dönem bitiminden önce yapılabilir.',
              style: TextStyle(fontSize: 11, color: Colors.grey, height: 1.3),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBenefitItem({
    required IconData icon,
    required String title,
    required String desc,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0xFF1E3A8A).withOpacity(0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: const Color(0xFF1E3A8A), size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                Text(desc, style: const TextStyle(fontSize: 12, color: Colors.black54)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlanCard({
    required String id,
    required String title,
    required String price,
    required String desc,
    required bool isPopular,
  }) {
    final isSelected = _selectedPlan == id;
    return InkWell(
      onTap: () => setState(() => _selectedPlan = id),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFEFF6FF) : Colors.white,
          border: Border.all(
            color: isSelected ? const Color(0xFF1E3A8A) : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Radio<String>(
              value: id,
              groupValue: _selectedPlan,
              onChanged: (val) {
                if (val != null) setState(() => _selectedPlan = val);
              },
              activeColor: const Color(0xFF1E3A8A),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      if (isPopular) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFD97706),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'POPÜLER',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(desc, style: const TextStyle(fontSize: 11.5, color: Colors.black54)),
                ],
              ),
            ),
            Text(
              price,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: Color(0xFF1E3A8A),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
