# dev.swucpc.com · 单机测试站

该流程只发布无状态 API，单容器切换会短暂中断。不要替换旧站配置。GitHub Actions 负责发布镜像，服务器主动拉取，不需要给 GitHub 服务器 SSH 私钥。

## 一次性配置

1. 确认 master 已有一次成功发布，GitHub Packages 中存在 `ghcr.io/suyunqiaokid/swucpc:dev`。仅有 PR 检查时还没有这个标签。
2. 服务器需要 Linux x86_64、Docker、支持 `up --wait` 的 Compose v2、Bash、flock、curl，以及访问 ghcr.io 的网络。确认端口 18080 和容器名 swucpc-dev-api 未被占用。
3. 在面板文件管理创建 /opt/swucpc-dev，上传本目录内的 compose.yml 和 update.sh，保持 LF 换行并限制写权限。以后改动这两个文件时需要单独同步。
4. 私有镜像用有该包读取权限的专用账号执行 `docker login ghcr.io -u YOUR_GITHUB_USERNAME`，在提示中输入只有 read:packages 权限的 classic PAT。不要把凭据写入仓库或计划任务。公开包不需要登录。
5. 先用与面板计划任务相同的系统账号执行以下命令。确认 revision 对应最新发布的提交号。

```bash
cd /opt/swucpc-dev
bash update.sh
curl -fsS http://127.0.0.1:18080/healthz
```

6. 确认 dev 没有同名冲突，再添加指向测试主机的 DNS A 记录。新建独立反向代理站点 dev.swucpc.com，目标为 http://127.0.0.1:18080，禁用缓存，启用 HTTPS 并限制测试站访问。若面板代理运行在独立容器内，把代理和 API 加到同一个专用 Docker 网络，改用 http://swucpc-dev-api:8080。保持宿主回环端口供脚本验证。
7. 在面板添加每分钟运行一次的 Shell 任务，内容为 `/bin/bash /opt/swucpc-dev/update.sh`。在 https://dev.swucpc.com/healthz 核对提交号。检查面板的任务日志，GitHub 构建成功不代表服务器已经更新。

## 暂停和回滚

拉取失败时服务保持原样。新容器未通过检查时，脚本写入 .paused 并尝试恢复本地上一版本。首次部署没有旧版可回滚。脚本使用文件锁避免更新重叠。只在确认存在可用上一版本后手动回滚。

```bash
cd /opt/swucpc-dev
docker logs --tail 80 swucpc-dev-api
docker image inspect swucpc-dev-local:previous --format '{{index .Config.Labels "org.opencontainers.image.revision"}}'
bash update.sh rollback
```

确认 dev 标签已修复后，在同一目录执行以下命令解除暂停并重试。

```bash
mv .paused ".paused-$(date +%s)"
bash update.sh
```

以上流程只回退 API 镜像。正式判题和数据库迁移需要各自的恢复方案。
