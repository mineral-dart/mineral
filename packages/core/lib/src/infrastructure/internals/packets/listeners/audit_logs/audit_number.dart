/// Discord sends the numbers of an audit log entry as texts.
int auditNumber(Object? raw) => int.tryParse('$raw') ?? 0;
