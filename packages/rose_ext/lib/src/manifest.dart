import 'net_host_pattern.dart';
import 'permissions.dart';

export 'net_host_pattern.dart';

/// 扩展清单、贡献声明与八种声明式设置规格（纯 Dart，不依赖 Flutter）。
final class PluginManifest {
  const PluginManifest({
    required this.id,
    required this.name,
    required this.version,
    required this.api,
    this.description = '',
    this.author = '',
    this.homepage,
    this.icon,
    this.permissions = const [],
    this.netHosts = const [],
    this.contributes = const PluginContributes(),
    this.settings = const [],
    this.platforms,
    this.entry = 'plugin.evc',
    this.locales = const {},
  });

  /// 反向域名风格标识符校验正则，见 04-package-and-sources.md。
  static final RegExp idPattern = RegExp(r'^[a-z0-9]+([._-][a-z0-9]+)+$');

  static bool isValidId(String id) => idPattern.hasMatch(id);

  final String id;
  final String name;
  final String version;
  final String api;
  final String description;
  final String author;
  final String? homepage;
  final String? icon;
  final List<RosePermission> permissions;
  final List<String> netHosts;
  final PluginContributes contributes;
  final List<SettingSpec> settings;
  final List<String>? platforms;
  final String entry;

  /// 可选的多语言映射表（`localeCode -> { 原文或键: 译文 }`），用于宿主在未启用
  /// 或预览清单时本地化扩展名称、简介、命令、声明式设置项等元数据。
  final Map<String, Map<String, String>> locales;

  /// 按目标语言代码查找清单内声明的本地化文案，找不到时原样返回 [text]。
  String localize(String text, String localeCode) {
    if (text.isEmpty || locales.isEmpty) return text;
    final active = _normalizeManifestLocale(localeCode);
    final exact = locales[active]?[text];
    if (exact != null && exact.isNotEmpty) return exact;

    if ((active == 'zh_HK' || active == 'zh_MO' || active == 'zh_HANT') &&
        active != 'zh_TW') {
      final tw = locales['zh_TW']?[text];
      if (tw != null && tw.isNotEmpty) return tw;
    }

    final lang = active.split('_').first;
    if (lang == 'en' && active != 'en_US') {
      final en = locales['en_US']?[text];
      if (en != null && en.isNotEmpty) return en;
    } else if (lang == 'zh' && active != 'zh_CN') {
      final cn = locales['zh_CN']?[text];
      if (cn != null && cn.isNotEmpty) return cn;
    }

    final byLang = locales[lang]?[text];
    if (byLang != null && byLang.isNotEmpty) return byLang;
    return text;
  }

  /// 从 JSON 映射解析清单。
  ///
  /// - 缺少必填字段（`id`、`name`、`version`、`api`）或类型不对时抛 [FormatException] 并指出字段名。
  /// - 顶层未知字段静默忽略（向前兼容）。
  /// - `permissions` 出现未知权限键时抛 [FormatException] 并指出键名。
  /// - `settings` 出现未知 `type` 时跳过并回调 [onWarning]，不抛异常。
  factory PluginManifest.fromJson(
    Map<String, Object?> json, {
    void Function(String message)? onWarning,
  }) {
    final id = _requireNonEmptyString(json, 'id');
    final name = _requireNonEmptyString(json, 'name');
    final version = _requireNonEmptyString(json, 'version');
    final api = _requireNonEmptyString(json, 'api');

    final description = _optionalString(json, 'description') ?? '';
    final author = _optionalString(json, 'author') ?? '';
    final homepage = _optionalString(json, 'homepage');
    final icon = _optionalString(json, 'icon');
    final entry = _optionalString(json, 'entry') ?? 'plugin.evc';

    final permissions = _parsePermissions(json['permissions']);
    final netHosts = _parseNetHosts(json);
    final platforms = _optionalStringList(json, 'platforms');

    final rawContributes = json['contributes'];
    final PluginContributes contributes;
    if (rawContributes == null) {
      contributes = const PluginContributes();
    } else if (rawContributes is Map) {
      contributes = PluginContributes.fromJson(
        _asStringKeyMap(rawContributes, 'contributes'),
      );
    } else {
      throw const FormatException('清单字段 "contributes" 必须是对象');
    }

    final rawSettings = json['settings'];
    final settings = <SettingSpec>[];
    if (rawSettings != null) {
      if (rawSettings is! List) {
        throw const FormatException('清单字段 "settings" 必须是数组');
      }
      for (var i = 0; i < rawSettings.length; i++) {
        final item = rawSettings[i];
        if (item is! Map) {
          throw FormatException('清单字段 "settings[$i]" 必须是对象');
        }
        final parsed = SettingSpec.tryFromJson(
          _asStringKeyMap(item, 'settings[$i]'),
          onWarning: onWarning,
        );
        if (parsed != null) {
          settings.add(parsed);
        }
      }
    }

    final locales = _parseLocales(json['locales']);

    return PluginManifest(
      id: id,
      name: name,
      version: version,
      api: api,
      description: description,
      author: author,
      homepage: homepage,
      icon: icon,
      permissions: List<RosePermission>.unmodifiable(permissions),
      netHosts: List<String>.unmodifiable(netHosts),
      contributes: contributes,
      settings: List<SettingSpec>.unmodifiable(settings),
      platforms: platforms == null ? null : List<String>.unmodifiable(platforms),
      entry: entry,
      locales: locales,
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'version': version,
        'api': api,
        'description': description,
        'author': author,
        'homepage': homepage,
        'icon': icon,
        'entry': entry,
        'platforms': platforms == null ? null : List<String>.of(platforms!),
        'permissions': [for (final p in permissions) p.key],
        'netHosts': List<String>.of(netHosts),
        'contributes': contributes.toJson(),
        'settings': [for (final s in settings) s.toJson()],
        if (locales.isNotEmpty)
          'locales': {
            for (final entry in locales.entries)
              entry.key: Map<String, String>.of(entry.value),
          },
      };
}

/// 仅用于展示“它在哪里出现”，不影响运行。运行时以实际注册为准。
final class PluginContributes {
  const PluginContributes({
    this.pipelines = const [],
    this.slots = const [],
    this.hooks = const [],
    this.commands = const [],
    this.prefs = const [],
  });

  final List<String> pipelines;
  final List<String> slots;

  /// 用到的钩子名。名字末尾带 `?` 表示可选：当前宿主不提供时照常安装。
  /// 需要权限的钩子还要在 `permissions` 里声明对应权限。
  final List<String> hooks;
  final List<String> commands;

  /// 扩展声明访问的宿主内置偏好白名单键（自 SDK 1.3.0 起提供）。
  final List<String> prefs;

  /// 去掉可选标记的钩子名。
  Iterable<String> get hookNames =>
      hooks.map((h) => h.endsWith('?') ? h.substring(0, h.length - 1) : h);

  /// 必需的钩子名（不带可选标记）。
  Iterable<String> get requiredHooks => hooks.where((h) => !h.endsWith('?'));

  factory PluginContributes.fromJson(Map<String, Object?> json) {
    return PluginContributes(
      pipelines: List<String>.unmodifiable(
        _optionalStringList(json, 'pipelines') ?? const <String>[],
      ),
      slots: List<String>.unmodifiable(
        _optionalStringList(json, 'slots') ?? const <String>[],
      ),
      hooks: List<String>.unmodifiable(
        _optionalStringList(json, 'hooks') ?? const <String>[],
      ),
      commands: List<String>.unmodifiable(
        _optionalStringList(json, 'commands') ?? const <String>[],
      ),
      prefs: List<String>.unmodifiable(
        _optionalStringList(json, 'prefs') ?? const <String>[],
      ),
    );
  }

  Map<String, Object?> toJson() => {
        'pipelines': List<String>.of(pipelines),
        'slots': List<String>.of(slots),
        if (hooks.isNotEmpty) 'hooks': List<String>.of(hooks),
        'commands': List<String>.of(commands),
        if (prefs.isNotEmpty) 'prefs': List<String>.of(prefs),
      };
}

/// 下拉选择设置项的单个选项。
final class SelectOption {
  const SelectOption({required this.value, required this.label});

  final String value;
  final String label;

  factory SelectOption.fromJson(Map<String, Object?> json) {
    return SelectOption(
      value: _requireString(json, 'value'),
      label: _requireString(json, 'label'),
    );
  }

  Map<String, Object?> toJson() => {
        'value': value,
        'label': label,
      };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SelectOption && value == other.value && label == other.label;

  @override
  int get hashCode => Object.hash(value, label);
}

/// 声明式设置项基类。
sealed class SettingSpec {
  const SettingSpec({
    required this.key,
    required this.title,
    this.subtitle,
    this.section,
    this.desktopOnly = false,
  });

  final String key;
  final String title;
  final String? subtitle;
  final String? section;
  final bool desktopOnly;

  String get type;

  /// 解析单个设置项。未知 `type` 返回 `null` 并通过 [onWarning] 记录。
  static SettingSpec? tryFromJson(
    Map<String, Object?> json, {
    void Function(String message)? onWarning,
  }) {
    final type = _requireNonEmptyString(json, 'type');
    final key = _requireNonEmptyString(json, 'key');
    final title = _requireNonEmptyString(json, 'title');
    final subtitle = _optionalString(json, 'subtitle');
    final section = _optionalString(json, 'section');
    final desktopOnly = _optionalBool(json, 'desktopOnly') ?? false;

    switch (type) {
      case 'toggle':
        return ToggleSetting(
          key: key,
          title: title,
          subtitle: subtitle,
          section: section,
          desktopOnly: desktopOnly,
          defaultValue: _optionalBool(json, 'default') ?? false,
        );
      case 'select':
        final rawOptions = json['options'];
        if (rawOptions is! List) {
          throw FormatException('设置项 "$key" 缺少必填数组字段 "options"');
        }
        final options = <SelectOption>[];
        for (var i = 0; i < rawOptions.length; i++) {
          final item = rawOptions[i];
          if (item is! Map) {
            throw FormatException('设置项 "$key" 的 options[$i] 必须是对象');
          }
          options.add(
            SelectOption.fromJson(_asStringKeyMap(item, '$key.options[$i]')),
          );
        }
        return SelectSetting(
          key: key,
          title: title,
          subtitle: subtitle,
          section: section,
          desktopOnly: desktopOnly,
          options: List<SelectOption>.unmodifiable(options),
          defaultValue: _requireString(json, 'default'),
        );
      case 'text':
        return TextSetting(
          key: key,
          title: title,
          subtitle: subtitle,
          section: section,
          desktopOnly: desktopOnly,
          defaultValue: _optionalString(json, 'default') ?? '',
          placeholder: _optionalString(json, 'placeholder'),
          secret: _optionalBool(json, 'secret') ?? false,
          maxLength: _optionalInt(json, 'maxLength') ?? 500,
        );
      case 'number':
        return NumberSetting(
          key: key,
          title: title,
          subtitle: subtitle,
          section: section,
          desktopOnly: desktopOnly,
          defaultValue: _requireNum(json, 'default'),
          min: _requireNum(json, 'min'),
          max: _requireNum(json, 'max'),
          step: _optionalNum(json, 'step') ?? 1,
          unit: _optionalString(json, 'unit'),
        );
      case 'color':
        return ColorSetting(
          key: key,
          title: title,
          subtitle: subtitle,
          section: section,
          desktopOnly: desktopOnly,
          defaultValue: _optionalString(json, 'default'),
          allowFollowTheme: _optionalBool(json, 'allowFollowTheme') ?? true,
        );
      case 'chips':
        return ChipListSetting(
          key: key,
          title: title,
          subtitle: subtitle,
          section: section,
          desktopOnly: desktopOnly,
          defaultValue: List<String>.unmodifiable(
            _optionalStringList(json, 'default') ?? const <String>[],
          ),
          maxItems: _optionalInt(json, 'maxItems') ?? 50,
          addLabel: _optionalString(json, 'addLabel') ?? '添加',
        );
      case 'shortcut':
        final commandId =
            _optionalString(json, 'command') ?? _optionalString(json, 'commandId');
        if (commandId == null || commandId.isEmpty) {
          throw FormatException('设置项 "$key" 缺少必填字段 "command"');
        }
        return ShortcutSetting(
          key: key,
          title: title,
          subtitle: subtitle,
          section: section,
          commandId: commandId,
          defaultValue: _optionalString(json, 'default'),
        );
      case 'action':
        final commandId =
            _optionalString(json, 'command') ?? _optionalString(json, 'commandId');
        if (commandId == null || commandId.isEmpty) {
          throw FormatException('设置项 "$key" 缺少必填字段 "command"');
        }
        return ActionSetting(
          key: key,
          title: title,
          subtitle: subtitle,
          section: section,
          desktopOnly: desktopOnly,
          commandId: commandId,
          buttonLabel: _optionalString(json, 'buttonLabel') ?? '执行',
          destructive: _optionalBool(json, 'destructive') ?? false,
        );
      default:
        onWarning?.call('跳过未知的设置项类型 "$type"（key="$key"）');
        return null;
    }
  }

  Map<String, Object?> _baseJson() {
    final map = <String, Object?>{
      'type': type,
      'key': key,
      'title': title,
    };
    if (subtitle != null) map['subtitle'] = subtitle;
    if (section != null) map['section'] = section;
    if (desktopOnly) map['desktopOnly'] = true;
    return map;
  }

  Map<String, Object?> toJson();
}

final class ToggleSetting extends SettingSpec {
  const ToggleSetting({
    required super.key,
    required super.title,
    super.subtitle,
    super.section,
    super.desktopOnly,
    required this.defaultValue,
  });

  final bool defaultValue;

  @override
  String get type => 'toggle';

  @override
  Map<String, Object?> toJson() => {
        ..._baseJson(),
        'default': defaultValue,
      };
}

final class SelectSetting extends SettingSpec {
  const SelectSetting({
    required super.key,
    required super.title,
    super.subtitle,
    super.section,
    super.desktopOnly,
    required this.options,
    required this.defaultValue,
  });

  final List<SelectOption> options;
  final String defaultValue;

  @override
  String get type => 'select';

  @override
  Map<String, Object?> toJson() => {
        ..._baseJson(),
        'options': [for (final o in options) o.toJson()],
        'default': defaultValue,
      };
}

final class TextSetting extends SettingSpec {
  const TextSetting({
    required super.key,
    required super.title,
    super.subtitle,
    super.section,
    super.desktopOnly,
    this.defaultValue = '',
    this.placeholder,
    this.secret = false,
    this.maxLength = 500,
  });

  final String defaultValue;
  final String? placeholder;
  final bool secret;
  final int maxLength;

  @override
  String get type => 'text';

  @override
  Map<String, Object?> toJson() => {
        ..._baseJson(),
        'default': defaultValue,
        if (placeholder != null) 'placeholder': placeholder,
        'secret': secret,
        'maxLength': maxLength,
      };
}

final class NumberSetting extends SettingSpec {
  const NumberSetting({
    required super.key,
    required super.title,
    super.subtitle,
    super.section,
    super.desktopOnly,
    required this.defaultValue,
    required this.min,
    required this.max,
    this.step = 1,
    this.unit,
  });

  final num defaultValue;
  final num min;
  final num max;
  final num step;
  final String? unit;

  @override
  String get type => 'number';

  @override
  Map<String, Object?> toJson() => {
        ..._baseJson(),
        'default': defaultValue,
        'min': min,
        'max': max,
        'step': step,
        if (unit != null) 'unit': unit,
      };
}

final class ColorSetting extends SettingSpec {
  const ColorSetting({
    required super.key,
    required super.title,
    super.subtitle,
    super.section,
    super.desktopOnly,
    this.defaultValue,
    this.allowFollowTheme = true,
  });

  /// `null` 表示跟随当前主题色。
  final String? defaultValue;
  final bool allowFollowTheme;

  @override
  String get type => 'color';

  @override
  Map<String, Object?> toJson() => {
        ..._baseJson(),
        'default': defaultValue,
        'allowFollowTheme': allowFollowTheme,
      };
}

final class ChipListSetting extends SettingSpec {
  const ChipListSetting({
    required super.key,
    required super.title,
    super.subtitle,
    super.section,
    super.desktopOnly,
    this.defaultValue = const [],
    this.maxItems = 50,
    this.addLabel = '添加',
  });

  final List<String> defaultValue;
  final int maxItems;
  final String addLabel;

  @override
  String get type => 'chips';

  @override
  Map<String, Object?> toJson() => {
        ..._baseJson(),
        'default': List<String>.of(defaultValue),
        'maxItems': maxItems,
        'addLabel': addLabel,
      };
}

final class ShortcutSetting extends SettingSpec {
  const ShortcutSetting({
    required super.key,
    required super.title,
    super.subtitle,
    super.section,
    required this.commandId,
    this.defaultValue,
  }) : super(desktopOnly: true);

  final String commandId;
  final String? defaultValue;

  @override
  String get type => 'shortcut';

  @override
  Map<String, Object?> toJson() => {
        ..._baseJson(),
        'command': commandId,
        'default': defaultValue,
      };
}

final class ActionSetting extends SettingSpec {
  const ActionSetting({
    required super.key,
    required super.title,
    super.subtitle,
    super.section,
    super.desktopOnly,
    required this.commandId,
    this.buttonLabel = '执行',
    this.destructive = false,
  });

  final String commandId;
  final String buttonLabel;
  final bool destructive;

  @override
  String get type => 'action';

  @override
  Map<String, Object?> toJson() => {
        ..._baseJson(),
        'command': commandId,
        'buttonLabel': buttonLabel,
        'destructive': destructive,
      };
}

String _requireNonEmptyString(Map<String, Object?> json, String field) {
  if (!json.containsKey(field) || json[field] == null) {
    throw FormatException('缺少必填字段: "$field"');
  }
  final value = json[field];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('字段 "$field" 必须是非空字符串');
  }
  return value;
}

String _requireString(Map<String, Object?> json, String field) {
  if (!json.containsKey(field) || json[field] == null) {
    throw FormatException('缺少必填字段: "$field"');
  }
  final value = json[field];
  if (value is! String) {
    throw FormatException('字段 "$field" 必须是字符串');
  }
  return value;
}

String? _optionalString(Map<String, Object?> json, String field) {
  final value = json[field];
  if (value == null) return null;
  if (value is! String) {
    throw FormatException('字段 "$field" 必须是字符串');
  }
  return value;
}

bool? _optionalBool(Map<String, Object?> json, String field) {
  final value = json[field];
  if (value == null) return null;
  if (value is! bool) {
    throw FormatException('字段 "$field" 必须是布尔值');
  }
  return value;
}

int? _optionalInt(Map<String, Object?> json, String field) {
  final value = json[field];
  if (value == null) return null;
  if (value is! int) {
    throw FormatException('字段 "$field" 必须是整数');
  }
  return value;
}

num _requireNum(Map<String, Object?> json, String field) {
  if (!json.containsKey(field) || json[field] == null) {
    throw FormatException('缺少必填字段: "$field"');
  }
  final value = json[field];
  if (value is! num) {
    throw FormatException('字段 "$field" 必须是数字');
  }
  return value;
}

num? _optionalNum(Map<String, Object?> json, String field) {
  final value = json[field];
  if (value == null) return null;
  if (value is! num) {
    throw FormatException('字段 "$field" 必须是数字');
  }
  return value;
}

List<String>? _optionalStringList(Map<String, Object?> json, String field) {
  final value = json[field];
  if (value == null) return null;
  if (value is! List) {
    throw FormatException('字段 "$field" 必须是字符串数组');
  }
  final out = <String>[];
  for (var i = 0; i < value.length; i++) {
    final elem = value[i];
    if (elem is! String) {
      throw FormatException('字段 "$field[$i]" 必须是字符串');
    }
    out.add(elem);
  }
  return out;
}

/// Parses `netHosts`, rejecting any entry that [NetHostPattern.validate]
/// refuses so an over-broad or malformed pattern never reaches consent.
List<String> _parseNetHosts(Map<String, Object?> json) {
  final hosts = _optionalStringList(json, 'netHosts') ?? const <String>[];
  for (var i = 0; i < hosts.length; i++) {
    final reason = NetHostPattern.validate(hosts[i]);
    if (reason != null) {
      throw FormatException('清单字段 "netHosts[$i]"（"${hosts[i]}"）不合法：$reason');
    }
  }
  return hosts;
}

List<RosePermission> _parsePermissions(Object? raw) {
  if (raw == null) return const [];
  if (raw is! List) {
    throw const FormatException('清单字段 "permissions" 必须是字符串数组');
  }
  final out = <RosePermission>[];
  for (var i = 0; i < raw.length; i++) {
    final item = raw[i];
    if (item is! String) {
      throw FormatException('清单字段 "permissions[$i]" 必须是字符串');
    }
    out.add(RosePermission.fromKey(item));
  }
  return out;
}

Map<String, Object?> _asStringKeyMap(Map<Object?, Object?> raw, String field) {
  final out = <String, Object?>{};
  for (final entry in raw.entries) {
    final k = entry.key;
    if (k is! String) {
      throw FormatException('字段 "$field" 的键必须是字符串');
    }
    out[k] = entry.value;
  }
  return out;
}

String _normalizeManifestLocale(String raw) {
  final clean = raw.trim().replaceAll('-', '_');
  if (clean.isEmpty) return 'zh_CN';
  final parts = clean.split('_').where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return 'zh_CN';
  final lang = parts[0].toLowerCase();
  if (parts.length == 1) {
    return switch (lang) {
      'zh' => 'zh_CN',
      'en' => 'en_US',
      _ => lang,
    };
  }
  final region = parts[1].toUpperCase();
  return '${lang}_$region';
}

Map<String, Map<String, String>> _parseLocales(Object? raw) {
  if (raw == null || raw is! Map) {
    return const <String, Map<String, String>>{};
  }
  final out = <String, Map<String, String>>{};
  for (final entry in raw.entries) {
    final locKey = entry.key;
    final table = entry.value;
    if (locKey is! String || locKey.trim().isEmpty || table is! Map) {
      continue;
    }
    final normalizedCode = _normalizeManifestLocale(locKey);
    final merged = Map<String, String>.of(out[normalizedCode] ?? const {});
    for (final kv in table.entries) {
      final k = kv.key;
      final v = kv.value;
      if (k is String && k.isNotEmpty && v is String && v.isNotEmpty) {
        merged[k] = v;
      }
    }
    if (merged.isNotEmpty) {
      out[normalizedCode] = Map<String, String>.unmodifiable(merged);
    }
  }
  if (out.isEmpty) return const <String, Map<String, String>>{};
  return Map<String, Map<String, String>>.unmodifiable(out);
}
