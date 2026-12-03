/// The Canopy SDK for Flutter, on iOS and Android: sign a person in through
/// Canopy's hosted login, hold their session, and check their permissions,
/// over Canopy's native SDK for each platform.
///
/// Start with [CanopyClient], hand it down the tree with [CanopyScope], and
/// gate what a screen shows with [CanopySignedIn], [CanopySignedOut] and
/// [CanopyCan].
library;

import 'src/client.dart';
import 'src/widgets.dart';

export 'src/client.dart';
export 'src/errors.dart' hide exceptionOf;
export 'src/types.dart'
    show
        CanopyAccessTokenClaims,
        CanopyIdTokenClaims,
        CanopyOrganization,
        CanopyOrganizationRole,
        CanopyOrganizationsFailed,
        CanopyOrganizationsLoaded,
        CanopyOrganizationsLoading,
        CanopyOrganizationsState,
        CanopyPermissionAllowed,
        CanopyPermissionCheck,
        CanopyPermissionDenied,
        CanopyPermissionFailed,
        CanopyPermissionLoading,
        CanopyPermissionState,
        CanopyPrompt,
        CanopySessionSnapshot,
        CanopySessionStatus;
export 'src/version.dart';
export 'src/widgets.dart';
