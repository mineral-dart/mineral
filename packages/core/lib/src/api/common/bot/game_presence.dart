enum GamePresence(final int value) {
  unknown(-1),
  game(0),
  streaming(1),
  listening(2),
  watching(3),
  custom(4),
  competing(5);

  @override
  String toString() => value.toString();
}

class Timestamp({required var DateTime? start, required var DateTime? end}) {
  factory from({required dynamic payload}) {
    return Timestamp(
      start: payload['start'] != null
          ? DateTime.fromMillisecondsSinceEpoch(payload['start'] as int)
          : null,
      end: payload['end'] != null
          ? DateTime.fromMillisecondsSinceEpoch(payload['end'] as int)
          : null,
    );
  }
}
