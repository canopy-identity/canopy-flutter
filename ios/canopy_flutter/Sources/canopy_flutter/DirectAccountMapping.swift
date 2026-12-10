import Canopy
import Foundation

// The Canopy SDK for iOS's account reads as the channel's messages, field for field. An open set
// of values crosses as its raw value. A step-up proof crosses as when it expires: the proof itself
// stays in the SDK.

extension SignupAnswer {
  var message: SignupAnswerMessage {
    switch self {
    case .text(let text):
      return SignupAnswerMessage(text: text)
    case .number(let number):
      return SignupAnswerMessage(number: number)
    case .flag(let flag):
      return SignupAnswerMessage(flag: flag)
    }
  }
}

extension AccountProfile {
  var message: AccountProfileMessage {
    AccountProfileMessage(
      id: id,
      email: email,
      firstName: firstName,
      lastName: lastName,
      avatarUrl: avatarURL,
      emailVerified: emailVerified,
      hasPassword: hasPassword,
      emailManagedBySso: emailManagedBySso,
      nameManaged: nameManaged,
      profile: profile.mapValues(\.message),
      version: Int64(version),
      createdAt: createdAt
    )
  }
}

extension AccountSecurity {
  var message: AccountSecurityMessage {
    AccountSecurityMessage(
      twoStepEnabled: twoStepEnabled,
      recoveryCodesRemaining: Int64(recoveryCodesRemaining),
      canAddSecondFactor: canAddSecondFactor,
      secondFactorKinds: secondFactorKinds.map(\.rawValue),
      canAddSignInPasskey: canAddSignInPasskey,
      canSetPassword: canSetPassword,
      canChangePassword: canChangePassword,
      canChangeEmail: canChangeEmail,
      stepUpProofs: stepUpProofs.map(\.rawValue),
      linkableSocialProviders: linkableSocialProviders.map(\.message)
    )
  }
}

extension LinkableSocialProvider {
  var message: LinkableSocialProviderMessage {
    LinkableSocialProviderMessage(slug: slug, kind: kind, label: label)
  }
}

extension AccountSession {
  var message: AccountSessionMessage {
    AccountSessionMessage(
      id: id,
      ipAddress: ipAddress,
      userAgent: userAgent,
      isCurrent: isCurrent,
      createdAt: createdAt,
      expiresAt: expiresAt
    )
  }
}

extension PageInfo {
  var message: PageInfoMessage {
    PageInfoMessage(
      page: Int64(page),
      take: Int64(take),
      itemCount: Int64(itemCount),
      pageCount: Int64(pageCount),
      hasPreviousPage: hasPreviousPage,
      hasNextPage: hasNextPage
    )
  }
}

extension AccountSessionPage {
  var message: AccountSessionPageMessage {
    AccountSessionPageMessage(sessions: sessions.map(\.message), pagination: pagination.message)
  }
}

extension AccountFactor {
  var message: AccountFactorMessage {
    AccountFactorMessage(
      id: id,
      type: type.rawValue,
      label: label,
      enrolledAt: enrolledAt,
      lastUsedAt: lastUsedAt,
      webauthnRpId: webauthnRpID,
      secondFactor: secondFactor,
      allowed: allowed,
      countsAsSecondFactor: countsAsSecondFactor
    )
  }
}

extension EnrolledFactor {
  var message: EnrolledFactorMessage {
    EnrolledFactorMessage(
      id: id,
      type: type.rawValue,
      label: label,
      enrolledAt: enrolledAt,
      lastUsedAt: lastUsedAt,
      webauthnRpId: webauthnRpID,
      secondFactor: secondFactor
    )
  }
}

extension TotpEnrollmentStart {
  var message: TotpEnrollmentStartMessage {
    TotpEnrollmentStartMessage(
      enrollmentToken: enrollmentToken,
      otpauthUri: otpauthURI,
      manualEntryKey: manualEntryKey
    )
  }
}

extension FactorEnrolled {
  var message: FactorEnrolledMessage {
    FactorEnrolledMessage(
      factor: factor.message,
      recoveryCodes: recoveryCodes,
      recoveryCodesGeneration: Int64(recoveryCodesGeneration)
    )
  }
}

extension KeyEnrolled {
  var message: KeyEnrolledMessage {
    KeyEnrolledMessage(
      factor: factor.message,
      recoveryCodes: recoveryCodes,
      recoveryCodesGeneration: recoveryCodesGeneration.map { Int64($0) }
    )
  }
}

extension RecoveryCodes {
  var message: RecoveryCodesMessage {
    RecoveryCodesMessage(
      recoveryCodes: recoveryCodes,
      recoveryCodesGeneration: Int64(recoveryCodesGeneration)
    )
  }
}

extension TrustedDevice {
  var message: TrustedDeviceMessage {
    TrustedDeviceMessage(
      id: id,
      environmentId: environmentID,
      label: label,
      ipAddress: ipAddress,
      createdAt: createdAt,
      lastSeenAt: lastSeenAt,
      expiresAt: expiresAt
    )
  }
}

extension StepUpHeld {
  var message: StepUpHeldMessage {
    StepUpHeldMessage(expiresAt: expiresAt)
  }
}
