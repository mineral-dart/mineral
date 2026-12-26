import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/services.dart';
import 'package:mineral/src/domains/common/utils/attachment.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/base_part.dart';
import 'package:mineral/src/infrastructure/internals/datastore/route_segment.dart';

final class InteractionPart extends BasePart
    implements InteractionPartContract {
  /// Sent when the builder has no allowed mentions of its own.
  final AllowedMentions? allowedMentions;

  InteractionPart(super.marshaller, super.dataStore, {this.allowedMentions});

  @override
  Future<void> replyInteraction(
    Snowflake id,
    String token,
    MessageBuilder builder,
    bool ephemeral,
  ) => _respond(
    InteractionCallbackType.channelMessageWithSource,
    id,
    token,
    builder,
    ephemeral: ephemeral,
  );

  @override
  Future<void> updateMessage(
    Snowflake id,
    String token,
    MessageBuilder builder,
  ) => _respond(InteractionCallbackType.updateMessage, id, token, builder);

  Future<void> _respond(
    InteractionCallbackType type,
    Snowflake id,
    String token,
    MessageBuilder builder, {
    bool ephemeral = false,
  }) async {
    final (components, files) = makeAttachmentFromBuilder(builder);
    final mentions = builder.allowedMentions ?? allowedMentions;

    int flags = MessageFlagType.isComponentV2.value;
    if (ephemeral) {
      flags += MessageFlagType.ephemeral.value;
    }

    final req = Request.auto(
      endpoint: '/interactions/${idSegment(id)}/${textSegment(token)}/callback',
      body: {
        'type': type.value,
        'data': {
          'flags': flags,
          'components': components,
          if (mentions != null) 'allowed_mentions': mentions.toJson(),
        },
      },
      files: files,
    );

    await dataStore.requestBucket.post<Map>(req);
  }

  @override
  Future<void> editInteraction(
    Snowflake id,
    String token,
    MessageBuilder builder,
    bool ephemeral,
  ) async {
    final (components, files) = makeAttachmentFromBuilder(builder);
    final mentions = builder.allowedMentions ?? allowedMentions;

    int flags = MessageFlagType.isComponentV2.value;
    if (ephemeral) {
      flags += MessageFlagType.ephemeral.value;
    }

    final req = Request.auto(
      endpoint:
          '/webhooks/${idSegment(id)}/${textSegment(token)}/messages/@original',
      body: {
        'flags': flags,
        'components': components,
        if (mentions != null) 'allowed_mentions': mentions.toJson(),
      },
      files: files,
    );

    await dataStore.requestBucket.patch<Map<String, dynamic>>(req);
  }

  @override
  Future<void> deleteInteraction(Snowflake id, String token) async {
    final req = Request.json(
      endpoint:
          '/webhooks/${idSegment(id)}/${textSegment(token)}/messages/@original',
    );
    await dataStore.requestBucket.delete<Map<String, dynamic>>(req);
  }

  @override
  Future<void> noReplyInteraction(
    Snowflake id,
    String token,
    bool ephemeral,
  ) async {
    final req = Request.json(
      endpoint: '/interactions/${idSegment(id)}/${textSegment(token)}/callback',
      body: {
        'type': InteractionCallbackType.deferredUpdateMessage.value,
        'data': {if (ephemeral) 'flags': MessageFlagType.ephemeral.value},
      },
    );

    await dataStore.requestBucket.post<Map<String, dynamic>>(req);
  }

  @override
  Future<Snowflake> createFollowup(
    Snowflake id,
    String token,
    MessageBuilder builder,
    bool ephemeral,
  ) async {
    final (components, files) = makeAttachmentFromBuilder(builder);
    final mentions = builder.allowedMentions ?? allowedMentions;

    int flags = MessageFlagType.isComponentV2.value;
    if (ephemeral) {
      flags += MessageFlagType.ephemeral.value;
    }

    final req = Request.auto(
      endpoint: '/webhooks/${idSegment(id)}/${textSegment(token)}',
      body: {
        'flags': flags,
        'components': components,
        if (mentions != null) 'allowed_mentions': mentions.toJson(),
      },
      files: files,
    );

    final body = await dataStore.requestBucket.post<Map<String, dynamic>>(req);
    return Snowflake.parse(body['id']);
  }

  @override
  Future<void> editFollowup(
    Snowflake botId,
    String token,
    Snowflake messageId,
    MessageBuilder builder,
    bool ephemeral,
  ) async {
    final (components, files) = makeAttachmentFromBuilder(builder);
    final mentions = builder.allowedMentions ?? allowedMentions;

    int flags = MessageFlagType.isComponentV2.value;
    if (ephemeral) {
      flags += MessageFlagType.ephemeral.value;
    }

    final req = Request.auto(
      endpoint:
          '/webhooks/${idSegment(botId)}/${textSegment(token)}/messages/${idSegment(messageId)}',
      body: {
        'flags': flags,
        'components': components,
        if (mentions != null) 'allowed_mentions': mentions.toJson(),
      },
      files: files,
    );

    await dataStore.requestBucket.patch<Map>(req);
  }

  @override
  Future<void> waitInteraction(
    Snowflake id,
    String token, {
    bool ephemeral = true,
  }) async {
    final req = Request.json(
      endpoint: '/interactions/${idSegment(id)}/${textSegment(token)}/callback',
      body: {
        'type': InteractionCallbackType.deferredChannelMessageWithSource.value,
        'data': {if (ephemeral) 'flags': MessageFlagType.ephemeral.value},
      },
    );

    await dataStore.requestBucket.post<Map>(req);
  }

  @override
  Future<void> deleteFollowup(
    Snowflake botId,
    String token,
    Snowflake messageId,
  ) async {
    final req = Request.json(
      endpoint:
          '/webhooks/${idSegment(botId)}/${textSegment(token)}/messages/${idSegment(messageId)}',
    );
    await dataStore.requestBucket.delete<Map<String, dynamic>>(req);
  }

  @override
  Future<void> sendModal(Snowflake id, String token, ModalBuilder modal) async {
    final req = Request.json(
      endpoint: '/interactions/${idSegment(id)}/${textSegment(token)}/callback',
      body: {
        'type': InteractionCallbackType.modal.value,
        'data': modal.build(),
      },
    );

    await dataStore.requestBucket.post<Map<String, dynamic>>(req);
  }

  @override
  Future<void> sendAutocompleteResult(
    Snowflake id,
    String token,
    List<Choice> choices,
  ) async {
    final req = Request.json(
      endpoint: '/interactions/${idSegment(id)}/${textSegment(token)}/callback',
      body: {
        'type':
            InteractionCallbackType.applicationCommandAutocompleteResult.value,
        'data': {
          'choices': choices
              .map((c) => {'name': c.name, 'value': c.value})
              .toList(),
        },
      },
    );

    await dataStore.requestBucket.post<Map<String, dynamic>>(req);
  }
}
