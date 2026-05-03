import 'package:flutter/material.dart';
import 'package:flutter_worksmart_mobile_app/app/app.dart';
import 'package:flutter_worksmart_mobile_app/core/bootstrap.dart';

void main() async {
  // Setup app and launch.
  final initialRoute = await AppBootstrap.init();
  runApp(MainApp(initialRoute: initialRoute));
}
