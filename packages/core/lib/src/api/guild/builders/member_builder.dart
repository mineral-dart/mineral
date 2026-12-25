final class MemberBuilder {
  String? nickname;
  bool? isMuted;
  bool? isDeafened;

  @Deprecated('Has no effect. Use Member.exclude or Member.unExclude.')
  bool? isExcluded;

  MemberBuilder({
    this.nickname,
    this.isMuted,
    this.isDeafened,
    @Deprecated('Has no effect. Use Member.exclude or Member.unExclude.')
    this.isExcluded,
  });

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

  @Deprecated('Has no effect. Use Member.exclude or Member.unExclude.')
  MemberBuilder exclude(bool value) {
    isExcluded = value;
    return this;
  }
}
