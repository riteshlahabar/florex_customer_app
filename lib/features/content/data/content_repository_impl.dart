import '../../../core/error/failure.dart';
import '../../../core/network/api_client.dart';
import '../domain/content_models.dart';
import '../domain/content_repository.dart';
import '../domain/home_section.dart';

class ContentRepositoryImpl implements ContentRepository, ContactRepository {
  ContentRepositoryImpl(this._api);

  final ApiClient _api;

  static final _slug = RegExp(r'^[a-z0-9-]{1,80}$');

  @override
  Future<List<HomeSection>> home() async => (await _api.get('/content/home'))
      .objects
      .map(HomeSection.fromJson)
      .where((section) => section is! UnknownSection)
      .toList(growable: false);

  @override
  Future<ContentPage> page(String slug) async {
    if (!_slug.hasMatch(slug)) throw const NotFoundFailure();
    return ContentPage.fromJson((await _api.get('/content/pages/$slug')).object);
  }

  @override
  Future<List<FaqGroup>> faqs() async =>
      (await _api.get('/content/faqs')).objects.map(FaqGroup.fromJson).toList(growable: false);

  @override
  Future<List<MenuItem>> serviceLinks() async =>
      (await _api.get('/content/menus/footer_service')).objects.map(MenuItem.fromJson).toList(growable: false);

  @override
  Future<String> send(ContactMessage message) async {
    final data = (await _api.post('/content/contact', body: message.toJson())).object;
    return data['message'] is String ? data['message'] as String : 'Thank you.';
  }
}
