// The published rosex bindings export this Material library.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:rose_ext/rose_ext.dart';
import 'package:rose_ext/ui.dart';

import 'remarks.dart';
import 'store.dart';
import 'views.dart';

RosePlugin createPlugin() => UserRemarksPlugin();

class UserRemarksPlugin implements RosePlugin {
  @override
  PluginManifest get manifest => const PluginManifest(
    id: 'community.user-remarks',
    name: '用户昵称备注',
    version: '1.0.0',
    api: '^1.1.0',
  );

  @override
  void activate(RoseContext ctx) {
    final store = RemarksStore(ctx.host.storage);
    ctx.own(Disposable.from(() => store.dispose()));
    final roomUpdates = ValueNotifier<int>(0);
    ctx.own(Disposable.from(() => roomUpdates.dispose()));
    ctx.listen(ctx.host.room.changes, (RoseRoom? _) {
      roomUpdates.value = roomUpdates.value + 1;
    });
    ctx.pipelines.event(
      <String>[RoseEventTypes.roomUserJoined, RoseEventTypes.roomUserLeft],
      (RoseEvent event) {
        roomUpdates.value = roomUpdates.value + 1;
        return event;
      },
    );
    if (store.loadFailed) {
      ctx.log('本地备注读取失败，已保护原数据。', level: RoseLogLevel.warn);
    }

    ctx.slots.add(
      Slots.messageActions,
      MessageActionContribution(
        id: 'edit-sender',
        label: '设置备注',
        icon: RoseIcons.edit,
        when: (RoseMessageRef message) =>
            store.active && validUid(message.senderUid),
        run: (RoseCommandContext c, RoseMessageRef message) async {
          if (!store.active || !validUid(message.senderUid)) return;
          await showRemarkEditor(
            c.context,
            ctx.host,
            store,
            message.senderUid,
            message.senderName,
          );
        },
      ),
    );

    ctx.slots.add(
      Slots.messageBody,
      MessageBodyContribution(
        id: 'sender-remark',
        build: (BuildContext context, RoseMessageRef message, Widget child) {
          if (!store.active || !validUid(message.senderUid)) return child;
          return ListenableBuilder(
            listenable: store,
            child: child,
            builder: (BuildContext rowContext, Widget? original) {
              final remark = store.find(message.senderUid);
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (remark == null)
                    const SizedBox.shrink()
                  else
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text(
                        remark.remark,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: RoseTheme.colorsOf(rowContext)
                              .onSurfaceVariant,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  original!,
                ],
              );
            },
          );
        },
      ),
    );

    ctx.slots.add(
      Slots.paletteCommands,
      RoseCommand(
        id: 'remarks.manage',
        title: '管理用户备注',
        icon: RoseIcons.label,
        run: (RoseCommandContext c) async {
          if (!store.active) return;
          await ctx.host.ui.showPanel<void>(
            c.context,
            title: '管理用户备注',
            builder: (BuildContext context) => guardedRemarkView(
              store,
              RemarksPanel(
                host: ctx.host,
                store: store,
                roomUpdates: roomUpdates,
              ),
            ),
          );
        },
      ),
    );

    ctx.slots.add(
      Slots.settingsPages,
      SettingsPageContribution(
        id: 'manage',
        title: '用户昵称备注',
        icon: RoseIcons.label,
        builder: (BuildContext context, {required bool isMobile}) =>
            guardedRemarkView(
              store,
              RemarksPanel(
                host: ctx.host,
                store: store,
                roomUpdates: roomUpdates,
              ),
            ),
      ),
    );
  }
}
