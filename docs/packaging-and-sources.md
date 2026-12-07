# 打包、签名与订阅源发布

你可以将编译好的 `.rosex` 文件直接分享给用户本地侧载，也可以搭建一个静态 HTTPS 订阅源，让用户在 KoiROSE 的 **扩展 → 发现 / 订阅源** 中浏览、一键安装与检查更新。

---

## 1. `.rosex` 扩展包格式

`.rosex` 本质上是标准 ZIP 归档文件，由 `dart run tool/rosex.dart build` 自动生成，包含：

```text
my-extension-1.0.0.rosex
├── manifest.json     扩展清单（权威元信息、权限与钩子声明）
├── plugin.evc        dart_eval 编译产物字节码
└── assets/           可选静态资源（PNG/WebP ≤512KB 且 ≤1024px、TTF/OTF ≤4MB、音频/其他 ≤1MB）
```

打包命令：

```bash
dart run tool/rosex.dart build path/to/my_extension -o dist/com.example.my_ext-1.0.0.rosex
```

---

## 2. 维护静态签名订阅源

订阅源由托管在任意 HTTPS 静态存储（GitHub Pages、Cloudflare R2、S3、静态 CDN 等）上的三个部分组成：
- `index.json`：扩展目录索引
- `index.json.sig`：对 `index.json` 原始字节的 Ed25519 分离签名
- `*.rosex`：实际扩展安装包文件

### 2.1 生成 Ed25519 密钥对（首次执行）

```bash
dart run tool/rosex.dart keygen --out my_source
```

执行后生成：
- `my_source.key`：私钥文件（**请务必妥善保密，切勿提交到公开仓库**）
- `my_source.pub`：公钥文件

同时终端会输出公钥的 Base64URL 编码及推荐分享的 `#key=` 地址片段。

### 2.2 向索引添加或更新扩展包

```bash
dart run tool/rosex.dart index add index.json dist/com.example.my_ext-1.0.0.rosex \
  --url https://example.org/koirose/com.example.my_ext-1.0.0.rosex \
  --name "我的扩展源" \
  --channel stable \
  --category "工具" \
  --changelog "首个正式版本发布"
```

该命令会自动从 `.rosex` 内部的 `manifest.json` 提取 `id`、`version`、`api`、`permissions`、`netHosts`、`platforms` 与 `locales`（多语言元数据），更新 `updatedAt`（防重放时间戳），并计算 `sha256` 与文件体积，确保目录描述与包内清单严格一致。

### 2.3 对目录签名

```bash
dart run tool/rosex.dart index sign index.json --key my_source.key
```

命令会将公钥写入 `index.json` 并生成配套的 `index.json.sig` 签名文件。每次修改 `index.json` 后都需要重新执行一次签名。

### 2.4 发布与分享订阅地址

将 `index.json`、`index.json.sig` 与 `.rosex` 文件上传到同一 HTTPS 静态托管地址后，把带有 `#key=` 公钥锚点的链接分享给用户：

```text
https://example.org/koirose/index.json#key=<base64url公钥>
```

用户在客户端 **扩展 → 订阅源** 粘贴此链接，客户端会自动固定公钥并校验签名；后续通过该源下载的 `.rosex` 也会逐一校验 SHA-256 哈希。

---

## 3. 升级、来源隔离与回退规则

- **新增权限、域名与钩子必经重新授权**：当新版本在 `manifest.json` 中新增了权限（如 `ui.decorate`、`system.integrate`、`host.patch`、`event.intercept`）、`netHosts` 白名单（通配符域名会醒目提示）或需要权限的 1.2 钩子（`contributes.hooks`）时，即使策略为自动更新也会退化为「仅提醒」，升级前必须弹出授权框由用户确认。
- **静态资源严格校验**：安装时会对 `assets/` 下所有文件按扩展名校验大小，并对 PNG / WebP 解析文件头校验分辨率，超限或格式不符将以 `invalidAsset` 拒绝安装。
- **版本号递增与防降级**：修改权限或发布修复时请务必递增 `version`；客户端拒绝直接覆盖安装低于当前已安装版本的 `.rosex`（如需回退，应在扩展详情页使用「回退到上一个版本」）。
- **来源隔离**：已从某个订阅源或本地文件安装的扩展，不允许由另一个来源的同 `id` 扩展包直接覆盖接管其授权与私有数据，必须先卸载后再从新来源安装。
- **激活失败自动回滚**：通过订阅源更新扩展时，若新版本激活失败，宿主会自动回滚到上一个保留版本并将更新策略临时切换为「仅提醒」。
