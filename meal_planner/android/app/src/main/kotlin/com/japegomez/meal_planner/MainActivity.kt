package com.japegomez.meal_planner

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Called from lib/core/local_db/database_key.dart.
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.japegomez.meal_planner/legacy_database_key",
        ).setMethodCallHandler { call, result ->
            if (call.method != "read") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            try {
                result.success(LegacyDatabaseKey.read(applicationContext))
            } catch (e: Exception) {
                result.error("legacy_key_error", e.javaClass.name, null)
            }
        }
    }
}
