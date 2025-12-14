# 自建交互式脚本仓库模板

这个示例帮助你把 NodeScriptKit 变成“自己的脚本仓库”，并允许使用者通过 `bash <(curl -sL https://your-domain/install.sh)` 一键安装、运行你的交互式菜单。

## 思路总览
1. **准备自建发行包**：把你修改好的仓库打包成 tar.gz，放到自己的域名或对象存储上提供直链下载。
2. **发布安装脚本**：把 `install-selfhost.example.sh` 填好后部署为 `https://your-domain/install.sh`，供用户一键执行。
3. **菜单/脚本收敛**：照常在 `modules.d` 与 `shell_scripts` 中写菜单和脚本，打包时会一并发布；运行入口仍是仓库自带的 `nsk.sh`。

## 快速使用步骤
1. **打包你自己的分支/仓库**
   ```bash
   git archive --format=tar.gz -o /tmp/my-nsk.tar.gz main
   # 或针对特定分支/标签
   git archive --format=tar.gz -o /tmp/my-nsk.tar.gz my-feature-branch
   ```

2. **上传到自己的域名**
   - 上传 `/tmp/my-nsk.tar.gz` 到你能提供 HTTPS 直链的存储，例如 `https://example.com/downloads/my-nsk.tar.gz`。
   - 记住最终直链地址，后面安装脚本要用到。

3. **定制安装脚本并发布**
   - 复制 `self_hosting/install-selfhost.example.sh` 到你的服务器上，按需修改顶部变量：
     - `SELFHOST_NAME`：安装目录和命令别名前缀，默认 `my-nsk`。
     - `ARCHIVE_URL`：上一步上传的 tar.gz 直链，例 `https://example.com/downloads/my-nsk.tar.gz`。
     - 如需更换安装目录、二进制名称或配置目录，可同步调整 `INSTALL_DIR`、`BIN_NAME`、`CONFIG_DIR`。
   - 将修改后的脚本暴露为 `https://your-domain/install.sh`。

4. **给使用者的安装命令**
   ```bash
   bash <(curl -sL https://your-domain/install.sh)
   ```
   - 安装脚本会：
     - 下载并解压你的发行包到 `/opt/<SELFHOST_NAME>`（可配置）。
     - 在 `/usr/local/bin/<BIN_NAME>` 创建指向 `nsk.sh` 的软链接。
     - 准备 `/etc/nsk` 下的配置目录（默认位置，可改）。

5. **发布更新**
   - 重新打包、上传新的 tar.gz，然后让用户再次执行安装命令即可完成自更新。

## 自定义菜单/脚本小贴士
- 菜单文件放在 `modules.d`（以 3 位数字开头控制覆盖顺序），脚本放在 `shell_scripts`。
- `menu.toml` 的入口 `entry` 可指向你的主菜单 id；新脚本可以基于 `shell_scripts/example.v0.0.1.0417.sh` 模板。
- 如需在 `config.toml` 中声明自己的订阅或本地路径，请将示例配置一并打包，安装后用户可直接覆盖 `/etc/nsk`。

## 故障排查
- 确认 `ARCHIVE_URL` 可被 `curl -fsSL` 直接访问。
- 如果目标机器缺少 `curl`/`tar`，安装脚本会提示补装后重试。
- 若命令无法运行，检查 `/usr/local/bin/<BIN_NAME>` 是否存在且指向正确的 `nsk.sh`。
