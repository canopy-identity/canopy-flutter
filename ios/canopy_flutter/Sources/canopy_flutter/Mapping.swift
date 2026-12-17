import Canopy
import Foundation

// Conversions between the Canopy SDK for iOS's types and the channel's messages. Nothing here
// carries a token: the snapshot carries the ID token's claims, never the token itself.

/// The code every error thrown across the channel carries; its details are an `ErrorMessage`.
let canopyErrorCode = "canopy"

/// Any failure as the channel reports it: a `CanopyError` as it is, the person closing the
/// browser sheet as `cancelled`, and anything else as the SDK reports a failure it did not make
/// itself, a refusal with the code `server_error`.
func errorMessage(of error: any Error) -> ErrorMessage {
  if error is CancellationError {
    return ErrorMessage(kind: .cancelled)
  }

  guard let error = error as? CanopyError else {
    return ErrorMessage(kind: .refused, code: "server_error", detail: failureDescription(of: error))
  }

  switch error {
  case .refused(let code, let description, let status, let retryAfterSeconds, let details):
    return ErrorMessage(
      kind: .refused,
      code: code,
      detail: description,
      status: status.map { Int64($0) },
      retryAfterSeconds: retryAfterSeconds,
      signupFieldProblems: error.signupFieldProblems.map(\.channelMessage),
      effectiveTo: details?.effectiveTo
    )
  case .unreachable(let url, let reason):
    return ErrorMessage(kind: .unreachable, url: url.absoluteString, reason: reason)
  case .unsupportedRedirectURI(let url):
    return ErrorMessage(kind: .unsupportedRedirectUri, url: url.absoluteString)
  }
}

/// The error to throw across the channel for `error`.
func channelError(of error: any Error) -> PigeonError {
  let message = errorMessage(of: error)
  let text = error is CanopyError ? String(describing: error) : failureDescription(of: error)

  return PigeonError(code: canopyErrorCode, message: text, details: message)
}

/// A failure that is not Canopy's, named by its type alone: its text can hold what it was
/// reading, and apps log errors. A Keychain failure keeps its status, which holds nothing private.
func failureDescription(of error: any Error) -> String {
  if let failure = error as? KeychainTokenStore.Failure {
    return "Failed with \(String(reflecting: type(of: failure))) (status \(failure.status))."
  }

  return "Failed with \(String(reflecting: type(of: error)))."
}

/// A claim's value as the channel carries it: a string, a boolean, a whole or other number, a
/// list, a map or nothing.
enum ClaimValue: Decodable {
  case null
  case bool(Bool)
  case integer(Int64)
  case number(Double)
  case string(String)
  case list([ClaimValue])
  case map([String: ClaimValue])

  init(from decoder: any Decoder) throws {
    let container = try decoder.singleValueContainer()

    if container.decodeNil() {
      self = .null
    } else if let value = try? container.decode(Bool.self) {
      self = .bool(value)
    } else if let value = try? container.decode(Int64.self) {
      self = .integer(value)
    } else if let value = try? container.decode(Double.self) {
      self = .number(value)
    } else if let value = try? container.decode(String.self) {
      self = .string(value)
    } else if let value = try? container.decode([ClaimValue].self) {
      self = .list(value)
    } else {
      self = .map(try container.decode([String: ClaimValue].self))
    }
  }

  var channelValue: Any? {
    switch self {
    case .null:
      return nil
    case .bool(let value):
      return value
    case .integer(let value):
      return value
    case .number(let value):
      return value
    case .string(let value):
      return value
    case .list(let values):
      return values.map(\.channelValue)
    case .map(let values):
      return values.mapValues(\.channelValue)
    }
  }
}

/// Claims read through the SDK's public `decode(_:)`, as the channel carries them.
func channelClaims(_ decode: () throws -> [String: ClaimValue]) -> [String: Any?]? {
  guard let values = try? decode() else {
    return nil
  }

  return values.mapValues(\.channelValue)
}

extension SessionSnapshot {
  var message: SnapshotMessage {
    let statusMessage: StatusMessage

    switch status {
    case .loading:
      statusMessage = .loading
    case .signedIn:
      statusMessage = .signedIn
    case .signedOut:
      statusMessage = .signedOut
    }

    return SnapshotMessage(
      status: statusMessage,
      claims: claims.flatMap { claims in channelClaims { try claims.decode([String: ClaimValue].self) } },
      error: error.map { errorMessage(of: $0) }
    )
  }
}

extension SignInMessage {
  var options: SignInOptions {
    let promptOption: SignInOptions.Prompt?

    switch prompt {
    case .login:
      promptOption = .login
    case .none?:
      promptOption = .silent
    case nil:
      promptOption = nil
    }

    return SignInOptions(
      prompt: promptOption,
      organization: organization,
      loginHint: loginHint,
      uiLocales: uiLocales
    )
  }
}

extension PermissionState {
  var message: PermissionStateMessage {
    switch self {
    case .loading:
      return PermissionStateMessage(kind: .loading)
    case .allowed:
      return PermissionStateMessage(kind: .allowed)
    case .denied(let reason):
      return PermissionStateMessage(kind: .denied, reason: reason)
    case .error(let error):
      return PermissionStateMessage(kind: .error, error: errorMessage(of: error))
    }
  }
}

extension Organization {
  var message: OrganizationMessage {
    OrganizationMessage(
      id: id,
      name: name,
      slug: slug,
      roles: roles.map { RoleMessage(id: $0.id, name: $0.name) },
      administers: administers,
      portalAccess: portalAccess
    )
  }
}

extension OrganizationsState {
  var message: OrganizationsStateMessage {
    switch self {
    case .loading:
      return OrganizationsStateMessage(kind: .loading)
    case .loaded(let organizations):
      return OrganizationsStateMessage(
        kind: .loaded,
        organizations: organizations.map(\.message)
      )
    case .error(let error):
      return OrganizationsStateMessage(kind: .error, error: errorMessage(of: error))
    }
  }
}
