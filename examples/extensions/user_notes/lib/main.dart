import 'package:flutter/material.dart';
import 'package:rose_ext/rose_ext.dart';
import 'package:rose_ext/ui.dart';

/// 扩展包入口：宿主加载字节码后调用这个顶层函数。
RosePlugin createPlugin() => UserNotesPlugin();

/// 示例扩展：备注。
///
/// 给其他用户起一个只在本机显示的备注名，并记一句笔记。整个扩展只用三个钩子：
/// 1. `look.user`：有备注名时换掉显示的名字，并标记为别名；
/// 2. `menu.user`：在用户菜单末尾追加“设置备注”与“清除备注”；
/// 3. `list.profileSections`：有笔记时在资料页加一张卡片。
///
/// 备注存在扩展私有存储里，键为 `alias:<uid>` 与 `memo:<uid>`。改动之后用
/// `ctx.invalidate` 让宿主重新计算这个用户的显示。
class UserNotesPlugin implements RosePlugin {
  @override
  PluginManifest get manifest => const PluginManifest(
        id: 'example.user_notes',
        name: '备注',
        version: '1.0.0',
        api: '^1.2.0',
      );

  @override
  void activate(RoseContext ctx) {
    // 显示：宿主按 uid 缓存结果，只有 invalidate 或输入变化时才会再调用这里。
    ctx.hook(Hooks.userLook, (RoseUser user, next) {
      final look = next(user);
      final alias = _read(ctx, 'alias:${user.uid}');
      if (alias == null) return look;
      return look.copyWith(name: alias, isAlias: true);
    });

    // 菜单：只追加，不动宿主的项，所以不需要 ui.decorate。
    ctx.hook(Hooks.userMenu, (UserMenuContext c, next) {
      final entries = next(c);
      if (c.isSelf) return entries;
      final user = c.user;
      final hasNote = _read(ctx, 'alias:${user.uid}') != null ||
          _read(ctx, 'memo:${user.uid}') != null;
      return [
        ...entries,
        MenuEntry(
          id: 'edit',
          label: hasNote ? '修改备注' : '设置备注',
          visual: RoseVisual.glyph(RoseIcons.edit),
          run: (BuildContext? context) async {
            if (context != null) await _edit(ctx, context, user);
          },
        ),
        if (hasNote)
          MenuEntry(
            id: 'clear',
            label: '清除备注',
            visual: RoseVisual.glyph(RoseIcons.delete),
            run: (BuildContext? context) => _save(ctx, user.uid, '', ''),
          ),
      ];
    });

    // 资料页：有笔记时在宿主的卡片后面加一张。
    ctx.hook(Hooks.profileSections, (RoseUser user, next) {
      final sections = next(user);
      final memo = _read(ctx, 'memo:${user.uid}');
      if (memo == null) return sections;
      return [
        ...sections,
        ProfileSection(
          id: 'memo',
          title: '我的笔记',
          build: (BuildContext context) => Padding(
            padding: const EdgeInsets.all(16),
            child: Text(memo),
          ),
        ),
      ];
    });
  }

  /// 读一个非空字符串；没有或为空时返回 `null`。
  String? _read(RoseContext ctx, String key) {
    final value = ctx.host.storage.get(key);
    return value is String && value.isNotEmpty ? value : null;
  }

  /// 写入备注与笔记（空串表示删除），然后让这个用户的显示与资料页重新计算。
  Future<void> _save(RoseContext ctx, String uid, String alias, String memo) async {
    await ctx.host.storage.set('alias:$uid', alias.isEmpty ? null : alias);
    await ctx.host.storage.set('memo:$uid', memo.isEmpty ? null : memo);
    ctx.invalidate(Hooks.userLook, [uid]);
    ctx.invalidate(Hooks.profileSections);
  }

  Future<void> _edit(RoseContext ctx, BuildContext context, RoseUser user) async {
    final aliasController = TextEditingController(text: _read(ctx, 'alias:${user.uid}') ?? '');
    final memoController = TextEditingController(text: _read(ctx, 'memo:${user.uid}') ?? '');
    await ctx.host.ui.showModal(
      context,
      title: '备注 · ${user.name}',
      maxDialogWidth: 420,
      builder: (BuildContext modalContext) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('备注名'),
              const SizedBox(height: RoseSpacing.xs),
              TextField(controller: aliasController, autofocus: true),
              const SizedBox(height: RoseSpacing.md),
              const Text('笔记'),
              const SizedBox(height: RoseSpacing.xs),
              TextField(controller: memoController, minLines: 1, maxLines: 3),
              const SizedBox(height: RoseSpacing.lg),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(modalContext).pop(),
                    child: const Text('取消'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () {
                      final alias = aliasController.text.trim();
                      final memo = memoController.text.trim();
                      Navigator.of(modalContext).pop();
                      _save(ctx, user.uid, alias, memo);
                    },
                    child: const Text('保存'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
