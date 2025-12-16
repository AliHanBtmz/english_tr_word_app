// filepath: lib/src/services/settings_service.dart
import 'package:shared_preferences/shared_preferences.dart';
import '../data/db_service.dart';

class SettingsService {
  SettingsService._();
  static final SettingsService instance = SettingsService._();

  static const _modelKey = 'gemini_model';
  static const _storageModeKey = 'storage_mode'; // 'local' or 'firebase'

  Future<void> saveModel(String model) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_modelKey, model);
  }

  Future<String> getModel() async {
    final sp = await SharedPreferences.getInstance();
    return sp.getString(_modelKey) ?? 'gemini-2.5-flash';
  }

  Future<void> saveStorageMode(String mode) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_storageModeKey, mode);
  }

  Future<String> getStorageMode() async {
    final sp = await SharedPreferences.getInstance();
    return sp.getString(_storageModeKey) ?? 'local';
  }

  // Deprecated direct api key helpers kept for compatibility
  Future<void> saveApiKey(String key) => DBService.instance.saveApiKey(key);
  Future<String?> getApiKey() => DBService.instance.getApiKey();

  // New API key helpers using named keys
  Future<void> saveNamedApiKey(String name, String key) => DBService.instance.saveNamedApiKey(name, key);
  Future<Map<String, String?>> getNamedApiKeys() => DBService.instance.getNamedApiKeys();
  Future<void> deleteNamedApiKey(String name) => DBService.instance.deleteNamedApiKey(name);
  Future<void> setActiveApiKeyName(String? name) => DBService.instance.setActiveApiKeyName(name);
  Future<String?> getActiveApiKeyName() => DBService.instance.getActiveApiKeyName();
  Future<String?> getActiveApiKey() => DBService.instance.getActiveApiKey();
}
