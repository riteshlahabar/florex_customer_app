import 'package:flutter/foundation.dart' show immutable;

import '../../../core/json/json_reader.dart';
import '../../catalog/domain/category.dart';
import '../../content/domain/content_models.dart';

/// Minimum and latest supported versions for one platform.
@immutable
class VersionPolicy {
  const VersionPolicy({required this.minimum, required this.latest, this.storeUrl});

  factory VersionPolicy.fromJson(Map<String, dynamic> json) => VersionPolicy(
        minimum: json.strOrNull('minimum') ?? '0.0.0',
        latest: json.strOrNull('latest') ?? '0.0.0',
        storeUrl: json.strOrNull('store_url'),
      );

  final String minimum;
  final String latest;
  final String? storeUrl;
}

/// Everything a cold start needs, from one `GET /content/bootstrap`.
@immutable
class AppBootstrap {
  const AppBootstrap({required this.settings, required this.menu, required this.categories, required this.versions});

  factory AppBootstrap.fromJson(Map<String, dynamic> json) {
    final versions = json.objOrNull('versions') ?? const <String, dynamic>{};
    return AppBootstrap(
      settings: json.objOrNull('settings') ?? const {},
      menu: json.list('menu', MenuItem.fromJson),
      categories: json.list('categories', Category.fromJson),
      versions: {
        for (final entry in versions.entries)
          if (entry.value is Map<String, dynamic>) entry.key: VersionPolicy.fromJson(entry.value as Map<String, dynamic>),
      },
    );
  }

  /// Admin-editable settings (store name, contact topics, delivery copy...).
  final Map<String, dynamic> settings;
  final List<MenuItem> menu;
  final List<Category> categories;
  final Map<String, VersionPolicy> versions;

  /// The store's name as admin set it (`brand.name`), or null when unset.
  String? get brandName {
    final name = settings['brand.name'];
    return name is String && name.trim().isNotEmpty ? name.trim() : null;
  }
}
