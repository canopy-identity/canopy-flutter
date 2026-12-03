import 'package:canopy_flutter/canopy_flutter.dart';
import 'package:flutter/widgets.dart';

void main() {
  runApp(const ExampleApp());
}

/// Shows the version of the Canopy SDK the app was built with.
class ExampleApp extends StatelessWidget {
  /// Creates the example app.
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: Color(0xFFFFFFFF),
        child: Center(
          child: Text(
            'Canopy SDK $canopySdkVersion',
            style: TextStyle(color: Color(0xFF000000), fontSize: 20),
          ),
        ),
      ),
    );
  }
}
