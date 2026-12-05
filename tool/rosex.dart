import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart' as dart_crypto;
import 'package:cryptography/cryptography.dart' as cg;
import 'package:dart_eval/dart_eval.dart';
import 'package:dart_eval/dart_eval_bridge.dart';
import 'package:path/path.dart' as p;
import 'package:rose_ext/manifest.dart';

/// IIROSE 扩展开发与发布命令行工具（05-runtime.md 第 9 节，04-package-and-sources.md 第 7 节）。
///
/// 子命令：
/// - `rosex new <目录> [--id <id>] [--name <名>] [--author <作者>]`
/// - `rosex build <目录> [-o <输出.rosex>]`
/// - `rosex keygen [--out <前缀>]`
/// - `rosex index add <index.json> <包.rosex> --url <下载地址> [--channel stable|beta] [--category <分类>] [--changelog <说明>] [--name <源名>]`
/// - `rosex index sign <index.json> --key <私钥文件>`
Future<void> main(List<String> args) async {
  try {
    final code = await runRosexCli(args);
    exitCode = code;
  } catch (error) {
    stderr.writeln('错误：$error');
    exitCode = 1;
  }
}

Future<int> runRosexCli(List<String> args) async {
  if (args.isEmpty || args.first == '-h' || args.first == '--help') {
    _printUsage();
    return 0;
  }
  final cmd = args.first;
  final rest = args.sublist(1);
  switch (cmd) {
    case 'new':
      return _cmdNew(rest);
    case 'build':
      return _cmdBuild(rest);
    case 'keygen':
      return _cmdKeygen(rest);
    case 'index':
      if (rest.isEmpty) {
        stderr.writeln('用法：rosex index <add|sign> ...');
        return 2;
      }
      final sub = rest.first;
      final subRest = rest.sublist(1);
      if (sub == 'add') return _cmdIndexAdd(subRest);
      if (sub == 'sign') return _cmdIndexSign(subRest);
      stderr.writeln('未知 index 子命令：$sub');
      return 2;
    default:
      stderr.writeln('未知命令：$cmd');
      _printUsage();
      return 2;
  }
}

void _printUsage() {
  stdout.writeln('''
rosex — IIROSE 扩展开发与发布工具

用法：
  dart run tool/rosex.dart new <目录> [--id <id>] [--name <名称>] [--author <作者>]
  dart run tool/rosex.dart build <目录> [-o <输出路径.rosex>]
  dart run tool/rosex.dart keygen [--out <文件前缀>]
  dart run tool/rosex.dart index add <index.json> <包.rosex> --url <下载地址> [选项]
  dart run tool/rosex.dart index sign <index.json> --key <私钥文件>
''');
}

Map<String, String> _parseOptions(
  List<String> args, {
  required List<String> positionalOut,
}) {
  final opts = <String, String>{};
  for (var i = 0; i < args.length; i++) {
    final a = args[i];
    if (a.startsWith('--') || (a.startsWith('-') && a.length == 2)) {
      final eq = a.indexOf('=');
      if (eq > 0) {
        opts[a.substring(0, eq)] = a.substring(eq + 1);
      } else if (i + 1 < args.length) {
        opts[a] = args[++i];
      } else {
        opts[a] = 'true';
      }
    } else {
      positionalOut.add(a);
    }
  }
  return opts;
}

String _packageNameFromId(String id) {
  final normalized = id
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');
  if (normalized.isEmpty) return 'rose_plugin';
  if (RegExp(r'^[0-9]').hasMatch(normalized)) return 'ext_$normalized';
  return normalized;
}

String _findRepoRoot() {
  final scriptFile = File.fromUri(Platform.script);
  var dir = scriptFile.parent;
  for (var i = 0; i < 6; i++) {
    if (File(p.join(dir.path, 'tool', 'rosex_bindings.json.gz')).existsSync() ||
        File(p.join(dir.path, 'packages', 'rose_ext', 'pubspec.yaml'))
            .existsSync()) {
      return dir.path;
    }
    if (dir.parent.path == dir.path) break;
    dir = dir.parent;
  }
  return Directory.current.path;
}

Future<int> _cmdNew(List<String> args) async {
  final positional = <String>[];
  final opts = _parseOptions(args, positionalOut: positional);
  if (positional.isEmpty) {
    stderr.writeln('用法：rosex new <目录> [--id <id>] [--name <名称>] [--author <作者>]');
    return 2;
  }

  final targetDir = Directory(positional.first);
  final dirBase = p.basename(p.normalize(targetDir.absolute.path));
  final id = opts['--id'] ?? 'example.${dirBase.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_')}';
  if (!PluginManifest.isValidId(id) || id.startsWith('iirose.')) {
    stderr.writeln('不合法的扩展 id：$id（应为反向域名风格且不得以 iirose. 开头）');
    return 2;
  }
  final name = opts['--name'] ?? dirBase;
  final author = opts['--author'] ?? '扩展作者';
  final pkgName = _packageNameFromId(id);

  final repoRoot = _findRepoRoot();
  final roseExtDir = p.join(repoRoot, 'packages', 'rose_ext');
  final relRoseExt =
      p.relative(roseExtDir, from: targetDir.absolute.path).replaceAll('\\', '/');

  await Directory(p.join(targetDir.path, 'lib')).create(recursive: true);

  final pubspec = '''
name: $pkgName
description: $name
version: 0.1.0
publish_to: none

environment:
  sdk: '>=3.8.0 <4.0.0'

dependencies:
  flutter:
    sdk: flutter
  rose_ext:
    path: $relRoseExt
''';

  final manifest = const JsonEncoder.withIndent('  ').convert({
    'id': id,
    'name': name,
    'version': '0.1.0',
    'api': '^1.0.0',
    'description': '$name 扩展。',
    'author': author,
    'entry': 'plugin.evc',
    'permissions': <String>[],
    'netHosts': <String>[],
    'contributes': {
      'pipelines': <String>[],
      'slots': ['palette.commands'],
      'commands': ['运行 $name'],
    },
    'settings': <Object>[],
  });

  final mainDart = '''
import 'package:rose_ext/rose_ext.dart';

class _TemplatePlugin implements RosePlugin {
  @override
  PluginManifest get manifest => PluginManifest(
        id: '$id',
        name: '$name',
        version: '0.1.0',
        api: '^1.0.0',
      );

  @override
  void activate(RoseContext ctx) {
    ctx.slots.add(
      Slots.paletteCommands,
      RoseCommand(
        id: '$pkgName.hello',
        title: '运行 $name',
        icon: RoseIcons.bolt,
        run: (RoseCommandContext c) {
          ctx.host.ui.toast('你好，来自 $name');
        },
      ),
    );
  }
}

RosePlugin createPlugin() => _TemplatePlugin();
''';

  await File(p.join(targetDir.path, 'pubspec.yaml')).writeAsString(pubspec);
  await File(p.join(targetDir.path, 'manifest.json')).writeAsString('$manifest\n');
  await File(p.join(targetDir.path, 'lib', 'main.dart')).writeAsString(mainDart);

  stdout.writeln('已生成扩展模板：${targetDir.path}');
  stdout.writeln('  id: $id');
  stdout.writeln('  包名: $pkgName');
  return 0;
}

void _loadSerializedBindings(Compiler compiler, File bindingsGzFile) {
  final gzBytes = bindingsGzFile.readAsBytesSync();
  final rawJson = utf8.decode(gzip.decode(gzBytes));
  final decoded = (jsonDecode(rawJson) as Map).cast<String, dynamic>();

  for (final cls in (decoded['classes'] as List).cast<Map>()) {
    compiler.defineBridgeClass(
      BridgeClassDef.fromJson(cls.cast<String, dynamic>()),
    );
  }
  for (final enm in (decoded['enums'] as List).cast<Map>()) {
    compiler.defineBridgeEnum(
      BridgeEnumDef.fromJson(enm.cast<String, dynamic>()),
    );
  }
  for (final src in (decoded['sources'] as List).cast<Map>()) {
    compiler.addSource(
      DartSource(src['uri'] as String, src['source'] as String),
    );
  }
  for (final fn in (decoded['functions'] as List).cast<Map>()) {
    compiler.defineBridgeTopLevelFunction(
      BridgeFunctionDeclaration.fromJson(fn.cast<String, dynamic>()),
    );
  }
}

String _readPackageName(Directory extDir, PluginManifest manifest) {
  final pubspecFile = File(p.join(extDir.path, 'pubspec.yaml'));
  if (pubspecFile.existsSync()) {
    final text = pubspecFile.readAsStringSync();
    final match = RegExp(r'^\s*name\s*:\s*([a-zA-Z0-9_]+)', multiLine: true)
        .firstMatch(text);
    if (match != null) return match.group(1)!;
  }
  return _packageNameFromId(manifest.id);
}

Future<int> _cmdBuild(List<String> args) async {
  final positional = <String>[];
  final opts = _parseOptions(args, positionalOut: positional);
  if (positional.isEmpty) {
    stderr.writeln('用法：rosex build <扩展目录> [-o <输出.rosex>]');
    return 2;
  }

  final extDir = Directory(positional.first);
  if (!extDir.existsSync()) {
    stderr.writeln('扩展目录不存在：${extDir.path}');
    return 1;
  }

  final manifestFile = File(p.join(extDir.path, 'manifest.json'));
  if (!manifestFile.existsSync()) {
    stderr.writeln('缺少 manifest.json：${manifestFile.path}');
    return 1;
  }

  final manifestRaw = manifestFile.readAsBytesSync();
  final decoded = jsonDecode(utf8.decode(manifestRaw));
  if (decoded is! Map) {
    stderr.writeln('manifest.json 顶层必须是 JSON 对象');
    return 1;
  }
  final manifest = PluginManifest.fromJson(Map<String, Object?>.from(decoded));
  if (!PluginManifest.isValidId(manifest.id)) {
    stderr.writeln('扩展 id 格式不合法：${manifest.id}');
    return 1;
  }
  if (manifest.id.startsWith('iirose.')) {
    stderr.writeln('扩展 id 不得以内置保留前缀 "iirose." 开头：${manifest.id}');
    return 1;
  }
  if (SemVer.tryParse(manifest.version) == null) {
    stderr.writeln('扩展 version 不是合法语义化版本：${manifest.version}');
    return 1;
  }
  if (SemVerRange.tryParse(manifest.api) == null) {
    stderr.writeln('扩展 api 版本范围不合法：${manifest.api}');
    return 1;
  }

  final libDir = Directory(p.join(extDir.path, 'lib'));
  if (!libDir.existsSync()) {
    stderr.writeln('缺少 lib/ 源码目录：${libDir.path}');
    return 1;
  }

  final pkgName = _readPackageName(extDir, manifest);
  final sources = <String, String>{};
  for (final entity in libDir.listSync(recursive: true)) {
    if (entity is File && entity.path.endsWith('.dart')) {
      final rel = p
          .relative(entity.path, from: libDir.path)
          .replaceAll('\\', '/');
      sources[rel] = entity.readAsStringSync();
    }
  }
  if (!sources.containsKey('main.dart')) {
    stderr.writeln('缺少入口文件 lib/main.dart');
    return 1;
  }

  final repoRoot = _findRepoRoot();
  final bindingsFile = File(p.join(repoRoot, 'tool', 'rosex_bindings.json.gz'));
  if (!bindingsFile.existsSync()) {
    stderr.writeln(
      '缺少编译期桥接声明 ${bindingsFile.path}，请先运行 flutter test tool/export_rosex_bindings.dart',
    );
    return 1;
  }

  final compiler = Compiler();
  _loadSerializedBindings(compiler, bindingsFile);
  final program = compiler.compile({pkgName: sources});
  final evcBytes = program.write();

  final archive = Archive()
    ..addFile(ArchiveFile.bytes('manifest.json', manifestRaw))
    ..addFile(ArchiveFile.bytes(manifest.entry, evcBytes));

  // 可选图标文件
  final iconRef = manifest.icon;
  if (iconRef != null &&
      iconRef.isNotEmpty &&
      !iconRef.startsWith('http://') &&
      !iconRef.startsWith('https://')) {
    final iconFile = File(p.join(extDir.path, iconRef));
    if (iconFile.existsSync()) {
      archive.addFile(
        ArchiveFile.bytes(
          iconRef.replaceAll('\\', '/'),
          iconFile.readAsBytesSync(),
        ),
      );
    }
  }

  // 可选 assets/ 目录
  final assetsDir = Directory(p.join(extDir.path, 'assets'));
  if (assetsDir.existsSync()) {
    for (final entity in assetsDir.listSync(recursive: true)) {
      if (entity is File) {
        final rel = p
            .relative(entity.path, from: extDir.path)
            .replaceAll('\\', '/');
        archive.addFile(ArchiveFile.bytes(rel, entity.readAsBytesSync()));
      }
    }
  }

  final zipBytes = Uint8List.fromList(ZipEncoder().encode(archive));
  final outPath = opts['-o'] ??
      opts['--output'] ??
      p.join(extDir.path, 'build', '${manifest.id}-${manifest.version}.rosex');
  final outFile = File(outPath);
  await outFile.parent.create(recursive: true);
  await outFile.writeAsBytes(zipBytes, flush: true);

  final sha256 = dart_crypto.sha256.convert(zipBytes).toString();
  stdout.writeln('打包完成：${outFile.path}');
  stdout.writeln('  大小：${zipBytes.length} 字节（字节码 ${evcBytes.length} 字节）');
  stdout.writeln('  SHA-256：$sha256');
  return 0;
}

String _encodeBase64UrlNoPad(List<int> bytes) =>
    base64UrlEncode(bytes).replaceAll('=', '');

Uint8List _decodeBase64Url(String raw) {
  final trimmed = raw.trim();
  final rem = trimmed.length % 4;
  final padded = rem == 0 ? trimmed : '$trimmed${'=' * (4 - rem)}';
  return Uint8List.fromList(base64Url.decode(padded));
}

Future<int> _cmdKeygen(List<String> args) async {
  final positional = <String>[];
  final opts = _parseOptions(args, positionalOut: positional);
  final prefix = opts['--out'] ?? (positional.isNotEmpty ? positional.first : 'rosex_source');

  final algo = cg.Ed25519();
  final pair = await algo.newKeyPair();
  final pub = await pair.extractPublicKey();
  final seed = await pair.extractPrivateKeyBytes();

  final pubEncoded = _encodeBase64UrlNoPad(pub.bytes);
  final seedEncoded = _encodeBase64UrlNoPad(seed);
  final fpHex = dart_crypto.sha256.convert(pub.bytes).toString();
  final fingerprint =
      '${fpHex.substring(0, 8)}…${fpHex.substring(fpHex.length - 4)}';

  final keyFile = File('$prefix.key');
  final pubFile = File('$prefix.pub');
  await keyFile.parent.create(recursive: true);
  await keyFile.writeAsString('$seedEncoded\n');
  await pubFile.writeAsString('ed25519:$pubEncoded\n');

  stdout.writeln('已生成 Ed25519 密钥对：');
  stdout.writeln('  私钥（切勿公开）：${keyFile.path}');
  stdout.writeln('  公钥文件：${pubFile.path}');
  stdout.writeln('  publicKey：ed25519:$pubEncoded');
  stdout.writeln('  公钥指纹：$fingerprint');
  stdout.writeln('  订阅地址片段：#key=$pubEncoded');
  return 0;
}

Future<int> _cmdIndexAdd(List<String> args) async {
  final positional = <String>[];
  final opts = _parseOptions(args, positionalOut: positional);
  final downloadUrl = opts['--url'];
  if (positional.length < 2 || downloadUrl == null || downloadUrl.isEmpty) {
    stderr.writeln(
      '用法：rosex index add <index.json> <包.rosex> --url <下载地址> [--channel stable|beta] [--category <分类>] [--changelog <说明>] [--name <源名>]',
    );
    return 2;
  }

  final indexFile = File(positional[0]);
  final rosexFile = File(positional[1]);
  if (!rosexFile.existsSync()) {
    stderr.writeln('找不到扩展包：${rosexFile.path}');
    return 1;
  }

  final rosexBytes = rosexFile.readAsBytesSync();
  final sha256 = dart_crypto.sha256.convert(rosexBytes).toString();
  final archive = ZipDecoder().decodeBytes(rosexBytes);
  final manifestEntry = archive.findFile('manifest.json');
  if (manifestEntry == null) {
    stderr.writeln('扩展包缺少 manifest.json');
    return 1;
  }
  final manifest = PluginManifest.fromJson(
    Map<String, Object?>.from(
      jsonDecode(utf8.decode(manifestEntry.content)) as Map,
    ),
  );

  Map<String, dynamic> indexMap;
  if (indexFile.existsSync()) {
    indexMap = Map<String, dynamic>.from(
      jsonDecode(indexFile.readAsStringSync()) as Map,
    );
  } else {
    indexMap = <String, dynamic>{
      'schema': 1,
      'name': opts['--name'] ?? '自定义订阅源',
      'description': opts['--description'] ?? '',
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
      'extensions': <Object>[],
    };
  }
  indexMap['schema'] = 1;
  if (opts['--name'] != null) {
    indexMap['name'] = opts['--name'];
  }
  indexMap['updatedAt'] = DateTime.now().toUtc().toIso8601String();

  final extensions = (indexMap['extensions'] as List? ?? <Object>[])
      .map((e) => Map<String, dynamic>.from(e as Map))
      .toList();

  Map<String, dynamic>? targetExt;
  for (final e in extensions) {
    if (e['id'] == manifest.id) {
      targetExt = e;
      break;
    }
  }
  if (targetExt == null) {
    targetExt = <String, dynamic>{
      'id': manifest.id,
      'name': manifest.name,
      'author': manifest.author,
      'description': manifest.description,
      if (manifest.icon != null) 'icon': manifest.icon,
      if (opts['--category'] != null) 'category': opts['--category'],
      if (manifest.homepage != null) 'homepage': manifest.homepage,
      if (manifest.locales.isNotEmpty)
        'locales': {
          for (final entry in manifest.locales.entries)
            entry.key: Map<String, String>.of(entry.value),
        },
      'versions': <Object>[],
    };
    extensions.add(targetExt);
  } else {
    targetExt['name'] = manifest.name;
    targetExt['author'] = manifest.author;
    targetExt['description'] = manifest.description;
    if (opts['--category'] != null) targetExt['category'] = opts['--category'];
    if (manifest.homepage != null) targetExt['homepage'] = manifest.homepage;
    if (manifest.locales.isNotEmpty) {
      targetExt['locales'] = {
        for (final entry in manifest.locales.entries)
          entry.key: Map<String, String>.of(entry.value),
      };
    }
  }

  final versions = (targetExt['versions'] as List? ?? <Object>[])
      .map((e) => Map<String, dynamic>.from(e as Map))
      .toList();
  versions.removeWhere((v) => v['version'] == manifest.version);
  versions.add({
    'version': manifest.version,
    'channel': opts['--channel'] == 'beta' ? 'beta' : 'stable',
    'api': manifest.api,
    'url': downloadUrl,
    'sha256': sha256,
    'size': rosexBytes.length,
    'permissions': [for (final perm in manifest.permissions) perm.key],
    'netHosts': manifest.netHosts,
    'platforms': manifest.platforms,
    'publishedAt': DateTime.now().toUtc().toIso8601String(),
    'changelog': opts['--changelog'] ?? '',
  });
  targetExt['versions'] = versions;
  indexMap['extensions'] = extensions;

  await indexFile.parent.create(recursive: true);
  await indexFile.writeAsString(
    '${const JsonEncoder.withIndent('  ').convert(indexMap)}\n',
  );
  stdout.writeln(
    '已加入目录：${manifest.id}@${manifest.version} -> ${indexFile.path}',
  );
  stdout.writeln('  SHA-256：$sha256');
  return 0;
}

Future<int> _cmdIndexSign(List<String> args) async {
  final positional = <String>[];
  final opts = _parseOptions(args, positionalOut: positional);
  final keyPath = opts['--key'];
  if (positional.isEmpty || keyPath == null || keyPath.isEmpty) {
    stderr.writeln('用法：rosex index sign <index.json> --key <私钥文件>');
    return 2;
  }

  final indexFile = File(positional.first);
  final keyFile = File(keyPath);
  if (!indexFile.existsSync()) {
    stderr.writeln('找不到目录文件：${indexFile.path}');
    return 1;
  }
  if (!keyFile.existsSync()) {
    stderr.writeln('找不到私钥文件：${keyFile.path}');
    return 1;
  }

  final Uint8List seed;
  try {
    seed = _decodeBase64Url(keyFile.readAsStringSync());
  } on FormatException {
    stderr.writeln('私钥文件不是合法的 base64url 文本');
    return 1;
  }
  if (seed.length != 32) {
    stderr.writeln('私钥长度不合法：期望 32 字节种子');
    return 1;
  }

  final algo = cg.Ed25519();
  final pair = await algo.newKeyPairFromSeed(seed);
  final pub = await pair.extractPublicKey();
  final pubEncoded = _encodeBase64UrlNoPad(pub.bytes);

  // 若 index.json 尚未包含 publicKey，自动写入后再对最终原始字节签名
  final rawText = indexFile.readAsStringSync();
  final decoded = Map<String, dynamic>.from(jsonDecode(rawText) as Map);
  if (decoded['publicKey'] != 'ed25519:$pubEncoded') {
    decoded['publicKey'] = 'ed25519:$pubEncoded';
    await indexFile.writeAsString(
      '${const JsonEncoder.withIndent('  ').convert(decoded)}\n',
    );
  }

  final finalBytes = indexFile.readAsBytesSync();
  final sig = await algo.sign(finalBytes, keyPair: pair);
  final sigEncoded = _encodeBase64UrlNoPad(sig.bytes);

  final sigFile = File('${indexFile.path}.sig');
  await sigFile.writeAsString('$sigEncoded\n');
  stdout.writeln('签名完成：${sigFile.path}');
  stdout.writeln('  publicKey：ed25519:$pubEncoded');
  return 0;
}
