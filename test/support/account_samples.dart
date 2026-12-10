import 'package:canopy_flutter/canopy_flutter.dart';
import 'package:canopy_flutter/src/messages.g.dart';
import 'package:flutter_test/flutter_test.dart';

// A sample message of every account read, each field a value of its own, and a
// deep check that a public value carries every field of the message it was
// read from.

AccountProfileMessage sampleAccountProfileMessage() => AccountProfileMessage(
  id: 'id-1',
  email: 'email-2@example.test',
  firstName: 'firstName-3',
  lastName: 'lastName-4',
  avatarUrl: 'https://example.test/avatar-5.png',
  emailVerified: true,
  hasPassword: false,
  emailManagedBySso: true,
  nameManaged: false,
  profile: {
    'team': SignupAnswerMessage(text: 'engines'),
    'age': SignupAnswerMessage(number: 36),
    'newsletter': SignupAnswerMessage(flag: true),
  },
  version: 11,
  createdAt: 'createdAt-12',
);

void expectAccountProfileMessage(
  CanopyAccountProfile value,
  AccountProfileMessage message,
) {
  expect(value.id, message.id, reason: 'AccountProfile.id');
  expect(value.email, message.email, reason: 'AccountProfile.email');
  expect(value.firstName, message.firstName, reason: 'AccountProfile.first');
  expect(value.lastName, message.lastName, reason: 'AccountProfile.last');
  expect(value.avatarUrl, message.avatarUrl, reason: 'AccountProfile.avatar');
  expect(value.emailVerified, message.emailVerified);
  expect(value.hasPassword, message.hasPassword);
  expect(value.emailManagedBySso, message.emailManagedBySso);
  expect(value.nameManaged, message.nameManaged);
  expect(value.version, message.version, reason: 'AccountProfile.version');
  expect(value.createdAt, message.createdAt);
  expect(value.profile.keys, unorderedEquals(message.profile.keys));

  for (final MapEntry(:key, value: answer) in message.profile.entries) {
    expect(value.profile[key], switch (answer) {
      SignupAnswerMessage(:final text?) => CanopySignupText(text),
      SignupAnswerMessage(:final number?) => CanopySignupNumber(number),
      _ => CanopySignupFlag(answer.flag!),
    }, reason: 'AccountProfile.profile[$key]');
  }
}

AccountSecurityMessage sampleAccountSecurityMessage() => AccountSecurityMessage(
  twoStepEnabled: true,
  recoveryCodesRemaining: 2,
  canAddSecondFactor: false,
  secondFactorKinds: ['totp', 'hardware-key'],
  canAddSignInPasskey: true,
  canSetPassword: false,
  canChangePassword: true,
  canChangeEmail: false,
  stepUpProofs: ['webauthn', 'email_code', 'smoke-signal'],
  linkableSocialProviders: [
    LinkableSocialProviderMessage(
      slug: 'slug-10',
      kind: 'kind-11',
      label: 'label-12',
    ),
  ],
);

void expectAccountSecurityMessage(
  CanopyAccountSecurity value,
  AccountSecurityMessage message,
) {
  expect(value.twoStepEnabled, message.twoStepEnabled);
  expect(value.recoveryCodesRemaining, message.recoveryCodesRemaining);
  expect(value.canAddSecondFactor, message.canAddSecondFactor);
  expect([
    for (final kind in value.secondFactorKinds) kind.rawValue,
  ], message.secondFactorKinds);
  expect(value.canAddSignInPasskey, message.canAddSignInPasskey);
  expect(value.canSetPassword, message.canSetPassword);
  expect(value.canChangePassword, message.canChangePassword);
  expect(value.canChangeEmail, message.canChangeEmail);
  expect([
    for (final proof in value.stepUpProofs) proof.rawValue,
  ], message.stepUpProofs);
  expect(
    value.linkableSocialProviders.length,
    message.linkableSocialProviders.length,
  );

  for (final (index, provider) in message.linkableSocialProviders.indexed) {
    final read = value.linkableSocialProviders[index];

    expect(read.slug, provider.slug);
    expect(read.kind, provider.kind);
    expect(read.label, provider.label);
  }
}

AccountSessionPageMessage sampleAccountSessionPageMessage() =>
    AccountSessionPageMessage(
      sessions: [
        AccountSessionMessage(
          id: 'id-1',
          ipAddress: 'ipAddress-2',
          userAgent: 'userAgent-3',
          isCurrent: true,
          createdAt: 'createdAt-5',
          expiresAt: 'expiresAt-6',
        ),
        AccountSessionMessage(
          id: 'id-7',
          isCurrent: false,
          createdAt: 'createdAt-8',
          expiresAt: 'expiresAt-9',
        ),
      ],
      pagination: PageInfoMessage(
        page: 2,
        take: 3,
        itemCount: 4,
        pageCount: 5,
        hasPreviousPage: true,
        hasNextPage: false,
      ),
    );

void expectAccountSessionPageMessage(
  CanopyAccountSessionPage value,
  AccountSessionPageMessage message,
) {
  expect(value.sessions.length, message.sessions.length);

  for (final (index, session) in message.sessions.indexed) {
    final read = value.sessions[index];

    expect(read.id, session.id);
    expect(read.ipAddress, session.ipAddress);
    expect(read.userAgent, session.userAgent);
    expect(read.isCurrent, session.isCurrent);
    expect(read.createdAt, session.createdAt);
    expect(read.expiresAt, session.expiresAt);
  }

  expect(value.pagination.page, message.pagination.page);
  expect(value.pagination.take, message.pagination.take);
  expect(value.pagination.itemCount, message.pagination.itemCount);
  expect(value.pagination.pageCount, message.pagination.pageCount);
  expect(value.pagination.hasPreviousPage, message.pagination.hasPreviousPage);
  expect(value.pagination.hasNextPage, message.pagination.hasNextPage);
}

AccountFactorMessage sampleAccountFactorMessage() => AccountFactorMessage(
  id: 'id-1',
  type: 'webauthn',
  label: 'label-3',
  enrolledAt: 'enrolledAt-4',
  lastUsedAt: 'lastUsedAt-5',
  webauthnRpId: 'webauthnRpId-6',
  secondFactor: false,
  allowed: true,
  countsAsSecondFactor: false,
);

void expectAccountFactorMessage(
  CanopyAccountFactor value,
  AccountFactorMessage message,
) {
  expect(value.id, message.id);
  expect(value.type.rawValue, message.type);
  expect(value.label, message.label);
  expect(value.enrolledAt, message.enrolledAt);
  expect(value.lastUsedAt, message.lastUsedAt);
  expect(value.webauthnRpId, message.webauthnRpId);
  expect(value.secondFactor, message.secondFactor);
  expect(value.allowed, message.allowed);
  expect(value.countsAsSecondFactor, message.countsAsSecondFactor);
}

EnrolledFactorMessage sampleEnrolledFactorMessage() => EnrolledFactorMessage(
  id: 'id-1',
  type: 'totp',
  label: 'label-3',
  enrolledAt: 'enrolledAt-4',
  secondFactor: true,
);

void expectEnrolledFactorMessage(
  CanopyEnrolledFactor value,
  EnrolledFactorMessage message,
) {
  expect(value.id, message.id);
  expect(value.type.rawValue, message.type);
  expect(value.label, message.label);
  expect(value.enrolledAt, message.enrolledAt);
  expect(value.lastUsedAt, message.lastUsedAt);
  expect(value.webauthnRpId, message.webauthnRpId);
  expect(value.secondFactor, message.secondFactor);
}

TrustedDeviceMessage sampleTrustedDeviceMessage() => TrustedDeviceMessage(
  id: 'id-1',
  environmentId: 'environmentId-2',
  label: 'label-3',
  ipAddress: 'ipAddress-4',
  createdAt: 'createdAt-5',
  lastSeenAt: 'lastSeenAt-6',
  expiresAt: 'expiresAt-7',
);

void expectTrustedDeviceMessage(
  CanopyTrustedDevice value,
  TrustedDeviceMessage message,
) {
  expect(value.id, message.id);
  expect(value.environmentId, message.environmentId);
  expect(value.label, message.label);
  expect(value.ipAddress, message.ipAddress);
  expect(value.createdAt, message.createdAt);
  expect(value.lastSeenAt, message.lastSeenAt);
  expect(value.expiresAt, message.expiresAt);
}
