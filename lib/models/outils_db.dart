String? dateVersDb(DateTime? d) => d?.toIso8601String();

DateTime? dateDepuisDb(Object? v) =>
    v == null ? null : DateTime.parse(v as String);