import 'dart:async';

import 'package:customer_florex_app/core/di/core_providers.dart';
import 'package:customer_florex_app/core/error/failure.dart';
import 'package:customer_florex_app/features/auth/domain/approval_status.dart';
import 'package:customer_florex_app/features/auth/domain/auth_repository.dart';
import 'package:customer_florex_app/features/auth/domain/user.dart';
import 'package:customer_florex_app/features/auth/presentation/auth_providers.dart';
import 'package:customer_florex_app/features/auth/presentation/session_view_model.dart';
import 'package:customer_florex_app/features/auth/presentation/widgets/session_refresher.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/fixtures.dart';

class _MockAuth extends Mock implements AuthRepository {}

class _MockProfile extends Mock implements ProfileRepository {}

/// How the app hears that FLOREX approved or suspended the customer.
void main() {
  late _MockAuth auth;
  late _MockProfile profile;
  late ProviderContainer container;

  final pending = User.fromJson(closedUserJson('pending'));
  final approved = User.fromJson(userJson());

  setUp(() {
    auth = _MockAuth();
    profile = _MockProfile();
    when(auth.hasSession).thenAnswer((_) async => true);
    when(auth.refreshIfExpiringSoon).thenAnswer((_) async {});
    when(auth.signOut).thenAnswer((_) async {});
    when(profile.me).thenAnswer((_) async => pending);
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        profileRepositoryProvider.overrideWithValue(profile),
      ],
    );
    addTearDown(container.dispose);
  });

  Future<void> open() async {
    container.listen(sessionViewModelProvider, (_, _) {});
    await container.read(sessionViewModelProvider.future);
  }

  SessionViewModel session() => container.read(sessionViewModelProvider.notifier);
  User? current() => container.read(sessionViewModelProvider).value;

  test('refreshing notices the approval; a failed refresh changes nothing', () async {
    await open();

    when(profile.me).thenThrow(const NetworkFailure());
    expect(await session().refreshUser(), isA<NetworkFailure>());
    expect(current(), pending);

    when(profile.me).thenAnswer((_) async => approved);
    expect(await session().refreshUser(), isNull);
    expect(current()?.approvalStatus, ApprovalStatus.approved);
  });

  test('an answer that lands after a sign-out does not sign the customer back in', () async {
    await open();
    final answer = Completer<User>();
    when(profile.me).thenAnswer((_) => answer.future);

    final refreshing = session().refreshUser();
    await session().signOut();
    answer.complete(approved);
    await refreshing;

    expect(current(), isNull);
  });

  test('calls refused for approval ask who the customer is now, once between them', () async {
    await open();
    clearInteractions(profile);
    final answer = Completer<User>();
    when(profile.me).thenAnswer((_) => answer.future);

    container.read(approvalRequiredSignalProvider)
      ..notify()
      ..notify();
    await Future<void>.delayed(Duration.zero);
    answer.complete(approved);
    await container.pump();

    verify(profile.me).called(1);
    expect(current(), approved);
  });

  testWidgets('coming back to the app asks again', (tester) async {
    await open();
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const SessionRefresher(child: SizedBox())),
    );
    await tester.pump();
    expect(current(), pending);

    when(profile.me).thenAnswer((_) async => approved);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();

    expect(current(), approved);
  });
}
