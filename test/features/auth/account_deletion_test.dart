import 'package:customer_florex_app/core/di/core_providers.dart';
import 'package:customer_florex_app/core/error/error_code.dart';
import 'package:customer_florex_app/core/error/failure.dart';
import 'package:customer_florex_app/core/network/api_client.dart';
import 'package:customer_florex_app/core/storage/secure_store.dart';
import 'package:customer_florex_app/core/storage/session_store.dart';
import 'package:customer_florex_app/features/auth/domain/auth_error_codes.dart';
import 'package:customer_florex_app/features/auth/presentation/account_deletion_state.dart';
import 'package:customer_florex_app/features/auth/presentation/account_deletion_view_model.dart';
import 'package:customer_florex_app/features/auth/presentation/session_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/fixtures.dart';

class _MockApi extends Mock implements ApiClient {}

const _sendCode = '/me/deletion/code';
const _delete = '/me/deletion';

/// The view-model over its real repository: what is asked of the server, and
/// that only a deletion the server accepted ends the session.
void main() {
  late _MockApi api;
  late SessionStore sessions;
  late ProviderContainer container;

  setUp(() async {
    api = _MockApi();
    final phone = InMemorySecureStore();
    sessions = SecureSessionStore(phone);
    await sessions.save(StoredSession(token: 'token', expiresAt: DateTime.now().add(const Duration(days: 30))));
    when(() => api.get('/me')).thenAnswer((_) async => ok(userJson()));
    when(() => api.post(_sendCode)).thenAnswer(
      (_) async => ok({'resend_in': 45, 'expires_in_minutes': 7, 'code_length': 4}),
    );
    container = ProviderContainer.test(
      retry: (_, _) => null,
      overrides: [apiClientProvider.overrideWithValue(api), secureStoreProvider.overrideWithValue(phone)],
    )
      ..listen(sessionViewModelProvider, (_, _) {})
      ..listen(accountDeletionViewModelProvider, (_, _) {});
    await container.read(sessionViewModelProvider.future);
  });

  AccountDeletionViewModel vm() => container.read(accountDeletionViewModelProvider.notifier);
  AccountDeletionState state() => container.read(accountDeletionViewModelProvider);
  Future<void> expectStillSignedIn() async {
    expect(container.read(isSignedInProvider), isTrue);
    expect((await sessions.read())?.token, 'token');
  }

  test('the code goes back to the server, then the session is gone from this phone', () async {
    when(() => api.post(_delete, body: any(named: 'body'))).thenAnswer((_) async => ok(null));

    await vm().sendCode();
    expect((state().isCodeSent, state().codeLength, state().resendIn), (true, 4, 45));
    expect(state().expiresIn, const Duration(minutes: 7));
    expect(state().canSendCode, isFalse);

    expect(await vm().delete(' 1234 '), isTrue);
    verify(() => api.post(_delete, body: {'code': '1234'})).called(1);
    expect(container.read(isSignedInProvider), isFalse);
    expect(await sessions.read(), isNull);
  });

  test('an open order refuses the code, and nothing can be deleted', () async {
    when(() => api.post(_sendCode)).thenThrow(const BusinessRuleFailure(ErrorCode.accountHasOpenOrders, 'Open order.'));

    await vm().sendCode();

    expect((state().isCodeSent, state().hasOpenOrders), (false, true));
    expect(await vm().delete('1234'), isFalse);
    verifyNever(() => api.post(_delete, body: any(named: 'body')));
    await expectStillSignedIn();
  });

  test('a code of the wrong length is refused on the field, without a call', () async {
    await vm().sendCode();

    expect(await vm().delete('123'), isFalse);
    expect(state().codeError, contains('4-digit'));
    verifyNever(() => api.post(_delete, body: any(named: 'body')));
  });

  test('a wrong code can be corrected; an expired one needs a new code', () async {
    await vm().sendCode();
    when(() => api.post(_delete, body: any(named: 'body'))).thenThrow(
      const ValidationFailure('Wrong code.', fieldErrors: {
        'code': ['Wrong code.'],
      }),
    );

    expect(await vm().delete('1234'), isFalse);
    expect((state().codeError, state().canDelete), ('Wrong code.', true));
    await expectStillSignedIn();

    when(() => api.post(_delete, body: any(named: 'body')))
        .thenThrow(const BusinessRuleFailure(AuthErrorCodes.otpExpired, 'Expired.'));
    expect(await vm().delete('1234'), isFalse);
    expect(state().canDelete, isFalse);
    await expectStillSignedIn();
  });
}
