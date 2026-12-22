import 'package:mocktail/mocktail.dart';
import 'package:__app___auth_domain/__app___auth_domain.dart';
import 'package:__app___core/__app___core.dart';
import 'package:test/test.dart';

class _MockAuthRepository extends Mock implements AuthRepository;

void main() {
  late _MockAuthRepository repository;
  const user = User(id: '1', email: 'awa@exemple.dev', displayName: 'Awa');

  setUp(() => repository = _MockAuthRepository());

  group('LoginUseCase', () {
    late LoginUseCase useCase;

    setUp(() => useCase = LoginUseCase(repository));

    test('refuse un e-mail invalide sans appeler le repository', () async {
      final result = await useCase(
        const LoginParams(email: 'pas-un-email', password: 'motdepasse'),
      );

      final failure = (result as Err<User>).failure as ValidationFailure;
      expect(failure.field, 'email');
      expect(failure.message, EmailAddress.invalidMessage);
      verifyNever(
        () => repository.login(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      );
    });

    test('refuse un mot de passe vide', () async {
      final result = await useCase(
        const LoginParams(email: 'awa@exemple.dev', password: ''),
      );

      final failure = (result as Err<User>).failure as ValidationFailure;
      expect(failure.field, 'password');
    });

    test('délègue au repository avec un e-mail nettoyé', () async {
      when(
        () => repository.login(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async => const Ok(user));

      final result = await useCase(
        const LoginParams(email: '  awa@exemple.dev ', password: 'motdepasse'),
      );

      expect(result, const Ok(user));
      verify(
        () => repository.login(email: 'awa@exemple.dev', password: 'motdepasse'),
      ).called(1);
    });

    test('propage l’échec du repository', () async {
      when(
        () => repository.login(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async => const Err(InvalidCredentialsFailure()));

      final result = await useCase(
        const LoginParams(email: 'awa@exemple.dev', password: 'faux'),
      );

      expect(result, const Err<User>(InvalidCredentialsFailure()));
    });
  });

  test('LogoutUseCase délègue au repository', () async {
    when(() => repository.logout()).thenAnswer((_) async => const Ok(null));

    final result = await LogoutUseCase(repository)();

    expect(result.isOk, isTrue);
    verify(() => repository.logout()).called(1);
  });

  test('RestoreSessionUseCase rend l’utilisateur de la session', () async {
    when(() => repository.currentUser()).thenAnswer((_) async => const Ok(user));

    expect(await RestoreSessionUseCase(repository)(), const Ok(user));
  });

  group('entités', () {
    test('EmailAddress vérifie la forme', () {
      expect(EmailAddress.isValid(' awa@exemple.dev '), isTrue);
      expect(EmailAddress.isValid('awa@exemple'), isFalse);
      expect(EmailAddress.isValid('awa exemple.dev'), isFalse);
    });

    test('User.label : le nom affiché, sinon l’e-mail', () {
      expect(user.label, 'Awa');
      expect(const User(id: '2', email: 'moussa@exemple.dev').label,
          'moussa@exemple.dev');
    });

    test('InvalidCredentialsFailure a un message par défaut', () {
      expect(const InvalidCredentialsFailure().message, isNotEmpty);
    });
  });
}
