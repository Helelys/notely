import '../database/daos/settings_dao.dart';
import '../models/app_settings.dart';

/// Persistência das preferências do aplicativo.
class SettingsRepository {
  SettingsRepository(this._dao);

  final SettingsDao _dao;

  Stream<AppSettings> watch() => _dao.watchAll().map(AppSettings.fromMap);

  Future<AppSettings> load() async => AppSettings.fromMap(await _dao.getAll());

  Future<void> setThemeMode(AppThemeMode mode) {
    return _dao.put(SettingsKeys.themeMode, mode.storageValue);
  }

  Future<void> setToolbarAlwaysVisible(bool value) {
    return _dao.put(
      SettingsKeys.toolbarAlwaysVisible,
      value ? 'true' : 'false',
    );
  }

  Future<void> setSortOption(NoteSortOption option) {
    return _dao.put(SettingsKeys.sortOption, option.storageValue);
  }
}
