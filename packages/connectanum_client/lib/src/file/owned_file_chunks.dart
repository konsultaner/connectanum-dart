// Internal ownership marker for the filesystem source factory. Each chunk must
// remain stable after subsequent reads before the sender may prefetch one.
final _ownedFileChunkSources = Expando<bool>();

void registerOwnedFileChunks(Object source) =>
    _ownedFileChunkSources[source] = true;
bool hasOwnedFileChunks(Object source) =>
    _ownedFileChunkSources[source] == true;
