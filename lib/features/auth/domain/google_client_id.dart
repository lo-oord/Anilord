/// The OAuth client Google Sign-In authenticates against.
///
/// This is the *web* client (client_type 3) of the same Firebase project as
/// `android/app/google-services.json`; Google then returns an ID token that
/// Firebase Auth can verify. The Android client (client_type 1) is bound to the
/// package name and the SHA-1 of the signing certificate, which is why the
/// release APK must be signed with the registered keystore.
///
/// `test/google_sign_in_config_test.dart` fails when this value and the file
/// disagree, so the two can never drift apart silently.
const String kGoogleServerClientId =
    '496044404727-1m6t25v2tjs43vr3vstc2srei9h5rdmi.apps.googleusercontent.com';

/// The Android package the OAuth clients are registered for.
const String kAndroidPackageName = 'com.anilord.app';
