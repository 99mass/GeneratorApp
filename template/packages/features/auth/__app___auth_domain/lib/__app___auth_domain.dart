/// Feature Auth — couche domain.
///
/// Ne dépend d'aucun framework : uniquement de `__app___core`.
library;

export 'src/entities/email_address.dart';
export 'src/entities/user.dart';
export 'src/failures/auth_failures.dart';
export 'src/repositories/auth_repository.dart';
export 'src/usecases/login_use_case.dart';
export 'src/usecases/logout_use_case.dart';
export 'src/usecases/restore_session_use_case.dart';
