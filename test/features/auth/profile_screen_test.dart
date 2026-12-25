import 'dart:typed_data';

import 'package:customer_florex_app/core/error/failure.dart';
import 'package:customer_florex_app/core/network/api_response.dart';
import 'package:customer_florex_app/features/auth/domain/approval_status.dart';
import 'package:customer_florex_app/features/auth/domain/auth_repository.dart';
import 'package:customer_florex_app/features/auth/domain/profile_photo.dart';
import 'package:customer_florex_app/features/auth/domain/user.dart';
import 'package:customer_florex_app/features/auth/presentation/auth_providers.dart';
import 'package:customer_florex_app/features/auth/presentation/profile_photo_view_model.dart';
import 'package:customer_florex_app/features/auth/presentation/session_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_harness.dart';
import '../../support/fixtures.dart';
import '../../support/form_finders.dart';
import '../../support/screen_api.dart';

class _FakePicker implements PhotoPicker {
  _FakePicker(this.photo);

  final PickedPhoto? photo;

  @override
  Future<PickedPhoto?> pick(PhotoSource source) async => photo;
}

class _FakeAvatars implements AvatarRepository {
  _FakeAvatars({this.failure});

  final Failure? failure;
  final uploaded = <PickedPhoto>[];

  @override
  Future<User> uploadAvatar(PickedPhoto photo) async {
    if (failure case final Failure error) throw error;
    uploaded.add(photo);
    return User.fromJson({...userJson(), 'name': 'Priya Deshmukh', 'avatar_url': 'https://cdn.test/a.jpg'});
  }

  @override
  Future<User> removeAvatar() async => User.fromJson({...userJson(), 'name': 'Priya Deshmukh'});
}

/// Answers `PATCH /me` with the saved user, or with [failure].
class _ProfileApi extends ScreenApi {
  _ProfileApi({this.failure});

  final Failure? failure;
  Object? patched;

  @override
  Future<ApiResponse> patch(String path, {Object? body, Map<String, dynamic>? query}) async {
    if (failure case final Failure error) throw error;
    patched = body;
    // Answering an information request sends the account back to be approved.
    if (me['approval_status'] == 'info_requested') me = {...me, 'approval_status': 'pending', 'approval_note': null};
    return ok(me = {...me, ...(body! as Map<String, dynamic>)});
  }
}

PickedPhoto _photo(int bytes) => PickedPhoto(bytes: Uint8List(bytes), filename: 'me.jpg');

void main() {
  group('profile photo', () {
    Future<AppHarness> open(WidgetTester tester, {required PickedPhoto? photo, required _FakeAvatars avatars}) =>
        AppHarness.open(
          tester,
          '/account/profile',
          overrides: [
            photoPickerProvider.overrideWithValue(_FakePicker(photo)),
            avatarRepositoryProvider.overrideWithValue(avatars),
          ],
        );

    Future<void> chooseFromGallery(WidgetTester tester) async {
      await tester.tap(find.byTooltip('Change profile photo'));
      await AppHarness.settle(tester);
      await tester.tap(find.text('Choose from gallery'));
      await AppHarness.settle(tester);
    }

    testWidgets('uploading a photo updates the customer everywhere', (tester) async {
      final avatars = _FakeAvatars();
      final app = await open(tester, photo: _photo(1200), avatars: avatars);

      await chooseFromGallery(tester);

      expect(avatars.uploaded.single.filename, 'me.jpg');
      expect(find.text('Profile photo updated'), findsOneWidget);
      expect(app.container.read(sessionViewModelProvider).value?.avatarUrl, 'https://cdn.test/a.jpg');
    });

    testWidgets('the server\'s message shows when the upload is refused', (tester) async {
      final avatars = _FakeAvatars(
        failure: const ValidationFailure(
          'The given data was invalid.',
          fieldErrors: {
            'photo': ['The photo must be a file of type: jpg, png, webp.'],
          },
        ),
      );
      final app = await open(tester, photo: _photo(1200), avatars: avatars);

      await chooseFromGallery(tester);

      expect(find.text('The photo must be a file of type: jpg, png, webp.'), findsOneWidget);
      expect(app.container.read(sessionViewModelProvider).value?.avatarUrl, isNull);
    });

    testWidgets('a photo still over 2 MB is refused without uploading', (tester) async {
      final avatars = _FakeAvatars();
      await open(tester, photo: _photo(PickedPhoto.maxBytes + 1), avatars: avatars);

      await chooseFromGallery(tester);

      expect(find.text(ProfilePhotoViewModel.tooLargeMessage), findsOneWidget);
      expect(avatars.uploaded, isEmpty);
    });

    testWidgets('backing out of the picker changes nothing', (tester) async {
      final avatars = _FakeAvatars();
      await open(tester, photo: null, avatars: avatars);

      await chooseFromGallery(tester);

      expect(avatars.uploaded, isEmpty);
      expect(find.text('Profile photo updated'), findsNothing);
    });
  });

  group('editing the profile', () {
    testWidgets('the form is open on the screen, with the mobile number read-only and name required', (tester) async {
      await AppHarness.open(tester, '/account/profile', api: _ProfileApi());

      expect(find.widgetWithText(TextField, 'Priya Deshmukh'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'asha@example.com'), findsOneWidget);
      expect(fieldNamed('Mobile number'), findsNothing, reason: 'the number is the identity');
      expect(find.text('+91 98765 43210'), findsWidgets);
      expect(fieldNamed('GSTIN'), findsNothing, reason: 'FLOREX has not asked for the business details');
      expect(find.textContaining('*', findRichText: true), findsWidgets);
      expect(find.text('UPDATE PROFILE'), findsOneWidget);
    });

    testWidgets('saving sends PATCH /me and updates the drawer at once', (tester) async {
      final api = _ProfileApi();
      final app = await AppHarness.open(tester, '/account/profile', api: api);

      await tester.enterText(find.widgetWithText(TextField, 'Priya Deshmukh'), 'Priya Kulkarni');
      await tester.tap(find.text('UPDATE PROFILE'));
      await AppHarness.settle(tester);

      expect(api.patched, {'name': 'Priya Kulkarni', 'email': 'asha@example.com'});
      expect(find.text('Profile updated'), findsOneWidget);

      app.router.go('/home');
      await AppHarness.settle(tester);
      await tester.tap(find.byTooltip('Menu').first);
      await AppHarness.settle(tester);
      expect(find.text('Priya Kulkarni'), findsOneWidget);
    });

    testWidgets('the server\'s field message shows under its field', (tester) async {
      final api = _ProfileApi(
        failure: const ValidationFailure(
          'The given data was invalid.',
          fieldErrors: {
            'email': ['That email address is already on another account.'],
          },
        ),
      );
      await AppHarness.open(tester, '/account/profile', api: api);

      await tester.tap(find.text('UPDATE PROFILE'));
      await AppHarness.settle(tester);

      expect(find.text('That email address is already on another account.'), findsOneWidget);
      expect(find.text('Profile updated'), findsNothing);
    });

    testWidgets('an empty name is stopped on the device with its own message', (tester) async {
      final api = _ProfileApi();
      await AppHarness.open(tester, '/account/profile', api: api);

      await tester.enterText(find.widgetWithText(TextField, 'Priya Deshmukh'), '');
      await tester.tap(find.text('UPDATE PROFILE'));
      await AppHarness.settle(tester);

      expect(find.text('Please enter your full name.'), findsOneWidget);
      expect(api.patched, isNull);
    });

    testWidgets('a wrong email is stopped on the device with its own message', (tester) async {
      final api = _ProfileApi();
      await AppHarness.open(tester, '/account/profile', api: api);

      await tester.enterText(fieldNamed('Email address'), 'asha');
      await tester.tap(find.text('UPDATE PROFILE'));
      await AppHarness.settle(tester);

      expect(find.text('Enter a valid email address, like you@example.com.'), findsOneWidget);
      expect(api.patched, isNull);
    });

    testWidgets('a refusal no field can show is said above the form', (tester) async {
      await AppHarness.open(tester, '/account/profile', api: _ProfileApi(failure: const NetworkFailure()));

      await tester.tap(find.text('UPDATE PROFILE'));
      await AppHarness.settle(tester);

      expect(find.text(const NetworkFailure().message), findsOneWidget);
    });
  });

  group('while FLOREX asks for more information', () {
    testWidgets('the business details are sent and the account waits again', (tester) async {
      final api = _ProfileApi()..me = closedUserJson('info_requested', note: 'Your GSTIN, please.');
      final app = await AppHarness.open(tester, '/account/profile', api: api);

      await tester.tap(find.text('Business'));
      await AppHarness.settle(tester);
      await tester.enterText(fieldNamed('Business name'), 'Asha Flowers');
      await tester.enterText(fieldNamed('GSTIN'), '27ABCDE1234F1Z5');
      await tester.ensureVisible(find.text('UPDATE PROFILE'));
      await tester.tap(find.text('UPDATE PROFILE'));
      await AppHarness.settle(tester);

      expect(api.patched, {
        'name': 'Asha',
        'email': 'asha@example.com',
        'customer_type': 'business',
        'business_name': 'Asha Flowers',
        'gstin': '27ABCDE1234F1Z5',
      });
      expect(find.text('Details sent to FLOREX'), findsOneWidget);
      expect(app.container.read(sessionViewModelProvider).value?.approvalStatus, ApprovalStatus.pending);
      expect(fieldNamed('GSTIN'), findsNothing);
    });

    testWidgets('asked for after the page opened, the missing fields appear', (tester) async {
      final api = _ProfileApi(
        failure: const ValidationFailure('Please check the form.', fieldErrors: {
          'customer_type': ['Choose Individual or Business.'],
        }),
      );
      await AppHarness.open(tester, '/account/profile', api: api);
      expect(find.text('Business'), findsNothing);

      api.me = {...closedUserJson('info_requested'), 'customer_type': null};
      await tester.tap(find.text('UPDATE PROFILE'));
      await AppHarness.settle(tester);

      expect(find.text('Business'), findsOneWidget);
      expect(find.text('Choose Individual or Business.'), findsOneWidget);
    });
  });
}
