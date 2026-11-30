import 'dart:async';
import 'dart:io';

import 'failure.dart';

sealed class Result<T> {
  const Result();

  bool get isOk => this is Ok<T>;

  T? get valueOrNull => switch (this) {
        Ok<T>(:final value) => value,
        Err<T>() => null,
      };

  R when<R>({required R Function(T value) ok, required R Function(AppFailure failure) err}) =>
      switch (this) {
        Ok<T>(:final value) => ok(value),
        Err<T>(:final failure) => err(failure),
      };

  Result<R> map<R>(R Function(T value) transform) => switch (this) {
        Ok<T>(:final value) => Ok<R>(transform(value)),
        Err<T>(:final failure) => Err<R>(failure),
      };
}

final class Ok<T> extends Result<T> {
  const Ok(this.value);
  final T value;
}

final class Err<T> extends Result<T> {
  const Err(this.failure);
  final AppFailure failure;
}

/// Maps any thrown object to a user-safe [AppFailure].
AppFailure failureFromException(Object error) {
  if (error is AppFailure) return error;
  if (error is TimeoutException ||
      error is SocketException ||
      error is HttpException ||
      error is TlsException) {
    return NetworkFailure(cause: error);
  }
  if (error is FileSystemException) return StorageFailure(cause: error);
  return UnknownFailure(cause: error);
}