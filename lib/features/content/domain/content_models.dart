import 'package:flutter/foundation.dart';

import '../../../core/json/json_reader.dart';
import '../../../core/types/server_date.dart';

@immutable
class Banner {
  const Banner({required this.id, this.title, this.subtitle, this.image, this.ctaText, this.ctaLink});

  factory Banner.fromJson(Map<String, dynamic> json) => Banner(
        id: json.integer('id'),
        title: json.strOrNull('title'),
        subtitle: json.strOrNull('subtitle'),
        image: json.strOrNull('image'),
        ctaText: json.strOrNull('cta_text'),
        ctaLink: json.strOrNull('cta_link'),
      );

  final int id;
  final String? title;
  final String? subtitle;
  final String? image;
  final String? ctaText;
  final String? ctaLink;
}

@immutable
class Faq {
  const Faq({required this.id, required this.question, required this.answer});

  factory Faq.fromJson(Map<String, dynamic> json) =>
      Faq(id: json.integer('id'), question: json.str('question'), answer: json.str('answer'));

  final int id;
  final String question;
  final String answer;
}

@immutable
class FaqGroup {
  const FaqGroup({required this.category, required this.items});

  factory FaqGroup.fromJson(Map<String, dynamic> json) =>
      FaqGroup(category: json.strOrNull('category') ?? '', items: json.list('items', Faq.fromJson));

  final String category;
  final List<Faq> items;
}

@immutable
class MenuItem {
  const MenuItem({required this.id, required this.label, required this.url, this.children = const []});

  factory MenuItem.fromJson(Map<String, dynamic> json) => MenuItem(
        id: json.integer('id'),
        label: json.str('label'),
        url: json.str('url'),
        children: json.list('children', MenuItem.fromJson),
      );

  final int id;
  final String label;
  final String url;
  final List<MenuItem> children;
}

/// A CMS page. [body] is HTML the server already sanitised; render it with an
/// HTML widget that does not run scripts.
@immutable
class ContentPage {
  const ContentPage({required this.slug, required this.title, this.body, this.updatedOn});

  factory ContentPage.fromJson(Map<String, dynamic> json) => ContentPage(
        slug: json.str('slug'),
        title: json.str('title'),
        body: json.strOrNull('body'),
        updatedOn: ServerDate.maybe(json['updated_on']),
      );

  final String slug;
  final String title;
  final String? body;
  final ServerDate? updatedOn;
}

/// A contact-form message.
@immutable
class ContactMessage {
  const ContactMessage({required this.name, required this.contact, required this.topic, required this.message, this.orderNumber});

  final String name;
  final String contact;
  final String topic;
  final String message;
  final String? orderNumber;

  Map<String, dynamic> toJson() => {
        'name': name.trim(),
        'contact': contact.trim(),
        'topic': topic,
        'message': message.trim(),
        if (orderNumber != null && orderNumber!.trim().isNotEmpty) 'order_number': orderNumber!.trim(),
      };
}
