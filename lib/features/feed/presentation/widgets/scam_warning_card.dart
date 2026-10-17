import 'package:flutter/material.dart';

class ScamWarningCard extends StatelessWidget {
  final VoidCallback? onDismiss;

  const ScamWarningCard({super.key, this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: const Color(0xFFFEF2F2), // Light red warning
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFFECACA), width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              color: Color(0xFFDC2626),
              size: 26,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ŞOFÖR & NAKLİYECİ GÜVENLİK UYARISI',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: const Color(0xFF991B1B),
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Platformumuz nakliyeci ve şoförlerin doğrudan temas kurması içindir. Komisyoncu ve dolandırıcılara karşı teyitsiz kesinlikle kapora veya para transferi yapmayınız!',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF7F1D1D),
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            if (onDismiss != null)
              IconButton(
                icon: const Icon(Icons.close, size: 18, color: Color(0xFF991B1B)),
                onPressed: onDismiss,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
          ],
        ),
      ),
    );
  }
}
