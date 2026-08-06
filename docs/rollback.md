# 回滚和清理

执行删除前确认目标路径属于当前 Hermes 安装，不要复制未经检查的递归删除命令。

## 停止并移除后台启动

```powershell
hermes gateway stop
hermes gateway uninstall
hermes gateway status
```

## 撤销 lark-cli 本机登录

```powershell
lark-cli auth logout --json
```

这只清除本机用户登录态。若要撤销服务端授权，还需在飞书授权管理页面取消该应用授权。

删除 lark-cli 应用配置前先确认：

```powershell
lark-cli config remove
```

## 恢复 Hermes 配置

部署 Agent 应在修改 `.env` 前创建带时间戳的备份。恢复时：

1. 停止 Gateway。
2. 检查备份文件确实属于当前 Hermes 数据目录。
3. 将备份复制回 `.env`。
4. 重新启动并验证。

不要把备份提交到 Git，因为其中可能包含凭据。

## 卸载 Hermes

官方推荐：

```powershell
hermes uninstall
```

该命令会移除程序、自启动和 PATH 项，但通常保留数据目录，方便以后重装。只有用户明确要求彻底清理并确认路径后，才删除 Hermes 数据目录。

## 清理仓库本地授权产物

仓库已忽略二维码、设备码、日志和诊断输出。若本地工作目录中产生了这些文件，确认其确实是临时授权产物后再删除；不要将它们加入 Git 历史。
