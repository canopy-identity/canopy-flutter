import Canopy
import Foundation

// Conversions between the Canopy SDK for iOS's Direct API types and the channel's messages. A
// sign-in step carries the tokens the next call takes (a challenge, an enrollment or a completion
// token) and never a session token: the session stays in the SDK.

extension SessionSnapshot {
  var directMessage: DirectSnapshotMessage {
    let statusMessage: StatusMessage

    switch status {
    case .loading:
      statusMessage = .loading
    case .signedIn:
      statusMessage = .signedIn
    case .signedOut:
      statusMessage = .signedOut
    }

    return DirectSnapshotMessage(
      status: statusMessage,
      identity: identity?.message,
      error: error.map { errorMessage(of: $0) }
    )
  }
}

extension SignInStep {
  var message: SignInStepMessage {
    switch self {
    case .signedIn(let identity, let mfaEnrollmentPending, let recoveryCodes, let deviceRemembered):
      return SignInStepMessage(
        kind: .signedIn,
        identity: identity.message,
        mfaEnrollmentPending: mfaEnrollmentPending,
        deviceRemembered: deviceRemembered,
        recoveryCodes: recoveryCodes
      )
    case .mfaRequired(let challengeToken, let factors, let expiresAt, let identity):
      return SignInStepMessage(
        kind: .mfaRequired,
        identity: identity.message,
        factors: factors,
        challengeToken: challengeToken,
        expiresAt: expiresAt
      )
    case .mfaEnrollmentRequired(let enrollmentToken, let factors, let totp, let identity):
      return SignInStepMessage(
        kind: .mfaEnrollmentRequired,
        identity: identity.message,
        factors: factors,
        enrollmentToken: enrollmentToken,
        totp: totp?.message
      )
    case .profileCompletionRequired(
      let completionToken, let fields, let expiresAt, let identity, let recoveryCodes):
      return SignInStepMessage(
        kind: .profileCompletionRequired,
        identity: identity.message,
        recoveryCodes: recoveryCodes,
        expiresAt: expiresAt,
        completionToken: completionToken,
        fields: fields.map(\.message)
      )
    case .verifyEmail(let email):
      return SignInStepMessage(kind: .verifyEmail, email: email)
    }
  }
}

extension DirectSignInResult {
  var message: DirectSignInResultMessage {
    switch self {
    case .step(let step):
      return DirectSignInResultMessage(kind: .step, step: step.message)
    case .signedOut:
      return DirectSignInResultMessage(kind: .signedOut)
    case .linked(let account):
      return DirectSignInResultMessage(kind: .linked, account: account.message)
    case .error(let error):
      return DirectSignInResultMessage(kind: .error, error: errorMessage(of: error))
    }
  }
}

/// The answers a message carries, by key. An answer with none of its three values set is a
/// refusal of the message itself: Dart never sends one.
func signupAnswers(_ answers: [String: SignupAnswerMessage]?) throws -> [String: SignupAnswer]? {
  try answers?.mapValues(signupAnswer)
}

/// The answers of a profile change, by key: a `nil` answer clears the field.
func signupAnswerChanges(_ answers: [String: SignupAnswerMessage?]?) throws
  -> [String: SignupAnswer?]?
{
  try answers?.mapValues { answer in try answer.map(signupAnswer) }
}

private func signupAnswer(_ answer: SignupAnswerMessage) throws -> SignupAnswer {
  if let text = answer.text {
    return .text(text)
  }

  if let number = answer.number {
    return .number(number)
  }

  if let flag = answer.flag {
    return .flag(flag)
  }

  throw CanopyError.refused(
    code: "server_error",
    description: "An answer to a sign-up field carries no value.",
    status: nil,
    retryAfterSeconds: nil,
    details: nil
  )
}

extension MfaCodeFactorMessage {
  var factor: MfaCodeFactor {
    switch self {
    case .totp:
      return .totp
    case .recoveryCode:
      return .recoveryCode
    case .emailOtp:
      return .emailOTP
    }
  }
}

extension SsoTypeMessage {
  var type: SsoType {
    switch self {
    case .saml:
      return .saml
    case .oidc:
      return .oidc
    }
  }
}

/// The address a message names, as the SDK takes it: an address that is not a URL cannot receive
/// a return.
func returnAddress(_ address: String) throws -> URL {
  guard let url = URL(string: address) else {
    throw CanopyError.unsupportedRedirectURI(URL(fileURLWithPath: address))
  }

  return url
}
