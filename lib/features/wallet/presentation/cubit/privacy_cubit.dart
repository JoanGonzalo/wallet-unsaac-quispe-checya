import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubit/privacy_state.dart';

/// Cubit que decide si los importes se muestran u ocultan (Reto 2).
///
/// Solo vive en memoria mientras la app está abierta; no se exige persistencia.
class PrivacyCubit extends Cubit<PrivacyState> {
  PrivacyCubit() : super(const PrivacyState());

  void hide() => emit(state.copyWith(hideBalance: true));

  void show() => emit(state.copyWith(hideBalance: false));

  void toggle() => emit(state.copyWith(hideBalance: !state.hideBalance));
}
