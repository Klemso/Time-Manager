import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

class AppConfig {
  static final AppConfig _instance = AppConfig._internal();
  factory AppConfig() => _instance;
  AppConfig._internal();

  late final String apiUrl;

  Future<void> load() async {
    const flavor = String.fromEnvironment('FLAVOR', defaultValue: 'dev');

    final configString = await rootBundle.loadString('config/${flavor}_config.json');
    final configJson = json.decode(configString);

    if (flavor == 'prod' && kIsWeb) {
      apiUrl = configJson['apiUrlWeb'] ?? '/api';
    } else {
      apiUrl = configJson['apiUrl'];
    }
  }
}