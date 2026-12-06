/// Reto 1 (S5): rango semiabierto `[start, end)` de un mes calendario.
///
/// `end` es el día 1 del mes siguiente: así el último instante del mes entra
/// y el primer instante del mes siguiente no.
class MonthRange {
  MonthRange(DateTime month)
    : start = DateTime(month.year, month.month),
      end = DateTime(month.year, month.month + 1);

  final DateTime start;
  final DateTime end;

  bool contains(DateTime date) => !date.isBefore(start) && date.isBefore(end);
}
