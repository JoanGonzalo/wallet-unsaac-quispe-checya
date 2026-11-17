import 'package:equatable/equatable.dart';

/// Estado de privacidad de los importes (Reto 2).
///
/// Es un estado de **presentación**: no cambia los datos del dominio, solo
/// cómo se muestran. Por eso vive junto a la interfaz y no en el repositorio
/// ni en `WalletSummary`.
class PrivacyState extends Equatable {
  const PrivacyState({this.hideBalance = false});

  final bool hideBalance;

  PrivacyState copyWith({bool? hideBalance}) =>
      PrivacyState(hideBalance: hideBalance ?? this.hideBalance);

  @override
  List<Object?> get props => [hideBalance];
}
