# SWUCPC

西南大学算法竞赛平台 · C++20 开发基线

当前版本用于验证从 CMake 构建到测试站发布的完整流程。首页显示构建时的 Git 提交号，`GET /healthz` 返回 JSON。评测机仅编译并打印版本，尚未接入用户代码执行、题包或数据库。

## 本地跑一次 CI

在 Linux 或 WSL Ubuntu 的仓库根目录运行。需要 Git、G++ 13、Make、CMake 3.22+、Python 3、curl、Docker 和 Compose v2。首次配置需要访问 GitHub 下载固定版本的 [cpp-httplib](https://github.com/yhirose/cpp-httplib/releases/tag/v0.72.0) 及其许可证，CMake 校验文件摘要后复用缓存。

```bash
bash scripts/check.sh
```

脚本构建两个 C++ 目标、运行 CTest、创建本地镜像 `swucpc-api:local`，再用临时容器检查健康状态、首页提交号和 404。测试后自动清理临时容器。看到 `Verified swucpc-api:local` 即通过。脚本不上传镜像。本地有未提交改动时，页面仍显示 HEAD 的提交号。

要持续预览，运行以下命令并打开 [本地首页](http://127.0.0.1:18080)。按 Ctrl+C 停止。

```bash
docker run --rm -p 127.0.0.1:18080:8080 swucpc-api:local
```

## 仅编译和运行

不需要 Docker。以下命令在独立构建目录运行，确保 API 能读取同目录的首页。打开 http://127.0.0.1:8080/healthz 检查状态。

```bash
cmake -S . -B build/native -DREVISION="$(git rev-parse HEAD)"
cmake --build build/native --parallel 2
ctest --test-dir build/native --output-on-failure
(cd build/native && ./backend/swucpc-api)
```

## 仓库导航

| 目录 | 负责内容 |
|---|---|
| backend | C++ API、健康检查和最小运行镜像 |
| frontend | 首页模板，配置时嵌入提交号 |
| judge | 独立评测机可执行目标，目前只验证构建 |
| tests | CTest 和容器 HTTP 测试 |
| scripts | 本地与 CI 共用的入口 |
| deploy | 测试站 Compose、更新与回滚脚本 |

## 从 PR 到开发站

1. 从最新 master 创建短分支，运行本地检查后发起 PR。另一人评审。[SWUCPC dev](.github/workflows/dev.yml) 在 PR 上只构建、测试，不发布镜像。
2. 合并到 master 后重新检查，推送到 `ghcr.io/suyunqiaokid/swucpc`。使用完整 SHA 标记版本，只有当前 master 才更新 `dev` 标签。
3. 完成[服务器一次性配置](deploy/README.md)后，由面板计划任务更新测试站。验收时核对 /healthz 中的 revision 和 master 的完整 SHA。

不要提交本地凭据、用户数据、旧站报告、隐藏测试集或用户代码。
