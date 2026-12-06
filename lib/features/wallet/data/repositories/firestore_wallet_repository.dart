import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:wallet_unsaac/features/wallet/data/mappers/movement_firestore_mapper.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/flaky_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/month_range.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

/// Movimientos en Cloud Firestore (Sesión 5).
///
/// Ruta: `users/{uid}/transactions/{txId}`. La subcolección expresa la
/// propiedad: la consulta no filtra por uid y la regla se escribe una vez.
/// El uid sale del usuario autenticado; si Auth aún restaura la sesión, las
/// lecturas esperan a que exista un usuario.
class FirestoreWalletRepository implements WalletRepository {
  FirestoreWalletRepository({
    FirebaseFirestore? firestore,
    fb.FirebaseAuth? auth,
  }) : _db = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? fb.FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final fb.FirebaseAuth _auth;

  static const String usersCollection = 'users';
  static const String transactionsCollection = 'transactions';

  CollectionReference<Map<String, Object?>> _transactions(String uid) => _db
      .collection(usersCollection)
      .doc(uid)
      .collection(transactionsCollection);

  /// Reto 2 (S5): solo activos (`deletedAt == null`), por fecha
  /// descendente. Igualdad en `deletedAt` + orden en `date` usa el índice
  /// compuesto `deletedAt ASC, date DESC` de `firestore.indexes.json`.
  Query<Map<String, Object?>> _active(String uid) =>
      _transactions(uid).where(MovementFirestoreMapper.deletedAt, isNull: true);

  Query<Map<String, Object?>> _ordered(String uid) =>
      _active(uid).orderBy(MovementFirestoreMapper.date, descending: true);

  /// Espera la sesión: la app crea el repositorio antes de que Auth termine
  /// de restaurar al usuario y leer con uid nulo fallaría.
  Future<String> _uid() async {
    final current = _auth.currentUser;
    if (current != null) return current.uid;
    final user = await _auth.authStateChanges().firstWhere((u) => u != null);
    return user!.uid;
  }

  WalletSummary _toSummary(QuerySnapshot<Map<String, Object?>> snapshot) {
    return WalletSummary(
      movements: List<Movement>.unmodifiable(
        snapshot.docs.map(MovementFirestoreMapper.fromSnapshot),
      ),
    );
  }

  /// Traduce los errores del SDK a la excepción de datos de la app.
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseException catch (error) {
      throw WalletDataException('Firestore (${error.code}): ${error.message}');
    }
  }

  @override
  Future<WalletSummary> loadSummary() => _guard(() async {
    final uid = await _uid();
    return _toSummary(await _ordered(uid).get());
  });

  /// `snapshots()` emite el estado actual (de la caché si no hay red) y
  /// cada cambio. Si cambia el usuario, se cancela la consulta anterior y se
  /// abre la del nuevo uid; sin usuario no se emite nada.
  @override
  Stream<WalletSummary> watchSummary() => _watchForUser(_ordered);

  /// Abre [query] para el usuario actual y la reabre si cambia de cuenta.
  Stream<WalletSummary> _watchForUser(
    Query<Map<String, Object?>> Function(String uid) query,
  ) {
    StreamSubscription<fb.User?>? authSub;
    StreamSubscription<WalletSummary>? dataSub;
    late final StreamController<WalletSummary> controller;
    controller = StreamController<WalletSummary>(
      onListen: () {
        authSub = _auth.authStateChanges().listen((user) {
          dataSub?.cancel();
          dataSub = null;
          if (user == null) return;
          dataSub = query(user.uid)
              .snapshots()
              .map(_toSummary)
              .listen(
                controller.add,
                onError: (Object error, StackTrace stack) =>
                    controller.addError(_wrap(error), stack),
              );
        }, onError: controller.addError);
      },
      onCancel: () async {
        await dataSub?.cancel();
        await authSub?.cancel();
      },
    );
    return controller.stream;
  }

  /// Reto 1 (S5): `where` de rango y `orderBy` sobre el mismo campo `date`.
  /// Rango y orden en un único campo usan el índice automático de `date`;
  /// combinarlo con otro filtro (p. ej. `type`) requiere el índice compuesto
  /// declarado en `firestore.indexes.json`.
  @override
  Stream<WalletSummary> watchMonth(DateTime month) {
    final range = MonthRange(month);
    return _watchForUser(
      (uid) => _active(uid)
          .where(
            MovementFirestoreMapper.date,
            isGreaterThanOrEqualTo: Timestamp.fromDate(range.start),
          )
          .where(
            MovementFirestoreMapper.date,
            isLessThan: Timestamp.fromDate(range.end),
          )
          .orderBy(MovementFirestoreMapper.date, descending: true),
    );
  }

  static Object _wrap(Object error) => error is FirebaseException
      ? WalletDataException('Firestore (${error.code}): ${error.message}')
      : error;

  @override
  Future<WalletSummary> addMovement(Movement movement) => _guard(() async {
    final uid = await _uid();
    // Reto 3 (S5): el alta registra autor y fechas del servidor.
    await _transactions(
      uid,
    ).doc(movement.id).set(MovementFirestoreMapper.toCreateMap(movement, uid));
    return _toSummary(await _ordered(uid).get());
  });

  /// Reemplaza el documento solo si existe: un id inexistente devuelve el
  /// mismo resumen (contrato del Reto 1 de S2).
  @override
  Future<WalletSummary> updateMovement(Movement movement) => _guard(() async {
    final uid = await _uid();
    final ref = _transactions(uid).doc(movement.id);
    if ((await ref.get()).exists) {
      // Reto 3 (S5): `update` conserva createdAt/createdBy del documento.
      await ref.update(MovementFirestoreMapper.toUpdateMap(movement));
    }
    return _toSummary(await _ordered(uid).get());
  });

  /// Reto 2 (S5): solo actualiza `deletedAt` con la hora del servidor; el
  /// documento y su id se conservan.
  @override
  Future<WalletSummary> softDelete(String movementId) => _guard(() async {
    final uid = await _uid();
    final ref = _transactions(uid).doc(movementId);
    if ((await ref.get()).exists) {
      await ref.update({
        MovementFirestoreMapper.deletedAt: FieldValue.serverTimestamp(),
        MovementFirestoreMapper.updatedAt: FieldValue.serverTimestamp(),
      });
    }
    return _toSummary(await _ordered(uid).get());
  });

  /// Reto 3 (S6): la regla `keepsAudit` exige `updatedAt == request.time` y
  /// que `createdAt`/`createdBy` no cambien; `isValidMovement` acepta
  /// `deletedAt == null`.
  @override
  Future<WalletSummary> restore(String movementId) => _guard(() async {
    final uid = await _uid();
    final ref = _transactions(uid).doc(movementId);
    if ((await ref.get()).exists) {
      await ref.update({
        MovementFirestoreMapper.deletedAt: null,
        MovementFirestoreMapper.updatedAt: FieldValue.serverTimestamp(),
      });
    }
    return _toSummary(await _ordered(uid).get());
  });

  @override
  Stream<List<Movement>> watchTrash() => _watchForUser(
    (uid) => _transactions(uid)
        .where(MovementFirestoreMapper.deletedAt, isNull: false)
        .orderBy(MovementFirestoreMapper.deletedAt, descending: true),
  ).map((summary) => summary.movements);

  /// `delete` es idempotente en Firestore.
  @override
  Future<WalletSummary> removeMovement(String movementId) => _guard(() async {
    final uid = await _uid();
    await _transactions(uid).doc(movementId).delete();
    return _toSummary(await _ordered(uid).get());
  });

  /// Borra en lotes (máximo 500 operaciones por lote).
  @override
  Future<WalletSummary> clearMovements() => _guard(() async {
    final uid = await _uid();
    final docs = (await _transactions(uid).get()).docs;
    for (var i = 0; i < docs.length; i += 500) {
      final batch = _db.batch();
      for (final doc in docs.skip(i).take(500)) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }
    return const WalletSummary(movements: []);
  });
}
