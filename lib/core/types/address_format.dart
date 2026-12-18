/// The one way FLOREX writes an address: Address, Area / Locality,
/// City / Village, Landmark, District, State, PIN code.
///
/// Empty parts are skipped, so an address saved before a field existed reads
/// normally. The server follows the same rule in
/// `App\Support\Address\AddressFormat`.
List<String> addressLines({
  String? fullAddress,
  String? area,
  String? city,
  String? landmark,
  String? district,
  String? state,
  String? pincode,
}) {
  // Named, because a city and its district often share a name.
  final region = switch (_text(district)) {
    final String name when !name.toLowerCase().startsWith('dist') => 'Dist. $name',
    final name => name,
  };

  return [
    ?_text(fullAddress),
    ?_join([_text(area), _text(city)], ', '),
    ?_text(landmark),
    ?_join([_join([region, _text(state)], ', '), _text(pincode)], ' – '),
  ];
}

String? _text(String? value) {
  final text = value?.trim() ?? '';
  return text.isEmpty ? null : text;
}

String? _join(List<String?> parts, String separator) => _text(parts.nonNulls.join(separator));
