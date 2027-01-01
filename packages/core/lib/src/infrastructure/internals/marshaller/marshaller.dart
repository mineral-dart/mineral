import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/services.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/runtime_state.dart';
import 'package:mineral/src/infrastructure/internals/datastore/datastore.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/cache_key.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/outage_tolerant_cache.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/serializer_bucket.dart';

/// Composition output for the marshaller / datastore / entity-context
/// cluster: three objects whose dependencies are mutually circular by nature
/// (entities call DataStore, DataStore is built using Marshaller, Marshaller's
/// serializers construct entities). Returned by [composeDataLayer], which is
/// the only sanctioned entry point for building these three together.
typedef DataLayerComposition = ({
  MarshallerContract marshaller,
  DataStoreContract dataStore,
  EntityContext entityContext,
});

final class Marshaller._({
  @override required final LoggerContract logger,
  @override required final CacheProviderContract? cache,
}) implements MarshallerContract {
  @override
  final CacheKey cacheKey = CacheKey();

  late final SerializerBucket _serializers;

  @override
  SerializerBucket get serializers => _serializers;
}

/// Constructs the cyclic Marshaller / DataStore / EntityContext cluster in
/// one step. The cycle is closed in this single function: outside this file
/// the three components appear fully formed and immutable.
DataLayerComposition composeDataLayer({
  required LoggerContract marshallerLogger,
  required LoggerContract dataStoreLogger,
  required LoggerContract httpLogger,
  required CacheProviderContract? cache,
  required HttpClientContract httpClient,
  required WebsocketOrchestratorContract wss,
  required RuntimeState runtimeState,
  AllowedMentions? allowedMentions,
}) {
  final marshaller = Marshaller._(
    logger: marshallerLogger,
    cache: cache == null ? null : OutageTolerantCache(cache, marshallerLogger),
  );
  final dataStore = DataStore(
    client: httpClient,
    marshaller: marshaller,
    logger: dataStoreLogger,
    httpLogger: httpLogger,
    allowedMentions: allowedMentions,
  );
  final entityContext = EntityContext(
    datastore: dataStore,
    wss: wss,
    logger: dataStoreLogger,
    runtimeState: runtimeState,
  );
  marshaller._serializers = SerializerBucket(marshaller, entityContext);
  return (
    marshaller: marshaller,
    dataStore: dataStore,
    entityContext: entityContext,
  );
}
