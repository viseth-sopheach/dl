import 'result.dart';

/// Human-readable message for any thrown object. Never exposes raw details.
String userMessage(Object error) => failureFromException(error).message;
