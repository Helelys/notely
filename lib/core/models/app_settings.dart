/// Modo de tema escolhido pelo usuário.
enum AppThemeMode {
  system('system', 'Sistema'),
  light('light', 'Claro'),
  dark('dark', 'Escuro');

  const AppThemeMode(this.storageValue, this.label);

  final String storageValue;
  final String label;

  static AppThemeMode fromStorage(String? value) {
    return AppThemeMode.values.firstWhere(
      (mode) => mode.storageValue == value,
      orElse: () => AppThemeMode.system,
    );
  }
}

/// Opções de ordenação das listas de notas (notas fixadas vêm sempre primeiro).
enum NoteSortOption {
  updatedDesc('updated_desc', 'Editadas recentemente'),
  updatedAsc('updated_asc', 'Editadas há mais tempo'),
  createdDesc('created_desc', 'Criadas recentemente'),
  titleAsc('title_asc', 'Título (A–Z)');

  const NoteSortOption(this.storageValue, this.label);

  final String storageValue;
  final String label;

  static NoteSortOption fromStorage(String? value) {
    return NoteSortOption.values.firstWhere(
      (option) => option.storageValue == value,
      orElse: () => NoteSortOption.updatedDesc,
    );
  }
}

/// Chaves usadas na tabela `settings`.
abstract final class SettingsKeys {
  static const String themeMode = 'theme_mode';
  static const String toolbarAlwaysVisible = 'toolbar_always_visible';
  static const String sortOption = 'sort_option';
}

/// Preferências completas do aplicativo.
class AppSettings {
  const AppSettings({
    this.themeMode = AppThemeMode.system,
    this.toolbarAlwaysVisible = true,
    this.sortOption = NoteSortOption.updatedDesc,
  });

  final AppThemeMode themeMode;
  final bool toolbarAlwaysVisible;
  final NoteSortOption sortOption;

  AppSettings copyWith({
    AppThemeMode? themeMode,
    bool? toolbarAlwaysVisible,
    NoteSortOption? sortOption,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      toolbarAlwaysVisible: toolbarAlwaysVisible ?? this.toolbarAlwaysVisible,
      sortOption: sortOption ?? this.sortOption,
    );
  }

  factory AppSettings.fromMap(Map<String, String> map) {
    return AppSettings(
      themeMode: AppThemeMode.fromStorage(map[SettingsKeys.themeMode]),
      toolbarAlwaysVisible:
          map[SettingsKeys.toolbarAlwaysVisible] != 'false',
      sortOption: NoteSortOption.fromStorage(map[SettingsKeys.sortOption]),
    );
  }
}
