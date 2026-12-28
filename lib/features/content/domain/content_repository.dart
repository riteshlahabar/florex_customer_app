import 'content_models.dart';
import 'home_section.dart';

/// Admin-managed content: the home screen, CMS pages and FAQs.
abstract interface class ContentRepository {
  /// Known sections only; unknown types are dropped here.
  Future<List<HomeSection>> home();
  Future<ContentPage> page(String slug);
  Future<List<FaqGroup>> faqs();

  /// The website footer's customer service links: delivery, policies...
  Future<List<MenuItem>> serviceLinks();
}

/// The contact form - a write, kept apart from the read-only content.
abstract interface class ContactRepository {
  /// Returns the server's acknowledgement message.
  Future<String> send(ContactMessage message);
}
