import 'package:mocktail/mocktail.dart';
import 'package:__app___auth_data/__app___auth_data.dart';
import 'package:__app___auth_domain/__app___auth_domain.dart';
import 'package:__app___core/__app___core.dart';
import 'package:__app___network/__app___network.dart';
import 'package:test/test.dart';

class _MockApiClient extends Mock implements ApiClient;

class _MockRemote extends Mock implements AuthRemoteDataSource;

void main() {
  const dto = UserDto(id: '1', email: 'awa@exemple.dev', displayName: 'Awa');
  const user = User(id: '1', email: 'awa@exemple.dev', displayName: 'Awa');

  group('UserDto', () {
    test('lit display_name, sinon le prénom et le nom', () {
      expect(
        UserDto.fromJson({
          'id': '1',
          'email': 'awa@exemple.dev',
          'display_name': ' Awa ',
        }),
        dto,
      );
      expect(
        UserDto.fromJson({
          'id': 2,
          'email': 'm@exemple.dev',
          'first_name': 'Moussa',
          'last_name': ' Diop',
        }).displayName,
        'Moussa Diop',
      );
      expect(
        UserDto.fromJson({'id': '3', 'email': 'x@exemple.dev'}).displayName,
        isNull,
      );
    });

    test('refuse un JSON sans identifiant ou sans e-mail', () {
      expect(
        () => UserDto.fromJson({'email': 'awa@exemple.dev'}),
        throwsFormatException,
      );
      expect(() => UserDto.fromJson({'id': '1'}), throwsFormatException);
    });

    test('toJson et toDomain', () {
      expect(dto.toJson(), {
        'id': '1',
        'email': 'awa@exemple.dev',
        'display_name': 'Awa',
      });
      expect(
        const UserDto(id: '1', email: 'awa@exemple.dev').toJson(),
        isNot(contains('display_name')),
      );
      expect(dto.toDomain(), user);
    });
  });

  group('AuthRemoteDataSourceImpl', () {
    late _MockApiClient client;
    late AuthRemoteDataSourceImpl source;

    setUp(() {
      client = _MockApiClient();
      source = AuthRemoteDataSourceImpl(client);
    });

    test('login poste l’e-mail et le mot de passe', () async {
      when(
        () => client.postJson('/auth/login', body: any(named: 'body')),
      ).thenAnswer((_) async => const Ok<Json>({}));

      final result = await source.login(email: 'a@b.dev', password: 'x');

      expect(result.isOk, isTrue);
      verify(
        () => client.postJson(
          '/auth/login',
          body: {'email': 'a@b.dev', 'password': 'x'},
        ),
      ).called(1);
    });

    test('me lit l’utilisateur, ou signale un JSON illisible', () async {
      when(() => client.getJson('/auth/me')).thenAnswer(
        (_) async => const Ok<Json>({
          'id': '1',
          'email': 'awa@exemple.dev',
          'display_name': 'Awa',
        }),
      );
      expect(await source.me(), const Ok(dto));

      when(
        () => client.getJson('/auth/me'),
      ).thenAnswer((_) async => const Ok<Json>({'nom': 'x'}));
      expect((await source.me()).isErr, isTrue);

      when(
        () => client.getJson('/auth/me'),
      ).thenAnswer((_) async => const Err<Json>(UnauthorizedFailure()));
      expect(await source.me(), const Err<UserDto>(UnauthorizedFailure()));
    });

    test('logout appelle /auth/logout', () async {
      when(
        () => client.postJson('/auth/logout'),
      ).thenAnswer((_) async => const Ok<Json>({}));

      expect((await source.logout()).isOk, isTrue);
    });
  });

  group('AuthRepositoryImpl', () {
    late _MockRemote remote;
    late AuthRepositoryImpl repository;

    setUp(() {
      remote = _MockRemote();
      repository = AuthRepositoryImpl(remoteDataSource: remote);
    });

    void connexion(Result<void> result) => when(
      () => remote.login(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) async => result);

    test('connecte puis lit l’utilisateur', () async {
      connexion(const Ok(null));
      when(() => remote.me()).thenAnswer((_) async => const Ok(dto));

      expect(
        await repository.login(email: 'awa@exemple.dev', password: 'x'),
        const Ok(user),
      );
    });

    test('un refus devient InvalidCredentialsFailure', () async {
      connexion(const Err(UnauthorizedFailure()));

      expect(
        await repository.login(email: 'awa@exemple.dev', password: 'faux'),
        const Err<User>(InvalidCredentialsFailure()),
      );
      verifyNever(() => remote.me());
    });

    test('un autre échec est propagé tel quel', () async {
      connexion(const Err(NetworkFailure()));

      expect(
        await repository.login(email: 'awa@exemple.dev', password: 'x'),
        const Err<User>(NetworkFailure()),
      );
    });

    test('currentUser et logout passent par la data source', () async {
      when(() => remote.me()).thenAnswer((_) async => const Ok(dto));
      when(() => remote.logout()).thenAnswer((_) async => const Ok(null));

      expect(await repository.currentUser(), const Ok(user));
      expect((await repository.logout()).isOk, isTrue);
    });
  });
}
