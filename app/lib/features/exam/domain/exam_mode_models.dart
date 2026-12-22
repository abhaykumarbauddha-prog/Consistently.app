/// Lifecycle status for Exam Mode stored as explicit wire text.
enum ExamModeStatus {
  active('active'),
  ended('ended');

  const ExamModeStatus(this.wireValue);

  final String wireValue;

  static ExamModeStatus fromWire(String value) {
    return ExamModeStatus.values.firstWhere(
      (ExamModeStatus s) => s.wireValue == value,
      orElse: () => throw FormatException('Unknown ExamModeStatus: $value'),
    );
  }
}
