import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';

/// Exporta el resumen agregado del panel en formato CSV (Reto 3, Sesión 8).
///
/// Solo exporta totales agregados por categoría y resumen financiero; nunca
/// incluye datos personales sensibles (`uid`, correo, tokens, contraseñas ni
/// identificadores internos de documentos).
abstract final class DashboardCsvExporter {
  static String exportCategories(DashboardData data) {
    final buffer = StringBuffer('categoria,movimientos,total_pen\n');
    for (final item in data.byCategory) {
      buffer.writeln(
        '${_escape(item.category)},${item.count},${item.total.toStringAsFixed(2)}',
      );
    }
    return buffer.toString();
  }

  static String _escape(String value) {
    final needsQuotes =
        value.contains(',') ||
        value.contains('"') ||
        value.contains('\n') ||
        value.contains('\r');
    if (!needsQuotes) return value;
    final doubled = value.replaceAll('"', '""');
    return '"$doubled"';
  }
}
