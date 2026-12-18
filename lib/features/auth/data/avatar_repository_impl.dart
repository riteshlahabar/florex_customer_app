import '../../../core/network/api_client.dart';
import '../../../core/network/file_upload_client.dart';
import '../domain/auth_repository.dart';
import '../domain/profile_photo.dart';
import '../domain/user.dart';

/// `POST /me/avatar` (multipart, field `photo`) and `DELETE /me/avatar`; both
/// return the same user JSON as `GET /me`.
class AvatarRepositoryImpl implements AvatarRepository {
  AvatarRepositoryImpl({required this._api, required this._uploads});

  static const _path = '/me/avatar';

  final ApiClient _api;
  final FileUploadClient _uploads;

  @override
  Future<User> uploadAvatar(PickedPhoto photo) async => User.fromJson(
        (await _uploads.upload(_path, field: 'photo', bytes: photo.bytes, filename: photo.filename)).object,
      );

  @override
  Future<User> removeAvatar() async => User.fromJson((await _api.delete(_path)).object);
}
