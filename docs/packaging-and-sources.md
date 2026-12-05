# 打包、签名与订阅源发布

你可以将编译好的 `.rosex` 文件直接分享给用户本地侧载，也可以搭建一个静态 HTTPS 订阅源，让用户在 KoiROSE 的 **扩展 → 发现 / 订阅源** 中浏览、一键安装与检查更新。

---

## 1. `.rosex` 扩展包格式

`.rosex` 本质上是标准 ZIP 归档文件，由 `dart run tool/rosex.dart build` 自动生成，包含：

```text
my-extension-1.0.0.rosex
├── manifest.json     扩展清单（权威元信息与权限声明）
├── plugin.evc        dart_eval 编译产物字节码
└── assets/           可选静态资源（若扩展目录存在 assets/）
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

该命令会自动从 `.rosex` 内部的 `manifest.json` 提取 `id`、`version`、`api`、`permissions`、`netHosts`、`platforms`，并计算 `sha256` 与文件体积，确保目录描述与包内清单严格一致。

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

> **权限变更提示**：当某个扩展的新版本在 `manifest.json` 中新增了权限或网络域名白名单时，客户端更新前会强制弹窗请用户重新确认授权。
