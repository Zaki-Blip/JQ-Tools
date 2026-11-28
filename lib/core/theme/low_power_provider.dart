import 'package:flutter_riverpod/flutter_riverpod.dart';

/// State notifier untuk Mode Hemat (Low Power Mode).
/// Jika aktif: kurangi animasi, kurangi stagger, gunakan single shadow.
class LowPowerModeNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
  void setEnabled(bool enabled) => state = enabled;
}

final lowPowerModeProvider = NotifierProvider<LowPowerModeNotifier, bool>(
  LowPowerModeNotifier.new,
);
