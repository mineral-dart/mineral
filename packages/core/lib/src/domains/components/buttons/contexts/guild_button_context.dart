import 'package:mineral/src/api/guild/member.dart';
import 'package:mineral/src/domains/components/buttons/button_context_base.dart';

final class GuildButtonContext extends ButtonContextBase {
  /// The member who clicked the button.
  final Member member;

  GuildButtonContext({
    required super.id,
    required super.applicationId,
    required super.token,
    required super.version,
    required super.customId,
    required super.channelId,
    required super.messageId,
    required super.ctx,
    required this.member,
  });
}
