import 'package:material_ui/material_ui.dart';
import 'package:service_manager_front/src/domain/models/servins.dart';

extension ServinTypeVisuals on ServinType {
  MaterialColor get color {
    switch (this) {
      case ServinType.neptuno:
        return Colors.indigo;
      case ServinType.mercury:
        return Colors.deepPurple;
      case ServinType.serum:
        return Colors.teal;
      case ServinType.cometabox:
        return Colors.orange;
    }
  }

  Color get backgroundColor => color.shade50;
  Color get darkTextColor => color.shade800;

  /// Nombre legible usado como emisor del QR TOTP.
  String get displayName {
    switch (this) {
      case ServinType.neptuno:
        return 'Neptuno';
      case ServinType.mercury:
        return 'Mercury';
      case ServinType.serum:
        return 'Serum';
      case ServinType.cometabox:
        return 'Cometabox';
    }
  }
}

String formatDaysUntilPayment(DateTime nextPayment, {DateTime? now}) {
  final current = now ?? DateTime.now();
  final today = DateTime(current.year, current.month, current.day);
  final target = DateTime(nextPayment.year, nextPayment.month, nextPayment.day);
  final days = target.difference(today).inDays;

  if (days > 1) return 'Faltan $days días';
  if (days == 1) return 'Falta 1 día';
  if (days == 0) return 'Vence hoy';
  if (days == -1) return 'Vencido hace 1 día';
  return 'Vencido hace ${days.abs()} días';
}
