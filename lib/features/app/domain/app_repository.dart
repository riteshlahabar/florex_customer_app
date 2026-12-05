import 'app_bootstrap.dart';

abstract interface class AppRepository {
  Future<AppBootstrap> bootstrap();
}
