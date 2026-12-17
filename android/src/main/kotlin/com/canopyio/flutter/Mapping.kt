package com.canopyio.flutter

import com.canopyio.CanopyError
import com.canopyio.Organization
import com.canopyio.OrganizationsState
import com.canopyio.PermissionState
import com.canopyio.SessionSnapshot
import com.canopyio.SignInOptions
import kotlin.coroutines.cancellation.CancellationException

// Conversions between the Canopy SDK for Android's types and the channel's messages. Nothing
// here carries a token: the snapshot carries the ID token's claims, never the token itself.

/** The code every error thrown across the channel carries; its details are an [ErrorMessage]. */
internal const val CANOPY_ERROR_CODE = "canopy"

/**
 * Any failure as the SDK would report it: a [CanopyError] as it is, anything else as a refusal
 * named by its type alone, since its message can hold what it was reading and apps log errors.
 */
internal fun canopyErrorOf(error: Throwable): CanopyError =
    error as? CanopyError
        ?: CanopyError.Refused(
            "server_error",
            "Failed with ${error.javaClass.name}.",
            null,
            null,
            null,
        )

internal fun CanopyError.toMessage(): ErrorMessage =
    when (this) {
        is CanopyError.Refused ->
            ErrorMessage(
                kind = ErrorKind.REFUSED,
                code = code,
                detail = description,
                status = status?.toLong(),
                retryAfterSeconds = retryAfterSeconds,
                signupFieldProblems = signupFieldProblems.map { it.toMessage() },
                effectiveTo = details?.effectiveTo,
            )
        is CanopyError.Unreachable ->
            ErrorMessage(kind = ErrorKind.UNREACHABLE, url = url, reason = reason)
        is CanopyError.UnsupportedRedirectUri ->
            ErrorMessage(kind = ErrorKind.UNSUPPORTED_REDIRECT_URI, url = uri)
        is CanopyError.Cancelled -> ErrorMessage(kind = ErrorKind.CANCELLED)
    }

/**
 * The error to throw across the channel for `error`. A cancellation is left as it is: it means the
 * engine went away, and nobody is waiting for the answer.
 */
internal fun channelErrorOf(error: Throwable): Throwable {
    if (error is CancellationException) {
        return error
    }

    val canopyError = canopyErrorOf(error)

    return FlutterError(CANOPY_ERROR_CODE, canopyError.message, canopyError.toMessage())
}

internal fun SessionSnapshot.toMessage(): SnapshotMessage =
    SnapshotMessage(
        status =
            when (status) {
                SessionSnapshot.Status.LOADING -> StatusMessage.LOADING
                SessionSnapshot.Status.SIGNED_IN -> StatusMessage.SIGNED_IN
                SessionSnapshot.Status.SIGNED_OUT -> StatusMessage.SIGNED_OUT
            },
        claims = claims?.toMap(),
        error = error?.toMessage(),
    )

internal fun SignInMessage.toOptions(): SignInOptions =
    SignInOptions(
        prompt =
            when (prompt) {
                PromptMessage.LOGIN -> SignInOptions.Prompt.LOGIN
                PromptMessage.NONE -> SignInOptions.Prompt.NONE
                null -> null
            },
        organization = organization,
        loginHint = loginHint,
        uiLocales = uiLocales,
    )

internal fun PermissionState.toMessage(): PermissionStateMessage =
    when (this) {
        PermissionState.Loading -> PermissionStateMessage(kind = PermissionStateKind.LOADING)
        PermissionState.Allowed -> PermissionStateMessage(kind = PermissionStateKind.ALLOWED)
        is PermissionState.Denied ->
            PermissionStateMessage(kind = PermissionStateKind.DENIED, reason = reason)
        is PermissionState.Error ->
            PermissionStateMessage(kind = PermissionStateKind.ERROR, error = error.toMessage())
    }

internal fun Organization.toMessage(): OrganizationMessage =
    OrganizationMessage(
        id = id,
        name = name,
        slug = slug,
        roles = roles.map { RoleMessage(id = it.id, name = it.name) },
        administers = administers,
        portalAccess = portalAccess,
    )

internal fun OrganizationsState.toMessage(): OrganizationsStateMessage =
    when (this) {
        OrganizationsState.Loading ->
            OrganizationsStateMessage(kind = OrganizationsStateKind.LOADING)
        is OrganizationsState.Loaded ->
            OrganizationsStateMessage(
                kind = OrganizationsStateKind.LOADED,
                organizations = organizations.map { it.toMessage() },
            )
        is OrganizationsState.Error ->
            OrganizationsStateMessage(
                kind = OrganizationsStateKind.ERROR,
                error = error.toMessage(),
            )
    }
