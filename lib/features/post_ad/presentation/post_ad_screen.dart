import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:shared_preferences/shared_preferences.dart';
import '../services/profanity_filter.dart';
import '../../../core/utils/normalization_utils.dart';
import '../../../core/utils/turkish_input_formatters.dart';
import '../../monetization/services/ad_frequency_manager.dart';
import '../../feed/services/firestore_ad_service.dart';
import '../../../models/ad_model.dart';
import '../../../core/utils/app_logger.dart';

class PostAdScreen extends StatefulWidget {
  final VoidCallback? onAdPublished;

  const PostAdScreen({super.key, this.onAdPublished});

  @override
  State<PostAdScreen> createState() => _PostAdScreenState();
}

class _PostAdScreenState extends State<PostAdScreen> {
  final TextEditingController _contentController = TextEditingController();
  late stt.SpeechToText _speech;
  bool _isListening = false;
  bool _isLoading = false;

  final List<String> _frequentCities = [
    'İstanbul',
    'İzmir',
    'Ankara',
    'Bursa',
    'Konya',
  ];

  final List<Map<String, String>> _templates = [
    {
      'title': "Aksaray'dan İstanbul'a 26 ton...",
      'text': "Aksaray'dan İstanbul'a 26 ton paletli yük var. Kapaklı damperli veya sal kasa tır aranıyor. Peşin ödeme hemen yükleme.",
    },
    {
      'title': "Aksaray'dan Mersin Limanı'na 26 ton...",
      'text': "Aksaray'dan Mersin Limanı'na 26 ton ihracat yükü var. Sal kasa veya tenteli tır lazım.",
    },
    {
      'title': "Aksaray'dan İzmir'e 24 ton...",
      'text': "Aksaray'dan İzmir'e 24 ton dökme yem/arpa yükü. Açık dorse veya sal kasa tır lazım.",
    },
    {
      'title': "Aksaray'dan Ankara'ya 18 ton...",
      'text': "Aksaray'dan Ankara'ya 18 ton paletli makine parçası. Tenteli tır gereklidir.",
    },
    {
      'title': "Aksaray'dan Konya'ya 25 ton...",
      'text': "Aksaray'dan Konya'ya 25 ton profil demir yükü. Açık kasa tır.",
    },
  ];

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
  }

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  bool _micDisclosureAccepted = false;

  void _promptMicrophoneRationale() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.mic, color: Color(0xFF1E3A8A)),
            SizedBox(width: 8),
            Text('Mikrofon İzni Bilgilendirmesi', style: TextStyle(fontSize: 16)),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Google Play Politikaları Uyarınca Şeffaf Bilgilendirme:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1E3A8A)),
            ),
            SizedBox(height: 8),
            Text(
              'Aksaray Nakliyeciler uygulaması, yük ilanı ayrıntılarını klavye kullanmadan sesinizle hızlıca yazdırmanız (Speech-to-Text) için mikrofon erişimine ihtiyaç duyar.\n\n'
              '• Ses kaydı cihazda veya sunucularda saklanmaz.\n'
              '• Ses verisi yalnızca o an metne dönüştürülür.\n'
              '• Üçüncü şahıslarla paylaşılmaz veya reklam amacıyla kullanılmaz.',
              style: TextStyle(fontSize: 12.5, height: 1.4),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1E3A8A)),
            onPressed: () {
              Navigator.pop(ctx);
              _micDisclosureAccepted = true;
              _startListening();
            },
            child: const Text('İzin Ver ve Başla'),
          ),
        ],
      ),
    );
  }

  void _toggleListening() {
    if (_isListening) {
      setState(() => _isListening = false);
      _speech.stop();
      return;
    }
    if (!_micDisclosureAccepted) {
      _promptMicrophoneRationale();
    } else {
      _startListening();
    }
  }

  void _startListening() async {
    bool available = await _speech.initialize(
      onStatus: (status) {
        if (status == 'notListening' || status == 'done') {
          setState(() => _isListening = false);
        }
      },
      onError: (errorNotification) {
        setState(() => _isListening = false);
      },
    );
    if (available) {
      setState(() => _isListening = true);
      _speech.listen(
        localeId: 'tr_TR',
        onResult: (result) {
          setState(() {
            _contentController.text = result.recognizedWords;
          });
        },
      );
    } else {
      if (mounted) {
        setState(() => _isListening = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ses tanıma servisi şu an kullanılamıyor. İlanınızı klavyeden yazabilir veya aşağıdaki hazır şablonlardan seçebilirsiniz.'),
            backgroundColor: Color(0xFFD97706),
          ),
        );
      }
    }
  }

  void _handlePublish() {
    FocusScope.of(context).unfocus();
    final text = _contentController.text.trim();

    if (text.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen en az 10 karakterlik bir ilan metni giriniz.')),
      );
      return;
    }

    if (ProfanityFilterService.hasProfanity(text)) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.gavel, color: Colors.red),
              SizedBox(width: 8),
              Text('Yayın Reddedildi'),
            ],
          ),
          content: const Text(
            'İlan metninizde topluluk kurallarına aykırı, hakaret veya yasaklı ifadeler tespit edildi. Lütfen metni düzenleyiniz.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Anladım'),
            ),
          ],
        ),
      );
      return;
    }

    // Ödüllü Reklam Onay Dialogu (Abone olmayanlar için)
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('İlanı Yayınla'),
        content: const Text(
          'İlanınız ücretsiz olarak 24 saat boyunca tüm tırcılara yayınlanacaktır. Devam etmek istiyor musunuz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              AdFrequencyManager.instance.handleActionWithAd(
                context: context,
                module: AdModule.postAd,
                onProceed: _finalizePublish,
              );
            },
            child: const Text('Onayla ve Yayınla'),
          ),
        ],
      ),
    );
  }

  void _promptPhoneDialog() {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final companyCtrl = TextEditingController();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.contact_phone, color: Color(0xFF1E3A8A)),
            SizedBox(width: 8),
            Text('İletişim Bilgileri', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tırcı ve şoförlerin sizinle doğrudan iletişime geçebilmesi için lütfen telefon numaranızı ve adınızı giriniz:',
              style: TextStyle(fontSize: 12.5, color: Colors.black87),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nameCtrl,
              inputFormatters: [TurkishTextInputFormatter.textWithPunctuation],
              decoration: const InputDecoration(
                labelText: 'Ad Soyad / Yetkili *',
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: companyCtrl,
              inputFormatters: [TurkishTextInputFormatter.textWithPunctuation],
              decoration: const InputDecoration(
                labelText: 'Firma / Yazıhane Ünvanı (İsteğe bağlı)',
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              inputFormatters: [TurkishTextInputFormatter.phone],
              decoration: const InputDecoration(
                labelText: 'GSM Telefon Numarası *',
                hintText: '05XXXXXXXXX',
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1E3A8A)),
            onPressed: () async {
              final name = nameCtrl.text.trim();
              final phone = phoneCtrl.text.trim();
              final company = companyCtrl.text.trim();

              if (name.isEmpty || phone.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Lütfen adınızı ve telefon numaranızı giriniz.')),
                );
                return;
              }

              final prefs = await SharedPreferences.getInstance();
              await prefs.setString('user_name', name);
              await prefs.setString('user_phone', phone);
              if (company.isNotEmpty) await prefs.setString('user_company', company);

              var uid = prefs.getString('user_id');
              if (uid == null || uid.isEmpty) {
                uid = 'user_${DateTime.now().millisecondsSinceEpoch}';
                await prefs.setString('user_id', uid);
              }

              if (ctx.mounted) {
                Navigator.pop(ctx);
                _finalizePublish();
              }
            },
            child: const Text('Kaydet ve Yayınla'),
          ),
        ],
      ),
    );
  }

  void _finalizePublish() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final userName = prefs.getString('user_name') ?? 'Aksaray Nakliyecisi';
      final userPhone = prefs.getString('user_phone') ?? '';
      final userCompany = prefs.getString('user_company');

      var userId = prefs.getString('user_id');
      if (userId == null || userId.isEmpty) {
        userId = 'user_${DateTime.now().millisecondsSinceEpoch}';
        await prefs.setString('user_id', userId);
      }

      if (userPhone.isEmpty) {
        setState(() => _isLoading = false);
        _promptPhoneDialog();
        return;
      }
      final text = _contentController.text.trim();

      String origin = 'Aksaray';
      String dest = 'Türkiye Geneli';
      if (containsTr(text, 'istanbul')) dest = 'İstanbul';
      else if (containsTr(text, 'ankara')) dest = 'Ankara';
      else if (containsTr(text, 'izmir')) dest = 'İzmir';
      else if (containsTr(text, 'konya')) dest = 'Konya';
      else if (containsTr(text, 'mersin') || containsTr(text, 'adana')) dest = 'Mersin / Adana';
      else if (containsTr(text, 'bursa')) dest = 'Bursa';
      else if (containsTr(text, 'antalya')) dest = 'Antalya';
      else if (containsTr(text, 'kayseri')) dest = 'Kayseri';
      else if (containsTr(text, 'gaziantep')) dest = 'Gaziantep';
      else if (containsTr(text, 'samsun')) dest = 'Samsun';
      else if (containsTr(text, 'diyarbakir')) dest = 'Diyarbakır';
      else if (containsTr(text, 'sanliurfa')) dest = 'Şanlıurfa';
      else if (containsTr(text, 'erzurum')) dest = 'Erzurum';
      else if (containsTr(text, 'trabzon')) dest = 'Trabzon';

      final ad = AdModel(
        id: '',
        userId: userId,
        authorName: userName,
        authorPhone: userPhone,
        companyName: userCompany,
        content: text,
        origin: origin,
        destination: dest,
        isPinned: false,
        isExpired: false,
        isGiven: false,
        isDemo: false,
        createdAt: DateTime.now(),
        expiresAt: DateTime.now().add(const Duration(hours: 24)),
      );

      final success = await FirestoreAdService.instance.postAd(ad);

      if (!mounted) return;
      setState(() => _isLoading = false);

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Yük ilanınız canlı sisteme kaydedildi ve yayınlandı! (24 saat yayında kalacaktır)'),
            backgroundColor: Color(0xFF16A34A),
          ),
        );
        widget.onAdPublished?.call();
        if (Navigator.canPop(context)) {
          Navigator.pop(context);
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('İlan yayınlanırken bir sorun oluştu. Lütfen bağlantınızı kontrol ediniz.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e, st) {
      AppLogger.e('PostAdScreen', 'İlan yayınlama hatası', e, st);
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLogger.safeUserErrorMessage(e)),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Formsuz & Sesli Yük İlanı Paylaş'),
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => FocusScope.of(context).unfocus(),
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ÜST BİLGİ KARTI
            Card(
              color: const Color(0xFFEFF6FF),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: Color(0xFFBFDBFE)),
              ),
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(Icons.mic, color: Color(0xFF1E3A8A), size: 28),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Form doldurmadan, ister sesinizle konuşarak ister serbest yazarak anında tır bulun.',
                        style: TextStyle(fontSize: 13, color: Color(0xFF1E3A8A), fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // SERBEST METİN ALANI + MİKROFON İKONU
            Container(
              decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _isListening ? const Color(0xFFDC2626) : Colors.grey.shade300,
                  width: _isListening ? 2 : 1,
                ),
              ),
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  TextField(
                    controller: _contentController,
                    inputFormatters: [TurkishTextInputFormatter.textWithPunctuation],
                    maxLines: 5,
                    style: const TextStyle(fontSize: 15, height: 1.4),
                    decoration: const InputDecoration(
                      hintText:
                          "Örnek: Aksaray'dan İstanbul'a 25 ton paletli yük var, kapaklı damperli tır lazım, hemen sonlanacak peşin ödeme (İlçe isteğe bağlı)",
                      hintStyle: TextStyle(color: Colors.black38, fontSize: 14),
                      border: InputBorder.none,
                    ),
                  ),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Sesle Yaz Durumu
                      Row(
                        children: [
                          Icon(
                            _isListening ? Icons.mic : Icons.mic_none,
                            color: _isListening ? Colors.red : Colors.grey,
                            size: 20,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _isListening ? 'Dinleniyor... Konuşun' : 'Sesle Yaz',
                            style: TextStyle(
                              color: _isListening ? Colors.red : Colors.grey.shade700,
                              fontWeight: _isListening ? FontWeight.bold : FontWeight.normal,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                      // Mikrofon Butonu
                      IconButton.filled(
                        onPressed: _toggleListening,
                        icon: Icon(_isListening ? Icons.stop : Icons.mic),
                        style: IconButton.styleFrom(
                          backgroundColor: _isListening ? Colors.red : const Color(0xFF1E3A8A),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // SIK KULLANILAN ŞEHİRLER
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.location_on, size: 18, color: Color(0xFF1E3A8A)),
                    const SizedBox(width: 6),
                    Text(
                      'Sık Kullanılan Şehirler',
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                Text(
                  'Önerilen',
                  style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 38,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _frequentCities.length,
                itemBuilder: (context, index) {
                  final city = _frequentCities[index];
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ActionChip(
                      avatar: const Icon(Icons.add, size: 14, color: Color(0xFF1E3A8A)),
                      label: Text(city),
                      backgroundColor: const Color(0xFF1E3A8A).withOpacity(0.08),
                      side: BorderSide(color: const Color(0xFF1E3A8A).withOpacity(0.2)),
                      onPressed: () {
                        FocusScope.of(context).unfocus();
                        setState(() {
                          if (_contentController.text.trim().isEmpty) {
                            _contentController.text =
                                "Aksaray'dan $city'e 25 ton yük aranıyor, kapaklı veya damperli tır lazım.";
                          } else if (!_contentController.text.contains(city)) {
                            _contentController.text = "${_contentController.text} - $city";
                          }
                        });
                      },
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),

            // HIZLI İLAN ŞABLONLARI
            Row(
              children: [
                const Icon(Icons.flash_on, size: 20, color: Color(0xFFD97706)),
                const SizedBox(width: 6),
                Text(
                  'Önerilen İlan Şablonları',
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 8),

            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _templates.length,
              itemBuilder: (context, index) {
                final template = _templates[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: OutlinedButton(
                    onPressed: () {
                      FocusScope.of(context).unfocus();
                      setState(() {
                        _contentController.text = template['text']!;
                      });
                    },
                    style: OutlinedButton.styleFrom(
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.add_circle_outline, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            template['title']!,
                            style: const TextStyle(fontSize: 13),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 20),

            // YAYINLA BUTONU
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                onPressed: _isLoading ? null : _handlePublish,
                icon: const Icon(Icons.send),
                label: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Text(
                        'İlanı Yayınla (24 Saat Yayında)',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF1E3A8A),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  }
}
