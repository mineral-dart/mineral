import 'package:mineral/src/api/guild/exclusion.dart';

final class MemberBuilder({
  var String? nickname,
  var bool? isMuted,
  var bool? isDeafened,
  Exclusion? exclude,
}) {
  /// The change to the exclusion of the member. `null` leaves it as it is.
  Exclusion? exclusion = exclude;

  MemberBuilder setNickname(String value) {
    nickname = value;
    return this;
  }

  MemberBuilder mute(bool value) {
    isMuted = value;
    return this;
  }

  MemberBuilder deafen(bool value) {
    isDeafened = value;
    return this;
  }
}
