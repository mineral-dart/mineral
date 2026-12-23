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
import 'package:mineral/src/infrastructure/internals/marshaller/voice_state_index.dart';

final class SerializerBucket {
  final SerializerContract<Channel> channels;

  final SerializerContract<Guild> guild;

  final PayloadSerializerContract<Member> member;

  final PayloadSerializerContract<User> user;

  final PayloadSerializerContract<Role> role;

  final SerializerContract<Emoji> emojis;

  final SerializerContract<Sticker> sticker;

  final SerializerContract<Invite> invite;

  final SerializerContract<ChannelPermissionOverwrite>
  channelPermissionOverwrite;

  final SerializerContract<Message> message;

  final SerializerContract<MessageEmbed> embed;

  final SerializerContract<Poll> poll;

  final SerializerContract<VoiceState> voice;

  final VoiceStateIndex voiceStateIndex;

  final SerializerContract<MessageReaction> reaction;

  final SerializerContract<PollAnswerVote> pollAnswerVote;

  final SerializerContract<AutoModerationRule> rules;

  final SerializerContract<Webhook> webhook;

  final SerializerContract<GuildScheduledEvent> scheduledEvent;

  SerializerBucket(MarshallerContract marshaller, EntityContext ctx)
    : channels = ChannelSerializer(marshaller, ctx),
      guild = GuildSerializer(marshaller, ctx),
      member = MemberSerializer(marshaller, ctx),
      user = UserSerializer(marshaller, ctx),
      role = RoleSerializer(marshaller, ctx),
      emojis = EmojiSerializer(marshaller, ctx),
      sticker = StickerSerializer(marshaller),
      channelPermissionOverwrite = ChannelPermissionOverwriteSerializer(
        marshaller,
      ),
      message = MessageSerializer(marshaller, ctx),
      embed = EmbedSerializer(marshaller),
      poll = PollSerializer(marshaller),
      voice = VoiceStateSerializer(marshaller, ctx),
      voiceStateIndex = VoiceStateIndex(
        cache: marshaller.cache,
        cacheKey: marshaller.cacheKey,
      ),
      reaction = MessageReactionSerializer(marshaller, ctx),
      pollAnswerVote = PollAnswerVoteSerializer(marshaller, ctx),
      rules = RuleSerializer(marshaller),
      invite = InviteSerializer(marshaller, ctx),
      webhook = WebhookSerializer(marshaller, ctx),
      scheduledEvent = GuildScheduledEventSerializer(marshaller, ctx);
}
