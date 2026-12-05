import '../../../core/network/api_client.dart';
import '../domain/app_bootstrap.dart';
import '../domain/app_repository.dart';

class AppRepositoryImpl implements AppRepository {
  AppRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<AppBootstrap> bootstrap() async => AppBootstrap.fromJson((await _api.get('/content/bootstrap')).object);
}
