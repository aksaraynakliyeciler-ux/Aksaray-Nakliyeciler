import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/utils/turkish_input_formatters.dart';
import '../../account_deletion/presentation/account_deletion_dialog.dart';
import 'package:go_router/go_router.dart';
import '../../profile/forwarder_profile_screen.dart';
import '../../profile/profile_image_service.dart';
import '../../profile/profile_screen.dart';
import '../../admin/admin_panel_screen.dart';
import '../../admin/presentation/admin_login_screen.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  final VoidCallback? onAccountDeleted;

  const SettingsScreen({super.key, this.onAccountDeleted});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  String _displayName = 'Kullanıcı';
  String _companyName = '';
  String _phone = '';
  String _userId = '';
  String? _avatarUrl;
  bool _isUploadingAvatar = false;

  String _userRole = 'transporter';
  int _adminTapCount = 0;
  DateTime? _lastAdminTapTime;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    final prefs = await SharedPreferences.getInstance();
    _userId = prefs.getString('user_id') ?? '';
    final cachedAvatar = _userId.isNotEmpty
        ? await ProfileImageService.getCachedAvatar(_userId)
        : null;
    final savedRole = prefs.getString('user_selected_role') ?? 'transporter';
    if (mounted) {
      setState(() {
        _userRole = savedRole;
        _displayName = prefs.getString('user_name') ?? 'Kullanıcı';
        _companyName = prefs.getString('user_company') ?? '';
        _phone = prefs.getString('user_phone') ?? '';
        _avatarUrl = cachedAvatar;
      });
    }
  }

  void _showEditProfileDialog() {
    final nameController = TextEditingController(text: _displayName == 'Kullanıcı' ? '' : _displayName);
    final companyController = TextEditingController(text: _companyName);
    final phoneController = TextEditingController(text: _phone);
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.edit_note, color: Color(0xFF1E3A8A)),
              SizedBox(width: 8),
              Text('Nakliyeci Profilini Düzenle', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  inputFormatters: [TurkishTextInputFormatter.textWithPunctuation],
                  decoration: const InputDecoration(
                    labelText: 'Ad Soyad / Yetkili Kişi *',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: companyController,
                  inputFormatters: [TurkishTextInputFormatter.textWithPunctuation],
                  decoration: const InputDecoration(
                    labelText: 'Firma / Yazıhane Ünvanı',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [TurkishTextInputFormatter.phone],
                  decoration: const InputDecoration(
                    labelText: 'İletişim GSM Numarası *',
                    hintText: '05XXXXXXXXX',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(ctx),
              child: const Text('Vazgeç'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1E3A8A)),
              onPressed: isSaving
                  ? null
                  : () async {
                      final newName = nameController.text.trim();
                      final newCompany = companyController.text.trim();
                      final newPhone = phoneController.text.trim();

                      if (newName.isEmpty || newPhone.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Lütfen ad soyad ve telefon numaranızı giriniz.')),
                        );
                        return;
                      }

                      setDialogState(() => isSaving = true);
                      try {
                        final prefs = await SharedPreferences.getInstance();
                        await prefs.setString('user_name', newName);
                        await prefs.setString('user_company', newCompany);
                        await prefs.setString('user_phone', newPhone);

                        // user_id yoksa kalıcı oluştur
                        var uid = prefs.getString('user_id');
                        if (uid == null || uid.isEmpty) {
                          uid = 'user_${DateTime.now().millisecondsSinceEpoch}';
                          await prefs.setString('user_id', uid);
                        }

                        if (mounted) {
                          setState(() {
                            _displayName = newName;
                            _companyName = newCompany;
                            _phone = newPhone;
                            _userId = uid!;
                          });
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Profil bilgileriniz güncellendi.'),
                              backgroundColor: Color(0xFF16A34A),
                            ),
                          );
                        }
                      } catch (e) {
                        setDialogState(() => isSaving = false);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Profil güncellenirken hata oluştu.')),
                          );
                        }
                      }
                    },
              child: isSaving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickAvatar(ImageSource source) async {
    Navigator.pop(context); // Close bottom sheet

    // Şeffaf Rıza (Rationale) ve İzin Kontrolü (Android 13+ / iOS uyumlu)
    final bool hasPermission = await ProfileImageService.requestPermissionWithRationale(
      context: context,
      source: source,
    );
    if (!hasPermission) return;

    if (!mounted) return;
    setState(() => _isUploadingAvatar = true);

    final uploadedUrl = await ProfileImageService.pickAndUploadAvatar(
      userId: _userId,
      source: source,
    );

    if (mounted) {
      setState(() {
        _isUploadingAvatar = false;
        if (uploadedUrl != null) {
          _avatarUrl = uploadedUrl;
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(uploadedUrl != null
              ? 'Profil fotoğrafınız başarıyla Firebase Storage üzerine kaydedildi.'
              : 'Fotoğraf seçimi iptal edildi veya yüklenemedi.'),
          backgroundColor: uploadedUrl != null ? const Color(0xFF16A34A) : Colors.grey.shade700,
        ),
      );
    }
  }

  void _showImagePickerSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Profil Fotoğrafı / Kurumsal Logo',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              const Text(
                'Google Play standartlarına uygun zero-permission görsel seçici:',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFEFF6FF),
                  child: Icon(Icons.photo_library_outlined, color: Color(0xFF1E3A8A)),
                ),
                title: const Text('Galeriden Seç'),
                subtitle: const Text('Cihazınızdaki fotoğraflardan veya şirket logonuzdan seçin'),
                onTap: () => _pickAvatar(ImageSource.gallery),
              ),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFEFF6FF),
                  child: Icon(Icons.camera_alt_outlined, color: Color(0xFF1E3A8A)),
                ),
                title: const Text('Kameradan Çek'),
                subtitle: const Text('Anlık yeni fotoğraf çekin'),
                onTap: () => _pickAvatar(ImageSource.camera),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openPublicProfilePreview() {
    context.push(
      '/forwarder-profile/$_userId',
      extra: {
        'name': _displayName,
        'phone': _phone,
        'company': _companyName,
        'photoUrl': _avatarUrl,
        'isVerified': true,
      },
    );
  }

  Future<void> _sendSupportEmail(BuildContext context) async {
    final uri = Uri.parse(
      'mailto:aksaraynakliyeciler@gmail.com?subject=Aksaray%20Nakliyeciler%20Destek%20Talebi',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('E-posta istemcisi bulunamadı: aksaraynakliyeciler@gmail.com'),
          ),
        );
      }
    }
  }

  void _showKvkkModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.8,
        maxChildSize: 0.95,
        minChildSize: 0.5,
        expand: false,
        builder: (context, scrollController) => Padding(
          padding: const EdgeInsets.all(20),
          child: ListView(
            controller: scrollController,
            children: const [
              Text(
                'KVKK Aydınlatma ve Veri Güvenliği Metni',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A)),
              ),
              SizedBox(height: 12),
              Text(
                '6698 sayılı Kişisel Verilerin Korunması Kanunu ("KVKK") ve Google Play Store Kullanıcı Verileri Politikası uyarınca, Aksaray Nakliyeciler dijital platformu bağımsız bir aracılık hizmetidir.\n\n'
                '1. Toplanan Veriler:\n'
                'Kayıt olan nakliyecilerin ad-soyadı, firma unvanı, GSM telefon numarası ve isteğe bağlı kurumsal logo/profil fotoğrafı. Tırcı şoförler için herhangi bir hesap açma veya kişisel veri kaydetme zorunluluğu yoktur.\n\n'
                '2. Veri Güvenliği ve Sunucu Konumu:\n'
                'Verileriniz Google Cloud Platform / Firebase altyapısının Avrupa Birliği sınırları içerisindeki "europe-west1" (Belçika) yüksek güvenlikli sunucularında şifrelenmiş olarak barındırılır.\n\n'
                '3. İzinler ve Şeffaflık:\n'
                'Uygulama arka planda kesinlikle konum takip etmez. Konum izni sadece rota hesaplamada kalkış noktası tespiti için anlık kullanılır. Mikrofon izni yalnızca sesle ilan metni yazdırmak içindir.\n\n'
                '4. Google Play Hesap Silme Hakkı:\n'
                'Kullanıcılar diledikleri her an Ayarlar menüsünden "Hesabımı ve Tüm Verilerimi Sil" seçeneğini kullanarak profilini, telefon numarasını, fotoğraflarını ve yayınladığı tüm ilanları sunucudan kalıcı olarak sildirebilir.',
                style: TextStyle(fontSize: 13.5, height: 1.45),
              ),
              SizedBox(height: 16),
              Text(
                'Yasal Uyarı: Bu platform bağımsız özel bir girişim olup hiçbir kamu kurumu, belediye veya esnaf odasına bağlı değildir.',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.red),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showTermsModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        minChildSize: 0.5,
        expand: false,
        builder: (context, scrollController) => Padding(
          padding: const EdgeInsets.all(20),
          child: ListView(
            controller: scrollController,
            children: const [
              Text(
                'Kullanım Koşulları & Taahhütname',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A)),
              ),
              SizedBox(height: 12),
              Text(
                '1. Aksaray Nakliyeciler yük ilanlarının paylaşıldığı bir aracı bilgi platformudur.\n'
                '2. Platform yük taşıma sözleşmelerine veya navlun/komisyon ödemelerine taraf değildir.\n'
                '3. Gerçek dışı ilan paylaşımı, küfür, dolandırıcılık veya sahte numara kullanımı kesinlikle yasaktır; tespit edilen hesaplar derhal kapatılır ve yasal mercilere bildirilir.\n'
                '4. Yük ilanları 24 saat sonra sistem tarafından otomatik olarak arşivlenir.\n'
                '5. Tek Numara / Tek Cihaz İlkesi: Bir telefon numarası aynı anda yalnızca tek bir cihazda aktif olabilir. Cihaz değişikliğinde sistem devralma onayı gerektirir.',
                style: TextStyle(fontSize: 13.5, height: 1.45),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPermissionsInfoModal(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.security, color: Color(0xFF1E3A8A)),
            SizedBox(width: 8),
            Text('İzin Beyanları & Şeffaflık', style: TextStyle(fontSize: 16)),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Google Play Store Uyumlu İzin Kullanım Beyanı:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1E3A8A)),
              ),
              SizedBox(height: 10),
              Text(
                '• Fotoğraf / Galeri Seçimi:\n'
                'Android Photo Picker ile sıfır izinle (zero-permission) çalışır; cihazınızdaki tüm dosyalara erişim talep etmez.\n\n'
                '• Konum İzni (ACCESS_FINE_LOCATION):\n'
                'Rota ve mazot hesaplama modülünde mevcut kalkış konumunuzu otomatik seçebilmeniz için sadece anlık olarak kullanılır. Arka planda asla çalışmaz.\n\n'
                '• Mikrofon İzni (RECORD_AUDIO):\n'
                'İlan girerken sesle metin yazdırma (Speech-to-Text) için kullanılır. Sesler kaydedilmez.\n\n'
                '• Bildirim İzni (POST_NOTIFICATIONS):\n'
                'Yeni yük bildirimleri ve yönetici onay bildirimleri için Android 13+ sistem bildirimidir.\n\n'
                '• Yasaklı İzinler:\n'
                'Uygulama asla CALL_PHONE, SMS, Kişiler veya Geniş Depolama izni İSTEMEZ. Aramalar sistem arama ekranı (ACTION_DIAL) üzerinden güvenle açılır.',
                style: TextStyle(fontSize: 12.5, height: 1.4),
              ),
            ],
          ),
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

  Widget _buildProfileAvatar() {
    ImageProvider? imageProvider;
    if (_avatarUrl != null && _avatarUrl!.isNotEmpty) {
      if (_avatarUrl!.startsWith('http')) {
        imageProvider = NetworkImage(_avatarUrl!);
      } else if (File(_avatarUrl!).existsSync()) {
        imageProvider = FileImage(File(_avatarUrl!));
      }
    }

    return Stack(
      children: [
        CircleAvatar(
          radius: 38,
          backgroundColor: const Color(0xFF1E3A8A).withOpacity(0.12),
          backgroundImage: imageProvider,
          child: imageProvider == null
              ? Text(
                  _displayName.isNotEmpty ? _displayName[0].toUpperCase() : 'N',
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A)),
                )
              : null,
        ),
        Positioned(
          bottom: 0,
          right: 0,
          child: GestureDetector(
            onTap: _showImagePickerSheet,
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: const BoxDecoration(
                color: Color(0xFF1E3A8A),
                shape: BoxShape.circle,
              ),
              child: _isUploadingAvatar
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : const Icon(Icons.camera_alt, size: 14, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ayarlar & Profil'),
      ),
      body: ListView(
        children: [
          // YASAL UYARI BİLGİLENDİRMESİ
          Container(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: const Row(
              children: [
                Icon(Icons.gavel, color: Color(0xFFDC2626)),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Resmî bir kurumla veya devlet daireleriyle hiçbir ilgisi yoktur, bağımsız özel bir platformdur.',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF991B1B)),
                  ),
                ),
              ],
            ),
          ),

          // 1. NAKLİYECİ PROFİL KARTI VE FOTOĞRAF YÖNETİMİ (Tırcıların profili olmadığı için sadece nakliyecide gösterilir)
          if (_userRole != 'trucker') ...[
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      _buildProfileAvatar(),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    _displayName,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF1E3A8A),
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(Icons.verified, size: 16, color: Color(0xFF2563EB)),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _companyName,
                              style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _phone,
                              style: const TextStyle(fontSize: 12, color: Color(0xFF16A34A), fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: _showEditProfileDialog,
                        icon: const Icon(Icons.edit_outlined, size: 20, color: Color(0xFF1E3A8A)),
                        tooltip: 'Profil Bilgilerini Düzenle',
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Divider(),
                  const SizedBox(height: 8),

                  // FOTOĞRAF YÜKLE VE HALKA AÇIK PROFİLİ İNCELE BUTONLARI
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _showImagePickerSheet,
                          icon: const Icon(Icons.add_a_photo_outlined, size: 16),
                          label: const Text('Fotoğraf Değiştir', style: TextStyle(fontSize: 12)),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _openPublicProfilePreview,
                          icon: const Icon(Icons.visibility_outlined, size: 16),
                          label: const Text('Profilimi İncele', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF1E3A8A),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ] else ...[
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: Color(0xFFEFF6FF),
                    child: Icon(Icons.local_shipping, color: Color(0xFF1E3A8A)),
                  ),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Şoför / Tırcı Serbest Erişim Modu',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E3A8A),
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Tırcı şoförler için profil oluşturma ve profil fotoğrafı gerekmez. Yük ilanlarını doğrudan inceleyebilirsiniz.',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],

          // TEMA AYARI
          SwitchListTile(
            secondary: const Icon(Icons.dark_mode_outlined),
            title: const Text('Koyu Tema'),
            subtitle: const Text('Gece sürüşleri için göz yormayan arayüz'),
            value: themeMode == ThemeMode.dark,
            onChanged: (val) {
              ref.read(themeModeProvider.notifier).toggleTheme();
            },
          ),
          const Divider(),

          // İZİNLER & GİZLİLİK YÖNETİMİ (GOOGLE PLAY POLİTİKASI)
          ListTile(
            leading: const Icon(Icons.verified_user_outlined, color: Color(0xFF16A34A)),
            title: const Text('İzin & Gizlilik Beyanları (Google Play)'),
            subtitle: const Text('Konum, mikrofon, kamera ve bildirim izinleri şeffaf açıklaması'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showPermissionsInfoModal(context),
          ),
          const Divider(),

          // İLETİŞİM & DESTEK (aksaraynakliyeciler@gmail.com)
          ListTile(
            leading: const Icon(Icons.email_outlined, color: Color(0xFF1E3A8A)),
            title: const Text('Resmi İletişim & Destek'),
            subtitle: const Text('aksaraynakliyeciler@gmail.com'),
            trailing: const Icon(Icons.open_in_new, size: 18),
            onTap: () => _sendSupportEmail(context),
          ),
          const Divider(),

          // YASAL SAYFALAR
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('KVKK Aydınlatma Metni'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showKvkkModal(context),
          ),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: const Text('Kullanım Koşulları'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showTermsModal(context),
          ),
          const Divider(),

          // GOOGLE PLAY HESAP VE TÜM VERİLERİ SİLME
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: OutlinedButton.icon(
              icon: const Icon(Icons.delete_forever, color: Colors.red),
              label: const Text(
                'Hesabımı ve Tüm Verilerimi Sil (Google Play)',
                style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.red),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (ctx) => AccountDeletionDialog(
                    onDeleted: () {
                      widget.onAccountDeleted?.call();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Hesabınız, fotoğraflarınız ve tüm verileriniz sunucudan kalıcı olarak silindi.'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),

          // SÜRÜM BİLGİSİ (3 TIKLAMA İLE GİZLİ YÖNETİCİ GİRİŞİ)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    final now = DateTime.now();
                    if (_lastAdminTapTime == null ||
                        now.difference(_lastAdminTapTime!) > const Duration(seconds: 2)) {
                      _adminTapCount = 1;
                    } else {
                      _adminTapCount++;
                    }
                    _lastAdminTapTime = now;

                    if (_adminTapCount == 3) {
                      _adminTapCount = 0;
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AdminLoginScreen(),
                        ),
                      );
                    }
                  },
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                    child: Text(
                      'Aksaray Nakliyeciler v1.0.0 (Build 36)',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Google Play İzin Politikaları & 16 KB Page-Size Uyumlu',
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
