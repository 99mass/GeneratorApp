/// Un coffre de petites valeurs sensibles, chiffré par le système : Keychain
/// sur iOS, Keystore sur Android.
///
/// Les packages n'en connaissent que ce contrat ; l'app fournit
/// l'implémentation native. Rien de ce qui y entre n'est jamais journalisé.
abstract interface class SecureStore {
  /// La valeur rangée sous [key], ou `null`.
  Future<String?> read(String key);

  /// Range [value] sous [key], en remplaçant l'ancienne valeur.
  Future<void> write(String key, String value);

  /// Retire [key], s'il existe.
  Future<void> delete(String key);
}

/// Un coffre en mémoire, vidé à la fermeture de l'app : pour les tests.
final class InMemorySecureStore implements SecureStore {
  /// Crée un coffre, éventuellement déjà rempli.
  new([Map<String, String>? values]) : _values = {...?values};

  final Map<String, String> _values;

  /// Une copie de ce qui est rangé.
  Map<String, String> get values => Map.unmodifiable(_values);

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async => _values[key] = value;

  @override
  Future<void> delete(String key) async => _values.remove(key);
}
