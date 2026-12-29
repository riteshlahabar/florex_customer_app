/// What a customer can report. The names are the API's.
enum ReportTarget {
  review,
  question,
  answer;

  /// Matches one of the names and nothing else, for the route.
  static const pattern = 'review|question|answer';
}

/// Why. The names are the API's.
enum ReportReason { spam, offensive, wrong, other }

/// The review, question or answer being reported. An answer goes by the id of
/// its question.
typedef ReportedContent = ({String productSlug, ReportTarget target, int id});

/// Telling FLOREX that something customers can read is wrong.
abstract interface class ContentReporter {
  /// Once per customer for each item. Returns the server's thank-you.
  Future<String> report(ReportedContent content, {required ReportReason reason, String? note});
}
