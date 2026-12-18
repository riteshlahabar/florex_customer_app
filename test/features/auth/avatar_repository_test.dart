import 'dart:typed_data';

import 'package:customer_florex_app/core/error/failure.dart';
import 'package:customer_florex_app/core/network/api_client.dart';
import 'package:customer_florex_app/core/network/file_upload_client.dart';
import 'package:customer_florex_app/features/auth/data/avatar_repository_impl.dart';
import 'package:customer_florex_app/features/auth/domain/profile_photo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/fixtures.dart';

class _MockApi extends Mock implements ApiClient {}

class _MockUploads extends Mock implements FileUploadClient {}

void main() {
  late _MockApi api;
  late _MockUploads uploads;
  late AvatarRepositoryImpl repository;

  setUp(() {
    api = _MockApi();
    uploads = _MockUploads();
    repository = AvatarRepositoryImpl(api: api, uploads: uploads);
  });

  test('uploads the photo as the multipart field "photo" and reads the user back', () async {
    final bytes = Uint8List.fromList([1, 2, 3]);
    when(
      () => uploads.upload(
        any(),
        field: any(named: 'field'),
        bytes: any(named: 'bytes'),
        filename: any(named: 'filename'),
      ),
    ).thenAnswer((_) async => ok({...userJson(), 'avatar_url': 'https://cdn.test/a.jpg'}));

    final user = await repository.uploadAvatar(PickedPhoto(bytes: bytes, filename: 'me.png'));

    expect(user.avatarUrl, 'https://cdn.test/a.jpg');
    verify(() => uploads.upload('/me/avatar', field: 'photo', bytes: bytes, filename: 'me.png')).called(1);
  });

  test('an upload the server refuses surfaces its failure', () async {
    when(
      () => uploads.upload(
        any(),
        field: any(named: 'field'),
        bytes: any(named: 'bytes'),
        filename: any(named: 'filename'),
      ),
    ).thenThrow(const ValidationFailure('Too large', fieldErrors: {'photo': ['Too large']}));

    expect(
      () => repository.uploadAvatar(PickedPhoto(bytes: Uint8List(1), filename: 'me.jpg')),
      throwsA(isA<ValidationFailure>()),
    );
  });

  test('removing the photo calls DELETE /me/avatar', () async {
    when(() => api.delete('/me/avatar')).thenAnswer((_) async => ok({...userJson(), 'avatar_url': null}));

    final user = await repository.removeAvatar();

    expect(user.avatarUrl, isNull);
  });
}
