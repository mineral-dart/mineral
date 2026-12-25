import 'package:mineral/src/api/guild/exclusion.dart';

final class MemberBuilder {
  String? nickname;
  bool? isMuted;
  bool? isDeafened;

  /// The change to the exclusion of the member. `null` leaves it as it is.
  Exclusion? exclusion;

  @Deprecated('Has no effect. Use the exclude parameter of MemberBuilder.')
  bool? isExcluded;

  MemberBuilder({
    this.nickname,
    this.isMuted,
    this.isDeafened,
    Exclusion? exclude,
    @Deprecated('Has no effect. Use the exclude parameter of MemberBuilder.')
    this.isExcluded,
  }) : exclusion = exclude;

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

  @Deprecated('Has no effect. Use the exclude parameter of MemberBuilder.')
  MemberBuilder exclude(bool value) {
    isExcluded = value;
    return this;
  }
}
