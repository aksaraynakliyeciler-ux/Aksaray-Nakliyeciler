import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/utils/normalization_utils.dart';
import '../../../core/utils/turkish_input_formatters.dart';
import '../../../core/utils/app_logger.dart';

class TransporterRegisterScreen extends StatefulWidget {
  final VoidCallback? onRegistered;

  const TransporterRegisterScreen({super.key, this.onRegistered});

  @override
  State<TransporterRegisterScreen> createState() => _TransporterRegisterScreenState();
}

class _TransporterRegisterScreenState extends State<TransporterRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _companyController = TextEditingController();
  final _phoneController = TextEditingController();

  bool _kvkkAccepted = false;
  bool _termsAccepted = false;
  bool _serverConsentAccepted = false;
  bool _phoneShareAccepted = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _companyController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    if (!_kvkkAccepted || !_termsAccepted || !_serverConsentAccepted || !_phoneShareAccepted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen tüm yasal ve onay kutularını işaretleyiniz.')),
      );
      return;
    }

    String normalizedPhone;
    try {
      normalizedPhone = normalizePhoneNumber(_phoneController.text);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final name = _nameController.text.trim();
      final company = _companyController.text.trim();
      final firestore = FirebaseFirestore.instance;

      // 1. Canlı Firestore kontrolü: Bu telefon numarası daha önce kaydedilmiş mi?
      final querySnapshot = await firestore
          .collection('users')
          .where('phoneNumber', isEqualTo: normalizedPhone)
          .limit(1)
          .get()
          .timeout(const Duration(seconds: 4));

      if (querySnapshot.docs.isNotEmpty) {
        final existingDoc = querySnapshot.docs.first;
        final existingData = existingDoc.data();

        // Hesap kapatılmış / engellenmiş mi?
        if (existingData['isAccountClosed'] == true) {
          if (mounted) {
            setState(() => _isLoading = false);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Bu telefon numarasına ait hesap yönetici tarafından kapatılmıştır. Destek ile iletişime geçiniz.'),
                backgroundColor: Colors.red,
              ),
            );
          }
          return;
        }

        // Başka cihazda aktifse devralma penceresi aç
        if (mounted) {
          setState(() => _isLoading = false);
          _showTakeoverDialog(normalizedPhone, existingDoc.id);
        }
        return;
      }

      // 2. Yeni kullanıcı belgesi oluştur
      final userDocRef = firestore.collection('users').doc();
      final userData = {
        'id': userDocRef.id,
        'phoneNumber': normalizedPhone,
        'displayName': name,
        'companyName': company.isNotEmpty ? company : null,
        'role': 'user',
        'verifiedBadge': false,
        'isDemo': false,
        'kvkkAccepted': true,
        'kvkkAcceptedAt': FieldValue.serverTimestamp(),
        'termsAccepted': true,
        'phoneShareAccepted': true,
        'isSubscribed': false,
        'isAccountClosed': false,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await userDocRef.set(userData).timeout(const Duration(seconds: 4));

      // 3. Yerel SharedPreferences kaydı
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_id', userDocRef.id);
      await prefs.setString('user_name', name);
      await prefs.setString('user_phone', normalizedPhone);
      if (company.isNotEmpty) {
        await prefs.setString('user_company', company);
      }
      await prefs.setString('user_selected_role', 'transporter');

      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Nakliyeci kaydınız canlı veritabanında başarıyla tamamlandı.'),
            backgroundColor: Color(0xFF16A34A),
          ),
        );
        widget.onRegistered?.call();
        Navigator.pop(context);
      }
    } catch (e, st) {
      AppLogger.e('TransporterRegister', 'Kayıt hatası', e, st);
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

  void _showTakeoverDialog(String phone, String existingUserId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Numara Sistemde Kayıtlı'),
        content: Text(
          '$phone numarası daha önce sisteme kaydedilmiştir. Eğer cihazınızı değiştirdiyseniz bu numara için yönetici onaylı devralma talebi oluşturabilirsiniz.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          FilledButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await FirebaseFirestore.instance.collection('takeoverRequests').add({
                  'phoneNumber': phone,
                  'targetUserId': existingUserId,
                  'requesterName': _nameController.text.trim(),
                  'status': 'pending',
                  'createdAt': FieldValue.serverTimestamp(),
                }).timeout(const Duration(seconds: 4));

                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Devralma talebiniz yönetici onay kuyruğuna iletildi.'),
                      backgroundColor: Color(0xFF16A34A),
                    ),
                  );
                }
              } catch (e, st) {
                AppLogger.e('Takeover', 'Devralma talebi hatası', e, st);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(AppLogger.safeUserErrorMessage(e)),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            child: const Text('Devralma Talebi Aç'),
          ),
        ],
      ),
    );
  }

  void _showTermsDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Kullanım Koşulları'),
        content: const SingleChildScrollView(
          child: Text(
            '1. Aksaray Nakliyeciler yük ilanlarının paylaşıldığı bir aracı bilgi platformudur.\n2. Platform taraflar arasındaki taşımacılık sözleşmelerine veya navlun ödemelerine taraf değildir.\n3. Yanıltıcı ilan veren, küfür içeren veya dolandırıcılık teşebbüsünde bulunan hesaplar derhal kapatılır ve yasal mercilere bildirilir.\n4. İlanlar 24 saat sonra sistem tarafından otomatik olarak arşivlenir.',
            style: TextStyle(fontSize: 13, height: 1.4),
          ),
        ),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tamam')),
        ],
      ),
    );
  }

  void _showKvkkDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('KVKK Aydınlatma Metni'),
        content: const SingleChildScrollView(
          child: Text(
            '6698 sayılı Kişisel Verilerin Korunması Kanunu uyarınca, toplanan ad-soyad, firma ve telefon numarası yalnızca yük ilanları ve lojistik iletişim için işlenir. Verileriniz yurt dışı güvenli Firebase (europe-west1) sunucularında saklanmaktadır. İstediğiniz zaman Ayarlar menüsünden hesabınızı ve tüm verilerinizi sildirebilirsiniz.',
            style: TextStyle(fontSize: 13, height: 1.4),
          ),
        ),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tamam')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nakliyeci Kayıt'),
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => FocusScope.of(context).unfocus(),
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // BİLGİLENDİRME
              Card(
                color: const Color(0xFFEFF6FF),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: Color(0xFFBFDBFE)),
                ),
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'İlan verebilmek ve şoförlerin size doğrudan ulaşabilmesi için bilgilerinizi eksiksiz doldurunuz.',
                    style: TextStyle(fontSize: 13, color: Color(0xFF1E3A8A)),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _nameController,
                inputFormatters: [TurkishTextInputFormatter.textWithPunctuation],
                decoration: const InputDecoration(
                  labelText: 'Ad Soyad *',
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(),
                ),
                validator: (val) =>
                    (val == null || val.trim().isEmpty) ? 'Ad Soyad zorunludur' : null,
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _companyController,
                inputFormatters: [TurkishTextInputFormatter.textWithPunctuation],
                decoration: const InputDecoration(
                  labelText: 'Firma / Yazıhane Adı (İsteğe bağlı)',
                  prefixIcon: Icon(Icons.business_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                inputFormatters: [TurkishTextInputFormatter.phone],
                decoration: const InputDecoration(
                  labelText: 'GSM Telefon Numarası * (5XX XXX XX XX)',
                  prefixIcon: Icon(Icons.phone_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Telefon numarası zorunludur';
                  try {
                    normalizePhoneNumber(val);
                    return null;
                  } catch (e) {
                    return 'Geçerli bir 10 haneli GSM numarası giriniz (5XX...)';
                  }
                },
              ),
              const SizedBox(height: 16),

              // YASAL ONAY KUTULARI (Varsayılan olarak işaretsiz)
              CheckboxListTile(
                value: _termsAccepted,
                onChanged: (val) => setState(() => _termsAccepted = val ?? false),
                title: const Text('Kullanım Koşullarını kabul ediyorum *', style: TextStyle(fontSize: 13)),
                secondary: IconButton(
                  icon: const Icon(Icons.info_outline, size: 20, color: Color(0xFF2563EB)),
                  onPressed: _showTermsDialog,
                  tooltip: 'Metni Oku',
                ),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
              ),

              CheckboxListTile(
                value: _kvkkAccepted,
                onChanged: (val) => setState(() => _kvkkAccepted = val ?? false),
                title: const Text('KVKK Aydınlatma Metnini okudum ve onaylıyorum *', style: TextStyle(fontSize: 13)),
                secondary: IconButton(
                  icon: const Icon(Icons.info_outline, size: 20, color: Color(0xFF2563EB)),
                  onPressed: _showKvkkDialog,
                  tooltip: 'Metni Oku',
                ),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
              ),

              CheckboxListTile(
                value: _serverConsentAccepted,
                onChanged: (val) => setState(() => _serverConsentAccepted = val ?? false),
                title: const Text('Verilerimin europe-west1 güvenli sunucularında saklanmasını kabul ediyorum *', style: TextStyle(fontSize: 13)),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
              ),

              CheckboxListTile(
                value: _phoneShareAccepted,
                onChanged: (val) => setState(() => _phoneShareAccepted = val ?? false),
                title: const Text('Telefon numaramın arama için tırcılara iletilmesini kabul ediyorum *', style: TextStyle(fontSize: 13)),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: 20),

              SizedBox(
                height: 50,
                child: FilledButton(
                  onPressed: _isLoading ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF1E3A8A),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('Kaydı Tamamla ve Giriş Yap', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  }
}
