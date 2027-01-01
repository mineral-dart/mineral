import 'package:mineral/src/api/common/channel.dart';
import 'package:mineral/src/api/common/channel_permission_overwrite.dart';
import 'package:mineral/src/api/common/embed/message_embed.dart';
import 'package:mineral/src/api/common/emoji.dart';
import 'package:mineral/src/api/common/message.dart';
import 'package:mineral/src/api/common/message_reaction.dart';
import 'package:mineral/src/api/common/polls/poll.dart';
import 'package:mineral/src/api/common/polls/poll_answer_vote.dart';
import 'package:mineral/src/api/common/sticker.dart';
import 'package:mineral/src/api/guild/guild.dart';
import 'package:mineral/src/api/guild/guild_scheduled_event.dart';
import 'package:mineral/src/api/guild/invite.dart';
import 'package:mineral/src/api/guild/member.dart';
import 'package:mineral/src/api/guild/moderation/auto_moderation_rule.dart';
import 'package:mineral/src/api/guild/role.dart';
import 'package:mineral/src/api/guild/voice_state.dart';
import 'package:mineral/src/api/guild/webhook.dart';
import 'package:mineral/src/api/private/user.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/services/marshaller/marshaller.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/serializers/channel_permission_overwrite_serializer.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/serializers/channel_serializer.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/serializers/embed_serializer.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/serializers/emoji_serializer.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/serializers/guild_scheduled_event_serializer.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/serializers/guild_serializer.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/serializers/invite_serializer.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/serializers/member_serializer.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/serializers/message_reaction_serializer.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/serializers/message_serializer.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/serializers/poll_answer_vote_serializer.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/serializers/poll_serializer.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/serializers/role_serializer.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/serializers/rule_serializer.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/serializers/sticker_serializer.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/serializers/user_serializer.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/serializers/voice_state_serializer.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/serializers/webhook_serializer.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/types/serializer.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/voice_states.dart';

final class SerializerBucket(MarshallerContract marshaller, EntityContext ctx) {
  final SerializerContract<Channel> channels = ChannelSerializer(
    marshaller,
    ctx,
  );

  final SerializerContract<Guild> guild = GuildSerializer(marshaller, ctx);

  final PayloadSerializerContract<Member> member = MemberSerializer(
    marshaller,
    ctx,
  );

  final PayloadSerializerContract<User> user = UserSerializer(marshaller, ctx);

  final PayloadSerializerContract<Role> role = RoleSerializer(marshaller, ctx);

  final SerializerContract<Emoji> emojis = EmojiSerializer(marshaller, ctx);

  final SerializerContract<Sticker> sticker = StickerSerializer(marshaller);

  final SerializerContract<Invite> invite = InviteSerializer(marshaller, ctx);

  final SerializerContract<ChannelPermissionOverwrite>
  channelPermissionOverwrite = ChannelPermissionOverwriteSerializer(marshaller);

  final SerializerContract<Message> message = MessageSerializer(
    marshaller,
    ctx,
  );

  final SerializerContract<MessageEmbed> embed = EmbedSerializer(marshaller);

  final SerializerContract<Poll> poll = PollSerializer(marshaller);

  final SerializerContract<VoiceState> voice = VoiceStateSerializer(ctx);

  final VoiceStates voiceStates = VoiceStates();

  final SerializerContract<MessageReaction> reaction =
      MessageReactionSerializer(marshaller, ctx);

  final SerializerContract<PollAnswerVote> pollAnswerVote =
      PollAnswerVoteSerializer(marshaller, ctx);

  final SerializerContract<AutoModerationRule> rules = RuleSerializer(
    marshaller,
  );

  final SerializerContract<Webhook> webhook = WebhookSerializer(
    marshaller,
    ctx,
  );

  final SerializerContract<GuildScheduledEvent> scheduledEvent =
      GuildScheduledEventSerializer(marshaller, ctx);
}
