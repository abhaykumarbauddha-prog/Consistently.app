/// Lifecycle status of a persisted focus session stored as explicit wire text.
enum FocusSessionStatus {
  running('running'),
  completed('completed'),
  stoppedEarly('stopped_early');

  const FocusSessionStatus(this.wireValue);

  final String wireValue;

  static FocusSessionStatus fromWire(String value) {
    return FocusSessionStatus.values.firstWhere(
      (FocusSessionStatus s) => s.wireValue == value,
      orElse: () => throw FormatException('Unknown FocusSessionStatus: $value'),
    );
  }
}
