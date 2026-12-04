@import XCTest;
@import integration_test;

// Runs the Dart tests of the entry point the app was built with
// (integration_test/plugin_test.dart) inside the app, and reports each one as a
// test of this class. Xcode starts the app and reads the results, so the run
// does not depend on a tool outside the simulator reaching the app.
INTEGRATION_TEST_IOS_RUNNER(IntegrationTests)
