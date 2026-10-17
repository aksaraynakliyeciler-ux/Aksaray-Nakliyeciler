import 'package:flutter/material.dart';

/// Klavye kapatma işlemlerini güvenli hale getiren ve IME animasyon
/// gecikmelerini / frame drop (jank) hatalarını önleyen UnfocusScope bileşeni.
class UnfocusScope extends StatelessWidget {
  final Widget child;

  const UnfocusScope({
    super.key,
    required this.child,
  });

  /// Ana iş parçacığını (main thread) kilitlemeden yalnızca aktif bir odak
  /// (focusedChild) varsa güvenli şekilde klavyeyi kapatır.
  static void safeUnfocus(BuildContext context) {
    final FocusScopeNode currentFocus = FocusScope.of(context);
    if (!currentFocus.hasPrimaryFocus && currentFocus.focusedChild != null) {
      FocusManager.instance.primaryFocus?.unfocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      excludeFromSemantics: true,
      onTap: () => safeUnfocus(context),
      child: child,
    );
  }
}
