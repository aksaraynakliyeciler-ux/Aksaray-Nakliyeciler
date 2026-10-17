import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum UserRole {
  trucker, // Tırcı / Kamyon Şoförü
  transporter, // Nakliyeci / Yük Veren
}

class RoleSelectionScreen extends StatelessWidget {
  final Function(UserRole role) onRoleSelected;

  const RoleSelectionScreen({
    super.key,
    required this.onRoleSelected,
  });

  static const String prefKey = 'user_selected_role';

  Future<void> _selectRole(BuildContext context, UserRole role) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(prefKey, role == UserRole.trucker ? 'trucker' : 'transporter');
    } catch (_) {}
    onRoleSelected(role);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 16),
              // Yasal Bağımsızlık Bilgilendirme Rozeti
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.gavel, size: 16, color: Color(0xFFDC2626)),
                      SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Bağımsız Özel Platformdur (Resmî Kurum Değildir)',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF991B1B),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Başlık ve Karşılama
              const Text(
                'Aksaray Nakliyeciler',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E3A8A),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              const Text(
                'Lütfen platformu kullanma amacınızı seçiniz.\nBu seçimi dilediğiniz an ayarlardan değiştirebilirsiniz.',
                style: TextStyle(
                  fontSize: 13.5,
                  color: Color(0xFF64748B),
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 36),

              // SEÇENEK 1: Ben Tırcı / Şoförüm
              Expanded(
                child: _buildRoleCard(
                  context: context,
                  title: 'Ben Tırcı / Şoförüm',
                  subtitle: 'Aksaray ve çevresinde yük arıyorum, dönüş yükü bulmak ve hat/mazot hesabı yapmak istiyorum.',
                  icon: Icons.local_shipping,
                  badge: 'Şoför & Araç Sahibi',
                  badgeColor: const Color(0xFF1E3A8A),
                  accentColor: const Color(0xFF2563EB),
                  onTap: () => _selectRole(context, UserRole.trucker),
                ),
              ),
              const SizedBox(height: 16),

              // SEÇENEK 2: Ben Nakliyeciyim
              Expanded(
                child: _buildRoleCard(
                  context: context,
                  title: 'Ben Nakliyeciyim',
                  subtitle: 'Yük ilanım var, tır veya kamyon arıyorum. Sesli veya serbest metinle formsuz ilan paylaşmak istiyorum.',
                  icon: Icons.assignment_outlined,
                  badge: 'Yük Veren & Yazıhane',
                  badgeColor: const Color(0xFFD97706),
                  accentColor: const Color(0xFFF59E0B),
                  onTap: () => _selectRole(context, UserRole.transporter),
                ),
              ),
              const SizedBox(height: 20),

              // Alt Bilgi
              const Center(
                child: Text(
                  'Aksaray Nakliyeciler v1.0.0 • Destek: aksaraynakliyeciler@gmail.com',
                  style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRoleCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required String badge,
    required Color badgeColor,
    required Color accentColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      elevation: 2,
      shadowColor: Colors.black12,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        splashColor: accentColor.withOpacity(0.1),
        highlightColor: accentColor.withOpacity(0.05),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0), width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: accentColor.withOpacity(0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 30, color: accentColor),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: badgeColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      badge,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: badgeColor,
                      ),
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF64748B),
                      height: 1.35,
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    'Giriş Yap',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: accentColor,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.arrow_forward_rounded, size: 16, color: accentColor),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
