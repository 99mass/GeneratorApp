import 'package:equatable/equatable.dart';
import 'package:__app___core/src/result.dart';

/// Contrat d'un cas d'usage : une action métier unique.
///
/// [Output] est le type produit, [Params] le type des paramètres
/// (utiliser [NoParams] s'il n'y en a pas).
abstract interface class UseCase<Output, Params> {
  /// Exécute le cas d'usage.
  Future<Result<Output>> call(Params params);
}

/// Paramètre vide pour les cas d'usage sans entrée.
final class NoParams extends Equatable {
  /// Crée un [NoParams].
  const new();

  @override
  List<Object?> get props => const [];
}
